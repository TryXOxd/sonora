import React, { useEffect, useRef } from 'react';
import {
  Bookmark,
  ChevronDown,
  ChevronUp,
  Heart,
  ListMusic,
  Maximize2,
  MessageSquareText,
  Orbit,
  Pause,
  Play,
  Repeat,
  Repeat1,
  Shuffle,
  SkipBack,
  SkipForward,
  SlidersHorizontal,
  Volume2,
  VolumeX,
  X,
} from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { formatTimeMs } from '../../lib/catalog';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';

const SpectrumCanvas: React.FC<{ isPlaying: boolean; isDirect: boolean }> = ({ isPlaying, isDirect }) => {
  const ref = useRef<HTMLCanvasElement | null>(null);

  useEffect(() => {
    const canvas = ref.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let raf = 0;
    let phase = 0;
    const freqData = new Uint8Array(64);
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    const draw = () => {
      const w = canvas.width;
      const h = canvas.height;
      ctx.clearRect(0, 0, w, h);
      const engine = getAudioEngine();
      const hasAnalyser = isDirect && Boolean(engine.analyser) && isPlaying;

      if (hasAnalyser && engine.analyser) {
        engine.analyser.getByteFrequencyData(freqData);
      }

      const barCount = 52;
      const gap = w / barCount;
      phase += isPlaying ? 0.032 : 0.008;

      for (let i = 0; i < barCount; i++) {
        let amp = 0.08;
        if (hasAnalyser) {
          amp = Math.max(0.08, (freqData[i % freqData.length] || 0) / 255);
        } else if (isPlaying && !reduced) {
          // Gentle ambient wave (honestly labeled as ambient aura on YouTube sources)
          amp = 0.14 + 0.24 * Math.abs(Math.sin(phase * 1.15 + i * 0.24)) * Math.cos(i * 0.045);
        }
        const barH = Math.max(6, amp * (h * 0.82));
        const x = i * gap + gap * 0.22;
        const y = (h - barH) / 2;
        const grad = ctx.createLinearGradient(0, y, 0, y + barH);
        grad.addColorStop(0, 'rgba(244, 240, 232, 0.85)');
        grad.addColorStop(0.5, i % 3 === 0 ? 'rgba(178, 58, 72, 0.8)' : 'rgba(46, 138, 139, 0.82)');
        grad.addColorStop(1, 'rgba(200, 138, 91, 0.5)');
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.roundRect(x, y, Math.max(2, gap * 0.54), barH, 4);
        ctx.fill();
      }
      raf = window.requestAnimationFrame(draw);
    };

    raf = window.requestAnimationFrame(draw);
    return () => window.cancelAnimationFrame(raf);
  }, [isPlaying, isDirect]);

  return (
    <canvas
      ref={ref}
      width={680}
      height={160}
      style={{ width: '100%', maxWidth: 680, height: 140, display: 'block' }}
      aria-label={isDirect ? 'Live frequency spectrum visualizer' : 'Ambient wave glow'}
    />
  );
};

