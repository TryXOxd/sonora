import React, { useState } from 'react';
import { TrackRow } from '../components/common/TrackRow';
import { GENRE_CONSTELLATION } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';

export const AtlasPage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const [selectedGenre, setSelectedGenre] = useState<string | null>(null);
  const [coord, setCoord] = useState<{ valence: number; energy: number }>({ valence: 0.45, energy: 0.45 });

  const handlePlaneClick = (e: React.MouseEvent<SVGSVGElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const valence = Math.max(0, Math.min(1, (e.clientX - rect.left) / rect.width));
    const energy = Math.max(0, Math.min(1, 1 - (e.clientY - rect.top) / rect.height));
    setCoord({ valence, energy });
    setSelectedGenre(null);
  };

  const matched = selectedGenre
    ? catalogTracks.filter((t) => t.genre === selectedGenre)
    : [...catalogTracks].sort((a, b) => {
        const da = Math.hypot(a.valence - coord.valence, a.energy - coord.energy);
        const db = Math.hypot(b.valence - coord.valence, b.energy - coord.energy);
        return da - db;
      });

  return (
    <div>
      <div className="kicker">Spatial Navigation</div>
      <h1 className="page-title">Discovery Atlas</h1>
      <p style={{ color: 'var(--text-sand)', maxWidth: 620, marginBottom: 26 }}>
        Click anywhere inside the Mood Plane to tune valence &amp; energy, or select a star inside the Genre Constellation.
      </p>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(300px, 1fr))', gap: 20, marginBottom: 28 }}>
        {/* Mood Plane */}
        <div className="surface-card">
          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
            <span className="kicker">Mood Navigator (Click to filter)</span>
            <span className="font-mono" style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
              V {Math.round(coord.valence * 100)}% · E {Math.round(coord.energy * 100)}%
            </span>
          </div>
          <svg
            viewBox="0 0 360 240"
            onClick={handlePlaneClick}
            style={{ width: '100%', height: 240, borderRadius: 12, background: 'radial-gradient(circle at 30% 70%, rgba(46,138,139,0.22), transparent 60%), radial-gradient(circle at 75% 25%, rgba(178,58,72,0.22), transparent 55%), #09090e', border: '1px solid var(--border-hairline)', cursor: 'crosshair' }}
            aria-label="Interactive valence and energy mood map"
          >
            <line x1="180" y1="0" x2="180" y2="240" stroke="rgba(244,240,232,0.08)" strokeDasharray="4 4" />
            <line x1="0" y1="120" x2="360" y2="120" stroke="rgba(244,240,232,0.08)" strokeDasharray="4 4" />
            <text x="12" y="20" fill="#938c82" fontSize="10" fontFamily="JetBrains Mono">HIGH ENERGY</text>
            <text x="12" y="228" fill="#938c82" fontSize="10" fontFamily="JetBrains Mono">CALM / STILL</text>
            <text x="278" y="114" fill="#938c82" fontSize="10" fontFamily="JetBrains Mono">WARM</text>
            <text x="12" y="114" fill="#938c82" fontSize="10" fontFamily="JetBrains Mono">NOCTURNAL</text>

            {catalogTracks.map((t) => (
              <circle
                key={t.id}
                cx={t.valence * 332 + 14}
                cy={(1 - t.energy) * 212 + 14}
                r={t.sourceType === 'youtube_embed' ? 5 : 6.5}
                fill={t.sourceType === 'youtube_embed' ? '#e07a85' : '#2e8a8b'}
                fillOpacity={0.9}
              >
                <title>{t.title} — {t.artist}</title>
              </circle>
            ))}

            {/* Crosshair */}
            <circle cx={coord.valence * 360} cy={(1 - coord.energy) * 240} r={14} fill="none" stroke="#f4f0e8" strokeWidth={1.5} />
            <circle cx={coord.valence * 360} cy={(1 - coord.energy) * 240} r={3} fill="#b23a48" />
          </svg>
        </div>

        {/* Genre Constellation */}
        <div className="surface-card">
          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
            <span className="kicker">Genre Constellation</span>
            {selectedGenre && (
              <button type="button" onClick={() => setSelectedGenre(null)} style={{ fontSize: '0.72rem', color: 'var(--accent-crimson-hover)' }}>
                Reset ({selectedGenre})
              </button>
            )}
          </div>
          <svg
            viewBox="0 0 100 100"
            style={{ width: '100%', height: 240, borderRadius: 12, background: '#09090e', border: '1px solid var(--border-hairline)' }}
            aria-label="Interactive genre constellation graph"
          >
            {GENRE_CONSTELLATION.map((g, i) => {
              const next = GENRE_CONSTELLATION[(i + 1) % GENRE_CONSTELLATION.length];
              return (
                <line
                  key={`line-${g.name}`}
                  x1={g.x}
                  y1={g.y}
                  x2={next.x}
                  y2={next.y}
                  stroke="rgba(244,240,232,0.12)"
                  strokeWidth={0.4}
                />
              );
            })}
            {GENRE_CONSTELLATION.map((g) => {
              const active = selectedGenre === g.name;
              const count = catalogTracks.filter((t) => t.genre === g.name).length;
              return (
                <g key={g.name} style={{ cursor: 'pointer' }} onClick={() => setSelectedGenre(active ? null : g.name)}>
                  <circle cx={g.x} cy={g.y} r={active ? 6 : 4 + Math.min(2, count * 0.6)} fill={g.color} fillOpacity={active ? 1 : 0.72} />
                  {active && <circle cx={g.x} cy={g.y} r={8.5} fill="none" stroke="#f4f0e8" strokeWidth={0.5} />}
                  <text x={g.x} y={g.y + 9} textAnchor="middle" fill="#f4f0e8" fontSize="3.4" fontFamily="Plus Jakarta Sans">
                    {g.name}
                  </text>
                </g>
              );
            })}
          </svg>
        </div>
      </div>

      <h2 className="section-title" style={{ marginBottom: 14 }}>
        {selectedGenre ? `${selectedGenre} Orbits` : 'Nearest Sonic Matches'}
      </h2>
      <div className="surface-card" style={{ padding: '10px 12px' }}>
        {matched.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', padding: 14 }}>No tracks inside this star yet — import tracks from YouTube Search to expand it.</p>
        ) : (
          matched.map((t) => <TrackRow key={t.id} track={t} queueContext={matched} />)
        )}
      </div>
    </div>
  );
};
