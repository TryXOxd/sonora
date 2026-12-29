import { EQ_FREQUENCIES } from '../lib/catalog';
import { usePlayerStore } from '../stores/usePlayerStore';
import type { SourceCapabilities, Track } from '../types/sonora';

type YTPlayerState = { data: number };
type YTPlayer = {
  loadVideoById: (args: { videoId: string; startSeconds?: number }) => void;
  playVideo: () => void;
  pauseVideo: () => void;
  stopVideo: () => void;
  seekTo: (seconds: number, allowSeekAhead?: boolean) => void;
  setVolume: (vol: number) => void;
  mute: () => void;
  unMute: () => void;
  setPlaybackRate: (rate: number) => void;
  getCurrentTime: () => number;
  getDuration: () => number;
  getPlayerState: () => number;
  destroy: () => void;
};

declare global {
  interface Window {
    YT?: {
      Player: new (
        el: HTMLElement | string,
        opts: {
          width?: string | number;
          height?: string | number;
          videoId?: string;
          playerVars?: Record<string, string | number>;
          events?: {
            onReady?: () => void;
            onStateChange?: (e: YTPlayerState) => void;
            onError?: (e: YTPlayerState) => void;
          };
        }
      ) => YTPlayer;
      PlayerState?: { ENDED: number; PLAYING: number; PAUSED: number; BUFFERING: number };
    };
    onYouTubeIframeAPIReady?: () => void;
    __SONORA_ENGINE__?: SonoraAudioEngine;
  }
}

const DIRECT_CAPS: SourceCapabilities = {
  eq: true,
  crossfade: true,
  offline: true,
  visualizer: true,
  stereoBalance: true,
  reason: 'Direct Studio Stream · Full Web Audio DSP active',
};

const DIRECT_NO_CORS_CAPS: SourceCapabilities = {
  eq: false,
  crossfade: false,
  offline: false,
  visualizer: false,
  stereoBalance: false,
  reason: 'Direct stream fallback · EQ & visualizer unavailable without CORS',
};

const YOUTUBE_CAPS: SourceCapabilities = {
  eq: false,
  crossfade: false,
  offline: false,
  visualizer: false,
  stereoBalance: false,
  reason: 'Official YouTube Player · Adaptive quality managed by YouTube (EQ, crossfade & offline unavailable)',
};

export interface EngineCallbacks {
  onHistoryEvent?: (track: Track, msPlayed: number, durationMs: number, wasSkipped: boolean) => void;
  onPersistResume?: (trackId: string, positionMs: number) => void;
}

class SonoraAudioEngine {
  private deckA: HTMLAudioElement;
  private deckB: HTMLAudioElement;
  private activeDeck: 'A' | 'B' = 'A';
  private ctx: AudioContext | null = null;
  private sourceA: MediaElementAudioSourceNode | null = null;
  private sourceB: MediaElementAudioSourceNode | null = null;
  private gainA: GainNode | null = null;
  private gainB: GainNode | null = null;
  private normGain: GainNode | null = null;
  private eqNodes: BiquadFilterNode[] = [];
  private panner: StereoPannerNode | null = null;
  private masterGain: GainNode | null = null;
  public analyser: AnalyserNode | null = null;

  private ytPlayer: YTPlayer | null = null;
  private ytReady = false;
  private ytPendingVideo: { videoId: string; startSec: number; autoplay: boolean } | null = null;
  private ytLoadingPromise: Promise<void> | null = null;
  private ytPollTimer: number | null = null;

  private crossfadeInProgress = false;
  private playStartWallMs = 0;
  private lastResumeSaveMs = 0;
  private retryCount = 0;
  private callbacks: EngineCallbacks = {};
  private sleepTimerId: number | null = null;
  private initialized = false;
  private lastTickTrackId: string | null = null;

