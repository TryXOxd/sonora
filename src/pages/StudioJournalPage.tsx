import React, { useState } from 'react';
import { Download, Play, Plus, Radio, Trash2 } from 'lucide-react';
import { getAudioEngine } from '../lib/audioEngine';
import { formatTimeMs, MOOD_OPTIONS, rankRecommendations } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';
import { usePlayerStore } from '../stores/usePlayerStore';

export const RadioPage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const history = useLibraryStore((s) => s.history);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const [seedMood, setSeedMood] = useState('Nocturnal');

  const station = rankRecommendations(catalogTracks, history, new Set(likedTrackIds), seedMood);

  return (
    <div>
      <div className="kicker">Context Radio Builder</div>
      <h1 className="page-title">Radio</h1>
      <p style={{ color: 'var(--text-sand)', maxWidth: 580, marginBottom: 22 }}>
        Select a mood frequency to generate a continuous anti-repeat station combining studio acoustics and your YouTube finds.
      </p>

      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 22 }}>
        {MOOD_OPTIONS.map((m) => (
          <button key={m} type="button" className={`btn-ghost ${seedMood === m ? 'active' : ''}`} onClick={() => setSeedMood(m)}>
            {m}
          </button>
        ))}
      </div>

      <div className="editorial-hero">
        <div>
          <div className="kicker">Live Station · {seedMood}</div>
          <h2 className="section-title" style={{ fontSize: '2.2rem', margin: '8px 0 12px' }}>SONORA {seedMood} FM</h2>
          <p style={{ color: 'var(--text-sand)', marginBottom: 20 }}>{station.length} tracks sequenced with artist-repeat dampening.</p>
          <button type="button" className="btn-primary" onClick={() => station[0] && void getAudioEngine().playTrack(station[0], station)}>
            <Radio size={16} /> Tune In
          </button>
        </div>
        <div className="editorial-hero-art-wrap" style={{ maxWidth: 250 }}>
          {station[0] && <img src={station[0].coverUrl} alt={station[0].title} />}
        </div>
      </div>
    </div>
  );
};

export const JournalPage: React.FC = () => {
  const journals = useLibraryStore((s) => s.journals);
  const addJournal = useLibraryStore((s) => s.addJournal);
  const deleteJournal = useLibraryStore((s) => s.deleteJournal);
  const currentTrack = usePlayerStore((s) => s.currentTrack);
  const currentTimeMs = usePlayerStore((s) => s.currentTimeMs);

  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [moodTag, setMoodTag] = useState('Nocturnal');

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !body.trim()) return;
    await addJournal({
      title: title.trim(),
      body: body.trim(),
      moodTag,
      ...(currentTrack ? { trackId: currentTrack.id, trackTitle: currentTrack.title, timestampMs: currentTimeMs } : {}),
      entryDate: new Date().toISOString().slice(0, 10),
    });
    setTitle('');
    setBody('');
  };

  return (
    <div>
      <div className="kicker">Personal Reflections</div>
      <h1 className="page-title">Music Journal</h1>
      <p style={{ color: 'var(--text-sand)', marginBottom: 22 }}>
        Capture thoughts attached directly to the song and timestamp playing right now.
      </p>

      <form onSubmit={handleSave} className="surface-card" style={{ marginBottom: 26, display: 'grid', gap: 12 }}>
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 160px', gap: 10 }}>
          <input className="field-input" value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Entry title…" />
          <select className="field-select" value={moodTag} onChange={(e) => setMoodTag(e.target.value)}>
            {MOOD_OPTIONS.map((m) => <option key={m} value={m}>{m}</option>)}
          </select>
        </div>
        <textarea className="field-textarea" value={body} onChange={(e) => setBody(e.target.value)} placeholder="Write what this sound reminds you of…" />
        {currentTrack && (
          <span className="badge amber" style={{ justifySelf: 'start' }}>
            Attached: {currentTrack.title} · {formatTimeMs(currentTimeMs)}
          </span>
        )}
        <button type="submit" className="btn-primary" style={{ justifySelf: 'start' }}><Plus size={15} /> Save Entry</button>
      </form>

      <div style={{ display: 'grid', gap: 14 }}>
        {journals.length === 0 ? (
          <div className="surface-card"><p style={{ color: 'var(--text-muted)', margin: 0 }}>Your listening journal is blank. Start with your current mood above.</p></div>
        ) : (
          journals.map((j) => (
            <article key={j.id} className="surface-card">
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
                <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                  <span className="badge">{j.moodTag}</span>
                  <span className="font-mono" style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>{j.entryDate}</span>
                </div>
                <button type="button" className="icon-btn" style={{ width: 28, height: 28 }} onClick={() => void deleteJournal(j.id)} aria-label="Delete entry">
                  <Trash2 size={14} />
                </button>
              </div>
              <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.5rem', margin: '0 0 8px', fontWeight: 400 }}>{j.title}</h3>
              <p style={{ margin: 0, color: 'var(--text-sand)', whiteSpace: 'pre-wrap' }}>{j.body}</p>
              {j.trackTitle && (
                <div className="font-mono" style={{ fontSize: '0.72rem', color: 'var(--text-muted)', marginTop: 10 }}>
                  Soundtrack: {j.trackTitle} {j.timestampMs !== undefined ? `@ ${formatTimeMs(j.timestampMs)}` : ''}
                </div>
              )}
            </article>
          ))
        )}
      </div>
    </div>
  );
};

