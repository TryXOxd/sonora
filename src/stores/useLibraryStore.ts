import { onAuthStateChanged, type User } from 'firebase/auth';
import {
  addDoc,
  arrayUnion,
  collection,
  deleteDoc,
  doc,
  increment,
  limit,
  onSnapshot,
  query,
  setDoc,
  updateDoc,
  where,
  type Unsubscribe,
} from 'firebase/firestore';
import { create } from 'zustand';
import { CURATED_COLLECTIONS, STUDIO_TRACKS } from '../lib/catalog';
import { auth, db, handleFirestoreError, OperationType, signInWithGoogle } from '../lib/firebase';
import { usePlayerStore } from './usePlayerStore';
import type {
  Bookmark,
  HistoryEntry,
  JournalEntry,
  ListeningRoom,
  Playlist,
  ReportItem,
  SonicCollection,
  Track,
  UserProfile,
} from '../types/sonora';

interface Capabilities {
  youtubeApiEnabled: boolean;
  youtubeOembedEnabled: boolean;
  aiAssistantMode: 'llm' | 'rule_based';
}

interface LibraryState {
  user: User | null;
  authReady: boolean;
  profile: UserProfile | null;
  capabilities: Capabilities;
  catalogTracks: Track[];
  collections: SonicCollection[];
  playlists: Playlist[];
  likedTrackIds: string[];
  history: HistoryEntry[];
  bookmarks: Bookmark[];
  journals: JournalEntry[];
  rooms: ListeningRoom[];
  reports: ReportItem[];
  booted: boolean;

  init: () => () => void;
  ensureSignedIn: () => Promise<User | null>;
  saveImportedTrack: (track: Track) => Promise<void>;
  toggleLike: (trackId: string) => Promise<void>;
  logHistory: (track: Track, msPlayed: number, durationMs: number, wasSkipped: boolean, sourceContext?: string) => Promise<void>;
  saveResumePosition: (trackId: string, positionMs: number) => Promise<void>;
  createPlaylist: (data: Pick<Playlist, 'title' | 'description' | 'kind' | 'visibility' | 'trackIds' | 'coverSeed' | 'rulesJson'>) => Promise<string | null>;
  updatePlaylistTracks: (playlistId: string, trackIds: string[]) => Promise<void>;
  deletePlaylist: (playlistId: string) => Promise<void>;
  createCollection: (data: Omit<SonicCollection, 'id' | 'ownerId' | 'ownerName' | 'createdAt'>) => Promise<string | null>;
  deleteCollection: (id: string) => Promise<void>;
  addBookmark: (track: Track, positionMs: number, label: string, annotation: string) => Promise<void>;
  deleteBookmark: (id: string) => Promise<void>;
  addJournal: (data: Omit<JournalEntry, 'id' | 'ownerId' | 'createdAt'>) => Promise<void>;
  deleteJournal: (id: string) => Promise<void>;
  createRoom: (data: { title: string; description: string; themeMood: string; queueMode: 'host_only' | 'collaborative_dj'; trackId: string }) => Promise<string | null>;
  joinRoom: (room: ListeningRoom) => Promise<void>;
  sendRoomReaction: (room: ListeningRoom, emoji: string) => Promise<void>;
  updateRoomAnchor: (room: ListeningRoom, patch: Partial<ListeningRoom>) => Promise<void>;
  updateProfile: (patch: Partial<UserProfile>) => Promise<void>;
  resetSoundDna: () => Promise<void>;
  submitReport: (data: Omit<ReportItem, 'id' | 'reporterId' | 'status' | 'createdAt'>) => Promise<void>;
  resolveReport: (id: string, status: 'resolved' | 'dismissed') => Promise<void>;
  deleteTrackAdmin: (id: string) => Promise<void>;
}

const DEFAULT_CAPABILITIES: Capabilities = {
  youtubeApiEnabled: false,
  youtubeOembedEnabled: true,
  aiAssistantMode: 'rule_based',
};

