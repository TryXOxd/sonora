import React, { useState } from 'react';
import { Link2, Loader2, Play, Plus, Search, Youtube } from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { extractYouTubeIdClient, formatTimeMs } from '../../lib/catalog';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';
import type { Track } from '../../types/sonora';

interface YouTubeImporterProps {
  compact?: boolean;
  onTrackAdded?: (track: Track) => void;
}

export const YouTubeImporter: React.FC<YouTubeImporterProps> = ({ compact, onTrackAdded }) => {
  const [input, setInput] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [results, setResults] = useState<Track[]>([]);
  const capabilities = useLibraryStore((s) => s.capabilities);
  const saveImportedTrack = useLibraryStore((s) => s.saveImportedTrack);
  const setToast = usePlayerStore((s) => s.setToast);

  const buildTrackFromApi = (raw: Record<string, unknown>): Track => ({
    id: String(raw.id),
    title: String(raw.title || 'Untitled'),
    artist: String(raw.artist || 'YouTube Artist'),
    album: String(raw.album || 'YouTube Official'),
    sourceType: 'youtube_embed',
    youtubeVideoId: String(raw.youtubeVideoId),
    coverUrl: String(raw.coverUrl || '/assets/nocturne_hero.jpg'),
    durationMs: Number(raw.durationMs || 210000),
    genre: 'YouTube Discovery',
    mood: 'Nocturnal',
    language: 'Global',
    releaseDate: new Date().toISOString().slice(0, 10),
    bpm: 100,
    musicalKey: 'Auto',
    energy: 0.55,
    valence: 0.5,
    acousticness: 0.4,
    warmth: 0.65,
    auroraA: 'rgba(178, 58, 72, 0.16)',
    auroraB: 'rgba(46, 138, 139, 0.14)',
    licenseType: 'youtube_official_embed',
    attribution: String(raw.attribution || 'Streamed via official YouTube Player'),
    allowOfflineDownload: false,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'user',
    createdAt: new Date().toISOString(),
  });

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const val = input.trim();
    if (!val) return;
    setError(null);
    setLoading(true);
    setResults([]);

    const ytId = extractYouTubeIdClient(val);
    try {
      if (ytId) {
        const resp = await fetch(`/api/youtube/oembed?url=${encodeURIComponent(ytId)}`);
        const json = await resp.json();
        if (!resp.ok || !json?.data) {
          setError(json?.error?.message || 'Could not resolve that YouTube link.');
          return;
        }
        const track = buildTrackFromApi(json.data);
        await saveImportedTrack(track);
        onTrackAdded?.(track);
        setToast(`Loaded "${track.title}" via official YouTube player`);
        void getAudioEngine().playTrack(track);
        setInput('');
      } else {
        const resp = await fetch(`/api/youtube/search?q=${encodeURIComponent(val)}`);
        const json = await resp.json();
        if (!resp.ok) {
          setError(json?.error?.message || 'YouTube search unavailable right now.');
          return;
        }
        const list = (Array.isArray(json.data) ? json.data : []).map((x: Record<string, unknown>) => buildTrackFromApi(x));
        setResults(list);
      }
    } catch {
      setError('Network error reaching YouTube metadata endpoint.');
    } finally {
      setLoading(false);
    }
  };

  const handlePickResult = async (track: Track) => {
    await saveImportedTrack(track);
    onTrackAdded?.(track);
    setToast(`Added "${track.title}"`);
    void getAudioEngine().playTrack(track, [track, ...results.filter((r) => r.id !== track.id)]);
  };

  return (
    <div className="surface-card" style={{ padding: compact ? 16 : 22 }}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10, marginBottom: 10, flexWrap: 'wrap' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <Youtube size={18} style={{ color: '#e07a85' }} />
          <span style={{ fontWeight: 600, fontSize: '0.94rem' }}>Official YouTube Stream Loader</span>
        </div>
        <span className={`badge ${capabilities.youtubeApiEnabled ? 'studio' : 'amber'}`}>
          {capabilities.youtubeApiEnabled ? 'Search + Link Active' : 'Link Mode Ready'}
        </span>
      </div>

      <p style={{ fontSize: '0.82rem', color: 'var(--text-muted)', margin: '0 0 12px' }}>
        {capabilities.youtubeApiEnabled
          ? 'Search millions of embeddable songs or paste any YouTube / YouTube Music link — zero uploads needed.'
          : 'Paste any YouTube song URL or 11-character Video ID to stream immediately in adaptive quality inside the official player. Enable keyword search in server settings to browse all of YouTube directly.'}
      </p>

      <form onSubmit={handleSubmit} style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
        <div style={{ position: 'relative', flex: '1 1 240px' }}>
          <input
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Paste YouTube URL / Video ID, or search song name…"
            className="field-input"
            style={{ paddingLeft: 38 }}
            aria-label="YouTube song link or search query"
          />
          {extractYouTubeIdClient(input) ? (
            <Link2 size={15} style={{ position: 'absolute', left: 13, top: 14, color: 'var(--accent-crimson-hover)' }} />
          ) : (
            <Search size={15} style={{ position: 'absolute', left: 13, top: 14, color: 'var(--text-muted)' }} />
          )}
        </div>
        <button type="submit" className="btn-primary" disabled={loading || !input.trim()}>
          {loading ? <Loader2 size={16} className="orbit-spin" /> : <Play size={15} fill="currentColor" />}
          <span>{extractYouTubeIdClient(input) ? 'Play & Save' : 'Search'}</span>
        </button>
      </form>

      {error && (
        <div role="alert" style={{ marginTop: 12, padding: '10px 12px', borderRadius: 10, background: 'rgba(217,83,96,0.12)', border: '1px solid rgba(217,83,96,0.3)', fontSize: '0.8rem', color: '#f3bcc2' }}>
          {error}
        </div>
      )}

      {results.length > 0 && (
        <div style={{ marginTop: 16, display: 'grid', gap: 8 }}>
          {results.map((t) => (
            <div key={t.id} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 8, borderRadius: 10, background: 'rgba(244,240,232,0.03)', border: '1px solid var(--border-hairline)' }}>
              <img src={t.coverUrl} alt="" width={60} height={42} style={{ borderRadius: 6, objectFit: 'cover' }} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: '0.86rem', fontWeight: 500, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{t.title}</div>
                <div style={{ fontSize: '0.73rem', color: 'var(--text-muted)' }}>{t.artist} · {formatTimeMs(t.durationMs)}</div>
              </div>
              <button type="button" className="btn-ghost" onClick={() => void handlePickResult(t)} style={{ minHeight: 34 }}>
                <Plus size={14} /> Play
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
