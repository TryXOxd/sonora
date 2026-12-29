import React, { useState } from 'react';
import {
  ArrowDown,
  ArrowUp,
  Play,
  Send,
  Sparkles,
  Trash2,
  X,
} from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { EQ_FREQUENCIES, EQ_PRESETS, formatTimeMs } from '../../lib/catalog';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';
import type { Track } from '../../types/sonora';

interface AssistantPick {
  trackId: string;
  title: string;
  artist: string;
  reason: string;
}

export const SideDrawer: React.FC = () => {
  const s = usePlayerStore();
  const catalogTracks = useLibraryStore((st) => st.catalogTracks);
  const createPlaylist = useLibraryStore((st) => st.createPlaylist);
  const capabilities = useLibraryStore((st) => st.capabilities);

  const [prompt, setPrompt] = useState('');
  const [aiBusy, setAiBusy] = useState(false);
  const [aiReply, setAiReply] = useState<{ mode: string; message: string; picks: AssistantPick[] } | null>(null);

  if (!s.drawerTab) return null;

  const handleAssistant = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!prompt.trim() || aiBusy) return;
    setAiBusy(true);
    try {
      const resp = await fetch('/api/assistant', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          prompt,
          catalog: catalogTracks.map((t) => ({
            id: t.id,
            title: t.title,
            artist: t.artist,
            album: t.album,
            genre: t.genre,
            mood: t.mood,
            durationMs: t.durationMs,
            bpm: t.bpm,
            energy: t.energy,
            isHiddenGem: t.isHiddenGem,
          })),
        }),
      });
      const json = await resp.json();
      if (json?.data) {
        setAiReply(json.data);
      }
    } catch {
      s.setToast('Assistant request failed. Please try again.', 'error');
    } finally {
      setAiBusy(false);
    }
  };

  const saveAiPlaylist = async () => {
    if (!aiReply || aiReply.picks.length === 0) return;
    const id = await createPlaylist({
      title: `Assistant: ${prompt.slice(0, 32)}`,
      description: aiReply.message,
      kind: 'ai_generated',
      visibility: 'private',
      trackIds: aiReply.picks.map((p) => p.trackId),
      coverSeed: prompt,
    });
    if (id) setPrompt('');
  };

  const playPick = (trackId: string) => {
    const found = catalogTracks.find((t: Track) => t.id === trackId);
    if (found) void getAudioEngine().playTrack(found, catalogTracks);
  };

  return (
    <aside className="side-drawer" aria-label={`${s.drawerTab} panel`}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          padding: '14px 16px',
          borderBottom: '1px solid var(--border-hairline)',
          gap: 8,
        }}
      >
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {(['queue', 'lyrics', 'eq', 'assistant'] as const).map((tab) => (
            <button
              key={tab}
              type="button"
              className={`btn-ghost ${s.drawerTab === tab ? 'active' : ''}`}
              style={{ minHeight: 32, padding: '0 10px', fontSize: '0.76rem', textTransform: 'capitalize' }}
              onClick={() => s.setSnapshot({ drawerTab: tab })}
            >
              {tab === 'eq' ? 'Audio Lab' : tab === 'assistant' ? 'AI' : tab}
            </button>
          ))}
        </div>
        <button type="button" className="icon-btn" onClick={() => s.setSnapshot({ drawerTab: null })} aria-label="Close panel">
          <X size={18} />
        </button>
      </div>

      <div style={{ flex: 1, overflowY: 'auto', padding: 16 }}>
        {/* QUEUE TAB */}
        {s.drawerTab === 'queue' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
              <span className="kicker">{s.queue.length} queued</span>
              {s.queue.length > 0 && (
                <button
                  type="button"
                  className="btn-ghost"
                  style={{ minHeight: 30, fontSize: '0.75rem' }}
                  onClick={() => s.setSnapshot({ queue: s.currentTrack ? [s.currentTrack] : [], queueIndex: s.currentTrack ? 0 : -1 })}
                >
                  Clear upcoming
                </button>
              )}
            </div>
            {s.queue.length === 0 ? (
              <p style={{ color: 'var(--text-muted)', fontSize: 'var(--text-ui)' }}>
                Your queue is quiet. Play any studio track or paste a YouTube song link to begin.
              </p>
            ) : (
              s.queue.map((t, idx) => (
                <div
                  key={`${t.id}-${idx}`}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: 10,
                    padding: '8px 10px',
                    borderRadius: 10,
                    background: t.id === s.currentTrack?.id ? 'rgba(178,58,72,0.14)' : 'rgba(244,240,232,0.025)',
                    border: '1px solid var(--border-hairline)',
                  }}
                >
                  <img src={t.coverUrl} alt="" width={38} height={38} style={{ borderRadius: 6, objectFit: 'cover' }} />
                  <button
                    type="button"
                    onClick={() => void getAudioEngine().playTrack(t, s.queue)}
                    style={{ flex: 1, textAlign: 'left', minWidth: 0 }}
                  >
                    <div style={{ fontSize: '0.84rem', fontWeight: 500, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{t.title}</div>
                    <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>{t.artist}</div>
                  </button>
                  <button type="button" className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => getAudioEngine().reorderQueue(idx, idx - 1)} aria-label="Move up">
                    <ArrowUp size={13} />
                  </button>
                  <button type="button" className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => getAudioEngine().reorderQueue(idx, idx + 1)} aria-label="Move down">
                    <ArrowDown size={13} />
                  </button>
                  <button type="button" className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => getAudioEngine().removeFromQueue(idx)} aria-label="Remove">
                    <Trash2 size={13} />
                  </button>
                </div>
              ))
            )}
          </div>
        )}

        {/* LYRICS TAB */}
        {s.drawerTab === 'lyrics' && (
          <div>
            {!s.currentTrack ? (
              <p style={{ color: 'var(--text-muted)' }}>Start a track to view synchronized notes or lyrics.</p>
            ) : !s.currentTrack.lyrics || s.currentTrack.lyrics.length === 0 ? (
              <div>
                <p style={{ color: 'var(--text-sand)' }}>No licensed synchronized lyrics are attached to this track yet.</p>
                <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem' }}>
                  For official YouTube streams, SONORA does not scrape unauthorized lyrics sites. You can pin personal timestamped bookmarks or write reflections in the Music Journal.
                </p>
              </div>
            ) : (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                <span className="kicker">Tap any line to seek</span>
                {s.currentTrack.lyrics.map((line, i) => {
                  const next = s.currentTrack?.lyrics?.[i + 1];
                  const active = s.currentTimeMs >= line.startMs && (!next || s.currentTimeMs < next.startMs);
                  return (
                    <button
                      key={i}
                      type="button"
                      onClick={() => getAudioEngine().seekTo(line.startMs)}
                      style={{
                        textAlign: 'left',
                        fontFamily: 'var(--font-display)',
                        fontSize: active ? '1.45rem' : '1.18rem',
                        color: active ? 'var(--text-ivory)' : 'var(--text-muted)',
                        transition: 'color 180ms, font-size 180ms',
                        lineHeight: 1.35,
                      }}
                    >
                      <span className="font-mono" style={{ fontSize: '0.68rem', marginRight: 10, opacity: 0.65 }}>
                        {formatTimeMs(line.startMs)}
                      </span>
                      {line.text}
                    </button>
                  );
                })}
              </div>
            )}
          </div>
        )}

        {/* AUDIO LAB & EQ TAB */}
        {s.drawerTab === 'eq' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
            <div className="surface-card" style={{ padding: 12, borderColor: s.capabilities.eq ? 'rgba(46,138,139,0.4)' : 'rgba(212,155,75,0.45)' }}>
              <div className="kicker" style={{ marginBottom: 4 }}>{s.capabilities.eq ? 'Web Audio DSP Ready' : 'Source Limitation'}</div>
              <div style={{ fontSize: '0.78rem', color: 'var(--text-sand)' }}>{s.capabilities.reason}</div>
            </div>

            <div>
              <div className="kicker" style={{ marginBottom: 8 }}>Equalizer Presets</div>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                {EQ_PRESETS.map((p) => (
                  <button
                    key={p.id}
                    type="button"
                    disabled={!s.capabilities.eq}
                    className={`btn-ghost ${s.eqPresetId === p.id ? 'active' : ''}`}
                    style={{ minHeight: 30, fontSize: '0.74rem', padding: '0 10px' }}
                    onClick={() => {
                      s.setEqPreset(p.id);
                      getAudioEngine().setEqBands(p.bands);
                    }}
                  >
                    {p.label}
                  </button>
                ))}
              </div>
            </div>

            <div>
              <div className="kicker" style={{ marginBottom: 10 }}>10-Band Equalizer</div>
              <div style={{ display: 'flex', flexDirection: 'column', gap: 7 }}>
                {EQ_FREQUENCIES.map((freq, idx) => (
                  <div key={freq} style={{ display: 'grid', gridTemplateColumns: '48px 1fr 40px', alignItems: 'center', gap: 8 }}>
                    <span className="font-mono" style={{ fontSize: '0.7rem', color: 'var(--text-muted)' }}>
                      {freq >= 1000 ? `${freq / 1000}k` : freq}Hz
                    </span>
                    <input
                      type="range"
                      min={-12}
                      max={12}
                      step={0.5}
                      disabled={!s.capabilities.eq}
                      value={s.eqBands[idx] || 0}
                      onChange={(e) => {
                        const val = Number(e.target.value);
                        s.setEqBand(idx, val);
                        const next = [...s.eqBands];
                        next[idx] = val;
                        getAudioEngine().setEqBands(next);
                      }}
                      className="sonora-range"
                    />
                    <span className="font-mono" style={{ fontSize: '0.7rem', textAlign: 'right' }}>
                      {(s.eqBands[idx] || 0) > 0 ? `+${s.eqBands[idx]}` : s.eqBands[idx]}
                    </span>
                  </div>
                ))}
              </div>
            </div>

            <div style={{ display: 'grid', gap: 12 }}>
              <label style={{ fontSize: '0.8rem', color: 'var(--text-sand)' }}>
                Volume: <span className="font-mono">{Math.round(s.volume * 100)}%</span>
                <input type="range" min={0} max={1} step={0.01} value={s.volume} onChange={(e) => getAudioEngine().setVolume(Number(e.target.value))} className="sonora-range" style={{ marginTop: 6 }} />
              </label>

              <label style={{ fontSize: '0.8rem', color: 'var(--text-sand)' }}>
                Playback Speed: <span className="font-mono">{s.playbackRate.toFixed(2)}×</span>
                <input type="range" min={0.5} max={2} step={0.05} value={s.playbackRate} onChange={(e) => getAudioEngine().setPlaybackRate(Number(e.target.value))} className="sonora-range" style={{ marginTop: 6 }} />
              </label>

              <label style={{ fontSize: '0.8rem', color: 'var(--text-sand)', opacity: s.capabilities.stereoBalance ? 1 : 0.45 }}>
                Stereo Balance: <span className="font-mono">{s.stereoBalance === 0 ? 'Center' : s.stereoBalance < 0 ? `L ${Math.round(Math.abs(s.stereoBalance) * 100)}%` : `R ${Math.round(s.stereoBalance * 100)}%`}</span>
                <input type="range" min={-1} max={1} step={0.05} disabled={!s.capabilities.stereoBalance} value={s.stereoBalance} onChange={(e) => getAudioEngine().setStereoBalance(Number(e.target.value))} className="sonora-range" style={{ marginTop: 6 }} />
              </label>

              <label style={{ fontSize: '0.8rem', color: 'var(--text-sand)', opacity: s.capabilities.crossfade ? 1 : 0.45 }}>
                Crossfade: <span className="font-mono">{(s.crossfadeMs / 1000).toFixed(1)}s</span>
                <input type="range" min={0} max={10000} step={500} disabled={!s.capabilities.crossfade} value={s.crossfadeMs} onChange={(e) => s.setSnapshot({ crossfadeMs: Number(e.target.value) })} className="sonora-range" style={{ marginTop: 6 }} />
              </label>

              <label style={{ display: 'flex', alignItems: 'center', gap: 10, fontSize: '0.82rem', color: 'var(--text-sand)' }}>
                <input type="checkbox" checked={s.normalizeVolume} disabled={!s.capabilities.eq} onChange={(e) => getAudioEngine().setNormalizeVolume(e.target.checked)} />
                Volume Normalization (-14 LUFS target)
              </label>
            </div>

            {/* A-B Repeat */}
            <div>
              <div className="kicker" style={{ marginBottom: 8 }}>A–B Repeat Loop</div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button type="button" className="btn-ghost" style={{ minHeight: 32, fontSize: '0.75rem' }} onClick={() => s.setSnapshot({ loopA: s.currentTimeMs })}>
                  Set A {s.loopA !== null ? `(${formatTimeMs(s.loopA)})` : ''}
                </button>
                <button type="button" className="btn-ghost" style={{ minHeight: 32, fontSize: '0.75rem' }} onClick={() => s.setSnapshot({ loopB: s.currentTimeMs })}>
                  Set B {s.loopB !== null ? `(${formatTimeMs(s.loopB)})` : ''}
                </button>
                {(s.loopA !== null || s.loopB !== null) && (
                  <button type="button" className="btn-ghost" style={{ minHeight: 32, fontSize: '0.75rem' }} onClick={() => s.clearLoop()}>Clear</button>
                )}
              </div>
            </div>

            {/* Sleep Timer */}
            <div>
              <div className="kicker" style={{ marginBottom: 8 }}>Sleep Timer</div>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {[15, 30, 45, 60].map((m) => (
                  <button key={m} type="button" className="btn-ghost" style={{ minHeight: 32, fontSize: '0.75rem' }} onClick={() => { getAudioEngine().setSleepTimer(m); s.setToast(`Sleep timer set for ${m} minutes`); }}>
                    {m}m
                  </button>
                ))}
                {s.sleepTimerEndsAt && (
                  <button type="button" className="btn-ghost active" style={{ minHeight: 32, fontSize: '0.75rem' }} onClick={() => { getAudioEngine().setSleepTimer(null); s.setToast('Sleep timer cancelled'); }}>
                    Cancel
                  </button>
                )}
              </div>
            </div>
          </div>
        )}

        {/* AI MUSIC ASSISTANT TAB */}
        {s.drawerTab === 'assistant' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <span className="kicker">Grounded Assistant</span>
              <span className="badge intel">
                <Sparkles size={11} /> {capabilities.aiAssistantMode === 'llm' ? 'AI Mode' : 'Rule Engine'}
              </span>
            </div>
            <p style={{ fontSize: '0.8rem', color: 'var(--text-muted)', margin: 0 }}>
              Only returns real tracks verified inside your current SONORA catalog — zero fabricated songs.
            </p>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
              {['Dark cinematic night', 'Rainy night calm focus', 'Warm morning acoustic', 'Powerful bass pulse'].map((q) => (
                <button key={q} type="button" className="btn-ghost" style={{ minHeight: 28, padding: '0 10px', fontSize: '0.72rem' }} onClick={() => setPrompt(q)}>
                  {q}
                </button>
              ))}
            </div>
            <form onSubmit={handleAssistant} style={{ display: 'flex', gap: 8 }}>
              <input
                value={prompt}
                onChange={(e) => setPrompt(e.target.value)}
                placeholder="Ask for a mood, tempo, or playlist…"
                className="field-input"
              />
              <button type="submit" className="btn-primary" disabled={aiBusy} aria-label="Ask assistant" style={{ padding: '0 14px' }}>
                <Send size={15} />
              </button>
            </form>

            {aiReply && (
              <div className="surface-card" style={{ padding: 14 }}>
                <p style={{ margin: '0 0 12px', fontSize: '0.84rem', color: 'var(--text-ivory)' }}>{aiReply.message}</p>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {aiReply.picks.map((p) => (
                    <div key={p.trackId} style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '7px 8px', borderRadius: 8, background: 'rgba(244,240,232,0.04)' }}>
                      <button type="button" className="icon-btn" style={{ width: 30, height: 30 }} onClick={() => playPick(p.trackId)} aria-label={`Play ${p.title}`}>
                        <Play size={14} />
                      </button>
                      <div style={{ minWidth: 0, flex: 1 }}>
                        <div style={{ fontSize: '0.82rem', fontWeight: 500 }}>{p.title}</div>
                        <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)' }}>{p.reason}</div>
                      </div>
                    </div>
                  ))}
                </div>
                {aiReply.picks.length > 0 && (
                  <button type="button" className="btn-ivory" style={{ marginTop: 12, width: '100%' }} onClick={() => void saveAiPlaylist()}>
                    Save as Playlist
                  </button>
                )}
              </div>
            )}
          </div>
        )}
      </div>
    </aside>
  );
};
