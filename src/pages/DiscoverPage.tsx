import React, { useMemo, useState } from 'react';
import { TrackRow } from '../components/common/TrackRow';
import { MOOD_OPTIONS, rankRecommendations } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';

export const DiscoverPage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const history = useLibraryStore((s) => s.history);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const [mood, setMood] = useState<string>('All');
  const [source, setSource] = useState<'all' | 'direct' | 'youtube_embed'>('all');
  const [tab, setTab] = useState<'mix' | 'gems' | 'deep'>('mix');

  const filtered = useMemo(() => {
    let base = catalogTracks;
    if (source !== 'all') base = base.filter((t) => t.sourceType === source);
    if (tab === 'gems') base = base.filter((t) => t.isHiddenGem);
    if (tab === 'deep') base = [...base].sort((a, b) => a.energy - b.energy);
    return rankRecommendations(base, history, new Set(likedTrackIds), mood === 'All' ? undefined : mood);
  }, [catalogTracks, history, likedTrackIds, mood, source, tab]);

  return (
    <div>
      <div className="kicker">SONORA Intelligence</div>
      <h1 className="page-title">Discover</h1>
      <p style={{ color: 'var(--text-sand)', maxWidth: 600, marginBottom: 24 }}>
        Every recommendation carries its exact scoring reason and diversity guard so you never get trapped in artist loops.
      </p>

      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 16 }}>
        {([
          ['mix', 'Daily Mix'],
          ['gems', 'Hidden Gems'],
          ['deep', 'Deep Discovery'],
        ] as const).map(([k, label]) => (
          <button key={k} type="button" className={`btn-ghost ${tab === k ? 'active' : ''}`} onClick={() => setTab(k)}>
            {label}
          </button>
        ))}

        <div style={{ marginLeft: 'auto', display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {([
            ['all', 'All Sources'],
            ['direct', 'Studio DSP'],
            ['youtube_embed', 'YouTube'],
          ] as const).map(([k, label]) => (
            <button key={k} type="button" className={`btn-ghost ${source === k ? 'active' : ''}`} style={{ fontSize: '0.78rem' }} onClick={() => setSource(k)}>
              {label}
            </button>
          ))}
        </div>
      </div>

      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 24 }}>
        {['All', ...MOOD_OPTIONS].map((m) => (
          <button key={m} type="button" className={`badge ${mood === m ? 'yt' : ''}`} style={{ cursor: 'pointer', padding: '6px 12px' }} onClick={() => setMood(m)}>
            {m}
          </button>
        ))}
      </div>

      <div className="surface-card" style={{ padding: '10px 12px' }}>
        {filtered.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', padding: 18 }}>
            No tracks match this filter yet. Try switching source to &ldquo;All Sources&rdquo; or load a song via YouTube Search.
          </p>
        ) : (
          filtered.map((t) => <TrackRow key={t.id} track={t} queueContext={filtered} showReason />)
        )}
      </div>
    </div>
  );
};
