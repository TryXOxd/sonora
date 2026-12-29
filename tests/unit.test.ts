import assert from 'node:assert/strict';
import test from 'node:test';
import {
  computeSoundDna,
  extractYouTubeIdClient,
  formatTimeMs,
  rankRecommendations,
  searchCatalogFuzzy,
  STUDIO_TRACKS,
} from '../src/lib/catalog';
import type { HistoryEntry } from '../src/types/sonora';

test('extractYouTubeIdClient parses watch, youtu.be, music.youtube, embed, shorts, and rejects junk', () => {
  assert.equal(extractYouTubeIdClient('dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
  assert.equal(extractYouTubeIdClient('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=42'), 'dQw4w9WgXcQ');
  assert.equal(extractYouTubeIdClient('https://youtu.be/dQw4w9WgXcQ?si=abc'), 'dQw4w9WgXcQ');
  assert.equal(extractYouTubeIdClient('https://music.youtube.com/watch?v=dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
  assert.equal(extractYouTubeIdClient('https://www.youtube.com/shorts/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
  assert.equal(extractYouTubeIdClient('https://example.com/not-youtube'), null);
  assert.equal(extractYouTubeIdClient('short'), null);
});

test('formatTimeMs formats non-negative durations cleanly', () => {
  assert.equal(formatTimeMs(0), '0:00');
  assert.equal(formatTimeMs(34000), '0:34');
  assert.equal(formatTimeMs(215000), '3:35');
  assert.equal(formatTimeMs(-500), '0:00');
});

test('rankRecommendations includes explainable reason and avoids duplicate adjacent artists', () => {
  const ranked = rankRecommendations(STUDIO_TRACKS, [], new Set(['nocturne-in-obsidian']), 'Nocturnal');
  assert.equal(ranked.length, STUDIO_TRACKS.length);
  assert.ok(ranked[0].reason && ranked[0].reason.length > 0);
  assert.equal(ranked[0].id, 'nocturne-in-obsidian');
  for (let i = 1; i < ranked.length; i++) {
    assert.notEqual(ranked[i].artist, ranked[i - 1].artist);
  }
});

test('searchCatalogFuzzy supports typo tolerance and natural-language Hindi/English intent', () => {
  const rainy = searchCatalogFuzzy(STUDIO_TRACKS, 'baarish');
  assert.ok(rainy.some((t) => t.id === 'rain-on-old-glass'));
  const typo = searchCatalogFuzzy(STUDIO_TRACKS, 'nocturn');
  assert.ok(typo.some((t) => t.id === 'nocturne-in-obsidian'));
  const morning = searchCatalogFuzzy(STUDIO_TRACKS, 'subah');
  assert.ok(morning.some((t) => t.id === 'travertine-morning'));
});

test('computeSoundDna calculates archetypes strictly from musical history metrics', () => {
  const sample: HistoryEntry[] = [
    {
      id: 'h1',
      ownerId: 'u1',
      trackId: 'nocturne-in-obsidian',
      trackTitle: 'Nocturne in Obsidian',
      artist: 'SONORA Acoustic Ensemble',
      genre: 'Ambient',
      mood: 'Nocturnal',
      msPlayed: 34000,
      durationMs: 34000,
      wasSkipped: false,
      sourceContext: 'home',
      playedAt: '2026-12-28T23:30:00.000Z',
    },
    {
      id: 'h2',
      ownerId: 'u1',
      trackId: 'rain-on-old-glass',
      trackTitle: 'Rain on Old Glass',
      artist: 'Aarav & Quiet Tape',
      genre: 'Lo-Fi',
      mood: 'Rainy',
      msPlayed: 32000,
      durationMs: 34000,
      wasSkipped: false,
      sourceContext: 'home',
      playedAt: '2026-12-28T23:45:00.000Z',
    },
  ];
  const dna = computeSoundDna(sample, STUDIO_TRACKS);
  assert.equal(dna.totalPlays, 2);
  assert.ok(dna.genres.length === 2);
  assert.ok(dna.nocturnalRatio >= 0.5);
  assert.equal(dna.archetype, 'Nocturne Architect');
});
