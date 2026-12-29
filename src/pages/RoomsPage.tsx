import React, { useEffect, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { Pause, Play, Plus, Radio, SkipForward, Users } from 'lucide-react';
import { getAudioEngine } from '../lib/audioEngine';
import { formatTimeMs, MOOD_OPTIONS } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';
import { usePlayerStore } from '../stores/usePlayerStore';

export const RoomsPage: React.FC = () => {
  const rooms = useLibraryStore((s) => s.rooms);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const createRoom = useLibraryStore((s) => s.createRoom);
  const user = useLibraryStore((s) => s.user);
  const ensureSignedIn = useLibraryStore((s) => s.ensureSignedIn);

  const [title, setTitle] = useState('');
  const [mood, setMood] = useState('Nocturnal');
  const [queueMode, setQueueMode] = useState<'collaborative_dj' | 'host_only'>('collaborative_dj');

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || catalogTracks.length === 0) return;
    await createRoom({
      title: title.trim(),
      description: 'Live anchor-synced listening session.',
      themeMood: mood,
      queueMode,
      trackId: catalogTracks[0].id,
    });
    setTitle('');
  };

  return (
    <div>
      <div className="kicker">Synchronized Social Listening</div>
      <h1 className="page-title">Listening Rooms</h1>
      <p style={{ color: 'var(--text-sand)', maxWidth: 600, marginBottom: 24 }}>
        Share one authoritative playhead across devices using anchor-timestamp synchronization.
      </p>

      {!user && (
        <div className="surface-card" style={{ marginBottom: 22, display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 10 }}>
          <span style={{ color: 'var(--text-sand)' }}>Sign in with Google to host or join live synchronized rooms.</span>
          <button type="button" className="btn-ivory" onClick={() => void ensureSignedIn()}>Sign in</button>
        </div>
      )}

      <form onSubmit={handleCreate} className="surface-card" style={{ marginBottom: 28, display: 'grid', gridTemplateColumns: '1.4fr 150px 180px auto', gap: 10, alignItems: 'center' }}>
        <input className="field-input" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Room name (e.g. Late Monsoon Session)…" />
        <select className="field-select" value={mood} onChange={(e) => setMood(e.target.value)}>
          {MOOD_OPTIONS.map((m) => <option key={m} value={m}>{m}</option>)}
        </select>
        <select className="field-select" value={queueMode} onChange={(e) => setQueueMode(e.target.value as typeof queueMode)}>
          <option value="collaborative_dj">Collaborative DJ</option>
          <option value="host_only">Host Only Control</option>
        </select>
        <button type="submit" className="btn-primary"><Plus size={15} /> Host Room</button>
      </form>

      {rooms.length === 0 ? (
        <div className="surface-card">
          <p style={{ color: 'var(--text-muted)', margin: 0 }}>No active public rooms yet — create one above to start listening together.</p>
        </div>
      ) : (
        <div className="grid-editorial">
          {rooms.map((r) => (
            <Link key={r.id} to={`/room/${r.id}`} className="surface-card interactive">
              <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
                <span className="badge yt"><Radio size={11} /> {r.code}</span>
                <span className="badge"><Users size={11} /> {(r.participantIds || []).length}</span>
              </div>
              <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.5rem', margin: '0 0 6px', fontWeight: 400 }}>{r.title}</h3>
              <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>Hosted by {r.hostName} · {r.themeMood}</div>
            </Link>
          ))}
        </div>
      )}
    </div>
  );
};

