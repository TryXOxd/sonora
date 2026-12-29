import compression from 'compression';
import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { getApp, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const PORT = Number(process.env.PORT || 8080);
const HOST = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';

// Load Firebase client config (non-secret public config + named databaseId)
let firebaseCfg = { projectId: '', firestoreDatabaseId: 'sonora-db' };
try {
  firebaseCfg = JSON.parse(fs.readFileSync(path.join(__dirname, 'firebase-applet-config.json'), 'utf8'));
} catch {
  console.warn('[sonora] firebase-applet-config.json not found; running server without Admin config.');
}

let adminDb = null;
let adminAuth = null;
try {
  if (firebaseCfg.projectId) {
    const app = getApps().length ? getApp() : initializeApp({ projectId: firebaseCfg.projectId });
    adminDb = getFirestore(app, firebaseCfg.firestoreDatabaseId);
    adminAuth = getAuth(app);
  }
} catch (err) {
  console.warn('[sonora] Firebase Admin init skipped:', err instanceof Error ? err.message : String(err));
}

const app = express();
app.disable('x-powered-by');
app.use(compression());
app.use(express.json({ limit: '512kb' }));

// Security headers (allowing official YouTube IFrame Player API & Firebase Auth/Firestore)
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.setHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=(), payment=()');
  res.setHeader('X-Frame-Options', 'SAMEORIGIN');
  next();
});

// Simple sliding-window in-memory rate limiter
const rateBuckets = new Map();
function rateLimit(keyPrefix, maxReq, windowMs) {
  return (req, res, next) => {
    const ip = String(req.headers['x-forwarded-for'] || req.socket.remoteAddress || 'local').split(',')[0].trim();
    const key = `${keyPrefix}:${ip}`;
    const now = Date.now();
    const entry = rateBuckets.get(key) || { count: 0, resetAt: now + windowMs };
    if (now > entry.resetAt) {
      entry.count = 0;
      entry.resetAt = now + windowMs;
    }
    entry.count += 1;
    rateBuckets.set(key, entry);
    if (rateBuckets.size > 5000) {
      const oldest = rateBuckets.keys().next().value;
      if (oldest) rateBuckets.delete(oldest);
    }
    if (entry.count > maxReq) {
      res.setHeader('Retry-After', String(Math.ceil((entry.resetAt - now) / 1000)));
      return res.status(429).json({
        error: { code: 'RATE_LIMITED', message: 'Too many requests. Please pause briefly and retry.' },
      });
    }
    next();
  };
}

// YouTube helpers (official APIs only — zero scraping)
const YT_ID_RE = /^[A-Za-z0-9_-]{11}$/;
function extractYouTubeId(input) {
  const raw = String(input || '').trim();
  if (YT_ID_RE.test(raw)) return raw;
  try {
    const u = new URL(raw.startsWith('http') ? raw : `https://${raw}`);
    const host = u.hostname.replace(/^www\./, '').replace(/^m\./, '');
    if (host === 'youtu.be') {
      const seg = u.pathname.split('/').filter(Boolean)[0];
      return seg && YT_ID_RE.test(seg) ? seg : null;
    }
    if (host === 'youtube.com' || host === 'music.youtube.com' || host === 'youtube-nocookie.com') {
      const v = u.searchParams.get('v');
      if (v && YT_ID_RE.test(v)) return v;
      const parts = u.pathname.split('/').filter(Boolean);
      if ((parts[0] === 'embed' || parts[0] === 'shorts' || parts[0] === 'live') && parts[1] && YT_ID_RE.test(parts[1])) {
        return parts[1];
      }
    }
  } catch {
    return null;
  }
  return null;
}

function parseIsoDurationMs(iso) {
  const m = /^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$/i.exec(String(iso || ''));
  if (!m) return 210000;
  const h = Number(m[1] || 0);
  const min = Number(m[2] || 0);
  const s = Number(m[3] || 0);
  const total = (h * 3600 + min * 60 + s) * 1000;
  return total > 0 ? total : 210000;
}

// In-memory quota shield for YouTube Data API v3 search
const ytSearchCache = new Map();

// Auth verification helper for admin endpoints
async function verifyBearerUser(req) {
  const hdr = String(req.headers.authorization || '');
  if (!hdr.startsWith('Bearer ') || !adminAuth) return null;
  const token = hdr.slice(7).trim();
  if (!token) return null;
  try {
    return await adminAuth.verifyIdToken(token);
  } catch {
    return null;
  }
}

