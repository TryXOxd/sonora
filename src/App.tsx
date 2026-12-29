import React, { useEffect } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AppShell } from './components/layout/AppShell';
import { getAudioEngine } from './lib/audioEngine';
import { AtlasPage } from './pages/AtlasPage';
import { CollectionDetailPage, CollectionsPage } from './pages/CollectionsPage';
import { DiscoverPage } from './pages/DiscoverPage';
import { HomePage } from './pages/HomePage';
import { LibraryPage, PlaylistDetailPage } from './pages/LibraryPage';
import { RoomDetailPage, RoomsPage } from './pages/RoomsPage';
import { SearchPage } from './pages/SearchPage';
import { AdminPage, SettingsPage } from './pages/SettingsAdminPage';
import { SoundDnaPage } from './pages/SoundDnaPage';
import { JournalPage, RadioPage, StudioPage } from './pages/StudioJournalPage';
import { TrackDetailPage } from './pages/TrackDetailPage';
import { useLibraryStore } from './stores/useLibraryStore';
import { usePlayerStore } from './stores/usePlayerStore';

export const App: React.FC = () => {
  const initLibrary = useLibraryStore((s) => s.init);

  useEffect(() => {
    const cleanup = initLibrary();
    const engine = getAudioEngine();
    engine.setCallbacks({
      onHistoryEvent: (track, msPlayed, durationMs, wasSkipped) => {
        void useLibraryStore.getState().logHistory(track, msPlayed, durationMs, wasSkipped);
      },
      onPersistResume: (trackId, posMs) => {
        void useLibraryStore.getState().saveResumePosition(trackId, posMs);
      },
    });

    // Restore visual track snapshot without autoplaying (respect browser consent rules)
    try {
      const saved = JSON.parse(localStorage.getItem('sonora_resume_v1') || 'null');
      const catalog = useLibraryStore.getState().catalogTracks;
      if (saved?.trackId) {
        const match = catalog.find((t) => t.id === saved.trackId);
        if (match) {
          usePlayerStore.getState().setSnapshot({
            currentTrack: match,
            queue: catalog,
            queueIndex: catalog.findIndex((t) => t.id === match.id),
            currentTimeMs: Math.min(saved.posMs || 0, match.durationMs),
            durationMs: match.durationMs,
          });
        }
      } else if (catalog.length > 0) {
        usePlayerStore.getState().setSnapshot({ queue: catalog });
      }
    } catch {
      // noop
    }

    return cleanup;
  }, [initLibrary]);

  return (
    <BrowserRouter>
      <Routes>
        <Route element={<AppShell />}>
          <Route path="/" element={<HomePage />} />
          <Route path="/discover" element={<DiscoverPage />} />
          <Route path="/discovery-atlas" element={<AtlasPage />} />
          <Route path="/search" element={<SearchPage />} />
          <Route path="/track/:id" element={<TrackDetailPage />} />
          <Route path="/playlist/:id" element={<PlaylistDetailPage />} />
          <Route path="/collections" element={<CollectionsPage />} />
          <Route path="/collection/:id" element={<CollectionDetailPage />} />
          <Route path="/library" element={<LibraryPage initialTab="playlists" />} />
          <Route path="/liked" element={<LibraryPage initialTab="liked" />} />
          <Route path="/history" element={<LibraryPage initialTab="history" />} />
          <Route path="/journey" element={<SoundDnaPage />} />
          <Route path="/sound-dna" element={<SoundDnaPage />} />
          <Route path="/radio" element={<RadioPage />} />
          <Route path="/rooms" element={<RoomsPage />} />
          <Route path="/room/:id" element={<RoomDetailPage />} />
          <Route path="/journal" element={<JournalPage />} />
          <Route path="/studio" element={<StudioPage />} />
          <Route path="/visualizer" element={<HomePage />} />
          <Route path="/profile/:username" element={<SettingsPage />} />
          <Route path="/settings" element={<SettingsPage />} />
          <Route path="/admin" element={<AdminPage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  );
};
export default App;
