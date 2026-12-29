import React from 'react';
import { Link } from 'react-router-dom';
import { ArrowRight, Compass, Disc3, Play, Sparkles, Users } from 'lucide-react';
import { TrackRow } from '../components/common/TrackRow';
import { YouTubeImporter } from '../components/common/YouTubeImporter';
import { getAudioEngine } from '../lib/audioEngine';
import { getGreetingContext, rankRecommendations } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';
import { usePlayerStore } from '../stores/usePlayerStore';

export const HomePage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const collections = useLibraryStore((s) => s.collections);
  const history = useLibraryStore((s) => s.history);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const currentTrack = usePlayerStore((s) => s.currentTrack);
  const setSnapshot = usePlayerStore((s) => s.setSnapshot);

  const { greeting, windowLabel, suggestion } = getGreetingContext();
  const featured = catalogTracks[0];
  const recommended = rankRecommendations(catalogTracks, history, new Set(likedTrackIds));

  return (
    <div>
      {/* Editorial Soundscape Hero */}
      <section className="editorial-hero" aria-label="Featured soundscape">
        <div>
          <div className="kicker">{windowLabel} · {greeting}</div>
          <h1 className="hero-title">
            Your Music.<br />
            <em>Your Universe.</em>
          </h1>
          <p style={{ color: 'var(--text-sand)', maxWidth: 480, margin: '0 0 24px', fontSize: '1.02rem', lineHeight: 1.65 }}>
            {suggestion} Stream official YouTube music effortlessly with zero uploads, or explore full-resolution studio acoustics with 10-band EQ and reactive visual space.
          </p>

          <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
            {featured && (
              <button
                type="button"
                className="btn-primary"
                onClick={() => void getAudioEngine().playTrack(featured, recommended)}
              >
                <Play size={16} fill="currentColor" /> Listen Now
              </button>
            )}
            <Link to="/discovery-atlas" className="btn-ghost">
              <Compass size={16} /> Discovery Atlas
            </Link>
            <button
              type="button"
              className="btn-ghost"
              onClick={() => setSnapshot({ drawerTab: 'assistant' })}
            >
              <Sparkles size={16} /> Ask Assistant
            </button>
          </div>
        </div>

        {featured && (
          <div className="editorial-hero-art-wrap">
            <img src={featured.coverUrl} alt={featured.title} />
            <div
              style={{
                position: 'absolute',
                inset: 'auto 0 0 0',
                padding: '28px 18px 16px',
                background: 'linear-gradient(to top, rgba(7,7,10,0.9), transparent)',
              }}
            >
              <div className="kicker" style={{ color: 'var(--text-sand)' }}>Featured Composition</div>
              <div style={{ fontFamily: 'var(--font-display)', fontSize: '1.65rem', lineHeight: 1.05 }}>{featured.title}</div>
              <div style={{ fontSize: '0.8rem', color: 'var(--text-sand)' }}>{featured.artist}</div>
            </div>
          </div>
        )}
      </section>

      {/* Instant Official YouTube Stream Loader */}
      <section style={{ marginBottom: 40 }}>
        <YouTubeImporter compact />
      </section>

      {/* Resume Capsule */}
      {currentTrack && (
        <section className="surface-card" style={{ marginBottom: 36, display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 16, flexWrap: 'wrap' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <img src={currentTrack.coverUrl} alt="" width={54} height={54} style={{ borderRadius: 10, objectFit: 'cover' }} />
            <div>
              <div className="kicker">Continue Your Orbit</div>
              <div style={{ fontWeight: 600 }}>{currentTrack.title}</div>
              <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>{currentTrack.artist}</div>
            </div>
          </div>
          <button type="button" className="btn-ivory" onClick={() => setSnapshot({ orbitOpen: true })}>
            Open Orbit Player
          </button>
        </section>
      )}

      {/* Curated Listening Arc */}
      <section style={{ marginBottom: 44 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', marginBottom: 16 }}>
          <div>
            <div className="kicker">Explainable Selections</div>
            <h2 className="section-title">Soundscape Arcs</h2>
          </div>
          <Link to="/discover" className="btn-ghost">
            Explore all <ArrowRight size={14} />
          </Link>
        </div>

        <div className="surface-card" style={{ padding: '8px 10px' }}>
          {recommended.slice(0, 8).map((track) => (
            <TrackRow key={track.id} track={track} queueContext={recommended} showReason />
          ))}
        </div>
      </section>

      {/* Sonic Collections Spread */}
      <section style={{ marginBottom: 44 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-end', marginBottom: 16 }}>
          <div>
            <div className="kicker">Memory & Atmosphere</div>
            <h2 className="section-title">Sonic Collections</h2>
          </div>
          <Link to="/collections" className="btn-ghost">
            All capsules <ArrowRight size={14} />
          </Link>
        </div>

        <div className="grid-collections">
          {collections.slice(0, 3).map((col) => (
            <Link key={col.id} to={`/collection/${col.id}`} className="surface-card interactive" style={{ padding: 0, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
              <div style={{ position: 'relative', aspectRatio: '16 / 10', overflow: 'hidden' }}>
                <img src={col.coverUrl} alt={col.title} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                <span className="badge" style={{ position: 'absolute', left: 14, top: 14, background: 'rgba(7,7,10,0.72)' }}>
                  {col.seasonTag || col.themeType}
                </span>
              </div>
              <div style={{ padding: 18 }}>
                <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.55rem', margin: '0 0 6px', fontWeight: 400 }}>{col.title}</h3>
                <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-sand)', lineHeight: 1.5 }}>{col.subtitle}</p>
              </div>
            </Link>
          ))}
        </div>
      </section>

      {/* Signature Portals */}
      <section className="grid-editorial">
        <Link to="/discovery-atlas" className="surface-card interactive">
          <Disc3 size={22} style={{ color: 'var(--aurora-teal)', marginBottom: 12 }} />
          <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.4rem', margin: '0 0 6px', fontWeight: 400 }}>Discovery Atlas</h3>
          <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-muted)' }}>Navigate sound by 2D valence–energy mood space and genre constellations.</p>
        </Link>
        <Link to="/sound-dna" className="surface-card interactive">
          <Sparkles size={22} style={{ color: 'var(--intel-iris)', marginBottom: 12 }} />
          <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.4rem', margin: '0 0 6px', fontWeight: 400 }}>Sound DNA</h3>
          <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-muted)' }}>Transparent, resettable music identity shaped strictly by your listening arcs.</p>
        </Link>
        <Link to="/rooms" className="surface-card interactive">
          <Users size={22} style={{ color: 'var(--accent-crimson-hover)', marginBottom: 12 }} />
          <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.4rem', margin: '0 0 6px', fontWeight: 400 }}>Listening Rooms</h3>
          <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-muted)' }}>Listen together in real time with shared queues and anchor-synced playback.</p>
        </Link>
      </section>
    </div>
  );
};
