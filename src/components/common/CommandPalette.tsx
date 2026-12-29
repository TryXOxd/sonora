import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Play, Search, X } from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { searchCatalogFuzzy } from '../../lib/catalog';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';

const SHORTCUTS = [
  ['Space', 'Play / Pause'],
  ['← / → (J / L)', 'Seek ±5s (Shift ±15s)'],
  ['↑ / ↓', 'Volume ±5%'],
  ['M', 'Mute / Unmute'],
  ['N / P', 'Next / Previous'],
  ['S / R', 'Shuffle / Cycle Repeat'],
  ['O', 'Orbit Player'],
  ['F', 'Listening Space'],
  ['C / Shift+L', 'Lyrics Drawer'],
  ['B', 'Pin Bookmark'],
  ['⌘K / Ctrl+K', 'Smart Search'],
];

export const CommandPalette: React.FC = () => {
  const navigate = useNavigate();
  const commandOpen = usePlayerStore((s) => s.commandOpen);
  const shortcutsOpen = usePlayerStore((s) => s.shortcutsOpen);
  const setSnapshot = usePlayerStore((s) => s.setSnapshot);
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const [query, setQuery] = useState('');

  if (shortcutsOpen) {
    return (
      <div className="modal-scrim" onClick={() => setSnapshot({ shortcutsOpen: false })}>
        <div className="modal-panel" onClick={(e) => e.stopPropagation()}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
            <h2 className="section-title">Keyboard Shortcuts</h2>
            <button type="button" className="icon-btn" onClick={() => setSnapshot({ shortcutsOpen: false })} aria-label="Close">
              <X size={18} />
            </button>
          </div>
          <div style={{ display: 'grid', gap: 10 }}>
            {SHORTCUTS.map(([key, label]) => (
              <div key={key} style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px solid var(--border-hairline)', paddingBottom: 8 }}>
                <span style={{ color: 'var(--text-sand)', fontSize: 'var(--text-ui)' }}>{label}</span>
                <span className="font-mono badge">{key}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    );
  }

  if (!commandOpen) return null;
  const hits = searchCatalogFuzzy(catalogTracks, query).slice(0, 6);

  return (
    <div className="modal-scrim" onClick={() => setSnapshot({ commandOpen: false })}>
      <div className="modal-panel" onClick={(e) => e.stopPropagation()} role="dialog" aria-label="Command Palette">
        <div style={{ position: 'relative', marginBottom: 14 }}>
          <Search size={16} style={{ position: 'absolute', left: 14, top: 14, color: 'var(--text-muted)' }} />
          <input
            autoFocus
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Jump to song, mood, or open YouTube Search…"
            className="field-input"
            style={{ paddingLeft: 40 }}
          />
        </div>
        <div style={{ display: 'grid', gap: 6, marginBottom: 14 }}>
          {hits.map((t) => (
            <button
              key={t.id}
              type="button"
              onClick={() => {
                void getAudioEngine().playTrack(t, catalogTracks);
                setSnapshot({ commandOpen: false });
              }}
              style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '8px 10px', borderRadius: 10, textAlign: 'left', background: 'rgba(244,240,232,0.03)' }}
            >
              <img src={t.coverUrl} alt="" width={36} height={36} style={{ borderRadius: 6, objectFit: 'cover' }} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: '0.88rem', fontWeight: 500 }}>{t.title}</div>
                <div style={{ fontSize: '0.73rem', color: 'var(--text-muted)' }}>{t.artist} · {t.mood}</div>
              </div>
              <Play size={14} />
            </button>
          ))}
        </div>
        <div style={{ display: 'flex', justifyContent: 'space-between', flexWrap: 'wrap', gap: 8 }}>
          <button
            type="button"
            className="btn-primary"
            onClick={() => {
              setSnapshot({ commandOpen: false });
              navigate(`/search${query ? `?q=${encodeURIComponent(query)}` : ''}`);
            }}
          >
            Search Full Catalog & YouTube
          </button>
          <button type="button" className="btn-ghost" onClick={() => setSnapshot({ commandOpen: false, shortcutsOpen: true })}>
            Shortcuts (?)
          </button>
        </div>
      </div>
    </div>
  );
};
