export type SourceType = 'direct' | 'youtube_embed';

export type RepeatMode = 'off' | 'all' | 'one';

export interface LyricLine {
  startMs: number;
  text: string;
}

export interface Track {
  id: string;
  title: string;
  artist: string;
  album: string;
  sourceType: SourceType;
  audioUrl?: string;
  youtubeVideoId?: string;
  coverUrl: string;
  durationMs: number;
  genre: string;
  mood: string;
  language: string;
  releaseDate: string;
  bpm: number;
  musicalKey: string;
  energy: number;
  valence: number;
  acousticness: number;
  warmth: number;
  loudnessLufs?: number;
  isHiddenGem?: boolean;
  credits?: { role: string; name: string }[];
  lyrics?: LyricLine[];
  waveformPeaks?: number[];
  auroraA?: string;
  auroraB?: string;
  licenseType: string;
  attribution: string;
  allowOfflineDownload: boolean;
  allowPublicRoom: boolean;
  status: 'published' | 'draft' | 'suspended';
  addedBy: string;
  createdAt: string;
  reason?: string;
}

export interface Playlist {
  id: string;
  ownerId: string;
  ownerName: string;
  title: string;
  description: string;
  kind: 'standard' | 'smart' | 'setlist' | 'ai_generated';
  visibility: 'private' | 'public';
  coverUrl?: string;
  coverSeed?: string;
  trackIds: string[];
  rulesJson?: string;
  createdAt: string;
  updatedAt: string;
}

export interface CollectionItem {
  id: string;
  type: 'track' | 'note' | 'chapter';
  trackId?: string;
  title?: string;
  text?: string;
}

export interface SonicCollection {
  id: string;
  ownerId: string;
  ownerName: string;
  title: string;
  subtitle: string;
  storyMarkdown: string;
  themeType: 'memory' | 'mood' | 'story' | 'travel' | 'season' | 'activity';
  seasonTag?: string;
  coverUrl: string;
  accentHex: string;
  visibility: 'private' | 'public';
  items: CollectionItem[];
  createdAt: string;
}

export interface HistoryEntry {
  id: string;
  ownerId: string;
  trackId: string;
  trackTitle: string;
  artist: string;
  genre: string;
  mood: string;
  msPlayed: number;
  durationMs: number;
  wasSkipped: boolean;
  sourceContext: string;
  playedAt: string;
}

export interface Bookmark {
  id: string;
  ownerId: string;
  trackId: string;
  trackTitle: string;
  positionMs: number;
  label: string;
  annotation: string;
  createdAt: string;
}

export interface JournalEntry {
  id: string;
  ownerId: string;
  title: string;
  body: string;
  moodTag: string;
  trackId?: string;
  trackTitle?: string;
  timestampMs?: number;
  entryDate: string;
  createdAt: string;
}

export interface ListeningRoom {
  id: string;
  code: string;
  hostId: string;
  hostName: string;
  title: string;
  description: string;
  themeMood: string;
  isPublic: boolean;
  queueMode: 'host_only' | 'collaborative_dj';
  currentTrackId: string;
  isPlaying: boolean;
  positionMsAtAnchor: number;
  anchorServerTimeMs: number;
  playbackRate: number;
  syncVersion: number;
  queueTrackIds: string[];
  participantIds: string[];
  lastReaction?: { emoji: string; userId: string; userName: string; at: number };
  status: 'active' | 'ended';
  createdAt: string;
}

export interface UserProfile {
  uid: string;
  username: string;
  displayName: string;
  bio: string;
  avatarUrl: string;
  role: 'listener' | 'admin';
  isPublic: boolean;
  pauseHistory: boolean;
  personalizationEnabled: boolean;
  lastTrackId?: string;
  lastPositionMs?: number;
  preferredQuality: string;
  crossfadeMs: number;
  eqPreset: string;
  updatedAt: string;
}

export interface ReportItem {
  id: string;
  reporterId: string;
  entityType: 'track' | 'room' | 'playlist' | 'collection';
  entityId: string;
  category: 'copyright_claim' | 'audio_defect' | 'abusive_content' | 'metadata_error';
  details: string;
  status: 'open' | 'resolved' | 'dismissed';
  createdAt: string;
}

export interface SourceCapabilities {
  eq: boolean;
  crossfade: boolean;
  offline: boolean;
  visualizer: boolean;
  stereoBalance: boolean;
  reason: string;
}

export interface SoundDnaSummary {
  archetype: string;
  archetypeSubtitle: string;
  totalPlays: number;
  totalMinutes: number;
  avgEnergy: number;
  avgValence: number;
  avgAcousticness: number;
  avgWarmth: number;
  discoveryIndex: number;
  nocturnalRatio: number;
  genres: { name: string; pct: number; count: number }[];
  moods: { name: string; pct: number; count: number }[];
  topArtists: { name: string; count: number }[];
  hours: number[];
}

export interface EqPreset {
  id: string;
  label: string;
  bands: number[]; // 10 bands: 32, 64, 125, 250, 500, 1k, 2k, 4k, 8k, 16k
}