export const StudioPage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const playlists = useLibraryStore((s) => s.playlists);
  const collections = useLibraryStore((s) => s.collections);
  const history = useLibraryStore((s) => s.history);
  const bookmarks = useLibraryStore((s) => s.bookmarks);
  const journals = useLibraryStore((s) => s.journals);
  const createPlaylist = useLibraryStore((s) => s.createPlaylist);

  // Smart Playlist Rule Builder
  const [ruleName, setRuleName] = useState('Midnight Acoustic Flow');
  const [ruleGenre, setRuleGenre] = useState('All');
  const [ruleMaxEnergy, setRuleMaxEnergy] = useState(0.6);

  // Cover Art Studio deterministic recipe
  const [seedColorA, setSeedColorA] = useState('#B23A48');
  const [seedColorB, setSeedColorB] = useState('#2E8A8B');
  const [coverLabel, setCoverLabel] = useState('Nocturne Session');

  const ruleMatches = catalogTracks.filter((t) => (ruleGenre === 'All' || t.genre === ruleGenre) && t.energy <= ruleMaxEnergy);

  const exportJson = () => {
    const bundle = { exportedAt: new Date().toISOString(), playlists, collections, history, bookmarks, journals };
    const blob = new Blob([JSON.stringify(bundle, null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `sonora-export-${new Date().toISOString().slice(0, 10)}.json`;
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div>
      <div className="kicker">Creator &amp; Listener Tools</div>
      <h1 className="page-title">Creative Studio</h1>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(310px, 1fr))', gap: 22, marginTop: 22 }}>
        {/* Smart Playlist Rule Architect */}
        <section className="surface-card" style={{ display: 'grid', gap: 12 }}>
          <div className="kicker">Smart Playlist Rules</div>
          <input className="field-input" value={ruleName} onChange={(e) => setRuleName(e.target.value)} placeholder="Playlist name…" />
          <select className="field-select" value={ruleGenre} onChange={(e) => setRuleGenre(e.target.value)}>
            {['All', 'Ambient', 'Lo-Fi', 'Electronic', 'Neo-Classical', 'Acoustic', 'Cinematic', 'YouTube Discovery'].map((g) => (
              <option key={g} value={g}>{g}</option>
            ))}
          </select>
          <label style={{ fontSize: '0.82rem', color: 'var(--text-sand)' }}>
            Max Energy: <span className="font-mono">{Math.round(ruleMaxEnergy * 100)}%</span>
            <input type="range" min={0.1} max={1} step={0.05} value={ruleMaxEnergy} onChange={(e) => setRuleMaxEnergy(Number(e.target.value))} className="sonora-range" style={{ marginTop: 6 }} />
          </label>
          <div className="font-mono" style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>
            Live rule matches: {ruleMatches.length} track(s)
          </div>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <button type="button" className="btn-primary" disabled={ruleMatches.length === 0} onClick={() => void getAudioEngine().playTrack(ruleMatches[0], ruleMatches)}>
              <Play size={14} fill="currentColor" /> Preview
            </button>
            <button
              type="button"
              className="btn-ivory"
              disabled={ruleMatches.length === 0}
              onClick={() =>
                void createPlaylist({
                  title: ruleName,
                  description: `Smart rule: genre=${ruleGenre}, energy<=${Math.round(ruleMaxEnergy * 100)}%`,
                  kind: 'smart',
                  visibility: 'private',
                  trackIds: ruleMatches.map((t) => t.id),
                  rulesJson: JSON.stringify({ ruleGenre, ruleMaxEnergy }),
                })
              }
            >
              Save Smart Playlist
            </button>
          </div>
        </section>

        {/* Cover Art Studio */}
        <section className="surface-card" style={{ display: 'grid', gap: 12 }}>
          <div className="kicker">Cover Art Studio</div>
          <div
            style={{
              aspectRatio: '16 / 10',
              borderRadius: 12,
              border: '1px solid var(--border-strong)',
              background: `radial-gradient(circle at 25% 28%, ${seedColorA}, transparent 60%), radial-gradient(circle at 75% 74%, ${seedColorB}, transparent 62%), #07070a`,
              display: 'flex',
              alignItems: 'flex-end',
              padding: 18,
            }}
          >
            <span style={{ fontFamily: 'var(--font-display)', fontSize: '1.85rem', lineHeight: 1 }}>{coverLabel || 'Untitled'}</span>
          </div>
          <input className="field-input" value={coverLabel} onChange={(e) => setCoverLabel(e.target.value)} placeholder="Edition title…" />
          <div style={{ display: 'flex', gap: 14, alignItems: 'center' }}>
            <label style={{ fontSize: '0.78rem', display: 'flex', gap: 6, alignItems: 'center' }}>
              Aurora A <input type="color" value={seedColorA} onChange={(e) => setSeedColorA(e.target.value)} />
            </label>
            <label style={{ fontSize: '0.78rem', display: 'flex', gap: 6, alignItems: 'center' }}>
              Aurora B <input type="color" value={seedColorB} onChange={(e) => setSeedColorB(e.target.value)} />
            </label>
          </div>
        </section>

        {/* Data Export */}
        <section className="surface-card" style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
          <div className="kicker">Ownership &amp; Portability</div>
          <h3 style={{ fontFamily: 'var(--font-display)', fontSize: '1.5rem', margin: 0, fontWeight: 400 }}>Music Data Export</h3>
          <p style={{ margin: 0, fontSize: '0.84rem', color: 'var(--text-sand)' }}>
            Download a portable JSON archive of your playlists, Sonic Collections, bookmarks, journal entries, and listening history.
          </p>
          <button type="button" className="btn-ghost" style={{ marginTop: 'auto', alignSelf: 'start' }} onClick={exportJson}>
            <Download size={15} /> Download Archive (.json)
          </button>
        </section>
      </div>
    </div>
  );
};
