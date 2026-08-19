"use server";

import { createClient } from "@/lib/supabase/server";
import { revalidatePath } from "next/cache";

// Search users by name
export async function searchUsers(query: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user || !query.trim()) return [];

  const { data } = await supabase
    .from("profiles")
    .select("id, full_name, section_id, sections(name)")
    .neq("id", user.id)
    .ilike("full_name", `%${query.trim()}%`)
    .limit(10);

  return data ?? [];
}

// Send a friend request
export async function sendFriendRequest(receiver_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };
  if (receiver_id === user.id) return { error: "Cannot add yourself" };

  // Check not already friends
  const { data: existing } = await supabase
    .from("friendships")
    .select("id")
    .eq("user_id", user.id)
    .eq("friend_id", receiver_id)
    .maybeSingle();

  if (existing) return { error: "Already friends" };

  const { error } = await supabase
    .from("friend_requests")
    .insert({ sender_id: user.id, receiver_id, status: "pending" });

  if (error) {
    if (error.code === "23505") return { error: "Request already sent" };
    return { error: error.message };
  }

  revalidatePath("/friends");
  return { success: true };
}

// Accept a friend request
export async function acceptFriendRequest(request_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  const { data: req, error: fetchErr } = await supabase
    .from("friend_requests")
    .select("sender_id, receiver_id")
    .eq("id", request_id)
    .eq("receiver_id", user.id)
    .eq("status", "pending")
    .single();

  if (fetchErr || !req) return { error: "Request not found" };

  await supabase
    .from("friend_requests")
    .update({ status: "accepted", updated_at: new Date().toISOString() })
    .eq("id", request_id);

  // Insert both directions so either user can query by user_id
  await supabase.from("friendships").insert([
    { user_id: req.sender_id,   friend_id: req.receiver_id },
    { user_id: req.receiver_id, friend_id: req.sender_id   },
  ]);

  revalidatePath("/friends");
  return { success: true };
}

// Reject a friend request
export async function rejectFriendRequest(request_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  await supabase
    .from("friend_requests")
    .update({ status: "rejected", updated_at: new Date().toISOString() })
    .eq("id", request_id)
    .eq("receiver_id", user.id);

  revalidatePath("/friends");
  return { success: true };
}

// Cancel a sent request
export async function cancelFriendRequest(request_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  await supabase
    .from("friend_requests")
    .delete()
    .eq("id", request_id)
    .eq("sender_id", user.id);

  revalidatePath("/friends");
  return { success: true };
}

// Remove a friend (both directions)
export async function removeFriend(friend_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized" };

  // Delete both directions
  await supabase
    .from("friendships")
    .delete()
    .eq("user_id", user.id)
    .eq("friend_id", friend_id);

  await supabase
    .from("friendships")
    .delete()
    .eq("user_id", friend_id)
    .eq("friend_id", user.id);

  revalidatePath("/friends");
  return { success: true };
}

// Get all accepted friends
export async function getFriends() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return [];

  const { data } = await supabase
    .from("friendships")
    .select(`
      friend_id,
      profiles:friend_id (
        id, full_name, attendance_sharing_enabled,
        sections ( name )
      )
    `)
    .eq("user_id", user.id);

  return data ?? [];
}

// Get pending requests received by current user
export async function getPendingRequests() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return [];

  const { data } = await supabase
    .from("friend_requests")
    .select(`
      id, created_at,
      profiles:sender_id (
        id, full_name,
        sections ( name )
      )
    `)
    .eq("receiver_id", user.id)
    .eq("status", "pending")
    .order("created_at", { ascending: false });

  return data ?? [];
}

// Get sent requests still pending
export async function getSentRequests() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return [];

  const { data } = await supabase
    .from("friend_requests")
    .select(`
      id, created_at,
      profiles:receiver_id (
        id, full_name,
        sections ( name )
      )
    `)
    .eq("sender_id", user.id)
    .eq("status", "pending")
    .order("created_at", { ascending: false });

  return data ?? [];
}

// Get a friend's attendance (RLS enforces friendship + sharing via can_view_attendance)
export async function getFriendAttendance(friend_id: string) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "Unauthorized", subjects: [] };

  // Get friend profile — check sharing flag
  const { data: profile } = await supabase
    .from("profiles")
    .select("attendance_sharing_enabled, full_name")
    .eq("id", friend_id)
    .single();

  if (!profile) return { error: "User not found", subjects: [] };
  if (!profile.attendance_sharing_enabled)
    return { error: "This user has disabled attendance sharing", subjects: [] };

  // RLS on subjects now allows friends to read via can_view_attendance
  const { data: subjects, error } = await supabase
    .from("subjects")
    .select("id, name, attended, conducted, is_lab")
    .eq("user_id", friend_id)
    .order("name");

  if (error) return { error: error.message, subjects: [] };

  return { subjects: subjects ?? [], friendName: profile.full_name };
}
