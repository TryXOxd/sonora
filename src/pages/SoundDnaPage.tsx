import React from 'react';
import { PauseCircle, RotateCcw } from 'lucide-react';
import { computeSoundDna, formatTimeMs } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';

export const SoundDnaPage: React.FC = () => {
  const history = useLibraryStore((s) => s.history);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const profile = useLibraryStore((s) => s.profile);
  const updateProfile = useLibraryStore((s) => s.updateProfile);
  const resetSoundDna = useLibraryStore((s) => s.resetSoundDna);

  const dna = computeSoundDna(history, catalogTracks);

  // Build radial polygon points for 6 music attributes
  const axes = [
    { label: 'Energy', val: dna.avgEnergy },
    { label: 'Warmth', val: dna.avgWarmth },
    { label: 'Acoustic', val: dna.avgAcousticness },
    { label: 'Valence', val: dna.avgValence },
    { label: 'Curiosity', val: dna.discoveryIndex },
    { label: 'Nocturnal', val: dna.nocturnalRatio },
  ];

  const cx = 130;
  const cy = 130;
  const maxR = 90;
  const pts = axes
    .map((a, i) => {
      const ang = (Math.PI * 2 * i) / axes.length - Math.PI / 2;
      const r = Math.max(0.15, a.val) * maxR;
      return `${cx + Math.cos(ang) * r},${cy + Math.sin(ang) * r}`;
    })
    .join(' ');

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', flexWrap: 'wrap', gap: 12, marginBottom: 24 }}>
        <div>
          <div className="kicker">Personal Music Identity · Music Metrics Only</div>
          <h1 className="page-title">{dna.archetype}</h1>
          <p style={{ color: 'var(--text-sand)', maxWidth: 580, margin: 0 }}>{dna.archetypeSubtitle}</p>
        </div>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button
            type="button"
            className={`btn-ghost ${profile?.pauseHistory ? 'active' : ''}`}
            onClick={() => void updateProfile({ pauseHistory: !profile?.pauseHistory })}
          >
            <PauseCircle size={15} /> {profile?.pauseHistory ? 'Tracking Paused' : 'Pause Tracking'}
          </button>
          <button type="button" className="btn-ghost" onClick={() => void resetSoundDna()}>
            <RotateCcw size={15} /> Reset DNA
          </button>
        </div>
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(290px, 1fr))', gap: 20, marginBottom: 28 }}>
        <div className="surface-card" style={{ display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
          <span className="kicker" style={{ alignSelf: 'flex-start', marginBottom: 8 }}>Harmonic Profile</span>
          <svg viewBox="0 0 260 260" style={{ width: '100%', maxWidth: 260, height: 260 }} aria-label="Sound DNA harmonic radar chart">
            {[0.33, 0.66, 1].map((ring) => (
              <circle key={ring} cx={cx} cy={cy} r={maxR * ring} fill="none" stroke="rgba(244,240,232,0.09)" />
            ))}
            {axes.map((a, i) => {
              const ang = (Math.PI * 2 * i) / axes.length - Math.PI / 2;
              return (
                <g key={a.label}>
                  <line x1={cx} y1={cy} x2={cx + Math.cos(ang) * maxR} y2={cy + Math.sin(ang) * maxR} stroke="rgba(244,240,232,0.08)" />
                  <text
                    x={cx + Math.cos(ang) * (maxR + 22)}
                    y={cy + Math.sin(ang) * (maxR + 18)}
                    textAnchor="middle"
                    fill="#bab3a6"
                    fontSize="10"
                    fontFamily="Plus Jakarta Sans"
                  >
                    {a.label}
                  </text>
                </g>
              );
            })}
            <polygon points={pts} fill="rgba(178,58,72,0.28)" stroke="#f4f0e8" strokeWidth={1.6} />
          </svg>
        </div>

        <div className="surface-card">
          <div className="kicker" style={{ marginBottom: 14 }}>Listening Metrics</div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14, marginBottom: 22 }}>
            <div>
              <div className="font-mono" style={{ fontSize: '1.8rem' }}>{dna.totalPlays}</div>
              <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>Sessions logged</div>
            </div>
            <div>
              <div className="font-mono" style={{ fontSize: '1.8rem' }}>{dna.totalMinutes}</div>
              <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>Minutes heard</div>
            </div>
            <div>
              <div className="font-mono" style={{ fontSize: '1.8rem' }}>{Math.round(dna.discoveryIndex * 100)}%</div>
              <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>Discovery variety</div>
            </div>
            <div>
              <div className="font-mono" style={{ fontSize: '1.8rem' }}>{Math.round(dna.nocturnalRatio * 100)}%</div>
              <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>After-hours tilt</div>
            </div>
          </div>

          <div className="kicker" style={{ marginBottom: 8 }}>Top Genres</div>
          {dna.genres.length === 0 ? (
            <p style={{ color: 'var(--text-muted)', fontSize: '0.84rem' }}>Sign in and listen to tracks to populate your live genre balance.</p>
          ) : (
            <div style={{ display: 'grid', gap: 8 }}>
              {dna.genres.map((g) => (
                <div key={g.name}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.8rem', marginBottom: 4 }}>
                    <span>{g.name}</span>
                    <span className="font-mono" style={{ color: 'var(--text-muted)' }}>{g.pct}%</span>
                  </div>
                  <div style={{ height: 5, borderRadius: 99, background: 'rgba(244,240,232,0.08)', overflow: 'hidden' }}>
                    <div style={{ width: `${g.pct}%`, height: '100%', background: 'linear-gradient(90deg, var(--accent-crimson), var(--aurora-teal))' }} />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Music Journey Timeline */}
      <h2 className="section-title" style={{ marginBottom: 14 }}>Music Journey Timeline</h2>
      <div className="surface-card">
        {history.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', margin: 0 }}>
            Your chronological listening timeline begins automatically once you sign in and play music.
          </p>
        ) : (
          <div style={{ display: 'grid', gap: 12 }}>
            {history.slice(0, 12).map((h) => (
              <div key={h.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderBottom: '1px solid var(--border-hairline)', paddingBottom: 10 }}>
                <div>
                  <div style={{ fontWeight: 500, fontSize: '0.9rem' }}>{h.trackTitle}</div>
                  <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)' }}>{h.artist} · {h.genre} · {h.mood}</div>
                </div>
                <div className="font-mono" style={{ fontSize: '0.75rem', color: 'var(--text-muted)', textAlign: 'right' }}>
                  <div>{formatTimeMs(h.msPlayed)}</div>
                  <div>{new Date(h.playedAt).toLocaleDateString()}</div>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};
