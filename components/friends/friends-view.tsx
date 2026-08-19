"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { motion, AnimatePresence } from "framer-motion";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  searchUsers, sendFriendRequest,
  acceptFriendRequest, rejectFriendRequest,
  cancelFriendRequest, removeFriend, getFriendAttendance,
} from "@/app/actions/friends";
import {
  UserPlus, UserCheck, UserX, Search,
  ArrowLeft, X, Check, Trash2, Eye, EyeOff,
} from "lucide-react";
import Link from "next/link";
import { cn } from "@/lib/utils";

// ── Types ─────────────────────────────────────────────────────────
interface FriendProfile {
  id: string;
  full_name: string;
  attendance_sharing_enabled: boolean;
  sections: { name: string } | null;
}
interface FriendRow    { friend_id: string; profiles: FriendProfile; }
interface RequestRow   { id: string; created_at: string; profiles: { id: string; full_name: string; sections: { name: string } | null }; }
interface SearchResult { id: string; full_name: string; section_id: string; sections: { name: string } | null; }
interface SubjectRow   { id: string; name: string; attended: number; conducted: number; is_lab: boolean; }

// ── Small sub-components ──────────────────────────────────────────
function AttendanceBadge({ attended, conducted }: { attended: number; conducted: number }) {
  const pct = conducted === 0 ? 100 : (attended / conducted) * 100;
  return (
    <span className={cn(
      "text-xs font-bold px-2 py-0.5 rounded-full",
      pct >= 75 ? "bg-green-500/20 text-green-400"
        : pct >= 65 ? "bg-yellow-500/20 text-yellow-400"
        : "bg-red-500/20 text-red-400"
    )}>
      {pct.toFixed(1)}%
    </span>
  );
}

// ── Friend Attendance Modal ───────────────────────────────────────
function FriendAttendanceModal({
  friendId, friendName, onClose,
}: { friendId: string; friendName: string; onClose: () => void }) {
  const [subjects, setSubjects] = useState<SubjectRow[] | null>(null);
  const [error,    setError]    = useState<string | null>(null);
  const [loading,  setLoading]  = useState(false);

  async function load() {
    setLoading(true);
    const res = await getFriendAttendance(friendId);
    setLoading(false);
    if (res.error) { setError(res.error); return; }
    setSubjects(res.subjects as SubjectRow[]);
  }

  if (!subjects && !error && !loading) load();

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm">
      <motion.div
        initial={{ opacity: 0, scale: 0.95 }}
        animate={{ opacity: 1, scale: 1 }}
        exit={{ opacity: 0, scale: 0.95 }}
        className="bg-card border border-border/60 rounded-2xl w-full max-w-md p-6 shadow-2xl"
      >
        <div className="flex items-center justify-between mb-4">
          <h2 className="font-bold text-lg">{friendName}&apos;s Attendance</h2>
          <button onClick={onClose} className="text-muted-foreground hover:text-foreground">
            <X className="h-5 w-5" />
          </button>
        </div>

        {loading && <p className="text-muted-foreground text-sm text-center py-8">Loading...</p>}
        {error   && <p className="text-red-500 text-sm text-center py-8">{error}</p>}

        {subjects && (
          <div className="space-y-2 max-h-80 overflow-y-auto pr-1">
            {subjects.length === 0 && (
              <p className="text-muted-foreground text-sm text-center py-6">No subjects yet.</p>
            )}
            {subjects.map(s => (
              <div key={s.id} className="flex items-center justify-between bg-background/50 rounded-lg px-3 py-2">
                <div>
                  <span className="text-sm font-medium">{s.name}</span>
                  {s.is_lab && <span className="ml-1.5 text-xs text-purple-400">(Lab)</span>}
                  <p className="text-xs text-muted-foreground">{s.attended}/{s.conducted} classes</p>
                </div>
                <AttendanceBadge attended={s.attended} conducted={s.conducted} />
              </div>
            ))}
          </div>
        )}
      </motion.div>
    </div>
  );
}

