import React, { useEffect, useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router-dom';
import {
  Activity,
  BookOpen,
  Compass,
  Disc3,
  ExternalLink,
  Home,
  Library,
  LogIn,
  LogOut,
  Menu,
  PanelLeftClose,
  PanelLeftOpen,
  Radio,
  Search,
  Settings,
  Shield,
  Sparkles,
  Users,
  Wand2,
  X,
} from 'lucide-react';
import { getAudioEngine } from '../../lib/audioEngine';
import { ensureLocalhostForAuth, isEmbeddedFrame, signInWithGoogle, signOutUser } from '../../lib/firebase';
import { useLibraryStore } from '../../stores/useLibraryStore';
import { usePlayerStore } from '../../stores/usePlayerStore';
import { CommandPalette } from '../common/CommandPalette';
import { PlayerChrome } from '../player/PlayerChrome';
import { SideDrawer } from '../player/SideDrawer';

const NAV_ITEMS = [
  { to: '/', label: 'Soundscape', icon: Home, end: true },
  { to: '/discover', label: 'Discover', icon: Compass },
  { to: '/discovery-atlas', label: 'Discovery Atlas', icon: Disc3 },
  { to: '/search', label: 'Search & YouTube', icon: Search },
  { to: '/library', label: 'My Universe', icon: Library },
  { to: '/collections', label: 'Collections', icon: Sparkles },
  { to: '/sound-dna', label: 'Sound DNA', icon: Activity },
  { to: '/radio', label: 'Radio', icon: Radio },
  { to: '/rooms', label: 'Listening Rooms', icon: Users },
  { to: '/journal', label: 'Music Journal', icon: BookOpen },
  { to: '/studio', label: 'Studio Tools', icon: Wand2 },
  { to: '/settings', label: 'Settings', icon: Settings },
  { to: '/admin', label: 'Control Center', icon: Shield },
];

export const AppShell: React.FC = () => {
  const [expanded, setExpanded] = useState(false);
  const [mobileMenu, setMobileMenu] = useState(false);
  const [authErrorFallbackUrl, setAuthErrorFallbackUrl] = useState<string | null>(null);
  const location = useLocation();
  const user = useLibraryStore((s) => s.user);
  const profile = useLibraryStore((s) => s.profile);
  const toasts = usePlayerStore((s) => s.toasts);
  const dismissToast = usePlayerStore((s) => s.dismissToast);
  const setSnapshot = usePlayerStore((s) => s.setSnapshot);

  useEffect(() => {
    setMobileMenu(false);
  }, [location.pathname]);

  // Global keyboard map (disabled when typing inside inputs)
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null;
      const typing =
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'SELECT' ||
          target.isContentEditable);

      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setSnapshot({ commandOpen: !usePlayerStore.getState().commandOpen });
        return;
      }
      if (typing) return;

      const engine = getAudioEngine();
      const s = usePlayerStore.getState();

      if (e.key === ' ') {
        e.preventDefault();
        engine.togglePlay();
      } else if (e.key === 'ArrowRight' || e.key.toLowerCase() === 'l') {
        if (e.shiftKey && e.key.toLowerCase() === 'l') {
          setSnapshot({ drawerTab: s.drawerTab === 'lyrics' ? null : 'lyrics' });
        } else {
          engine.seekTo(s.currentTimeMs + (e.shiftKey ? 15000 : 5000));
        }
      } else if (e.key === 'ArrowLeft' || e.key.toLowerCase() === 'j') {
        engine.seekTo(s.currentTimeMs - (e.shiftKey ? 15000 : 5000));
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        engine.setVolume(s.volume + 0.05);
      } else if (e.key === 'ArrowDown') {
        e.preventDefault();
        engine.setVolume(s.volume - 0.05);
      } else if (e.key.toLowerCase() === 'm') {
        engine.toggleMute();
      } else if (e.key.toLowerCase() === 'n') {
        engine.next();
      } else if (e.key.toLowerCase() === 'p') {
        engine.prev();
      } else if (e.key.toLowerCase() === 's') {
        setSnapshot({ shuffle: !s.shuffle });
        s.setToast(!s.shuffle ? 'Shuffle enabled' : 'Shuffle off');
      } else if (e.key.toLowerCase() === 'r') {
        const order: Array<'off' | 'all' | 'one'> = ['off', 'all', 'one'];
        const next = order[(order.indexOf(s.repeat) + 1) % 3];
        setSnapshot({ repeat: next });
        s.setToast(`Repeat: ${next}`);
      } else if (e.key.toLowerCase() === 'o') {
        setSnapshot({ orbitOpen: !s.orbitOpen, spaceOpen: false });
      } else if (e.key.toLowerCase() === 'f') {
        setSnapshot({ spaceOpen: !s.spaceOpen, orbitOpen: false });
      } else if (e.key.toLowerCase() === 'c') {
        setSnapshot({ drawerTab: s.drawerTab === 'lyrics' ? null : 'lyrics' });
      } else if (e.key.toLowerCase() === 'b' && s.currentTrack) {
        void useLibraryStore.getState().addBookmark(s.currentTrack, s.currentTimeMs, 'Pinned moment', 'Dropped via keyboard shortcut');
      } else if (e.key === '?') {
        setSnapshot({ shortcutsOpen: !s.shortcutsOpen });
      } else if (e.key === 'Escape') {
        setSnapshot({ commandOpen: false, shortcutsOpen: false, orbitOpen: false, spaceOpen: false, drawerTab: null });
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [setSnapshot]);

  const handleSignIn = async () => {
    setAuthErrorFallbackUrl(null);
    if (isEmbeddedFrame()) {
      const url = ensureLocalhostForAuth() || window.location.href;
      setAuthErrorFallbackUrl(url);
    }
    try {
      await signInWithGoogle();
      setAuthErrorFallbackUrl(null);
      usePlayerStore.getState().setToast('Signed in to SONORA');
    } catch (err) {
      const code = (err as { code?: string })?.code || '';
      if (
        code.includes('popup-blocked') ||
        code.includes('popup-closed') ||
        code.includes('cancelled-popup') ||
        code.includes('unauthorized-domain')
      ) {
        setAuthErrorFallbackUrl(window.location.href);
      }
      usePlayerStore.getState().setToast('Could not complete Google sign-in popup.', 'error');
    }
  };

  return (
    <div className="sonora-shell">
      <div className="sonora-aurora" aria-hidden="true" />
      <div className="sonora-grain" aria-hidden="true" />

      {/* Desktop Floating Glass Rail */}
      <aside className={`glass-rail ${expanded ? 'expanded' : ''}`} aria-label="Primary navigation">
        <div className="rail-brand">
          <img src="/icons/sonora-icon.svg" alt="SONORA emblem" width={34} height={34} style={{ flexShrink: 0 }} />
          <div className="rail-label" style={{ overflow: 'hidden' }}>
            <div className="rail-brand-title">SONORA</div>
            <div style={{ fontSize: '0.62rem', letterSpacing: '0.12em', color: 'var(--text-muted)', textTransform: 'uppercase' }}>
              Your Universe
            </div>
          </div>
        </div>

        <nav className="rail-nav">
          {NAV_ITEMS.map(({ to, label, icon: Icon, end }) => (
            <NavLink
              key={to}
              to={to}
              end={end}
              title={label}
              className={({ isActive }) => `rail-link ${isActive ? 'active' : ''}`}
            >
              <Icon size={19} strokeWidth={1.6} />
              <span className="rail-label">{label}</span>
            </NavLink>
          ))}
        </nav>

        <button
          type="button"
          className="rail-link"
          onClick={() => setExpanded((v) => !v)}
          aria-label={expanded ? 'Collapse navigation rail' : 'Expand navigation rail'}
        >
          {expanded ? <PanelLeftClose size={19} strokeWidth={1.6} /> : <PanelLeftOpen size={19} strokeWidth={1.6} />}
          <span className="rail-label">{expanded ? 'Collapse' : 'Expand'}</span>
        </button>
      </aside>

      {/* Main Content Stage */}
      <main className={`main-stage ${expanded ? 'rail-open' : ''}`}>
        <header className="topbar">
          <button
            type="button"
            className="topbar-search-btn"
            onClick={() => setSnapshot({ commandOpen: true })}
            aria-label="Open smart search and YouTube importer"
          >
            <Search size={16} strokeWidth={1.7} />
            <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
              Search songs, moods, or paste YouTube link…
            </span>
            <span className="kbd-hint">⌘K</span>
          </button>

          <div className="topbar-actions">
            <button
              type="button"
              className="btn-ghost"
              onClick={() => setSnapshot({ drawerTab: usePlayerStore.getState().drawerTab === 'assistant' ? null : 'assistant' })}
              aria-label="Open AI Music Assistant"
            >
              <Sparkles size={15} strokeWidth={1.7} />
              <span className="hide-mobile">Assistant</span>
            </button>

            {user ? (
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <NavLink to={`/profile/${profile?.username || 'me'}`} className="btn-ghost" style={{ padding: '0 12px' }}>
                  {user.photoURL ? (
                    <img
                      src={user.photoURL}
                      alt=""
                      width={24}
                      height={24}
                      style={{ borderRadius: '50%', objectFit: 'cover' }}
                    />
                  ) : null}
                  <span className="hide-mobile">{(profile?.displayName || user.displayName || 'Profile').split(' ')[0]}</span>
                </NavLink>
                <button type="button" className="icon-btn" onClick={() => void signOutUser()} title="Sign out" aria-label="Sign out">
                  <LogOut size={17} strokeWidth={1.6} />
                </button>
              </div>
            ) : (
              <button type="button" className="btn-ivory" onClick={() => void handleSignIn()} id="header-signin-btn">
                <LogIn size={15} strokeWidth={1.8} />
                <span>Sign in</span>
              </button>
            )}
          </div>
        </header>

        {authErrorFallbackUrl && (
          <div
            role="alert"
            className="surface-card"
            style={{ marginBottom: 20, borderColor: 'rgba(212,155,75,0.45)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12, flexWrap: 'wrap' }}
          >
            <span style={{ fontSize: 'var(--text-ui)', color: 'var(--text-sand)' }}>
              Sign-in popups may be blocked inside embedded previews.
            </span>
            <a href={authErrorFallbackUrl} target="_blank" rel="noopener noreferrer" className="btn-ghost">
              Open in Browser to Sign In <ExternalLink size={14} />
            </a>
          </div>
        )}

        <Outlet />
      </main>

      {/* Mobile Floating Dock */}
      <nav className="mobile-dock" aria-label="Mobile navigation">
        <NavLink to="/" end className={({ isActive }) => `icon-btn ${isActive ? 'active' : ''}`} aria-label="Home">
          <Home size={20} strokeWidth={1.7} />
        </NavLink>
        <NavLink to="/discover" className={({ isActive }) => `icon-btn ${isActive ? 'active' : ''}`} aria-label="Discover">
          <Compass size={20} strokeWidth={1.7} />
        </NavLink>
        <NavLink to="/search" className={({ isActive }) => `icon-btn ${isActive ? 'active' : ''}`} aria-label="Search">
          <Search size={20} strokeWidth={1.7} />
        </NavLink>
        <NavLink to="/library" className={({ isActive }) => `icon-btn ${isActive ? 'active' : ''}`} aria-label="My Universe">
          <Library size={20} strokeWidth={1.7} />
        </NavLink>
        <button type="button" className="icon-btn" onClick={() => setMobileMenu(true)} aria-label="More navigation">
          <Menu size={20} strokeWidth={1.7} />
        </button>
      </nav>

      {/* Mobile More Drawer */}
      {mobileMenu && (
        <div className="modal-scrim" onClick={() => setMobileMenu(false)}>
          <div className="modal-panel" onClick={(e) => e.stopPropagation()}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
              <span className="section-title">Explore Universe</span>
              <button type="button" className="icon-btn" onClick={() => setMobileMenu(false)} aria-label="Close menu">
                <X size={20} />
              </button>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
              {NAV_ITEMS.map(({ to, label, icon: Icon, end }) => (
                <NavLink
                  key={to}
                  to={to}
                  end={end}
                  className={({ isActive }) => `btn-ghost ${isActive ? 'active' : ''}`}
                  style={{ justifyContent: 'flex-start', borderRadius: 12 }}
                >
                  <Icon size={16} />
                  <span>{label}</span>
                </NavLink>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* Persistent Hybrid Audio & Official YouTube Player Chrome */}
      <PlayerChrome />
      <SideDrawer />
      <CommandPalette />

      {/* Live Toast Feedback */}
      <div className="toast-stack" aria-live="polite">
        {toasts.map((t) => (
          <div key={t.id} className={`toast-item ${t.tone === 'error' ? 'error' : ''}`} onClick={() => dismissToast(t.id)}>
            {t.message}
          </div>
        ))}
      </div>
    </div>
  );
};
