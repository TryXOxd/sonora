import React, { useState } from 'react';
import { useParams } from 'react-router-dom';
import { Bookmark, Download, Flag, Heart, Pause, Play, ShieldCheck } from 'lucide-react';
import { getAudioEngine } from '../lib/audioEngine';
import { formatTimeMs } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';
import { usePlayerStore } from '../stores/usePlayerStore';

export const TrackDetailPage: React.FC = () => {
  const { id } = useParams();
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const bookmarks = useLibraryStore((s) => s.bookmarks);
  const toggleLike = useLibraryStore((s) => s.toggleLike);
  const addBookmark = useLibraryStore((s) => s.addBookmark);
  const submitReport = useLibraryStore((s) => s.submitReport);
  const player = usePlayerStore();

  const [bmLabel, setBmLabel] = useState('');
  const [bmNote, setBmNote] = useState('');
  const [reportOpen, setReportOpen] = useState(false);
  const [reportDetails, setReportDetails] = useState('');

  const track = catalogTracks.find((t) => t.id === id);
  if (!track) {
    return (
      <div className="surface-card">
        <h1 className="page-title">Track not found</h1>
        <p style={{ color: 'var(--text-muted)' }}>This track may have been removed or is not yet imported into your library.</p>
      </div>
    );
  }

  const isCurrent = player.currentTrack?.id === track.id;
  const isLiked = likedTrackIds.includes(track.id);
  const trackBookmarks = bookmarks.filter((b) => b.trackId === track.id);
  const progress = isCurrent && player.durationMs > 0 ? player.currentTimeMs / player.durationMs : 0;

  return (
    <div>
      <section className="editorial-hero" style={{ marginBottom: 28 }}>
        <div>
          <div style={{ display: 'flex', gap: 8, marginBottom: 12, flexWrap: 'wrap' }}>
            <span className={`badge ${track.sourceType === 'youtube_embed' ? 'yt' : 'studio'}`}>
              {track.sourceType === 'youtube_embed' ? 'Official YouTube Embed' : 'Studio Direct Audio'}
            </span>
            <span className="badge">{track.genre}</span>
            <span className="badge">{track.mood}</span>
          </div>
          <h1 className="page-title">{track.title}</h1>
          <p style={{ color: 'var(--text-sand)', fontSize: '1.05rem', margin: '0 0 18px' }}>
            {track.artist} · {track.album}
          </p>
          <div className="font-mono" style={{ display: 'flex', gap: 16, flexWrap: 'wrap', fontSize: '0.78rem', color: 'var(--text-muted)', marginBottom: 22 }}>
            <span>{formatTimeMs(track.durationMs)}</span>
            {track.sourceType === 'direct' && <span>{track.bpm} BPM</span>}
            {track.sourceType === 'direct' && <span>Key {track.musicalKey}</span>}
            {track.loudnessLufs && <span>{track.loudnessLufs} LUFS</span>}
          </div>

          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn-primary"
              onClick={() => (isCurrent ? getAudioEngine().togglePlay() : void getAudioEngine().playTrack(track, catalogTracks))}
            >
              {isCurrent && player.isPlaying ? <Pause size={16} /> : <Play size={16} fill="currentColor" />}
              {isCurrent && player.isPlaying ? 'Pause' : 'Play'}
            </button>
            <button type="button" className={`btn-ghost ${isLiked ? 'active' : ''}`} onClick={() => void toggleLike(track.id)}>
              <Heart size={16} fill={isLiked ? 'currentColor' : 'none'} /> {isLiked ? 'Liked' : 'Like'}
            </button>
            {track.allowOfflineDownload && track.audioUrl ? (
              <a href={track.audioUrl} download={`${track.id}.wav`} className="btn-ghost">
                <Download size={15} /> Download (Licensed)
              </a>
            ) : (
              <span className="badge" title="Offline downloading is disabled by source rights">Offline Locked</span>
            )}
            <button type="button" className="btn-ghost" onClick={() => setReportOpen((v) => !v)}>
              <Flag size={15} /> Report
            </button>
          </div>
        </div>

        <div className="editorial-hero-art-wrap" style={{ maxWidth: 320 }}>
          <img src={track.coverUrl} alt={track.title} />
        </div>
      </section>

      {/* Interactive Waveform Bar (Direct studio tracks) */}
      {track.waveformPeaks && track.waveformPeaks.length > 0 && (
        <section className="surface-card" style={{ marginBottom: 24 }}>
          <div className="kicker" style={{ marginBottom: 10 }}>Waveform Scrubber</div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 2, height: 68 }}>
            {track.waveformPeaks.map((amp, i) => {
              const frac = i / (track.waveformPeaks?.length || 1);
              return (
                <button
                  key={i}
                  type="button"
                  onClick={() => {
                    if (!isCurrent) void getAudioEngine().playTrack(track, catalogTracks, frac * track.durationMs);
                    else getAudioEngine().seekTo(frac * track.durationMs);
                  }}
                  aria-label={`Seek to ${formatTimeMs(frac * track.durationMs)}`}
                  style={{
                    flex: 1,
                    height: `${Math.max(18, amp)}%`,
                    background: frac <= progress ? 'var(--accent-crimson)' : 'rgba(244,240,232,0.2)',
                    borderRadius: 3,
                    padding: 0,
                  }}
                />
              );
            })}
          </div>
        </section>
      )}

      {/* Rights & Attribution Disclosure */}
      <section className="surface-card" style={{ marginBottom: 24 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 8 }}>
          <ShieldCheck size={17} style={{ color: 'var(--semantic-success)' }} />
          <span className="kicker">Rights &amp; License Metadata</span>
        </div>
        <p style={{ margin: '0 0 8px', color: 'var(--text-sand)', fontSize: '0.88rem' }}>{track.attribution}</p>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <span className="badge">License: {track.licenseType}</span>
          <span className="badge">Public Rooms: {track.allowPublicRoom ? 'Allowed' : 'Restricted'}</span>
          <span className="badge">Offline: {track.allowOfflineDownload ? 'Permitted' : 'Not Permitted'}</span>
        </div>
      </section>

      {/* Bookmarks */}
      <section className="surface-card" style={{ marginBottom: 24 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 12 }}>
          <Bookmark size={16} />
          <h2 className="section-title">Timestamped Bookmarks</h2>
        </div>
        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (!bmLabel.trim()) return;
            void addBookmark(track, isCurrent ? player.currentTimeMs : 0, bmLabel, bmNote);
            setBmLabel('');
            setBmNote('');
          }}
          style={{ display: 'grid', gridTemplateColumns: '1fr 1.5fr auto', gap: 8, marginBottom: 14 }}
        >
          <input className="field-input" value={bmLabel} onChange={(e) => setBmLabel(e.target.value)} placeholder="Moment label…" />
          <input className="field-input" value={bmNote} onChange={(e) => setBmNote(e.target.value)} placeholder="Optional note…" />
          <button type="submit" className="btn-ivory">Pin</button>
        </form>
        {trackBookmarks.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', fontSize: '0.84rem', margin: 0 }}>No bookmarks pinned for this track yet.</p>
        ) : (
          <div style={{ display: 'grid', gap: 8 }}>
            {trackBookmarks.map((b) => (
              <div key={b.id} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 10, borderRadius: 10, background: 'rgba(244,240,232,0.03)' }}>
                <button
                  type="button"
                  className="badge studio"
                  style={{ cursor: 'pointer' }}
                  onClick={() => void getAudioEngine().playTrack(track, catalogTracks, b.positionMs)}
                >
                  {formatTimeMs(b.positionMs)}
                </button>
                <div>
                  <div style={{ fontWeight: 500, fontSize: '0.86rem' }}>{b.label}</div>
                  {b.annotation && <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>{b.annotation}</div>}
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      {reportOpen && (
        <form
          className="surface-card"
          onSubmit={(e) => {
            e.preventDefault();
            if (!reportDetails.trim()) return;
            void submitReport({ entityType: 'track', entityId: track.id, category: 'copyright_claim', details: reportDetails });
            setReportDetails('');
            setReportOpen(false);
          }}
        >
          <div className="kicker" style={{ marginBottom: 8 }}>Submit Copyright or Quality Report</div>
          <textarea className="field-textarea" value={reportDetails} onChange={(e) => setReportDetails(e.target.value)} placeholder="Describe the issue or rights concern…" style={{ marginBottom: 10 }} />
          <button type="submit" className="btn-primary">Submit Report</button>
        </form>
      )}
    </div>
  );
};