// ── Main View ─────────────────────────────────────────────────────
export function FriendsView({
  friends, pendingRequests, sentRequests,
}: {
  friends: FriendRow[];
  pendingRequests: RequestRow[];
  sentRequests: RequestRow[];
}) {
  const router = useRouter();
  const [tab,          setTab]          = useState<"friends" | "requests" | "search">("friends");
  const [query,        setQuery]        = useState("");
  const [results,      setResults]      = useState<SearchResult[]>([]);
  const [searching,    setSearching]    = useState(false);
  const [actionMsg,    setActionMsg]    = useState<Record<string, string>>({});
  const [viewingFriend,setViewingFriend]= useState<{ id: string; name: string } | null>(null);

  async function doSearch() {
    if (!query.trim()) return;
    setSearching(true);
    const res = await searchUsers(query);
    setResults(res as unknown as SearchResult[]);
    setSearching(false);
  }

  async function doSendRequest(id: string) {
    const res = await sendFriendRequest(id);
    setActionMsg(m => ({ ...m, [id]: res.error ?? "Request sent!" }));
  }

  async function doAccept(id: string) {
    await acceptFriendRequest(id);
    router.refresh();
  }

  async function doReject(id: string) {
    await rejectFriendRequest(id);
    router.refresh();
  }

  async function doCancel(id: string) {
    await cancelFriendRequest(id);
    router.refresh();
  }

  async function doRemove(friend_id: string) {
    await removeFriend(friend_id);
    router.refresh();
  }

  const tabs = [
    { key: "friends",  label: `Friends (${friends.length})` },
    { key: "requests", label: `Requests (${pendingRequests.length})` },
    { key: "search",   label: "Add Friend" },
  ] as const;

  return (
    <div className="min-h-screen bg-background p-4 md:p-8">
      {/* Header */}
      <header className="flex items-center gap-3 mb-6">
        <Link href="/">
          <Button variant="ghost" size="icon"><ArrowLeft className="h-5 w-5" /></Button>
        </Link>
        <div>
          <h1 className="text-2xl font-bold bg-gradient-to-r from-primary to-purple-400 bg-clip-text text-transparent">
            Friends
          </h1>
          <p className="text-xs text-muted-foreground">View and manage your friends</p>
        </div>
      </header>

      {/* Tabs */}
      <div className="flex gap-1 bg-card border border-border/50 rounded-xl p-1 mb-6">
        {tabs.map(t => (
          <button
            key={t.key}
            onClick={() => setTab(t.key)}
            className={cn(
              "flex-1 text-sm py-2 px-3 rounded-lg font-medium transition-all",
              tab === t.key
                ? "bg-primary text-primary-foreground shadow"
                : "text-muted-foreground hover:text-foreground"
            )}
          >
            {t.label}
          </button>
        ))}
      </div>

      <AnimatePresence mode="wait">
        {/* ── FRIENDS TAB ── */}
        {tab === "friends" && (
          <motion.div key="friends" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}>
            {friends.length === 0 ? (
              <div className="text-center py-20 text-muted-foreground">
                <UserCheck className="h-10 w-10 mx-auto mb-3 opacity-30" />
                <p>No friends yet. Use &quot;Add Friend&quot; to find people.</p>
              </div>
            ) : (
              <div className="space-y-3">
                {friends.map(f => (
                  <div key={f.friend_id} className="bg-card border border-border/50 rounded-xl px-4 py-3 flex items-center justify-between gap-3">
                    <div>
                      <p className="font-semibold text-sm">{f.profiles.full_name}</p>
                      <p className="text-xs text-muted-foreground">{f.profiles.sections?.name ?? "—"}</p>
                    </div>
                    <div className="flex items-center gap-2">
                      {f.profiles.attendance_sharing_enabled ? (
                        <Button
                          size="sm" variant="outline"
                          className="text-xs h-8"
                          onClick={() => setViewingFriend({ id: f.friend_id, name: f.profiles.full_name })}
                        >
                          <Eye className="h-3.5 w-3.5 mr-1" /> Attendance
                        </Button>
                      ) : (
                        <span className="flex items-center gap-1 text-xs text-muted-foreground">
                          <EyeOff className="h-3.5 w-3.5" /> Hidden
                        </span>
                      )}
                      <Button
                        size="icon" variant="ghost"
                        className="h-8 w-8 text-muted-foreground hover:text-destructive"
                        onClick={() => doRemove(f.friend_id)}
                        title="Remove friend"
                      >
                        <Trash2 className="h-4 w-4" />
                      </Button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </motion.div>
        )}

        {/* ── REQUESTS TAB ── */}
        {tab === "requests" && (
          <motion.div key="requests" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} className="space-y-6">
            {/* Incoming */}
            <div>
              <h2 className="text-sm font-semibold text-muted-foreground mb-2 uppercase tracking-wider">
                Incoming
              </h2>
              {pendingRequests.length === 0 ? (
                <p className="text-sm text-muted-foreground py-4 text-center">No pending requests</p>
              ) : (
                <div className="space-y-2">
                  {pendingRequests.map(r => (
                    <div key={r.id} className="bg-card border border-border/50 rounded-xl px-4 py-3 flex items-center justify-between gap-3">
                      <div>
                        <p className="font-semibold text-sm">{r.profiles.full_name}</p>
                        <p className="text-xs text-muted-foreground">{r.profiles.sections?.name ?? "—"}</p>
                      </div>
                      <div className="flex gap-2">
                        <Button size="sm" className="h-8 bg-green-600 hover:bg-green-700 text-xs" onClick={() => doAccept(r.id)}>
                          <Check className="h-3.5 w-3.5 mr-1" /> Accept
                        </Button>
                        <Button size="sm" variant="outline" className="h-8 text-xs border-red-500/50 text-red-500 hover:bg-red-500/10" onClick={() => doReject(r.id)}>
                          <X className="h-3.5 w-3.5 mr-1" /> Reject
                        </Button>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>

            {/* Sent */}
            <div>
              <h2 className="text-sm font-semibold text-muted-foreground mb-2 uppercase tracking-wider">
                Sent
              </h2>
              {sentRequests.length === 0 ? (
                <p className="text-sm text-muted-foreground py-4 text-center">No sent requests</p>
              ) : (
                <div className="space-y-2">
                  {sentRequests.map(r => (
                    <div key={r.id} className="bg-card border border-border/50 rounded-xl px-4 py-3 flex items-center justify-between gap-3">
                      <div>
                        <p className="font-semibold text-sm">{r.profiles.full_name}</p>
                        <p className="text-xs text-muted-foreground">{r.profiles.sections?.name ?? "—"}</p>
                      </div>
                      <Button size="sm" variant="outline" className="h-8 text-xs" onClick={() => doCancel(r.id)}>
                        <UserX className="h-3.5 w-3.5 mr-1" /> Cancel
                      </Button>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </motion.div>
        )}

        {/* ── SEARCH TAB ── */}
        {tab === "search" && (
          <motion.div key="search" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}>
            <div className="flex gap-2 mb-4">
              <Input
                placeholder="Search by name..."
                value={query}
                onChange={e => setQuery(e.target.value)}
                onKeyDown={e => e.key === "Enter" && doSearch()}
                className="bg-card border-border/60"
              />
              <Button onClick={doSearch} disabled={searching} className="shrink-0">
                <Search className="h-4 w-4" />
              </Button>
            </div>

            {searching && <p className="text-sm text-muted-foreground text-center py-6">Searching...</p>}

            {!searching && results.length === 0 && query && (
              <p className="text-sm text-muted-foreground text-center py-6">No users found</p>
            )}

            <div className="space-y-2">
              {results.map(r => (
                <div key={r.id} className="bg-card border border-border/50 rounded-xl px-4 py-3 flex items-center justify-between gap-3">
                  <div>
                    <p className="font-semibold text-sm">{r.full_name}</p>
                    <p className="text-xs text-muted-foreground">{r.sections?.name ?? "—"}</p>
                  </div>
                  <div className="flex items-center gap-2">
                    {actionMsg[r.id] ? (
                      <span className={cn(
                        "text-xs font-medium",
                        actionMsg[r.id] === "Request sent!" ? "text-green-500" : "text-red-500"
                      )}>
                        {actionMsg[r.id]}
                      </span>
                    ) : (
                      <Button size="sm" className="h-8 text-xs" onClick={() => doSendRequest(r.id)}>
                        <UserPlus className="h-3.5 w-3.5 mr-1" /> Add
                      </Button>
                    )}
                  </div>
                </div>
              ))}
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Friend attendance modal */}
      <AnimatePresence>
        {viewingFriend && (
          <FriendAttendanceModal
            friendId={viewingFriend.id}
            friendName={viewingFriend.name}
            onClose={() => setViewingFriend(null)}
          />
        )}
      </AnimatePresence>
    </div>
  );
}