  constructor() {
    this.deckA = this.createDeck('sonora-deck-a');
    this.deckB = this.createDeck('sonora-deck-b');
    this.bindDeckEvents(this.deckA, 'A');
    this.bindDeckEvents(this.deckB, 'B');
    this.restoreLocalState();
  }

  public setCallbacks(cb: EngineCallbacks) {
    this.callbacks = cb;
  }

  private createDeck(id: string): HTMLAudioElement {
    const el = new Audio();
    el.id = id;
    el.preload = 'metadata';
    el.crossOrigin = 'anonymous';
    el.setAttribute('playsinline', 'true');
    return el;
  }

  private get currentEl(): HTMLAudioElement {
    return this.activeDeck === 'A' ? this.deckA : this.deckB;
  }

  private get standbyEl(): HTMLAudioElement {
    return this.activeDeck === 'A' ? this.deckB : this.deckA;
  }

  private ensureAudioGraph() {
    if (this.initialized) {
      if (this.ctx && this.ctx.state === 'suspended') {
        void this.ctx.resume().catch(() => undefined);
      }
      return;
    }
    const AudioCtx = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) {
      usePlayerStore.getState().setSnapshot({ capabilities: DIRECT_NO_CORS_CAPS });
      return;
    }
    try {
      const ctx = new AudioCtx();
      const sourceA = ctx.createMediaElementSource(this.deckA);
      const sourceB = ctx.createMediaElementSource(this.deckB);
      const gainA = ctx.createGain();
      const gainB = ctx.createGain();
      const normGain = ctx.createGain();
      const compressor = ctx.createDynamicsCompressor();
      compressor.threshold.value = -10;
      compressor.ratio.value = 3;
      compressor.knee.value = 20;

      const eqNodes = EQ_FREQUENCIES.map((freq, idx) => {
        const filter = ctx.createBiquadFilter();
        filter.type = idx === 0 ? 'lowshelf' : idx === EQ_FREQUENCIES.length - 1 ? 'highshelf' : 'peaking';
        filter.frequency.value = freq;
        filter.Q.value = 1.1;
        filter.gain.value = usePlayerStore.getState().eqBands[idx] || 0;
        return filter;
      });

      const panner = ctx.createStereoPanner();
      const masterGain = ctx.createGain();
      const analyser = ctx.createAnalyser();
      analyser.fftSize = 128;
      analyser.smoothingTimeConstant = 0.82;

      sourceA.connect(gainA);
      sourceB.connect(gainB);
      gainA.connect(normGain);
      gainB.connect(normGain);

      let prev: AudioNode = normGain;
      for (const node of eqNodes) {
        prev.connect(node);
        prev = node;
      }
      prev.connect(compressor);
      compressor.connect(panner);
      panner.connect(masterGain);
      masterGain.connect(analyser);
      analyser.connect(ctx.destination);

      gainA.gain.value = this.activeDeck === 'A' ? 1 : 0;
      gainB.gain.value = this.activeDeck === 'B' ? 1 : 0;
      masterGain.gain.value = usePlayerStore.getState().muted ? 0 : usePlayerStore.getState().volume;
      panner.pan.value = usePlayerStore.getState().stereoBalance;

      this.ctx = ctx;
      this.sourceA = sourceA;
      this.sourceB = sourceB;
      this.gainA = gainA;
      this.gainB = gainB;
      this.normGain = normGain;
      this.eqNodes = eqNodes;
      this.panner = panner;
      this.masterGain = masterGain;
      this.analyser = analyser;
      this.initialized = true;
    } catch {
      usePlayerStore.getState().setSnapshot({ capabilities: DIRECT_NO_CORS_CAPS });
    }
  }

  private bindDeckEvents(el: HTMLAudioElement, deckId: 'A' | 'B') {
    el.addEventListener('timeupdate', () => {
      if (this.activeDeck !== deckId) return;
      const store = usePlayerStore.getState();
      if (store.currentTrack?.sourceType !== 'direct') return;
      const posMs = el.currentTime * 1000;
      const durMs = (Number.isFinite(el.duration) && el.duration > 0 ? el.duration * 1000 : store.currentTrack.durationMs);
      store.setSnapshot({ currentTimeMs: posMs, durationMs: durMs });

      // A-B Repeat check
      if (store.loopA !== null && store.loopB !== null && store.loopB > store.loopA + 250 && posMs >= store.loopB) {
        el.currentTime = store.loopA / 1000;
      }

      // Crossfade lead trigger
      if (
        store.isPlaying &&
        store.crossfadeMs > 0 &&
        store.repeat !== 'one' &&
        !this.crossfadeInProgress &&
        durMs > store.crossfadeMs + 2500 &&
        durMs - posMs <= store.crossfadeMs
      ) {
        const next = this.peekNextTrack();
        if (next && next.sourceType === 'direct' && next.audioUrl) {
          void this.performCrossfadeTo(next);
        }
      }

      // Persist local state every 5s
      const now = Date.now();
      if (now - this.lastResumeSaveMs > 5000 && store.currentTrack) {
        this.lastResumeSaveMs = now;
        this.saveLocalState(store.currentTrack.id, posMs);
        this.callbacks.onPersistResume?.(store.currentTrack.id, posMs);
      }
      this.updateMediaSessionPosition(posMs / 1000, durMs / 1000, el.playbackRate);
    });

    el.addEventListener('waiting', () => {
      if (this.activeDeck === deckId && usePlayerStore.getState().currentTrack?.sourceType === 'direct') {
        usePlayerStore.getState().setSnapshot({ isBuffering: true });
      }
    });

    el.addEventListener('playing', () => {
      if (this.activeDeck === deckId && usePlayerStore.getState().currentTrack?.sourceType === 'direct') {
        this.retryCount = 0;
        usePlayerStore.getState().setSnapshot({ isPlaying: true, isBuffering: false, playbackError: null });
      }
    });

    el.addEventListener('pause', () => {
      if (this.activeDeck === deckId && !this.crossfadeInProgress && usePlayerStore.getState().currentTrack?.sourceType === 'direct') {
        usePlayerStore.getState().setSnapshot({ isPlaying: false });
      }
    });

    el.addEventListener('ended', () => {
      if (this.activeDeck !== deckId) return;
      if (usePlayerStore.getState().currentTrack?.sourceType !== 'direct') return;
      this.handleTrackEnded();
    });

    el.addEventListener('error', () => {
      if (this.activeDeck !== deckId) return;
      const store = usePlayerStore.getState();
      if (store.currentTrack?.sourceType !== 'direct') return;
      if (this.retryCount < 2 && store.currentTrack.audioUrl) {
        this.retryCount += 1;
        const backoff = this.retryCount === 1 ? 600 : 1800;
        const savedTime = el.currentTime;
        store.setToast(`Connection interrupted — retrying (${this.retryCount}/2)...`, 'error');
        window.setTimeout(() => {
          el.load();
          el.currentTime = savedTime;
          void el.play().catch(() => undefined);
        }, backoff);
      } else {
        store.setSnapshot({
          isPlaying: false,
          isBuffering: false,
          playbackError: 'Audio stream could not be loaded. Check your connection or try another track.',
        });
      }
    });
  }

  private async performCrossfadeTo(nextTrack: Track) {
    if (!this.ctx || !this.gainA || !this.gainB || !nextTrack.audioUrl) return;
    this.crossfadeInProgress = true;
    const store = usePlayerStore.getState();
    const outDeckId = this.activeDeck;
    const inDeckId = outDeckId === 'A' ? 'B' : 'A';
    const outGain = outDeckId === 'A' ? this.gainA : this.gainB;
    const inGain = inDeckId === 'A' ? this.gainA : this.gainB;
    const outEl = this.currentEl;
    const inEl = this.standbyEl;
    const fadeSec = Math.max(0.4, store.crossfadeMs / 1000);

    try {
      this.emitHistoryForCurrent(false);
      inEl.src = nextTrack.audioUrl;
      inEl.playbackRate = store.playbackRate;
      inEl.currentTime = 0;
      const t0 = this.ctx.currentTime;
      inGain.gain.cancelScheduledValues(t0);
      outGain.gain.cancelScheduledValues(t0);
      inGain.gain.setValueAtTime(0.001, t0);
      outGain.gain.setValueAtTime(1.0, t0);

      await inEl.play();
      // Equal-power curve across steps
      const steps = 16;
      for (let i = 1; i <= steps; i++) {
        const p = i / steps;
        const when = t0 + fadeSec * p;
        outGain.gain.linearRampToValueAtTime(Math.cos(p * Math.PI * 0.5), when);
        inGain.gain.linearRampToValueAtTime(Math.sin(p * Math.PI * 0.5), when);
      }

      this.activeDeck = inDeckId;
      const nextIdx = store.queue.findIndex((t) => t.id === nextTrack.id);
      this.playStartWallMs = Date.now();
      this.lastTickTrackId = nextTrack.id;
      this.applyNormalization(nextTrack);
      this.applyAurora(nextTrack);
      this.syncMediaSession(nextTrack);
      store.setSnapshot({
        currentTrack: nextTrack,
        queueIndex: nextIdx >= 0 ? nextIdx : store.queueIndex,
        currentTimeMs: 0,
        durationMs: nextTrack.durationMs,
        isPlaying: true,
        capabilities: DIRECT_CAPS,
        loopA: null,
        loopB: null,
      });

      window.setTimeout(() => {
        outEl.pause();
        outEl.currentTime = 0;
        outGain.gain.value = 0;
        inGain.gain.value = 1;
        this.crossfadeInProgress = false;
      }, fadeSec * 1000 + 80);
    } catch {
      this.crossfadeInProgress = false;
    }
  }

  public mountYouTubeContainer(containerId: string) {
    if (this.ytPlayer || this.ytLoadingPromise) return;
    this.ytLoadingPromise = new Promise<void>((resolve) => {
      const initPlayer = () => {
        const el = document.getElementById(containerId);
        if (!el || !window.YT?.Player) {
          resolve();
          return;
        }
        this.ytPlayer = new window.YT.Player(containerId, {
          width: '100%',
          height: '100%',
          playerVars: {
            autoplay: 0,
            controls: 1,
            rel: 0,
            modestbranding: 1,
            playsinline: 1,
            origin: window.location.origin,
          },
          events: {
            onReady: () => {
              this.ytReady = true;
              const s = usePlayerStore.getState();
              this.ytPlayer?.setVolume(s.muted ? 0 : Math.round(s.volume * 100));
              if (this.ytPendingVideo) {
                const { videoId, startSec, autoplay } = this.ytPendingVideo;
                this.ytPendingVideo = null;
                this.ytPlayer?.loadVideoById({ videoId, startSeconds: startSec });
                if (!autoplay) this.ytPlayer?.pauseVideo();
              }
              this.startYouTubePoller();
              resolve();
            },
            onStateChange: (e) => {
              const store = usePlayerStore.getState();
              if (store.currentTrack?.sourceType !== 'youtube_embed') return;
              // 0 ended, 1 playing, 2 paused, 3 buffering
              if (e.data === 1) {
                const dur = (this.ytPlayer?.getDuration() || 0) * 1000;
                store.setSnapshot({
                  isPlaying: true,
                  isBuffering: false,
                  playbackError: null,
                  ...(dur > 0 ? { durationMs: dur } : {}),
                });
              } else if (e.data === 2) {
                store.setSnapshot({ isPlaying: false, isBuffering: false });
              } else if (e.data === 3) {
                store.setSnapshot({ isBuffering: true });
              } else if (e.data === 0) {
                this.handleTrackEnded();
              }
            },
            onError: (e) => {
              const store = usePlayerStore.getState();
              if (store.currentTrack?.sourceType !== 'youtube_embed') return;
              const code = e.data;
              const msg =
                code === 101 || code === 150
                  ? 'The video owner disabled embedded playback for this song. Try another version.'
                  : code === 100
                    ? 'This YouTube song is unavailable or removed.'
                    : 'YouTube player could not load this track.';
              store.setSnapshot({ isPlaying: false, isBuffering: false, playbackError: msg });
              store.setToast(msg, 'error');
            },
          },
        });
      };

      if (window.YT?.Player) {
        initPlayer();
      } else {
        window.onYouTubeIframeAPIReady = initPlayer;
        const script = document.createElement('script');
        script.src = 'https://www.youtube.com/iframe_api';
        script.async = true;
        document.head.appendChild(script);
      }
    });
  }

  private startYouTubePoller() {
    if (this.ytPollTimer) return;
    this.ytPollTimer = window.setInterval(() => {
      const store = usePlayerStore.getState();
      if (!this.ytReady || !this.ytPlayer || store.currentTrack?.sourceType !== 'youtube_embed') return;
      try {
        const posMs = (this.ytPlayer.getCurrentTime() || 0) * 1000;
        const durMs = (this.ytPlayer.getDuration() || 0) * 1000;
        if (store.isPlaying) {
          store.setSnapshot({
            currentTimeMs: posMs,
            ...(durMs > 0 ? { durationMs: durMs } : {}),
          });
        }
        if (store.loopA !== null && store.loopB !== null && store.loopB > store.loopA + 300 && posMs >= store.loopB) {
          this.ytPlayer.seekTo(store.loopA / 1000, true);
        }
        if (store.isPlaying && durMs > 0) {
          this.updateMediaSessionPosition(posMs / 1000, durMs / 1000, store.playbackRate);
        }
      } catch {
        // Ignore transient iframe state error
      }
    }, 300);
  }

  public async playTrack(track: Track, newQueue?: Track[], startMs = 0) {
    const store = usePlayerStore.getState();
    if (store.currentTrack && store.currentTrack.id !== track.id) {
      this.emitHistoryForCurrent(true);
    }

    const queue = newQueue && newQueue.length > 0 ? newQueue : store.queue.some((t) => t.id === track.id) ? store.queue : [track, ...store.queue];
    const idx = queue.findIndex((t) => t.id === track.id);

    this.retryCount = 0;
    this.playStartWallMs = Date.now();
    this.lastTickTrackId = track.id;
    this.applyAurora(track);
    this.syncMediaSession(track);
    this.saveLocalState(track.id, startMs);

    store.setSnapshot({
      currentTrack: track,
      queue,
      queueIndex: idx >= 0 ? idx : 0,
      currentTimeMs: startMs,
      durationMs: track.durationMs,
      isBuffering: true,
      playbackError: null,
      loopA: null,
      loopB: null,
      capabilities: track.sourceType === 'youtube_embed' ? YOUTUBE_CAPS : DIRECT_CAPS,
    });

    if (track.sourceType === 'youtube_embed' && track.youtubeVideoId) {
      // Stop direct audio decks cleanly so zero duplicate audio occurs
      this.deckA.pause();
      this.deckB.pause();
      this.mountYouTubeContainer('sonora-yt-frame');
      if (this.ytReady && this.ytPlayer) {
        this.ytPlayer.loadVideoById({ videoId: track.youtubeVideoId, startSeconds: startMs / 1000 });
        this.ytPlayer.setPlaybackRate(store.playbackRate);
        this.ytPlayer.setVolume(store.muted ? 0 : Math.round(store.volume * 100));
        this.ytPlayer.playVideo();
      } else {
        this.ytPendingVideo = { videoId: track.youtubeVideoId, startSec: startMs / 1000, autoplay: true };
      }
      return;
    }

    // Direct Audio Adapter
    if (this.ytReady && this.ytPlayer) {
      try {
        this.ytPlayer.pauseVideo();
      } catch {
        // noop
      }
    }
    this.deckB.pause();
    this.deckA.pause();
    this.ensureAudioGraph();
    const el = this.currentEl;
    if (track.audioUrl) {
      el.src = track.audioUrl;
      el.playbackRate = store.playbackRate;
      if (this.gainA && this.gainB) {
        this.gainA.gain.value = this.activeDeck === 'A' ? 1 : 0;
        this.gainB.gain.value = this.activeDeck === 'B' ? 1 : 0;
      }
      this.applyNormalization(track);
      try {
        el.currentTime = startMs / 1000;
        await el.play();
        store.setSnapshot({ isPlaying: true, isBuffering: false });
      } catch {
        store.setSnapshot({
          isPlaying: false,
          isBuffering: false,
          playbackError: 'Tap play to allow audio playback in your browser.',
        });
      }
    }
  }

  public togglePlay() {
    const store = usePlayerStore.getState();
    const track = store.currentTrack;
    if (!track) {
      if (store.queue.length > 0) void this.playTrack(store.queue[0], store.queue);
      return;
    }
    if (store.isPlaying) {
      if (track.sourceType === 'youtube_embed') this.ytPlayer?.pauseVideo();
      else this.currentEl.pause();
      store.setSnapshot({ isPlaying: false });
    } else {
      if (track.sourceType === 'youtube_embed') {
        if (this.ytReady && this.ytPlayer) this.ytPlayer.playVideo();
        else void this.playTrack(track, store.queue, store.currentTimeMs);
      } else {
        this.ensureAudioGraph();
        if (!this.currentEl.src && track.audioUrl) {
          void this.playTrack(track, store.queue, store.currentTimeMs);
        } else {
          void this.currentEl.play().catch(() => {
            store.setToast('Tap Play again to enable audio.', 'error');
          });
        }
      }
    }
  }

  public seekTo(ms: number) {
    const store = usePlayerStore.getState();
    const clamped = Math.max(0, Math.min(store.durationMs || 600000, ms));
    if (store.currentTrack?.sourceType === 'youtube_embed') {
      this.ytPlayer?.seekTo(clamped / 1000, true);
    } else if (this.currentEl.src) {
      this.currentEl.currentTime = clamped / 1000;
    }
    store.setSnapshot({ currentTimeMs: clamped });
  }

  public setVolume(vol: number) {
    const v = Math.max(0, Math.min(1, vol));
    usePlayerStore.getState().setSnapshot({ volume: v, muted: v === 0 });
    if (this.masterGain) this.masterGain.gain.value = v;
    else {
      this.deckA.volume = v;
      this.deckB.volume = v;
    }
    if (this.ytReady) this.ytPlayer?.setVolume(Math.round(v * 100));
  }

  public toggleMute() {
    const store = usePlayerStore.getState();
    const nextMuted = !store.muted;
    store.setSnapshot({ muted: nextMuted });
    if (this.masterGain) this.masterGain.gain.value = nextMuted ? 0 : store.volume;
    else {
      this.deckA.muted = nextMuted;
      this.deckB.muted = nextMuted;
    }
    if (this.ytReady) {
      if (nextMuted) this.ytPlayer?.mute();
      else this.ytPlayer?.unMute();
    }
  }

  public setPlaybackRate(rate: number) {
    const r = Math.max(0.5, Math.min(2, rate));
    usePlayerStore.getState().setSnapshot({ playbackRate: r });
    this.deckA.playbackRate = r;
    this.deckB.playbackRate = r;
    if (this.ytReady) {
      try {
        this.ytPlayer?.setPlaybackRate(r);
      } catch {
        // noop
      }
    }
  }

  public setEqBands(bands: number[]) {
    this.eqNodes.forEach((node, i) => {
      node.gain.value = bands[i] ?? 0;
    });
  }

  public setStereoBalance(balance: number) {
    const b = Math.max(-1, Math.min(1, balance));
    usePlayerStore.getState().setSnapshot({ stereoBalance: b });
    if (this.panner) this.panner.pan.value = b;
  }

  public setNormalizeVolume(enabled: boolean) {
    usePlayerStore.getState().setSnapshot({ normalizeVolume: enabled });
    const track = usePlayerStore.getState().currentTrack;
    if (track) this.applyNormalization(track);
  }

  private applyNormalization(track: Track) {
    if (!this.normGain) return;
    const enabled = usePlayerStore.getState().normalizeVolume;
    if (!enabled || !Number.isFinite(track.loudnessLufs)) {
      this.normGain.gain.value = 1;
      return;
    }
    const diffDb = Math.max(-10, Math.min(6, -14 - (track.loudnessLufs as number)));
    this.normGain.gain.value = Math.pow(10, diffDb / 20);
  }

  public setSleepTimer(minutes: number | null) {
    if (this.sleepTimerId) {
      window.clearTimeout(this.sleepTimerId);
      this.sleepTimerId = null;
    }
    if (!minutes) {
      usePlayerStore.getState().setSnapshot({ sleepTimerEndsAt: null });
      return;
    }
    const endsAt = Date.now() + minutes * 60_000;
    usePlayerStore.getState().setSnapshot({ sleepTimerEndsAt: endsAt });
    this.sleepTimerId = window.setTimeout(() => {
      const s = usePlayerStore.getState();
      if (s.isPlaying) this.togglePlay();
      s.setSnapshot({ sleepTimerEndsAt: null });
      s.setToast('Sleep timer ended — playback paused.');
    }, minutes * 60_000);
  }

  public next() {
    const nextTrack = this.peekNextTrack();
    if (nextTrack) void this.playTrack(nextTrack, usePlayerStore.getState().queue);
    else usePlayerStore.getState().setSnapshot({ isPlaying: false });
  }

  public prev() {
    const store = usePlayerStore.getState();
    if (store.currentTimeMs > 4000) {
      this.seekTo(0);
      return;
    }
    if (store.queue.length === 0) return;
    const prevIdx = (store.queueIndex - 1 + store.queue.length) % store.queue.length;
    void this.playTrack(store.queue[prevIdx], store.queue);
  }

  public peekNextTrack(): Track | null {
    const s = usePlayerStore.getState();
    if (s.queue.length === 0) return null;
    if (s.shuffle && s.queue.length > 1) {
      const candidates = s.queue.filter((_, idx) => idx !== s.queueIndex);
      return candidates[Math.floor(Math.random() * candidates.length)] || null;
    }
    const nextIdx = s.queueIndex + 1;
    if (nextIdx < s.queue.length) return s.queue[nextIdx];
    if (s.repeat === 'all') return s.queue[0];
    return null;
  }

  private handleTrackEnded() {
    const s = usePlayerStore.getState();
    this.emitHistoryForCurrent(false);
    if (s.repeat === 'one' && s.currentTrack) {
      void this.playTrack(s.currentTrack, s.queue, 0);
      return;
    }
    const next = this.peekNextTrack();
    if (next) void this.playTrack(next, s.queue, 0);
    else s.setSnapshot({ isPlaying: false, currentTimeMs: 0 });
  }

  public addToQueue(track: Track) {
    const s = usePlayerStore.getState();
    if (s.queue.some((t) => t.id === track.id)) {
      s.setToast(`Already in queue: ${track.title}`);
      return;
    }
    s.setSnapshot({ queue: [...s.queue, track] });
    s.setToast(`Queued "${track.title}"`);
  }

  public reorderQueue(fromIdx: number, toIdx: number) {
    const s = usePlayerStore.getState();
    if (fromIdx < 0 || toIdx < 0 || fromIdx >= s.queue.length || toIdx >= s.queue.length || fromIdx === toIdx) return;
    const next = [...s.queue];
    const [moved] = next.splice(fromIdx, 1);
    next.splice(toIdx, 0, moved);
    const activeIdx = s.currentTrack ? next.findIndex((t) => t.id === s.currentTrack?.id) : s.queueIndex;
    s.setSnapshot({ queue: next, queueIndex: activeIdx });
  }

  public removeFromQueue(idx: number) {
    const s = usePlayerStore.getState();
    const next = s.queue.filter((_, i) => i !== idx);
    const activeIdx = s.currentTrack ? next.findIndex((t) => t.id === s.currentTrack?.id) : -1;
    s.setSnapshot({ queue: next, queueIndex: activeIdx });
  }

  private emitHistoryForCurrent(wasSkipped: boolean) {
    const s = usePlayerStore.getState();
    if (!s.currentTrack || this.lastTickTrackId !== s.currentTrack.id) return;
    const playedMs = Math.max(s.currentTimeMs, Date.now() - this.playStartWallMs);
    if (playedMs > 4000) {
      this.callbacks.onHistoryEvent?.(s.currentTrack, Math.min(playedMs, s.durationMs || playedMs), s.durationMs || s.currentTrack.durationMs, wasSkipped);
    }
    this.lastTickTrackId = null;
  }

  private applyAurora(track: Track) {
    const root = document.documentElement;
    root.style.setProperty('--aurora-a', track.auroraA || 'rgba(178, 58, 72, 0.14)');
    root.style.setProperty('--aurora-b', track.auroraB || 'rgba(46, 138, 139, 0.14)');
  }

  private syncMediaSession(track: Track) {
    if (typeof navigator === 'undefined' || !('mediaSession' in navigator)) return;
    try {
      navigator.mediaSession.metadata = new MediaMetadata({
        title: track.title,
        artist: track.artist,
        album: track.album,
        artwork: [{ src: track.coverUrl, sizes: '512x512', type: 'image/jpeg' }],
      });
      navigator.mediaSession.setActionHandler('play', () => this.togglePlay());
      navigator.mediaSession.setActionHandler('pause', () => this.togglePlay());
      navigator.mediaSession.setActionHandler('previoustrack', () => this.prev());
      navigator.mediaSession.setActionHandler('nexttrack', () => this.next());
      navigator.mediaSession.setActionHandler('seekbackward', (d) => this.seekTo(usePlayerStore.getState().currentTimeMs - (d.seekOffset || 10) * 1000));
      navigator.mediaSession.setActionHandler('seekforward', (d) => this.seekTo(usePlayerStore.getState().currentTimeMs + (d.seekOffset || 10) * 1000));
      navigator.mediaSession.setActionHandler('seekto', (d) => {
        if (typeof d.seekTime === 'number') this.seekTo(d.seekTime * 1000);
      });
    } catch {
      // Unsupported partial browser implementation
    }
  }

  private updateMediaSessionPosition(posSec: number, durSec: number, rate: number) {
    if (typeof navigator === 'undefined' || !('mediaSession' in navigator) || !navigator.mediaSession.setPositionState) return;
    if (!Number.isFinite(durSec) || durSec <= 0) return;
    try {
      navigator.mediaSession.setPositionState({
        duration: durSec,
        playbackRate: rate || 1,
        position: Math.max(0, Math.min(durSec, posSec)),
      });
    } catch {
      // noop
    }
  }

  private saveLocalState(trackId: string, posMs: number) {
    try {
      localStorage.setItem('sonora_resume_v1', JSON.stringify({ trackId, posMs, savedAt: Date.now() }));
    } catch {
      // noop
    }
  }

  private restoreLocalState() {
    // Non-autoplay restore handled softly by app boot reading last track metadata
  }
}

export function getAudioEngine(): SonoraAudioEngine {
  if (typeof window === 'undefined') {
    throw new Error('AudioEngine is client-only');
  }
  if (!window.__SONORA_ENGINE__) {
    window.__SONORA_ENGINE__ = new SonoraAudioEngine();
  }
  return window.__SONORA_ENGINE__;
}