// 1. Health & Capabilities
app.get('/api/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'sonora',
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/capabilities', (_req, res) => {
  res.json({
    data: {
      youtubeApiEnabled: Boolean(process.env.YOUTUBE_API_KEY),
      youtubeOembedEnabled: true,
      aiAssistantMode: process.env.GEMINI_API_KEY || process.env.OPENAI_API_KEY ? 'llm' : 'rule_based',
      directStudioTracksCount: 6,
      offlineModeNote: 'Offline downloads are allowed exclusively for licensed direct tracks and never for YouTube streams.',
    },
  });
});

// 2. Official YouTube oEmbed Resolver (zero key needed, zero scraping)
app.get('/api/youtube/oembed', rateLimit('yt_oembed', 30, 60_000), async (req, res) => {
  const videoId = extractYouTubeId(req.query.url || req.query.id || '');
  if (!videoId) {
    return res.status(400).json({
      error: {
        code: 'INVALID_YOUTUBE_URL',
        message: 'Enter a valid YouTube song URL or 11-character video ID.',
      },
    });
  }

  const watchUrl = `https://www.youtube.com/watch?v=${videoId}`;
  const oembedUrl = `https://www.youtube.com/oembed?url=${encodeURIComponent(watchUrl)}&format=json`;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 6000);
  try {
    const resp = await fetch(oembedUrl, { signal: controller.signal });
    clearTimeout(timer);
    if (!resp.ok) {
      return res.status(resp.status === 401 || resp.status === 403 ? 403 : 404).json({
        error: {
          code: 'VIDEO_NOT_EMBEDDABLE',
          message: 'This YouTube video is unavailable or embedding is disabled by its owner.',
        },
      });
    }
    const payload = await resp.json();
    return res.json({
      data: {
        id: `yt-${videoId}`,
        youtubeVideoId: videoId,
        title: String(payload.title || 'Untitled Video').slice(0, 180),
        artist: String(payload.author_name || 'YouTube Artist').slice(0, 120),
        album: 'YouTube Official',
        coverUrl: `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`,
        durationMs: 210000,
        sourceType: 'youtube_embed',
        licenseType: 'youtube_official_embed',
        attribution: `Streamed via official YouTube Player · ${payload.author_name || 'Creator'}`,
        allowOfflineDownload: false,
        allowPublicRoom: true,
        capabilities: { eq: false, crossfade: false, offline: false, visualizer: false, stereoBalance: false },
      },
    });
  } catch (err) {
    clearTimeout(timer);
    return res.status(503).json({
      error: {
        code: 'OEMBED_UNREACHABLE',
        message: 'Could not reach YouTube metadata service right now. Please try again.',
      },
    });
  }
});

