import { createClient } from "@/lib/supabase/server";
import { redirect } from "next/navigation";
import { getFriends, getPendingRequests, getSentRequests } from "@/app/actions/friends";
import { FriendsView } from "@/components/friends/friends-view";

export const dynamic = "force-dynamic";

export default async function FriendsPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const [friends, pending, sent] = await Promise.all([
    getFriends(),
    getPendingRequests(),
    getSentRequests(),
  ]);

  return (
    <FriendsView
      friends={friends as any}
      pendingRequests={pending as any}
      sentRequests={sent as any}
    />
  );
}
