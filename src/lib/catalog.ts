import peaksJson from '../../public/audio/peaks.json';
import type { EqPreset, HistoryEntry, SonicCollection, SoundDnaSummary, Track } from '../types/sonora';

const peaksMap = peaksJson as Record<string, number[]>;

export const EQ_FREQUENCIES = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];

export const EQ_PRESETS: EqPreset[] = [
  { id: 'flat', label: 'Reference Flat', bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
  { id: 'warm-vinyl', label: 'Warm Analog', bands: [2.5, 2, 1.5, 0.5, 0, -0.5, -1, -1.5, -2, -2.5] },
  { id: 'deep-bass', label: 'Deep Sub', bands: [5.5, 4.5, 3, 1, 0, 0, 0.5, 1, 1.5, 1] },
  { id: 'late-night', label: 'Late Night Focus', bands: [1.5, 1, 0.5, 0, -1, -0.5, 0.5, 1, 0.5, -1] },
  { id: 'vocal-air', label: 'Vocal Clarity', bands: [-1.5, -1, -0.5, 0.5, 2, 3, 2.5, 1.5, 2, 1.5] },
  { id: 'cinema', label: 'Wide Cinema', bands: [3.5, 2.5, 1, -1, -1.5, 0, 1.5, 2.5, 3, 3.5] },
];

export const STUDIO_TRACKS: Track[] = [
  {
    id: 'nocturne-in-obsidian',
    title: 'Nocturne in Obsidian',
    artist: 'SONORA Acoustic Ensemble',
    album: 'Hours After Midnight',
    sourceType: 'direct',
    audioUrl: '/audio/nocturne_in_obsidian.wav',
    coverUrl: '/assets/nocturne_hero.jpg',
    durationMs: 34000,
    genre: 'Ambient',
    mood: 'Nocturnal',
    language: 'Instrumental',
    releaseDate: '2026-11-12',
    bpm: 72,
    musicalKey: 'Dm',
    energy: 0.28,
    valence: 0.34,
    acousticness: 0.72,
    warmth: 0.88,
    loudnessLufs: -14.2,
    isHiddenGem: false,
    auroraA: 'rgba(178, 58, 72, 0.19)',
    auroraB: 'rgba(46, 138, 139, 0.16)',
    waveformPeaks: peaksMap['nocturne-in-obsidian'] || [],
    credits: [
      { role: 'Composer', name: 'SONORA Sound Lab' },
      { role: 'Mastering', name: 'Obsidian Room · -14.2 LUFS' },
    ],
    lyrics: [
      { startMs: 0, text: 'Quiet room · low amber lamp across smoked glass' },
      { startMs: 8500, text: 'Dm9 swell unfolds through soft tape shimmer' },
      { startMs: 17000, text: 'Bbmaj9 pulse settles below the late-night floor' },
      { startMs: 25500, text: 'Am9 echo fades cleanly into silence' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-11-12T00:00:00.000Z',
  },
  {
    id: 'eclipse-over-glass',
    title: 'Eclipse Over Glass',
    artist: 'Vespera Meridian',
    album: 'Orbital Studies',
    sourceType: 'direct',
    audioUrl: '/audio/eclipse_over_glass.wav',
    coverUrl: '/assets/orbit_vinyl.jpg',
    durationMs: 34000,
    genre: 'Electronic',
    mood: 'Hypnotic',
    language: 'Instrumental',
    releaseDate: '2026-10-28',
    bpm: 88,
    musicalKey: 'Fm',
    energy: 0.54,
    valence: 0.42,
    acousticness: 0.35,
    warmth: 0.76,
    loudnessLufs: -13.8,
    isHiddenGem: true,
    auroraA: 'rgba(200, 138, 91, 0.18)',
    auroraB: 'rgba(46, 138, 139, 0.15)',
    waveformPeaks: peaksMap['eclipse-over-glass'] || [],
    credits: [
      { role: 'Producer', name: 'Vespera Meridian' },
      { role: 'Synthesizers', name: 'Fm7 Analog Poly & Felt Bell' },
    ],
    lyrics: [
      { startMs: 0, text: 'First rim of light catches the smoked glass disc' },
      { startMs: 9000, text: 'Fm7 pulse enters with steady nocturnal drive' },
      { startMs: 18000, text: 'Harmonic reflections bend across stereo space' },
      { startMs: 26500, text: 'Drift slows toward the quiet eclipse horizon' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-10-28T00:00:00.000Z',
  },
  {
    id: 'rain-on-old-glass',
    title: 'Rain on Old Glass',
    artist: 'Aarav & Quiet Tape',
    album: 'Monsoon Window Notes',
    sourceType: 'direct',
    audioUrl: '/audio/rain_on_old_glass.wav',
    coverUrl: '/assets/rain_collection.jpg',
    durationMs: 34000,
    genre: 'Lo-Fi',
    mood: 'Rainy',
    language: 'Instrumental',
    releaseDate: '2026-09-14',
    bpm: 66,
    musicalKey: 'Cmaj',
    energy: 0.21,
    valence: 0.48,
    acousticness: 0.89,
    warmth: 0.94,
    loudnessLufs: -15.1,
    isHiddenGem: true,
    auroraA: 'rgba(200, 138, 91, 0.15)',
    auroraB: 'rgba(54, 78, 128, 0.18)',
    waveformPeaks: peaksMap['rain-on-old-glass'] || [],
    credits: [
      { role: 'Arrangement', name: 'Aarav & Quiet Tape' },
      { role: 'Field Texture', name: 'Filtered Rain Bed' },
    ],
    lyrics: [
      { startMs: 0, text: 'Baarish ki boondein · warm tungsten beyond the frame' },
      { startMs: 8500, text: 'Soft piano harmonics settle over distant street glow' },
      { startMs: 17000, text: 'Still tea beside an open notebook at midnight' },
      { startMs: 25500, text: 'Only rain lingers after the final chord dissolves' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-09-14T00:00:00.000Z',
  },
  {
    id: 'silk-harmonics',
    title: 'Silk Harmonics',
    artist: 'Noor Solis',
    album: 'Chamber Air',
    sourceType: 'direct',
    audioUrl: '/audio/silk_harmonics.wav',
    coverUrl: '/assets/aurora_space.jpg',
    durationMs: 34000,
    genre: 'Neo-Classical',
    mood: 'Calm',
    language: 'Instrumental',
    releaseDate: '2026-10-03',
    bpm: 96,
    musicalKey: 'Em',
    energy: 0.62,
    valence: 0.64,
    acousticness: 0.61,
    warmth: 0.72,
    loudnessLufs: -13.5,
    isHiddenGem: false,
    auroraA: 'rgba(46, 138, 139, 0.20)',
    auroraB: 'rgba(178, 58, 72, 0.14)',
    waveformPeaks: peaksMap['silk-harmonics'] || [],
    credits: [
      { role: 'Composer', name: 'Noor Solis' },
      { role: 'Mix', name: 'Chamber Stereo Field' },
    ],
    lyrics: [
      { startMs: 0, text: 'Thin silk ribbons suspend across an empty hall' },
      { startMs: 8500, text: 'Arpeggiated bells rise in crisp stereo arcs' },
      { startMs: 17000, text: 'Mid-tempo pulse lifts into calm kinetic focus' },
      { startMs: 25500, text: 'Harmonic tail clears gently into open air' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-10-03T00:00:00.000Z',
  },
  {
    id: 'travertine-morning',
    title: 'Travertine Morning',
    artist: 'Kavi & Stone',
    album: 'Early Light Sketches',
    sourceType: 'direct',
    audioUrl: '/audio/travertine_morning.wav',
    coverUrl: '/assets/dawn_acoustic.jpg',
    durationMs: 34000,
    genre: 'Acoustic',
    mood: 'Warm',
    language: 'Instrumental',
    releaseDate: '2026-11-29',
    bpm: 78,
    musicalKey: 'Amaj',
    energy: 0.36,
    valence: 0.78,
    acousticness: 0.92,
    warmth: 0.91,
    loudnessLufs: -14.6,
    isHiddenGem: true,
    auroraA: 'rgba(200, 138, 91, 0.19)',
    auroraB: 'rgba(130, 118, 98, 0.14)',
    waveformPeaks: peaksMap['travertine-morning'] || [],
    credits: [
      { role: 'Keys & Concept', name: 'Kavi & Stone' },
      { role: 'Room Tone', name: 'Curved Limestone Hall' },
    ],
    lyrics: [
      { startMs: 0, text: 'Subah ki pehli kiran · shadows retreat across curved stone' },
      { startMs: 8500, text: 'Open walnut piano chords breathe without hurry' },
      { startMs: 17000, text: 'Bright fifths carry warm coffee-hour clarity' },
      { startMs: 25500, text: 'Gentle stillness holds before the day begins' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-11-29T00:00:00.000Z',
  },
  {
    id: 'monsoon-horizon',
    title: 'Monsoon Horizon',
    artist: 'Basalt Choir',
    album: 'Coastal Frequencies',
    sourceType: 'direct',
    audioUrl: '/audio/monsoon_horizon.wav',
    coverUrl: '/assets/monsoon_nights.jpg',
    durationMs: 34000,
    genre: 'Cinematic',
    mood: 'Melancholic',
    language: 'Instrumental',
    releaseDate: '2026-12-06',
    bpm: 104,
    musicalKey: 'Gm',
    energy: 0.72,
    valence: 0.31,
    acousticness: 0.44,
    warmth: 0.68,
    loudnessLufs: -12.9,
    isHiddenGem: false,
    auroraA: 'rgba(46, 138, 139, 0.21)',
    auroraB: 'rgba(178, 58, 72, 0.16)',
    waveformPeaks: peaksMap['monsoon-horizon'] || [],
    credits: [
      { role: 'Sound Design', name: 'Basalt Choir' },
      { role: 'Percussion', name: 'Low Sub Pulse' },
    ],
    lyrics: [
      { startMs: 0, text: 'Deep ocean mist gathers along dark volcanic coast' },
      { startMs: 8500, text: '104 BPM horizon pulse builds quiet momentum' },
      { startMs: 17000, text: 'Distant crimson dusk lingers beneath storm cloud' },
      { startMs: 25500, text: 'Tide falls back into cool twilight calm' },
    ],
    licenseType: 'original_owned',
    attribution: 'Original composition synthesized for SONORA · Full DSP enabled',
    allowOfflineDownload: true,
    allowPublicRoom: true,
    status: 'published',
    addedBy: 'system',
    createdAt: '2026-12-06T00:00:00.000Z',
  },
];

export const CURATED_COLLECTIONS: SonicCollection[] = [
  {
    id: 'col-after-rain',
    ownerId: 'system',
    ownerName: 'SONORA Editorial',
    title: 'After the Monsoon Glass',
    subtitle: 'Quiet rain textures, late-night warmth, and slow piano reflections.',
    storyMarkdown:
      'Built for the hour right after heavy rain stops — when every street lamp reflects twice, the room cools down, and nothing asks for your rush.',
    themeType: 'season',
    seasonTag: 'Monsoon · 2026',
    coverUrl: '/assets/rain_collection.jpg',
    accentHex: '#C88A5B',
    visibility: 'public',
    items: [
      { id: 'c1', type: 'chapter', title: 'Chapter I · The Window', text: 'Settle in as filtered rain fades into Cmaj chords.' },
      { id: 'c2', type: 'track', trackId: 'rain-on-old-glass' },
      { id: 'c3', type: 'track', trackId: 'nocturne-in-obsidian' },
      { id: 'c4', type: 'chapter', title: 'Chapter II · Horizon', text: 'Shift outward toward salt air and deeper pulse.' },
      { id: 'c5', type: 'track', trackId: 'monsoon-horizon' },
    ],
    createdAt: '2026-12-01T00:00:00.000Z',
  },
  {
    id: 'col-quiet-architecture',
    ownerId: 'system',
    ownerName: 'SONORA Editorial',
    title: 'Quiet Architecture',
    subtitle: 'Minimal acoustic resonance and sunlit studio spaces for deep focus.',
    storyMarkdown:
      'Three sonic studies recorded with generous headroom — ideal for writing, reading, sketching, or opening your morning calmly.',
    themeType: 'mood',
    seasonTag: 'Focus Capsule',
    coverUrl: '/assets/dawn_acoustic.jpg',
    accentHex: '#2E8A8B',
    visibility: 'public',
    items: [
      { id: 'q1', type: 'track', trackId: 'travertine-morning' },
      { id: 'q2', type: 'note', text: 'Tip: Enable 4-second Crossfade on direct studio tracks for one seamless room tone.' },
      { id: 'q3', type: 'track', trackId: 'silk-harmonics' },
      { id: 'q4', type: 'track', trackId: 'eclipse-over-glass' },
    ],
    createdAt: '2026-12-05T00:00:00.000Z',
  },
];

export const GENRE_CONSTELLATION = [
  { name: 'Ambient', x: 24, y: 30, color: '#2E8A8B', desc: 'Spacious textural soundscapes' },
  { name: 'Lo-Fi', x: 34, y: 62, color: '#C88A5B', desc: 'Warm nostalgic grain & rain' },
  { name: 'Electronic', x: 64, y: 26, color: '#9D8BF5', desc: 'Pulse, sub-bass & glass synths' },
  { name: 'Neo-Classical', x: 52, y: 50, color: '#F4F0E8', desc: 'Chamber harmonics & motion' },
  { name: 'Acoustic', x: 22, y: 76, color: '#D4B483', desc: 'Organic morning stillness' },
  { name: 'Cinematic', x: 76, y: 64, color: '#B23A48', desc: 'Wide horizon & dramatic arcs' },
  { name: 'YouTube Discovery', x: 72, y: 40, color: '#E07A85', desc: 'Your imported official YouTube tracks' },
];

export const MOOD_OPTIONS = ['Nocturnal', 'Rainy', 'Calm', 'Warm', 'Hypnotic', 'Melancholic'];

export function formatTimeMs(ms: number): string {
  if (!Number.isFinite(ms) || ms < 0) return '0:00';
  const totalSec = Math.floor(ms / 1000);
  const m = Math.floor(totalSec / 60);
  const s = totalSec % 60;
  return `${m}:${String(s).padStart(2, '0')}`;
}

export function extractYouTubeIdClient(input: string): string | null {
  const raw = input.trim();
  if (/^[A-Za-z0-9_-]{11}$/.test(raw)) return raw;
  try {
    const u = new URL(raw.startsWith('http') ? raw : `https://${raw}`);
    const host = u.hostname.replace(/^www\./, '').replace(/^m\./, '');
    if (host === 'youtu.be') {
      const seg = u.pathname.split('/').filter(Boolean)[0];
      return seg && /^[A-Za-z0-9_-]{11}$/.test(seg) ? seg : null;
    }
    if (host === 'youtube.com' || host === 'music.youtube.com' || host === 'youtube-nocookie.com') {
      const v = u.searchParams.get('v');
      if (v && /^[A-Za-z0-9_-]{11}$/.test(v)) return v;
      const parts = u.pathname.split('/').filter(Boolean);
      if ((parts[0] === 'embed' || parts[0] === 'shorts' || parts[0] === 'live') && parts[1] && /^[A-Za-z0-9_-]{11}$/.test(parts[1])) {
        return parts[1];
      }
    }
  } catch {
    return null;
  }
  return null;
}

export function getGreetingContext(): { greeting: string; windowLabel: string; suggestion: string } {
  const hr = new Date().getHours();
  if (hr < 6) return { greeting: 'After Hours', windowLabel: 'Deep Nocturne', suggestion: 'Quiet ambient textures for the silent stretch.' };
  if (hr < 12) return { greeting: 'Morning Light', windowLabel: 'First Hours', suggestion: 'Warm acoustic sketches and unhurried clarity.' };
  if (hr < 17) return { greeting: 'Midday Orbit', windowLabel: 'Focus Arc', suggestion: 'Balanced harmonic pulses to hold attention.' };
  if (hr < 21) return { greeting: 'Dusk Horizon', windowLabel: 'Golden Drift', suggestion: 'Twilight textures bridging work into rest.' };
  return { greeting: 'Nocturne Hours', windowLabel: 'Late Listening', suggestion: 'Muted crimson glow, warm pads, and open space.' };
}

export function rankRecommendations(
  tracks: Track[],
  history: HistoryEntry[],
  likedIds: Set<string>,
  seedMood?: string
): Track[] {
  const genreCounts = new Map<string, number>();
  const moodCounts = new Map<string, number>();
  const artistCounts = new Map<string, number>();
  const skippedIds = new Set<string>();

  for (const h of history) {
    genreCounts.set(h.genre, (genreCounts.get(h.genre) || 0) + (h.wasSkipped ? 0.2 : 1));
    moodCounts.set(h.mood, (moodCounts.get(h.mood) || 0) + (h.wasSkipped ? 0.2 : 1));
    artistCounts.set(h.artist, (artistCounts.get(h.artist) || 0) + 1);
    if (h.wasSkipped) skippedIds.add(h.trackId);
  }

  const maxG = Math.max(1, ...genreCounts.values());
  const maxM = Math.max(1, ...moodCounts.values());

  const scored = tracks.map((t) => {
    const gScore = (genreCounts.get(t.genre) || 0) / maxG;
    const mScore = (moodCounts.get(t.mood) || 0) / maxM;
    const likedBonus = likedIds.has(t.id) ? 0.22 : 0;
    const hiddenBonus = t.isHiddenGem ? 0.16 : 0;
    const skipPenalty = skippedIds.has(t.id) ? 0.25 : 0;
    const seedBonus = seedMood && t.mood.toLowerCase() === seedMood.toLowerCase() ? 0.55 : 0;
    const repeatPenalty = Math.min(0.18, ((artistCounts.get(t.artist) || 0) * 0.04));

    const score = 0.25 + gScore * 0.26 + mScore * 0.22 + likedBonus + hiddenBonus + seedBonus - skipPenalty - repeatPenalty;
    let reason = 'Curated sonic fit for your current listening window';
    if (seedBonus > 0) reason = `Direct match for ${t.mood.toLowerCase()} mood`;
    else if (likedBonus > 0) reason = 'From your liked constellation';
    else if (gScore > 0.5) reason = `High affinity in ${t.genre}`;
    else if (t.isHiddenGem) reason = 'Hidden gem discovery boost';
    else if (t.sourceType === 'youtube_embed') reason = 'From your official YouTube collection';

    return { track: { ...t, reason }, score };
  });

  scored.sort((a, b) => b.score - a.score);

  // Anti-fatigue diversity pass: avoid consecutive same artist when possible
  const result: Track[] = [];
  const remaining = [...scored];
  while (remaining.length > 0) {
    const prevArtist = result[result.length - 1]?.artist;
    const pickIdx = remaining.findIndex((item) => item.track.artist !== prevArtist);
    const chosen = remaining.splice(pickIdx >= 0 ? pickIdx : 0, 1)[0];
    result.push(chosen.track);
  }
  return result;
}

export function computeSoundDna(history: HistoryEntry[], tracks: Track[]): SoundDnaSummary {
  const byId = new Map(tracks.map((t) => [t.id, t]));
  const genreMap = new Map<string, number>();
  const moodMap = new Map<string, number>();
  const artistMap = new Map<string, number>();
  const hours = new Array(24).fill(0);

  let energySum = 0;
  let valenceSum = 0;
  let acousticSum = 0;
  let warmthSum = 0;
  let featureCount = 0;
  let nocturnal = 0;
  let totalMs = 0;
  const uniqueTracks = new Set<string>();

  for (const h of history) {
    uniqueTracks.add(h.trackId);
    totalMs += Math.max(0, h.msPlayed || 0);
    genreMap.set(h.genre || 'Ambient', (genreMap.get(h.genre || 'Ambient') || 0) + 1);
    moodMap.set(h.mood || 'Calm', (moodMap.get(h.mood || 'Calm') || 0) + 1);
    artistMap.set(h.artist || 'Unknown', (artistMap.get(h.artist || 'Unknown') || 0) + 1);
    const hr = new Date(h.playedAt).getHours();
    if (!Number.isNaN(hr)) {
      hours[hr] += 1;
      if (hr >= 21 || hr < 5) nocturnal += 1;
    }
    const track = byId.get(h.trackId);
    if (track) {
      energySum += track.energy;
      valenceSum += track.valence;
      acousticSum += track.acousticness;
      warmthSum += track.warmth;
      featureCount += 1;
    }
  }

  const total = Math.max(1, history.length);
  const avgEnergy = featureCount ? energySum / featureCount : 0.42;
  const avgValence = featureCount ? valenceSum / featureCount : 0.48;
  const avgAcousticness = featureCount ? acousticSum / featureCount : 0.65;
  const avgWarmth = featureCount ? warmthSum / featureCount : 0.80;
  const discoveryIndex = history.length ? Math.min(1, uniqueTracks.size / Math.max(1, history.length * 0.85)) : 0.64;
  const nocturnalRatio = history.length ? nocturnal / history.length : 0.4;

  let archetype = 'Quiet Cartographer';
  let archetypeSubtitle = 'Balanced curiosity across warm acoustic textures and calm spaces.';
  if (history.length === 0) {
    archetype = 'Fresh Orbit';
    archetypeSubtitle = 'Play a few tracks to calibrate your evolving music identity.';
  } else if (nocturnalRatio > 0.55) {
    archetype = 'Nocturne Architect';
    archetypeSubtitle = 'Gravitates toward after-hours atmosphere, low shimmer, and contemplative pacing.';
  } else if (avgEnergy > 0.58) {
    archetype = 'Kinetic Horizon';
    archetypeSubtitle = 'Prefers forward pulse, sculpted basslines, and vivid cinematic motion.';
  } else if (avgAcousticness > 0.72) {
    archetype = 'Analog Naturalist';
    archetypeSubtitle = 'Drawn to organic room tone, felt keys, rain textures, and unhurried warmth.';
  }

  const genres = [...genreMap.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 6)
    .map(([name, count]) => ({ name, count, pct: Math.round((count / total) * 100) }));

  const moods = [...moodMap.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 6)
    .map(([name, count]) => ({ name, count, pct: Math.round((count / total) * 100) }));

  const topArtists = [...artistMap.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 5)
    .map(([name, count]) => ({ name, count }));

  return {
    archetype,
    archetypeSubtitle,
    totalPlays: history.length,
    totalMinutes: Math.max(history.length > 0 ? 1 : 0, Math.round(totalMs / 60000)),
    avgEnergy: Number(avgEnergy.toFixed(2)),
    avgValence: Number(avgValence.toFixed(2)),
    avgAcousticness: Number(avgAcousticness.toFixed(2)),
    avgWarmth: Number(avgWarmth.toFixed(2)),
    discoveryIndex: Number(discoveryIndex.toFixed(2)),
    nocturnalRatio: Number(nocturnalRatio.toFixed(2)),
    genres,
    moods,
    topArtists,
    hours,
  };
}

export function searchCatalogFuzzy(tracks: Track[], rawQuery: string): Track[] {
  const q = rawQuery.trim().toLowerCase();
  if (!q) return tracks;

  // Natural-language filter extraction
  const wantRain = /rain|baarish|monsoon/.test(q);
  const wantNight = /night|raat|dark|midnight/.test(q);
  const wantCalm = /calm|focus|study|shaanti|sleep|ambient/.test(q);
  const tokens = q.split(/\s+/).filter((w) => w.length >= 2);

  return tracks
    .map((t) => {
      const hay = `${t.title} ${t.artist} ${t.album} ${t.genre} ${t.mood} ${t.language} ${(t.lyrics || []).map((l) => l.text).join(' ')}`.toLowerCase();
      let score = 0;
      if (hay.includes(q)) score += 10;
      for (const tok of tokens) {
        if (hay.includes(tok)) score += 3;
        else if (tok.length >= 4 && hay.includes(tok.slice(0, tok.length - 1))) score += 1.5; // typo tolerance
      }
      if (wantRain && (t.mood === 'Rainy' || hay.includes('rain') || hay.includes('monsoon'))) score += 4;
      if (wantNight && (t.mood === 'Nocturnal' || hay.includes('nocturne') || t.energy < 0.45)) score += 3;
      if (wantCalm && (t.mood === 'Calm' || t.energy <= 0.55)) score += 3;
      return { t, score };
    })
    .filter((x) => x.score > 0)
    .sort((a, b) => b.score - a.score)
    .map((x) => x.t);
}
