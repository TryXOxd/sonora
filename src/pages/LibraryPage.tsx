import React, { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { Heart, Play, Plus, Trash2 } from 'lucide-react';
import { TrackRow } from '../components/common/TrackRow';
import { getAudioEngine } from '../lib/audioEngine';
import { formatTimeMs } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';

export const LibraryPage: React.FC<{ initialTab?: 'playlists' | 'liked' | 'history' }> = ({ initialTab = 'playlists' }) => {
  const [tab, setTab] = useState(initialTab);
  const [title, setTitle] = useState('');
  const [desc, setDesc] = useState('');
  const user = useLibraryStore((s) => s.user);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const playlists = useLibraryStore((s) => s.playlists);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const history = useLibraryStore((s) => s.history);
  const createPlaylist = useLibraryStore((s) => s.createPlaylist);
  const deletePlaylist = useLibraryStore((s) => s.deletePlaylist);
  const ensureSignedIn = useLibraryStore((s) => s.ensureSignedIn);

  const likedTracks = catalogTracks.filter((t) => likedTrackIds.includes(t.id));

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    await createPlaylist({
      title: title.trim(),
      description: desc.trim(),
      kind: 'standard',
      visibility: 'private',
      trackIds: [],
    });
    setTitle('');
    setDesc('');
  };

  return (
    <div>
      <div className="kicker">Personal Space</div>
      <h1 className="page-title">My Universe</h1>

      <div style={{ display: 'flex', gap: 8, margin: '18px 0 24px', flexWrap: 'wrap' }}>
        <button type="button" className={`btn-ghost ${tab === 'playlists' ? 'active' : ''}`} onClick={() => setTab('playlists')}>
          Playlists ({playlists.length})
        </button>
        <button type="button" className={`btn-ghost ${tab === 'liked' ? 'active' : ''}`} onClick={() => setTab('liked')}>
          Liked Tracks ({likedTracks.length})
        </button>
        <button type="button" className={`btn-ghost ${tab === 'history' ? 'active' : ''}`} onClick={() => setTab('history')}>
          History ({history.length})
        </button>
      </div>

      {!user && (
        <div className="surface-card" style={{ marginBottom: 24, display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
          <span style={{ color: 'var(--text-sand)' }}>Sign in with Google to save playlists, liked songs, and listening history across devices.</span>
          <button type="button" className="btn-ivory" onClick={() => void ensureSignedIn()}>Sign in with Google</button>
        </div>
      )}

      {tab === 'playlists' && (
        <div>
          <form onSubmit={handleCreate} className="surface-card" style={{ marginBottom: 24, display: 'grid', gridTemplateColumns: '1fr 1.2fr auto', gap: 10, alignItems: 'center' }}>
            <input className="field-input" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="New playlist title…" />
            <input className="field-input" value={desc} onChange={(e) => setDesc(e.target.value)} placeholder="Short mood description…" />
            <button type="submit" className="btn-primary">
              <Plus size={15} /> Create
            </button>
          </form>

          {playlists.length === 0 ? (
            <div className="surface-card">
              <p style={{ color: 'var(--text-muted)', margin: 0 }}>No playlists created yet. Give your first arc a title above.</p>
            </div>
          ) : (
            <div className="grid-editorial">
              {playlists.map((p) => (
                <div key={p.id} className="surface-card" style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <span className="badge">{p.kind.replace('_', ' ')}</span>
                    <button type="button" className="icon-btn" style={{ width: 32, height: 32 }} onClick={() => void deletePlaylist(p.id)} aria-label="Delete playlist">
                      <Trash2 size={14} />
                    </button>
                  </div>
                  <Link to={`/playlist/${p.id}`} style={{ fontFamily: 'var(--font-display)', fontSize: '1.5rem' }}>{p.title}</Link>
                  <p style={{ margin: 0, fontSize: '0.82rem', color: 'var(--text-muted)' }}>{p.description || 'Personal curated playlist'}</p>
                  <div className="font-mono" style={{ fontSize: '0.74rem', color: 'var(--text-sand)', marginTop: 'auto' }}>
                    {p.trackIds.length} tracks · {p.visibility}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {tab === 'liked' && (
        <div className="surface-card" style={{ padding: '10px 12px' }}>
          {likedTracks.length === 0 ? (
            <div style={{ padding: 18, color: 'var(--text-muted)', display: 'flex', alignItems: 'center', gap: 10 }}>
              <Heart size={16} /> Tap the heart icon on any track to build your personal constellation.
            </div>
          ) : (
            likedTracks.map((t) => <TrackRow key={t.id} track={t} queueContext={likedTracks} />)
          )}
        </div>
      )}

      {tab === 'history' && (
        <div className="surface-card">
          {history.length === 0 ? (
            <p style={{ color: 'var(--text-muted)', margin: 0 }}>Listening history will appear as you play studio tracks or official YouTube streams.</p>
          ) : (
            <div style={{ display: 'grid', gap: 10 }}>
              {history.map((h) => (
                <div key={h.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderBottom: '1px solid var(--border-hairline)', paddingBottom: 10 }}>
                  <div>
                    <div style={{ fontWeight: 500 }}>{h.trackTitle}</div>
                    <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>{h.artist} · {h.genre}</div>
                  </div>
                  <div className="font-mono" style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                    {formatTimeMs(h.msPlayed)} · {new Date(h.playedAt).toLocaleString()}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}
    </div>
  );
};

export const PlaylistDetailPage: React.FC = () => {
  const { id } = useParams();
  const playlists = useLibraryStore((s) => s.playlists);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const updatePlaylistTracks = useLibraryStore((s) => s.updatePlaylistTracks);

  const pl = playlists.find((p) => p.id === id);
  if (!pl) {
    return (
      <div className="surface-card">
        <h1 className="page-title">Playlist not found</h1>
        <Link to="/library" className="btn-ghost">Back to My Universe</Link>
      </div>
    );
  }

  const tracks = pl.trackIds.map((tid) => catalogTracks.find((t) => t.id === tid)).filter((t): t is NonNullable<typeof t> => Boolean(t));
  const availableToAdd = catalogTracks.filter((t) => !pl.trackIds.includes(t.id));

  return (
    <div>
      <div className="kicker">Playlist · {pl.visibility}</div>
      <h1 className="page-title">{pl.title}</h1>
      <p style={{ color: 'var(--text-sand)', marginBottom: 20 }}>{pl.description || 'Curated sequence.'}</p>

      {tracks.length > 0 && (
        <button type="button" className="btn-primary" style={{ marginBottom: 24 }} onClick={() => void getAudioEngine().playTrack(tracks[0], tracks)}>
          <Play size={16} fill="currentColor" /> Play Playlist ({tracks.length})
        </button>
      )}

      <div className="surface-card" style={{ padding: '10px 12px', marginBottom: 24 }}>
        {tracks.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', padding: 14 }}>Empty playlist — add tracks below.</p>
        ) : (
          tracks.map((t) => (
            <div key={t.id} style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
              <div style={{ flex: 1, minWidth: 0 }}><TrackRow track={t} queueContext={tracks} /></div>
              <button
                type="button"
                className="icon-btn"
                aria-label="Remove from playlist"
                onClick={() => void updatePlaylistTracks(pl.id, pl.trackIds.filter((x) => x !== t.id))}
              >
                <Trash2 size={14} />
              </button>
            </div>
          ))
        )}
      </div>

      {availableToAdd.length > 0 && (
        <div className="surface-card">
          <div className="kicker" style={{ marginBottom: 10 }}>Add from Catalog</div>
          <div style={{ display: 'grid', gap: 8 }}>
            {availableToAdd.slice(0, 8).map((t) => (
              <div key={t.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '6px 0', borderBottom: '1px solid var(--border-hairline)' }}>
                <div>
                  <div style={{ fontSize: '0.88rem', fontWeight: 500 }}>{t.title}</div>
                  <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>{t.artist}</div>
                </div>
                <button type="button" className="btn-ghost" onClick={() => void updatePlaylistTracks(pl.id, [...pl.trackIds, t.id])}>
                  <Plus size={14} /> Add
                </button>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};