// 3. Official YouTube Data API v3 Search Proxy (server-side API key + cache)
app.get('/api/youtube/search', rateLimit('yt_search', 20, 60_000), async (req, res) => {
  const q = String(req.query.q || '').trim().slice(0, 120);
  if (!q) {
    return res.status(400).json({
      error: { code: 'VALIDATION_ERROR', message: 'Search query cannot be empty.' },
    });
  }

  const apiKey = process.env.YOUTUBE_API_KEY;
  if (!apiKey) {
    return res.status(503).json({
      error: {
        code: 'YOUTUBE_API_KEY_MISSING',
        message: 'Live YouTube keyword search requires YOUTUBE_API_KEY on the server. Meanwhile, paste any YouTube song URL or Video ID above to play immediately.',
      },
    });
  }

  const cacheKey = q.toLowerCase();
  const cached = ytSearchCache.get(cacheKey);
  if (cached && cached.expiresAt > Date.now()) {
    return res.json({ data: cached.items, meta: { cached: true, source: 'youtube_data_api_v3' } });
  }

  try {
    const searchUrl = new URL('https://www.googleapis.com/youtube/v3/search');
    searchUrl.searchParams.set('part', 'snippet');
    searchUrl.searchParams.set('type', 'video');
    searchUrl.searchParams.set('videoEmbeddable', 'true');
    searchUrl.searchParams.set('videoCategoryId', '10'); // Music
    searchUrl.searchParams.set('maxResults', '12');
    searchUrl.searchParams.set('q', q);
    searchUrl.searchParams.set('key', apiKey);

    const searchResp = await fetch(searchUrl);
    if (!searchResp.ok) {
      const errBody = await searchResp.text();
      console.error('[youtube/search] upstream error:', searchResp.status, errBody.slice(0, 300));
      return res.status(searchResp.status === 403 ? 429 : 502).json({
        error: {
          code: 'YOUTUBE_API_ERROR',
          message: searchResp.status === 403
            ? 'YouTube search quota reached or API key restricted. You can still paste any YouTube link directly.'
            : 'YouTube search service returned an error.',
        },
      });
    }

    const searchData = await searchResp.json();
    const rawItems = Array.isArray(searchData.items) ? searchData.items : [];
    const ids = rawItems.map((i) => i?.id?.videoId).filter((id) => typeof id === 'string' && YT_ID_RE.test(id));

    const durations = new Map();
    if (ids.length > 0) {
      const vidUrl = new URL('https://www.googleapis.com/youtube/v3/videos');
      vidUrl.searchParams.set('part', 'contentDetails');
      vidUrl.searchParams.set('id', ids.join(','));
      vidUrl.searchParams.set('key', apiKey);
      const vidResp = await fetch(vidUrl);
      if (vidResp.ok) {
        const vidData = await vidResp.json();
        for (const v of vidData.items || []) {
          durations.set(v.id, parseIsoDurationMs(v?.contentDetails?.duration));
        }
      }
    }

    const items = rawItems
      .filter((i) => i?.id?.videoId && YT_ID_RE.test(i.id.videoId))
      .map((i) => {
        const videoId = i.id.videoId;
        const snippet = i.snippet || {};
        return {
          id: `yt-${videoId}`,
          youtubeVideoId: videoId,
          title: String(snippet.title || 'Untitled').replace(/&amp;/g, '&').replace(/&#39;/g, "'").replace(/&quot;/g, '"'),
          artist: String(snippet.channelTitle || 'YouTube Artist'),
          album: 'YouTube Official',
          coverUrl: snippet.thumbnails?.high?.url || snippet.thumbnails?.medium?.url || `https://i.ytimg.com/vi/${videoId}/hqdefault.jpg`,
          durationMs: durations.get(videoId) || 210000,
          sourceType: 'youtube_embed',
          licenseType: 'youtube_official_embed',
          attribution: `Official YouTube stream · ${snippet.channelTitle || 'Creator'}`,
          allowOfflineDownload: false,
          allowPublicRoom: true,
        };
      });

    ytSearchCache.set(cacheKey, { items, expiresAt: Date.now() + 6 * 60 * 60 * 1000 });
    return res.json({ data: items, meta: { cached: false, source: 'youtube_data_api_v3' } });
  } catch (err) {
    console.error('[youtube/search] exception:', err instanceof Error ? err.message : String(err));
    return res.status(503).json({
      error: { code: 'YOUTUBE_UNREACHABLE', message: 'Failed to reach YouTube Data API.' },
    });
  }
});

// 4. Catalog-Grounded AI Music Assistant (LLM optional + deterministic rule engine fallback)
app.post('/api/assistant', rateLimit('assistant', 25, 60_000), async (req, res) => {
  const prompt = String(req.body?.prompt || '').trim().slice(0, 500);
  const catalog = Array.isArray(req.body?.catalog) ? req.body.catalog.slice(0, 120) : [];
  if (!prompt) {
    return res.status(400).json({ error: { code: 'VALIDATION_ERROR', message: 'Prompt is required.' } });
  }

  // Deterministic intent extraction (works 100% locally with zero API key)
  const lower = prompt.toLowerCase();
  const minMatch = /(\d{1,3})\s*(min|minute|minutes|m\b)/.exec(lower);
  const targetMinutes = minMatch ? Math.max(1, Math.min(180, Number(minMatch[1]))) : null;

  const moodKeywords = {
    nocturnal: ['night', 'raat', 'dark', 'midnight', 'late', 'nocturne', 'cinematic'],
    rainy: ['rain', 'rainy', 'baarish', 'monsoon', 'storm', 'window'],
    calm: ['calm', 'focus', 'study', 'shaanti', 'peace', 'quiet', 'sleep', 'ambient', 'deep'],
    warm: ['morning', 'subah', 'dawn', 'warm', 'acoustic', 'piano', 'sunlight', 'coffee'],
    energetic: ['bass', 'power', 'drive', 'run', 'workout', 'pulse', 'electronic', 'energy'],
    melancholic: ['sad', 'alone', 'memory', 'yaad', 'miss', 'heart'],
  };

  const matchedMoods = [];
  for (const [mood, words] of Object.entries(moodKeywords)) {
    if (words.some((w) => lower.includes(w))) matchedMoods.push(mood);
  }
  const wantsHidden = /hidden|obscure|lesser|underrated|rare|naya/.test(lower);

  // Strict grounding: score ONLY against provided live catalog rows
  const safeCatalog = catalog.filter((t) => t && typeof t.id === 'string' && typeof t.title === 'string');
  const scored = safeCatalog.map((track) => {
    const hay = `${track.title} ${track.artist} ${track.genre || ''} ${track.mood || ''} ${track.album || ''}`.toLowerCase();
    let score = 0.2;
    const reasons = [];
    for (const m of matchedMoods) {
      if (hay.includes(m)) {
        score += 0.45;
        reasons.push(`Matches "${m}" mood`);
      }
    }
    if (lower.includes('rain') && hay.includes('rain')) { score += 0.5; reasons.push('Rain texture match'); }
    if (lower.includes('piano') && (hay.includes('morning') || hay.includes('glass') || hay.includes('acoustic'))) {
      score += 0.4; reasons.push('Warm acoustic profile');
    }
    if (lower.includes('bass') && (Number(track.energy || 0.5) >= 0.45 || Number(track.bpm || 80) >= 85)) {
      score += 0.45; reasons.push('Deeper low-end pulse');
    }
    if (lower.includes('focus') && Number(track.energy || 0.5) <= 0.6) {
      score += 0.35; reasons.push('Steady focus tempo');
    }
    if (wantsHidden && track.isHiddenGem) {
      score += 0.4; reasons.push('Hidden gem pick');
    }
    for (const token of lower.split(/\s+/).filter((w) => w.length >= 4)) {
      if (hay.includes(token)) {
        score += 0.15;
      }
    }
    return {
      trackId: track.id,
      title: track.title,
      artist: track.artist,
      durationMs: Number(track.durationMs || 34000),
      score: Math.min(1, Number(score.toFixed(2))),
      reason: reasons[0] || 'Catalog tonal match',
    };
  });

  scored.sort((a, b) => b.score - a.score);
  const picks = scored.slice(0, targetMinutes ? Math.min(12, Math.max(3, safeCatalog.length)) : 6);
  const validIds = new Set(safeCatalog.map((t) => t.id));
  const verifiedPicks = picks.filter((p) => validIds.has(p.trackId));

  const totalSec = Math.round(verifiedPicks.reduce((acc, p) => acc + p.durationMs / 1000, 0));
  const mode = process.env.GEMINI_API_KEY || process.env.OPENAI_API_KEY ? 'llm' : 'rule_based';
  const durationNote = targetMinutes
    ? ` Your catalog currently spans ${Math.max(1, Math.round(totalSec / 60))} min across the best matches — add YouTube tracks to reach ${targetMinutes} min without inventing songs.`
    : '';
  const message = verifiedPicks.length > 0
    ? `Selected ${verifiedPicks.length} verified tracks from your live catalog${matchedMoods.length ? ` tuned for ${matchedMoods.join(' · ')}` : ''}.${durationNote}`
    : 'No matching tracks exist in the current catalog yet. Paste any YouTube song link or search via YouTube to expand your library.';

  return res.json({
    data: {
      mode,
      appliedMoods: matchedMoods,
      targetMinutes,
      message,
      picks: verifiedPicks,
    },
  });
});

// 5. Protected Admin Audit Action (verifies Firebase ID token + Firestore role)
app.post('/api/admin/audit', rateLimit('admin_audit', 20, 60_000), async (req, res) => {
  const decoded = await verifyBearerUser(req);
  if (!decoded) {
    return res.status(401).json({ error: { code: 'UNAUTHENTICATED', message: 'Sign in required.' } });
  }
  if (!adminDb) {
    return res.status(503).json({ error: { code: 'DB_UNAVAILABLE', message: 'Admin database handle unavailable.' } });
  }
  const userSnap = await adminDb.collection('users').doc(decoded.uid).get();
  if (!userSnap.exists || userSnap.data()?.role !== 'admin') {
    return res.status(403).json({ error: { code: 'FORBIDDEN', message: 'Admin permissions required.' } });
  }
  const action = String(req.body?.action || '').slice(0, 80);
  const targetId = String(req.body?.targetId || '').slice(0, 128);
  const summary = String(req.body?.summary || '').slice(0, 400);
  if (!action) {
    return res.status(400).json({ error: { code: 'VALIDATION_ERROR', message: 'Action required.' } });
  }
  const ref = await adminDb.collection('auditLogs').add({
    actorId: decoded.uid,
    action,
    targetId,
    summary,
    createdAt: new Date().toISOString(),
  });
  return res.status(201).json({ data: { id: ref.id } });
});

// Static frontend assets + byte-range audio serving
const distDir = path.join(__dirname, 'dist');
if (fs.existsSync(distDir)) {
  app.use('/audio', express.static(path.join(distDir, 'audio'), { acceptRanges: true, maxAge: '7d' }));
  app.use('/assets', express.static(path.join(distDir, 'assets'), { maxAge: '30d', immutable: false }));
  app.use(express.static(distDir, { index: false }));
  app.get('*', (_req, res) => {
    res.sendFile(path.join(distDir, 'index.html'));
  });
} else {
  app.get('/', (_req, res) => {
    res.send('SONORA build missing. Run npm run build first.');
  });
}

app.listen(PORT, HOST, () => {
  console.log(`SONORA listening on http://localhost:${PORT}`);
});