export const RoomDetailPage: React.FC = () => {
  const { id } = useParams();
  const rooms = useLibraryStore((s) => s.rooms);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const user = useLibraryStore((s) => s.user);
  const joinRoom = useLibraryStore((s) => s.joinRoom);
  const sendRoomReaction = useLibraryStore((s) => s.sendRoomReaction);
  const updateRoomAnchor = useLibraryStore((s) => s.updateRoomAnchor);
  const player = usePlayerStore();

  const room = rooms.find((r) => r.id === id);

  // Join room participantIds automatically when signed in
  useEffect(() => {
    if (room && user && room.status === 'active' && !(room.participantIds || []).includes(user.uid)) {
      void joinRoom(room);
    }
  }, [room, user, joinRoom]);

  // Sync local playback to authoritative anchor on room update
  useEffect(() => {
    if (!room) return;
    const track = catalogTracks.find((t) => t.id === room.currentTrackId);
    if (!track) return;
    const expectedMs = room.isPlaying
      ? (room.positionMsAtAnchor ?? 0) + (Date.now() - room.anchorServerTimeMs) * (room.playbackRate || 1)
      : (room.positionMsAtAnchor ?? 0);

    const eng = getAudioEngine();
    if (player.currentTrack?.id !== track.id) {
      void eng.playTrack(track, catalogTracks, Math.max(0, expectedMs));
      if (!room.isPlaying) {
        window.setTimeout(() => {
          if (usePlayerStore.getState().isPlaying) eng.togglePlay();
        }, 400);
      }
    } else {
      const drift = Math.abs(player.currentTimeMs - expectedMs);
      if (drift > 1800) eng.seekTo(expectedMs);
      if (room.isPlaying && !player.isPlaying) eng.togglePlay();
      if (!room.isPlaying && player.isPlaying) eng.togglePlay();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [room?.syncVersion, room?.currentTrackId, room?.isPlaying]);

  if (!room) {
    return (
      <div className="surface-card">
        <h1 className="page-title">Room unavailable</h1>
        <Link to="/rooms" className="btn-ghost">Back to Rooms</Link>
      </div>
    );
  }

  const isParticipant = Boolean(user && (room.participantIds || []).includes(user.uid));
  const canControl = room.status === 'active' && (room.hostId === user?.uid || (room.queueMode === 'collaborative_dj' && isParticipant));
  const activeTrack = catalogTracks.find((t) => t.id === room.currentTrackId) || catalogTracks[0];

  const handleTogglePlay = () => {
    if (!canControl) return;
    const pos = room.isPlaying
      ? (room.positionMsAtAnchor ?? 0) + (Date.now() - room.anchorServerTimeMs) * (room.playbackRate || 1)
      : (room.positionMsAtAnchor ?? 0);
    void updateRoomAnchor(room, { isPlaying: !room.isPlaying, positionMsAtAnchor: Math.min(86400000, Math.max(0, Math.round(pos))) });
  };

  const handleNext = () => {
    if (!canControl) return;
    const idx = catalogTracks.findIndex((t) => t.id === room.currentTrackId);
    const nextTrack = catalogTracks[(idx + 1) % catalogTracks.length];
    if (nextTrack) {
      void updateRoomAnchor(room, { currentTrackId: nextTrack.id, positionMsAtAnchor: 0, isPlaying: true });
    }
  };

  const react = (emoji: string) => {
    if (room.status !== 'active' || !isParticipant) return;
    void sendRoomReaction(room, emoji);
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14, flexWrap: 'wrap', gap: 10 }}>
        <div>
          <div className="kicker">Room Code {room.code} · Sync v{room.syncVersion}</div>
          <h1 className="page-title">{room.title}</h1>
        </div>
        <span className="badge studio">{room.queueMode === 'collaborative_dj' ? 'Collaborative DJ' : 'Host Control'}</span>
      </div>

      {activeTrack && (
        <div className="editorial-hero" style={{ marginBottom: 24 }}>
          <div>
            <div className="kicker">Synchronized Stage</div>
            <h2 className="section-title" style={{ fontSize: '2.2rem', margin: '6px 0' }}>{activeTrack.title}</h2>
            <p style={{ color: 'var(--text-sand)', marginBottom: 18 }}>{activeTrack.artist}</p>
            <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', marginBottom: 16 }}>
              <button type="button" className="btn-primary" disabled={!canControl} onClick={handleTogglePlay}>
                {room.isPlaying ? <Pause size={16} /> : <Play size={16} />} {room.isPlaying ? 'Pause Room' : 'Play Room'}
              </button>
              <button type="button" className="btn-ghost" disabled={!canControl} onClick={handleNext}>
                <SkipForward size={16} /> Next Track
              </button>
              <span className="font-mono badge">{formatTimeMs(player.currentTimeMs)}</span>
            </div>
            <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }}>
              {['✨', '🔥', '🌧️', '🤍', '🎧'].map((e) => (
                <button key={e} type="button" disabled={!isParticipant} className="btn-ghost" style={{ minHeight: 36, fontSize: '1.05rem', padding: '0 12px', opacity: isParticipant ? 1 : 0.45 }} onClick={() => react(e)}>
                  {e}
                </button>
              ))}
              {room.lastReaction && (
                <span className="badge amber">{room.lastReaction.emoji} {room.lastReaction.userName}</span>
              )}
            </div>
          </div>
          <div className="editorial-hero-art-wrap" style={{ maxWidth: 280 }}>
            <img src={activeTrack.coverUrl} alt={activeTrack.title} />
          </div>
        </div>
      )}
    </div>
  );
};
