import React, { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { Play, Plus, Trash2 } from 'lucide-react';
import { TrackRow } from '../components/common/TrackRow';
import { getAudioEngine } from '../lib/audioEngine';
import { useLibraryStore } from '../stores/useLibraryStore';
import type { CollectionItem } from '../types/sonora';

const COVER_OPTIONS = [
  '/assets/rain_collection.jpg',
  '/assets/nocturne_hero.jpg',
  '/assets/dawn_acoustic.jpg',
  '/assets/monsoon_nights.jpg',
  '/assets/aurora_space.jpg',
  '/assets/orbit_vinyl.jpg',
];

export const CollectionsPage: React.FC = () => {
  const collections = useLibraryStore((s) => s.collections);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const createCollection = useLibraryStore((s) => s.createCollection);
  const deleteCollection = useLibraryStore((s) => s.deleteCollection);
  const user = useLibraryStore((s) => s.user);

  const [openForm, setOpenForm] = useState(false);
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [story, setStory] = useState('');
  const [themeType, setThemeType] = useState<'memory' | 'mood' | 'story' | 'travel' | 'season' | 'activity'>('memory');
  const [coverUrl, setCoverUrl] = useState(COVER_OPTIONS[0]);
  const [selectedIds, setSelectedIds] = useState<string[]>([]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;
    const items: CollectionItem[] = selectedIds.map((tid, idx) => ({ id: `it-${idx}`, type: 'track', trackId: tid }));
    await createCollection({
      title: title.trim(),
      subtitle: subtitle.trim() || 'Personal sonic capsule',
      storyMarkdown: story.trim(),
      themeType,
      seasonTag: themeType,
      coverUrl,
      accentHex: '#B23A48',
      visibility: 'public',
      items,
    });
    setOpenForm(false);
    setTitle('');
    setSubtitle('');
    setStory('');
    setSelectedIds([]);
  };

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', flexWrap: 'wrap', gap: 12, marginBottom: 24 }}>
        <div>
          <div className="kicker">Memory · Story · Atmosphere</div>
          <h1 className="page-title">Sonic Collections</h1>
        </div>
        <button type="button" className="btn-primary" onClick={() => setOpenForm((v) => !v)}>
          <Plus size={16} /> New Collection
        </button>
      </div>

      {openForm && (
        <form onSubmit={handleSubmit} className="surface-card" style={{ marginBottom: 28, display: 'grid', gap: 12 }}>
          <input className="field-input" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Collection title (e.g. Late Train to Jaipur)…" required />
          <input className="field-input" value={subtitle} onChange={(e) => setSubtitle(e.target.value)} placeholder="One-line subtitle…" />
          <textarea className="field-textarea" value={story} onChange={(e) => setStory(e.target.value)} placeholder="Write the memory, season, or liner note behind these tracks…" />
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', alignItems: 'center' }}>
            <select className="field-select" style={{ maxWidth: 190 }} value={themeType} onChange={(e) => setThemeType(e.target.value as typeof themeType)}>
              {['memory', 'mood', 'story', 'travel', 'season', 'activity'].map((t) => (
                <option key={t} value={t}>{t}</option>
              ))}
            </select>
            <div style={{ display: 'flex', gap: 6 }}>
              {COVER_OPTIONS.map((c) => (
                <button key={c} type="button" onClick={() => setCoverUrl(c)} style={{ padding: 2, borderRadius: 8, border: coverUrl === c ? '2px solid var(--accent-crimson)' : '1px solid var(--border-hairline)' }}>
                  <img src={c} alt="" width={34} height={34} style={{ borderRadius: 6, objectFit: 'cover', display: 'block' }} />
                </button>
              ))}
            </div>
          </div>
          <div>
            <div className="kicker" style={{ marginBottom: 6 }}>Select tracks ({selectedIds.length})</div>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
              {catalogTracks.map((t) => {
                const picked = selectedIds.includes(t.id);
                return (
                  <button
                    key={t.id}
                    type="button"
                    className={`btn-ghost ${picked ? 'active' : ''}`}
                    style={{ minHeight: 32, fontSize: '0.76rem' }}
                    onClick={() => setSelectedIds((prev) => (picked ? prev.filter((x) => x !== t.id) : [...prev, t.id]))}
                  >
                    {t.title}
                  </button>
                );
              })}
            </div>
          </div>
          <button type="submit" className="btn-ivory" style={{ justifySelf: 'start' }}>Save Sonic Collection</button>
        </form>
      )}

      <div className="grid-collections">
        {collections.map((c) => (
          <div key={c.id} className="surface-card interactive" style={{ padding: 0, overflow: 'hidden' }}>
            <Link to={`/collection/${c.id}`} style={{ display: 'block' }}>
              <img src={c.coverUrl} alt={c.title} style={{ width: '100%', aspectRatio: '16 / 10', objectFit: 'cover', display: 'block' }} />
            </Link>
            <div style={{ padding: 18 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
                <span className="badge">{c.seasonTag || c.themeType}</span>
                {user && c.ownerId === user.uid && (
                  <button type="button" className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => void deleteCollection(c.id)} aria-label="Delete collection">
                    <Trash2 size={14} />
                  </button>
                )}
              </div>
              <Link to={`/collection/${c.id}`} style={{ fontFamily: 'var(--font-display)', fontSize: '1.6rem', display: 'block', marginBottom: 6 }}>
                {c.title}
              </Link>
              <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-sand)' }}>{c.subtitle}</p>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

export const CollectionDetailPage: React.FC = () => {
  const { id } = useParams();
  const collections = useLibraryStore((s) => s.collections);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const col = collections.find((c) => c.id === id);

  if (!col) {
    return (
      <div className="surface-card">
        <h1 className="page-title">Collection not found</h1>
        <Link to="/collections" className="btn-ghost">Back to Collections</Link>
      </div>
    );
  }

  const storyTracks = col.items
    .filter((i) => i.type === 'track' && i.trackId)
    .map((i) => catalogTracks.find((t) => t.id === i.trackId))
    .filter((t): t is NonNullable<typeof t> => Boolean(t));

  return (
    <div>
      <section className="editorial-hero" style={{ marginBottom: 32 }}>
        <div>
          <span className="badge" style={{ marginBottom: 12 }}>{col.seasonTag || col.themeType}</span>
          <h1 className="page-title">{col.title}</h1>
          <p style={{ color: 'var(--text-sand)', fontSize: '1.02rem', lineHeight: 1.65, marginBottom: 20 }}>{col.storyMarkdown || col.subtitle}</p>
          {storyTracks.length > 0 && (
            <button type="button" className="btn-primary" onClick={() => void getAudioEngine().playTrack(storyTracks[0], storyTracks)}>
              <Play size={16} fill="currentColor" /> Play Entire Story
            </button>
          )}
        </div>
        <div className="editorial-hero-art-wrap" style={{ maxWidth: 340 }}>
          <img src={col.coverUrl} alt={col.title} />
        </div>
      </section>

      <div style={{ display: 'grid', gap: 16 }}>
        {col.items.map((item) => {
          if (item.type === 'chapter') {
            return (
              <div key={item.id} style={{ padding: '14px 4px', borderBottom: '1px solid var(--border-hairline)' }}>
                <div style={{ fontFamily: 'var(--font-display)', fontSize: '1.5rem' }}>{item.title}</div>
                <p style={{ color: 'var(--text-muted)', margin: '4px 0 0', fontSize: '0.88rem' }}>{item.text}</p>
              </div>
            );
          }
          if (item.type === 'note') {
            return (
              <div key={item.id} className="surface-card" style={{ borderLeft: '3px solid var(--accent-amber)', fontSize: '0.88rem', color: 'var(--text-sand)' }}>
                {item.text}
              </div>
            );
          }
          const track = catalogTracks.find((t) => t.id === item.trackId);
          return track ? (
            <div key={item.id} className="surface-card" style={{ padding: '6px 10px' }}>
              <TrackRow track={track} queueContext={storyTracks} />
            </div>
          ) : null;
        })}
      </div>
    </div>
  );
};