export const useLibraryStore = create<LibraryState>((set, get) => ({
  user: null,
  authReady: false,
  profile: null,
  capabilities: DEFAULT_CAPABILITIES,
  catalogTracks: [...STUDIO_TRACKS],
  collections: [...CURATED_COLLECTIONS],
  playlists: [],
  likedTrackIds: [],
  history: [],
  bookmarks: [],
  journals: [],
  rooms: [],
  reports: [],
  booted: false,

  init: () => {
    // Load backend capabilities honestly
    fetch('/api/capabilities')
      .then((r) => (r.ok ? r.json() : null))
      .then((json) => {
        if (json?.data) set({ capabilities: json.data });
      })
      .catch(() => undefined);

    const userUnsubs: Unsubscribe[] = [];
    const clearUserUnsubs = () => {
      while (userUnsubs.length) userUnsubs.pop()?.();
    };

    const unsubAuth = onAuthStateChanged(auth, (user) => {
      clearUserUnsubs();
      set({ user, authReady: true, booted: true });

      if (!user) {
        set({
          profile: null,
          playlists: [],
          likedTrackIds: [],
          history: [],
          bookmarks: [],
          journals: [],
          rooms: [],
          reports: [],
          catalogTracks: [...STUDIO_TRACKS],
          collections: [...CURATED_COLLECTIONS],
        });
        return;
      }

      // Ensure profile doc exists
      const profileRef = doc(db, 'users', user.uid);
      userUnsubs.push(
        onSnapshot(
          profileRef,
          (snap) => {
            if (snap.exists()) {
              set({ profile: snap.data() as UserProfile });
            } else {
              const handle = (user.email?.split('@')[0] || user.uid.slice(0, 8)).toLowerCase().replace(/[^a-z0-9_]/g, '_').slice(0, 28);
              const fresh: UserProfile = {
                uid: user.uid,
                username: handle,
                displayName: Array.from(user.displayName || 'SONORA Listener').slice(0, 80).join(''),
                bio: 'Exploring quiet soundscapes & official YouTube finds.',
                avatarUrl: user.photoURL || '',
                role: 'listener',
                isPublic: true,
                pauseHistory: false,
                personalizationEnabled: true,
                preferredQuality: 'high',
                crossfadeMs: 2500,
                eqPreset: 'flat',
                updatedAt: new Date().toISOString(),
              };
              void setDoc(profileRef, fresh).catch((err) => handleFirestoreError(err, OperationType.WRITE, `users/${user.uid}`));
              set({ profile: fresh });
            }
          },
          (err) => console.warn('Profile read warning:', err.message)
        )
      );

      // Published catalog tracks (bounded) + user's own imported YouTube drafts
      let pubTracks: Track[] = [];
      let myTracks: Track[] = [];
      const flushTracks = () => {
        const merged = new Map<string, Track>();
        for (const rt of pubTracks) merged.set(rt.id, rt);
        for (const mt of myTracks) if (mt.status !== 'suspended') merged.set(mt.id, mt);
        for (const st of STUDIO_TRACKS) merged.set(st.id, st);
        set({ catalogTracks: [...merged.values()] });
      };
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'tracks'), where('status', '==', 'published'), limit(100)),
          (snap) => {
            pubTracks = snap.docs.map((d) => d.data() as Track);
            flushTracks();
          },
          (err) => console.warn('Tracks read warning:', err.message)
        )
      );
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'tracks'), where('addedBy', '==', user.uid), limit(100)),
          (snap) => {
            myTracks = snap.docs.map((d) => d.data() as Track);
            flushTracks();
          },
          (err) => console.warn('Own tracks read warning:', err.message)
        )
      );

      // User playlists
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'playlists'), where('ownerId', '==', user.uid), limit(100)),
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<Playlist, 'id'>) }));
            rows.sort((a, b) => (b.updatedAt || '').localeCompare(a.updatedAt || ''));
            set({ playlists: rows });
          },
          (err) => console.warn('Playlists read warning:', err.message)
        )
      );

      // User collections merged with curated editorial collections
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'collections'), where('ownerId', '==', user.uid), limit(50)),
          (snap) => {
            const mine = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<SonicCollection, 'id'>) }));
            set({ collections: [...mine, ...CURATED_COLLECTIONS] });
          },
          (err) => console.warn('Collections read warning:', err.message)
        )
      );

      // Likes
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'likes'), where('ownerId', '==', user.uid), limit(200)),
          (snap) => {
            set({ likedTrackIds: snap.docs.map((d) => String(d.data().trackId)) });
          },
          (err) => console.warn('Likes read warning:', err.message)
        )
      );

      // History
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'history'), where('ownerId', '==', user.uid), limit(200)),
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<HistoryEntry, 'id'>) }));
            rows.sort((a, b) => (b.playedAt || '').localeCompare(a.playedAt || ''));
            set({ history: rows.slice(0, 200) });
          },
          (err) => console.warn('History read warning:', err.message)
        )
      );

      // Bookmarks
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'bookmarks'), where('ownerId', '==', user.uid), limit(200)),
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<Bookmark, 'id'>) }));
            rows.sort((a, b) => (b.createdAt || '').localeCompare(a.createdAt || ''));
            set({ bookmarks: rows });
          },
          (err) => console.warn('Bookmarks read warning:', err.message)
        )
      );

      // Journals
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'journals'), where('ownerId', '==', user.uid), limit(100)),
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<JournalEntry, 'id'>) }));
            rows.sort((a, b) => (b.createdAt || '').localeCompare(a.createdAt || ''));
            set({ journals: rows });
          },
          (err) => console.warn('Journals read warning:', err.message)
        )
      );

      // Public active rooms
      userUnsubs.push(
        onSnapshot(
          query(collection(db, 'rooms'), where('isPublic', '==', true), limit(50)),
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<ListeningRoom, 'id'>) }));
            rows.sort((a, b) => (b.createdAt || '').localeCompare(a.createdAt || ''));
            set({ rooms: rows });
          },
          (err) => console.warn('Rooms read warning:', err.message)
        )
      );

      // User-submitted reports (admin sees all, listeners see only their own)
      const isAdminEmail = user.email === 'burbandea@gmail.com' && user.emailVerified;
      const reportsQuery = isAdminEmail
        ? query(collection(db, 'reports'), limit(100))
        : query(collection(db, 'reports'), where('reporterId', '==', user.uid), limit(100));
      userUnsubs.push(
        onSnapshot(
          reportsQuery,
          (snap) => {
            const rows = snap.docs.map((d) => ({ id: d.id, ...(d.data() as Omit<ReportItem, 'id'>) }));
            set({ reports: rows });
          },
          (err) => console.warn('Reports read warning:', err.message)
        )
      );
    });

    return () => {
      clearUserUnsubs();
      unsubAuth();
    };
  },

  ensureSignedIn: async () => {
    const existing = auth.currentUser;
    if (existing) return existing;
    try {
      const cred = await signInWithGoogle();
      return cred.user;
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Sign-in cancelled.';
      usePlayerStore.getState().setToast(msg.includes('popup') ? 'Popup blocked — open in a new tab to sign in.' : 'Sign in with Google to save changes.', 'error');
      return null;
    }
  },

  saveImportedTrack: async (track) => {
    // Always add into live catalog view immediately for playback even before sign-in
    set((s) => {
      const next = [track, ...s.catalogTracks.filter((t) => t.id !== track.id)];
      return { catalogTracks: next };
    });
    const user = auth.currentUser;
    if (!user || !track.youtubeVideoId) return;
    const isAdminEmail = user.email === 'burbandea@gmail.com' && user.emailVerified;
    const docId = isAdminEmail ? `yt-${track.youtubeVideoId}` : `${user.uid}_${track.youtubeVideoId}`;
    try {
      const clean: Record<string, unknown> = {
        ...track,
        id: docId,
        addedBy: user.uid,
        status: isAdminEmail ? 'published' : 'draft',
        sourceType: 'youtube_embed',
        licenseType: 'youtube_official_embed',
        allowOfflineDownload: false,
      };
      delete clean.audioUrl;
      delete clean.reason;
      delete clean.isHiddenGem;
      delete clean.credits;
      delete clean.lyrics;
      delete clean.waveformPeaks;
      await setDoc(doc(db, 'tracks', docId), clean);
    } catch (err) {
      const msg = err instanceof Error ? err.message : '';
      if (!msg.includes('permission-denied') && !msg.includes('insufficient permissions')) {
        console.warn('Could not persist YouTube track:', err);
      }
    }
  },

  toggleLike: async (trackId) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    const likeId = `${user.uid}_${trackId}`;
    const ref = doc(db, 'likes', likeId);
    const liked = get().likedTrackIds.includes(trackId);
    try {
      if (liked) {
        await deleteDoc(ref);
        usePlayerStore.getState().setToast('Removed from Liked Tracks');
      } else {
        await setDoc(ref, { ownerId: user.uid, trackId, createdAt: new Date().toISOString() });
        usePlayerStore.getState().setToast('Saved to Liked Tracks');
      }
    } catch (err) {
      handleFirestoreError(err, OperationType.WRITE, `likes/${likeId}`);
    }
  },

  logHistory: async (track, msPlayed, durationMs, wasSkipped, sourceContext = 'player') => {
    const user = auth.currentUser;
    if (!user || get().profile?.pauseHistory) return;
    try {
      await addDoc(collection(db, 'history'), {
        ownerId: user.uid,
        trackId: track.id,
        trackTitle: track.title,
        artist: track.artist,
        genre: track.genre,
        mood: track.mood,
        msPlayed: Math.round(msPlayed),
        durationMs: Math.round(durationMs),
        wasSkipped,
        sourceContext,
        playedAt: new Date().toISOString(),
      });
    } catch {
      // Non-fatal telemetry error
    }
  },

  saveResumePosition: async (trackId, positionMs) => {
    const user = auth.currentUser;
    if (!user) return;
    try {
      await updateDoc(doc(db, 'users', user.uid), {
        lastTrackId: trackId,
        lastPositionMs: Math.min(86400000, Math.max(0, Math.round(positionMs))),
        updatedAt: new Date().toISOString(),
      });
    } catch {
      // Non-fatal
    }
  },

  createPlaylist: async (data) => {
    const user = await get().ensureSignedIn();
    if (!user) return null;
    try {
      const now = new Date().toISOString();
      const ref = await addDoc(collection(db, 'playlists'), {
        ...data,
        ownerId: user.uid,
        ownerName: Array.from(user.displayName || 'Listener').slice(0, 80).join(''),
        createdAt: now,
        updatedAt: now,
      });
      usePlayerStore.getState().setToast(`Created playlist "${data.title}"`);
      return ref.id;
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'playlists');
    }
  },

  updatePlaylistTracks: async (playlistId, trackIds) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await updateDoc(doc(db, 'playlists', playlistId), { trackIds, updatedAt: new Date().toISOString() });
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `playlists/${playlistId}`);
    }
  },

  deletePlaylist: async (playlistId) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await deleteDoc(doc(db, 'playlists', playlistId));
      usePlayerStore.getState().setToast('Playlist deleted');
    } catch (err) {
      handleFirestoreError(err, OperationType.DELETE, `playlists/${playlistId}`);
    }
  },

  createCollection: async (data) => {
    const user = await get().ensureSignedIn();
    if (!user) return null;
    try {
      const ref = await addDoc(collection(db, 'collections'), {
        ...data,
        ownerId: user.uid,
        ownerName: Array.from(user.displayName || 'Curator').slice(0, 80).join(''),
        createdAt: new Date().toISOString(),
      });
      usePlayerStore.getState().setToast(`Created collection "${data.title}"`);
      return ref.id;
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'collections');
    }
  },

  deleteCollection: async (id) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await deleteDoc(doc(db, 'collections', id));
      usePlayerStore.getState().setToast('Collection removed');
    } catch (err) {
      handleFirestoreError(err, OperationType.DELETE, `collections/${id}`);
    }
  },

  addBookmark: async (track, positionMs, label, annotation) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await addDoc(collection(db, 'bookmarks'), {
        ownerId: user.uid,
        trackId: track.id,
        trackTitle: track.title,
        positionMs: Math.round(positionMs),
        label: label.slice(0, 80) || 'Saved moment',
        annotation: annotation.slice(0, 600),
        createdAt: new Date().toISOString(),
      });
      usePlayerStore.getState().setToast('Bookmark pinned');
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'bookmarks');
    }
  },

  deleteBookmark: async (id) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await deleteDoc(doc(db, 'bookmarks', id));
    } catch (err) {
      handleFirestoreError(err, OperationType.DELETE, `bookmarks/${id}`);
    }
  },

  addJournal: async (data) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await addDoc(collection(db, 'journals'), {
        ...data,
        ownerId: user.uid,
        createdAt: new Date().toISOString(),
      });
      usePlayerStore.getState().setToast('Journal entry saved');
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'journals');
    }
  },

  deleteJournal: async (id) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await deleteDoc(doc(db, 'journals', id));
    } catch (err) {
      handleFirestoreError(err, OperationType.DELETE, `journals/${id}`);
    }
  },

  createRoom: async ({ title, description, themeMood, queueMode, trackId }) => {
    const user = await get().ensureSignedIn();
    if (!user) return null;
    try {
      const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      const bytes = new Uint8Array(6);
      crypto.getRandomValues(bytes);
      const code = Array.from(bytes, (b) => alphabet[b % alphabet.length]).join('');
      const ref = await addDoc(collection(db, 'rooms'), {
        code,
        hostId: user.uid,
        hostName: Array.from(user.displayName || 'Host').slice(0, 80).join(''),
        title: title.slice(0, 100),
        description: description.slice(0, 300),
        themeMood,
        isPublic: true,
        queueMode,
        currentTrackId: trackId,
        isPlaying: false,
        positionMsAtAnchor: 0,
        anchorServerTimeMs: Math.round(Date.now()),
        playbackRate: 1.0,
        syncVersion: 1,
        queueTrackIds: [trackId],
        participantIds: [user.uid],
        status: 'active',
        createdAt: new Date().toISOString(),
      });
      usePlayerStore.getState().setToast(`Room "${title}" is live`);
      return ref.id;
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'rooms');
    }
  },

  joinRoom: async (room) => {
    const user = auth.currentUser;
    if (!user || room.status !== 'active' || (room.participantIds || []).includes(user.uid)) return;
    try {
      await updateDoc(doc(db, 'rooms', room.id), {
        participantIds: arrayUnion(user.uid),
        syncVersion: increment(1),
      });
    } catch (err) {
      console.warn('Could not join room participants:', err);
    }
  },

  sendRoomReaction: async (room, emoji) => {
    const user = await get().ensureSignedIn();
    if (!user || room.status !== 'active') return;
    try {
      await updateDoc(doc(db, 'rooms', room.id), {
        lastReaction: {
          emoji: emoji.slice(0, 16),
          userId: user.uid,
          userName: Array.from(user.displayName || 'Listener').slice(0, 80).join(''),
          at: Math.round(Date.now()),
        },
        syncVersion: increment(1),
      });
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `rooms/${room.id}`);
    }
  },

  updateRoomAnchor: async (room, patch) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await updateDoc(doc(db, 'rooms', room.id), {
        ...patch,
        anchorServerTimeMs: Date.now(),
        syncVersion: increment(1),
      });
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `rooms/${room.id}`);
    }
  },

  updateProfile: async (patch) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await updateDoc(doc(db, 'users', user.uid), { ...patch, updatedAt: new Date().toISOString() });
      usePlayerStore.getState().setToast('Preferences updated');
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `users/${user.uid}`);
    }
  },

  resetSoundDna: async () => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    const entries = [...get().history];
    try {
      await Promise.all(entries.map((h) => deleteDoc(doc(db, 'history', h.id))));
      usePlayerStore.getState().setToast('Sound DNA and listening history cleared');
    } catch (err) {
      handleFirestoreError(err, OperationType.DELETE, 'history');
    }
  },

  submitReport: async (data) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await addDoc(collection(db, 'reports'), {
        ...data,
        reporterId: user.uid,
        status: 'open',
        createdAt: new Date().toISOString(),
      });
      usePlayerStore.getState().setToast('Report submitted for review');
    } catch (err) {
      handleFirestoreError(err, OperationType.CREATE, 'reports');
    }
  },

  resolveReport: async (id, status) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await updateDoc(doc(db, 'reports', id), { status });
      usePlayerStore.getState().setToast(`Report marked ${status}`);
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `reports/${id}`);
    }
  },

  deleteTrackAdmin: async (id) => {
    const user = await get().ensureSignedIn();
    if (!user) return;
    try {
      await updateDoc(doc(db, 'tracks', id), { status: 'suspended', reason: 'Suspended by moderator' });
      usePlayerStore.getState().setToast('Track suspended from catalog');
    } catch (err) {
      handleFirestoreError(err, OperationType.UPDATE, `tracks/${id}`);
    }
  },
}));
