import React from 'react';
import { Link } from 'react-router-dom';
import { Heart, ListPlus, Pause, Play } from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { formatTimeMs } from '../../lib/catalog';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';
import type { Track } from '../../types/sonora';

interface TrackRowProps {
  track: Track;
  queueContext?: Track[];
  showReason?: boolean;
}

export const TrackRow: React.FC<TrackRowProps> = ({ track, queueContext, showReason }) => {
  const currentTrack = usePlayerStore((s) => s.currentTrack);
  const isPlaying = usePlayerStore((s) => s.isPlaying);
  const likedTrackIds = useLibraryStore((s) => s.likedTrackIds);
  const toggleLike = useLibraryStore((s) => s.toggleLike);

  const isCurrent = currentTrack?.id === track.id;
  const isLiked = likedTrackIds.includes(track.id);

  const handlePlay = () => {
    if (isCurrent) getAudioEngine().togglePlay();
    else void getAudioEngine().playTrack(track, queueContext);
  };

  return (
    <div className={`track-row ${isCurrent ? 'playing' : ''}`}>
      <button
        type="button"
        onClick={handlePlay}
        aria-label={isCurrent && isPlaying ? `Pause ${track.title}` : `Play ${track.title}`}
        style={{ position: 'relative', width: 44, height: 44, padding: 0, borderRadius: 8, overflow: 'hidden' }}
      >
        <img src={track.coverUrl} alt="" className="track-thumb" />
        <span
          style={{
            position: 'absolute',
            inset: 0,
            background: isCurrent ? 'rgba(7,7,10,0.58)' : 'rgba(7,7,10,0.34)',
            display: 'grid',
            placeItems: 'center',
            color: 'var(--text-ivory)',
            opacity: isCurrent ? 1 : 0.85,
          }}
        >
          {isCurrent && isPlaying ? <Pause size={16} fill="currentColor" /> : <Play size={16} fill="currentColor" style={{ marginLeft: 1 }} />}
        </span>
      </button>

      <div style={{ minWidth: 0 }}>
        <Link to={`/track/${track.id}`} style={{ fontSize: '0.9rem', fontWeight: 600, display: 'block', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
          {track.title}
        </Link>
        <div style={{ fontSize: '0.76rem', color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
          {track.artist}{showReason && track.reason ? ` · ${track.reason}` : ''}
        </div>
      </div>

      <div className="hide-tablet" style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
        <span className={`badge ${track.sourceType === 'youtube_embed' ? 'yt' : 'studio'}`}>
          {track.sourceType === 'youtube_embed' ? 'YouTube' : 'Studio'}
        </span>
        <span className="badge">{track.mood}</span>
      </div>

      <div className="font-mono hide-mobile" style={{ fontSize: '0.76rem', color: 'var(--text-muted)', textAlign: 'right' }}>
        {track.sourceType === 'youtube_embed' ? 'ADAPTIVE' : `${track.bpm} BPM`}
      </div>

      <div className="font-mono hide-mobile" style={{ fontSize: '0.76rem', color: 'var(--text-muted)', textAlign: 'right' }}>
        {formatTimeMs(track.durationMs)}
      </div>

      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'flex-end', gap: 2 }}>
        <button
          type="button"
          className={`icon-btn ${isLiked ? 'active' : ''}`}
          onClick={() => void toggleLike(track.id)}
          aria-label={isLiked ? 'Unlike' : 'Like'}
        >
          <Heart size={15} fill={isLiked ? 'currentColor' : 'none'} />
        </button>
        <button
          type="button"
          className="icon-btn"
          onClick={() => getAudioEngine().addToQueue(track)}
          aria-label={`Add ${track.title} to queue`}
          title="Add to queue"
        >
          <ListPlus size={16} />
        </button>
      </div>
    </div>
  );
};