export const PlayerChrome: React.FC = () => {
  const s = usePlayerStore();
  const likedTrackIds = useLibraryStore((st) => st.likedTrackIds);
  const toggleLike = useLibraryStore((st) => st.toggleLike);
  const addBookmark = useLibraryStore((st) => st.addBookmark);
  const track = s.currentTrack;
  const isYt = track?.sourceType === 'youtube_embed';
  const isLiked = track ? likedTrackIds.includes(track.id) : false;
  const pct = s.durationMs > 0 ? Math.min(100, (s.currentTimeMs / s.durationMs) * 100) : 0;

  // Mount YouTube player element lazily once a YouTube track is loaded
  useEffect(() => {
    if (isYt) {
      getAudioEngine().mountYouTubeContainer('sonora-yt-frame');
    }
  }, [isYt]);

  const handleOrbitClick = (e: React.MouseEvent<SVGSVGElement>) => {
    if (!track || s.durationMs <= 0) return;
    const rect = e.currentTarget.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const angle = Math.atan2(e.clientY - cy, e.clientX - cx) + Math.PI / 2;
    const normalized = (angle + Math.PI * 2) % (Math.PI * 2);
    const ratio = normalized / (Math.PI * 2);
    getAudioEngine().seekTo(ratio * s.durationMs);
  };

  const radius = 148;
  const circ = 2 * Math.PI * radius;
  const dashOffset = circ * (1 - pct / 100);

  return (
    <>
      {/* Official Visible YouTube IFrame Viewport (kept >=200x200px when playing YouTube per ToS!) */}
      <div
        className={`yt-dock-stage ${isYt && !s.ytMinimized ? 'yt-active' : 'hidden-stage'} ${isYt && s.spaceOpen ? 'space-expanded' : ''}`}
        aria-label="Official YouTube video player"
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            padding: '7px 10px',
            borderBottom: '1px solid var(--border-hairline)',
            fontSize: '0.72rem',
            color: 'var(--text-sand)',
          }}
        >
          <span className="font-mono" style={{ letterSpacing: '0.06em', textTransform: 'uppercase' }}>
            YouTube Official · Adaptive
          </span>
          <button
            type="button"
            onClick={() => s.setSnapshot({ ytMinimized: !s.ytMinimized })}
            style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center', gap: 4 }}
            aria-label={s.ytMinimized ? 'Show video viewport' : 'Collapse video viewport'}
          >
            {s.ytMinimized ? <ChevronUp size={14} /> : <ChevronDown size={14} />}
          </button>
        </div>
        <div className="yt-frame-box">
          <div id="sonora-yt-frame" style={{ width: '100%', height: '100%' }} />
        </div>
      </div>

      {/* Persistent Mini Capsule */}
      <section className="player-capsule" aria-label="Now playing controls">
        {/* Track Info */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, minWidth: 0 }}>
          {track ? (
            <button
              type="button"
              onClick={() => s.setSnapshot({ orbitOpen: true, spaceOpen: false })}
              style={{ flexShrink: 0, position: 'relative', borderRadius: '50%', overflow: 'hidden', width: 44, height: 44, border: '1px solid var(--border-strong)' }}
              aria-label="Open Orbit Player"
              title="Open Orbit Player (O)"
            >
              <img src={track.coverUrl} alt="" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
            </button>
          ) : (
            <div style={{ width: 44, height: 44, borderRadius: '50%', background: 'var(--bg-surface)', border: '1px solid var(--border-hairline)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
              <Orbit size={18} style={{ color: 'var(--text-muted)' }} />
            </div>
          )}

          <div style={{ minWidth: 0, flex: 1 }}>
            <div style={{ fontSize: '0.88rem', fontWeight: 600, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {track ? track.title : 'Ready to play'}
            </div>
            <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', display: 'flex', alignItems: 'center', gap: 6 }}>
              <span>{track ? track.artist : 'Choose a studio track or YouTube song'}</span>
              {isYt && <span className="badge yt" style={{ padding: '1px 6px', fontSize: '0.58rem' }}>YT</span>}
            </div>
          </div>

          {track && (
            <button
              type="button"
              className={`icon-btn ${isLiked ? 'active' : ''}`}
              onClick={() => void toggleLike(track.id)}
              aria-label={isLiked ? 'Remove like' : 'Like track'}
            >
              <Heart size={16} fill={isLiked ? 'currentColor' : 'none'} />
            </button>
          )}
        </div>

        {/* Transport & Scrubber */}
        <div className="cap-progress" style={{ display: 'flex', flexDirection: 'column', gap: 5, minWidth: 0 }}>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8 }}>
            <button
              type="button"
              className={`icon-btn hide-mobile ${s.shuffle ? 'active' : ''}`}
              onClick={() => s.setSnapshot({ shuffle: !s.shuffle })}
              aria-label="Toggle shuffle"
              style={{ width: 32, height: 32 }}
            >
              <Shuffle size={15} />
            </button>
            <button type="button" className="icon-btn" onClick={() => getAudioEngine().prev()} aria-label="Previous track" style={{ width: 34, height: 34 }}>
              <SkipBack size={17} />
            </button>
            <button
              type="button"
              id="capsule-play-btn"
              onClick={() => getAudioEngine().togglePlay()}
              aria-label={s.isPlaying ? 'Pause' : 'Play'}
              style={{
                width: 40,
                height: 40,
                borderRadius: '50%',
                background: 'var(--text-ivory)',
                color: 'var(--bg-void)',
                display: 'grid',
                placeItems: 'center',
              }}
            >
              {s.isPlaying ? <Pause size={18} fill="currentColor" /> : <Play size={18} fill="currentColor" style={{ marginLeft: 2 }} />}
            </button>
            <button type="button" className="icon-btn" onClick={() => getAudioEngine().next()} aria-label="Next track" style={{ width: 34, height: 34 }}>
              <SkipForward size={17} />
            </button>
            <button
              type="button"
              className={`icon-btn hide-mobile ${s.repeat !== 'off' ? 'active' : ''}`}
              onClick={() => {
                const next = s.repeat === 'off' ? 'all' : s.repeat === 'all' ? 'one' : 'off';
                s.setSnapshot({ repeat: next });
              }}
              aria-label={`Repeat mode: ${s.repeat}`}
              style={{ width: 32, height: 32 }}
            >
              {s.repeat === 'one' ? <Repeat1 size={15} /> : <Repeat size={15} />}
            </button>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <span className="font-mono" style={{ fontSize: '0.68rem', color: 'var(--text-muted)', minWidth: 32, textAlign: 'right' }}>
              {formatTimeMs(s.currentTimeMs)}
            </span>
            <input
              type="range"
              min={0}
              max={Math.max(1000, s.durationMs)}
              value={Math.min(s.currentTimeMs, Math.max(1000, s.durationMs))}
              onChange={(e) => getAudioEngine().seekTo(Number(e.target.value))}
              className="sonora-range"
              aria-label="Seek track position"
            />
            <span className="font-mono" style={{ fontSize: '0.68rem', color: 'var(--text-muted)', minWidth: 32 }}>
              {formatTimeMs(s.durationMs)}
            </span>
          </div>
        </div>

        {/* Right Utility Triggers */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 2 }}>
          <button
            type="button"
            className={`icon-btn ${s.drawerTab === 'lyrics' ? 'active' : ''}`}
            onClick={() => s.setSnapshot({ drawerTab: s.drawerTab === 'lyrics' ? null : 'lyrics' })}
            title="Lyrics (C)"
            aria-label="Toggle lyrics"
          >
            <MessageSquareText size={16} />
          </button>
          <button
            type="button"
            className={`icon-btn hide-mobile ${s.drawerTab === 'eq' ? 'active' : ''}`}
            onClick={() => s.setSnapshot({ drawerTab: s.drawerTab === 'eq' ? null : 'eq' })}
            title="Audio Lab & EQ"
            aria-label="Toggle equalizer and audio controls"
          >
            <SlidersHorizontal size={16} />
          </button>
          <button
            type="button"
            className={`icon-btn ${s.drawerTab === 'queue' ? 'active' : ''}`}
            onClick={() => s.setSnapshot({ drawerTab: s.drawerTab === 'queue' ? null : 'queue' })}
            title="Queue"
            aria-label="Toggle queue"
          >
            <ListMusic size={16} />
          </button>
          <button
            type="button"
            className="icon-btn hide-mobile"
            onClick={() => getAudioEngine().toggleMute()}
            aria-label={s.muted ? 'Unmute' : 'Mute'}
          >
            {s.muted || s.volume === 0 ? <VolumeX size={16} /> : <Volume2 size={16} />}
          </button>
          <button
            type="button"
            className="icon-btn"
            onClick={() => s.setSnapshot({ orbitOpen: !s.orbitOpen, spaceOpen: false })}
            title="Orbit Player (O)"
            aria-label="Open Orbit Player"
          >
            <Orbit size={17} />
          </button>
          <button
            type="button"
            className="icon-btn hide-mobile"
            onClick={() => s.setSnapshot({ spaceOpen: true, orbitOpen: false, ytMinimized: false })}
            title="Listening Space (F)"
            aria-label="Open full-screen Listening Space"
          >
            <Maximize2 size={16} />
          </button>
        </div>
      </section>

      {/* ORBIT PLAYER OVERLAY */}
      {s.orbitOpen && track && (
        <div className="space-overlay" role="dialog" aria-label="Orbit Player">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 24 }}>
            <span className="kicker">Orbit Player · {track.sourceType === 'youtube_embed' ? 'Official YouTube' : `${track.musicalKey} · ${track.bpm} BPM`}</span>
            <div style={{ display: 'flex', gap: 8 }}>
              <button
                type="button"
                className="btn-ghost"
                onClick={() => s.setSnapshot({ orbitOpen: false, spaceOpen: true, ytMinimized: false })}
              >
                Listening Space
              </button>
              <button type="button" className="icon-btn" onClick={() => s.setSnapshot({ orbitOpen: false })} aria-label="Close Orbit Player">
                <X size={22} />
              </button>
            </div>
          </div>

          <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 24 }}>
            <div style={{ position: 'relative', width: 328, height: 328, display: 'grid', placeItems: 'center' }}>
              <svg
                width={328}
                height={328}
                viewBox="0 0 328 328"
                onClick={handleOrbitClick}
                style={{ position: 'absolute', inset: 0, cursor: 'pointer', transform: 'rotate(-90deg)' }}
                aria-label="Circular orbital track scrubber"
              >
                <circle cx={164} cy={164} r={radius} fill="none" stroke="rgba(244,240,232,0.12)" strokeWidth={4} />
                <circle
                  cx={164}
                  cy={164}
                  r={radius}
                  fill="none"
                  stroke="url(#orbitGrad)"
                  strokeWidth={5}
                  strokeLinecap="round"
                  strokeDasharray={circ}
                  strokeDashoffset={dashOffset}
                />
                <defs>
                  <linearGradient id="orbitGrad" x1="0%" y1="0%" x2="100%" y2="0%">
                    <stop offset="0%" stopColor="#B23A48" />
                    <stop offset="100%" stopColor="#F4F0E8" />
                  </linearGradient>
                </defs>
              </svg>

              <img
                src={track.coverUrl}
                alt={track.title}
                className={`orbit-spin ${s.isPlaying ? '' : 'paused'}`}
                style={{
                  width: 248,
                  height: 248,
                  borderRadius: '50%',
                  objectFit: 'cover',
                  border: '1px solid var(--border-strong)',
                  boxShadow: '0 24px 60px rgba(0,0,0,0.65)',
                }}
              />
            </div>

            <div style={{ textAlign: 'center', maxWidth: 520 }}>
              <h2 className="page-title" style={{ marginBottom: 6 }}>{track.title}</h2>
              <p style={{ color: 'var(--text-sand)', margin: 0 }}>{track.artist} · {track.album}</p>
              <p className="font-mono" style={{ fontSize: '0.78rem', color: 'var(--text-muted)', marginTop: 10 }}>
                {formatTimeMs(s.currentTimeMs)} / {formatTimeMs(s.durationMs)}
              </p>
              <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: 6 }}>{s.capabilities.reason}</p>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: 14, flexWrap: 'wrap', justifyContent: 'center' }}>
              <button type="button" className="btn-ghost" onClick={() => void toggleLike(track.id)}>
                <Heart size={16} fill={isLiked ? 'var(--accent-crimson)' : 'none'} /> {isLiked ? 'Liked' : 'Like'}
              </button>
              <button type="button" className="btn-ghost" onClick={() => getAudioEngine().prev()}>
                <SkipBack size={16} /> Prev
              </button>
              <button type="button" className="btn-primary" onClick={() => getAudioEngine().togglePlay()}>
                {s.isPlaying ? <Pause size={18} /> : <Play size={18} />} {s.isPlaying ? 'Pause' : 'Play'}
              </button>
              <button type="button" className="btn-ghost" onClick={() => getAudioEngine().next()}>
                Next <SkipForward size={16} />
              </button>
              <button
                type="button"
                className="btn-ghost"
                onClick={() => void addBookmark(track, s.currentTimeMs, 'Orbit moment', `Pinned at ${formatTimeMs(s.currentTimeMs)}`)}
              >
                <Bookmark size={16} /> Bookmark
              </button>
            </div>
          </div>
        </div>
      )}

      {/* FULL-SCREEN LISTENING SPACE */}
      {s.spaceOpen && track && (
        <div className="space-overlay" role="dialog" aria-label="Listening Space">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
            <span className="kicker">Listening Space · {isYt ? 'Official YouTube Viewport' : 'Reactive Acoustic Field'}</span>
            <button type="button" className="icon-btn" onClick={() => s.setSnapshot({ spaceOpen: false })} aria-label="Exit Listening Space">
              <X size={24} />
            </button>
          </div>

          <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 22, paddingTop: isYt ? 360 : 0 }}>
            {!isYt && (
              <>
                <img
                  src={track.coverUrl}
                  alt={track.title}
                  style={{
                    width: 'min(320px, 70vw)',
                    aspectRatio: '1 / 1',
                    borderRadius: 18,
                    objectFit: 'cover',
                    border: '1px solid var(--border-strong)',
                    boxShadow: '0 32px 80px rgba(0,0,0,0.7)',
                  }}
                />
                <SpectrumCanvas isPlaying={s.isPlaying} isDirect={!isYt && s.capabilities.visualizer} />
              </>
            )}

            <div style={{ textAlign: 'center', maxWidth: 640 }}>
              <div className="page-title" style={{ marginBottom: 6 }}>{track.title}</div>
              <div style={{ color: 'var(--text-sand)' }}>{track.artist}</div>
              {track.lyrics && track.lyrics.length > 0 && (
                <div style={{ marginTop: 18, fontFamily: 'var(--font-display)', fontSize: '1.5rem', color: 'var(--text-ivory)', lineHeight: 1.4 }}>
                  {[...track.lyrics].reverse().find((l) => s.currentTimeMs >= l.startMs)?.text || track.lyrics[0].text}
                </div>
              )}
              <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', marginTop: 12 }}>
                {track.attribution}
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
              <button type="button" className="btn-ghost" onClick={() => getAudioEngine().prev()}><SkipBack size={16} /> Prev</button>
              <button type="button" className="btn-primary" onClick={() => getAudioEngine().togglePlay()}>
                {s.isPlaying ? <Pause size={18} /> : <Play size={18} />} {s.isPlaying ? 'Pause' : 'Play'}
              </button>
              <button type="button" className="btn-ghost" onClick={() => getAudioEngine().next()}>Next <SkipForward size={16} /></button>
              <button type="button" className="btn-ghost" onClick={() => s.setSnapshot({ drawerTab: 'eq' })}>
                <SlidersHorizontal size={16} /> Audio Lab
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
};
