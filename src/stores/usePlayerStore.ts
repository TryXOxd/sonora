import { create } from 'zustand';
import { EQ_PRESETS } from '../lib/catalog';
import type { RepeatMode, SourceCapabilities, Track } from '../types/sonora';

export type DrawerTab = null | 'queue' | 'lyrics' | 'eq' | 'assistant';

export interface ToastNotice {
  id: string;
  message: string;
  tone?: 'info' | 'error';
}

interface PlayerState {
  currentTrack: Track | null;
  queue: Track[];
  queueIndex: number;
  isPlaying: boolean;
  isBuffering: boolean;
  currentTimeMs: number;
  durationMs: number;
  volume: number;
  muted: boolean;
  shuffle: boolean;
  repeat: RepeatMode;
  playbackRate: number;
  crossfadeMs: number;
  normalizeVolume: boolean;
  stereoBalance: number;
  eqPresetId: string;
  eqBands: number[];
  loopA: number | null;
  loopB: number | null;
  sleepTimerEndsAt: number | null;
  capabilities: SourceCapabilities;
  playbackError: string | null;
  orbitOpen: boolean;
  spaceOpen: boolean;
  drawerTab: DrawerTab;
  commandOpen: boolean;
  shortcutsOpen: boolean;
  ytMinimized: boolean;
  toasts: ToastNotice[];
  activeRoomId: string | null;

  setSnapshot: (patch: Partial<PlayerState>) => void;
  setToast: (message: string, tone?: 'info' | 'error') => void;
  dismissToast: (id: string) => void;
  setEqPreset: (presetId: string) => void;
  setEqBand: (index: number, db: number) => void;
  clearLoop: () => void;
}

const DIRECT_DEFAULT_CAPS: SourceCapabilities = {
  eq: true,
  crossfade: true,
  offline: true,
  visualizer: true,
  stereoBalance: true,
  reason: 'Studio Direct Stream · Full Web Audio DSP active',
};

export const usePlayerStore = create<PlayerState>((set, get) => ({
  currentTrack: null,
  queue: [],
  queueIndex: -1,
  isPlaying: false,
  isBuffering: false,
  currentTimeMs: 0,
  durationMs: 0,
  volume: 0.82,
  muted: false,
  shuffle: false,
  repeat: 'off',
  playbackRate: 1.0,
  crossfadeMs: 2500,
  normalizeVolume: true,
  stereoBalance: 0,
  eqPresetId: 'flat',
  eqBands: [...EQ_PRESETS[0].bands],
  loopA: null,
  loopB: null,
  sleepTimerEndsAt: null,
  capabilities: DIRECT_DEFAULT_CAPS,
  playbackError: null,
  orbitOpen: false,
  spaceOpen: false,
  drawerTab: null,
  commandOpen: false,
  shortcutsOpen: false,
  ytMinimized: false,
  toasts: [],
  activeRoomId: null,

  setSnapshot: (patch) => set(patch),
  setToast: (message, tone = 'info') => {
    const id = `${Date.now()}_${Math.random().toString(36).slice(2, 6)}`;
    set((s) => ({ toasts: [...s.toasts.slice(-3), { id, message, tone }] }));
    window.setTimeout(() => get().dismissToast(id), 4200);
  },
  dismissToast: (id) => set((s) => ({ toasts: s.toasts.filter((t) => t.id !== id) })),
  setEqPreset: (presetId) => {
    const preset = EQ_PRESETS.find((p) => p.id === presetId) || EQ_PRESETS[0];
    set({ eqPresetId: preset.id, eqBands: [...preset.bands] });
  },
  setEqBand: (index, db) =>
    set((s) => {
      const next = [...s.eqBands];
      next[index] = Math.max(-12, Math.min(12, db));
      return { eqPresetId: 'custom', eqBands: next };
    }),
  clearLoop: () => set({ loopA: null, loopB: null }),
}));
