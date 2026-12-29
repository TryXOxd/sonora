import React, { useState } from 'react';
import { ShieldCheck, Trash2 } from 'lucide-react';
import { useLibraryStore } from '../stores/useLibraryStore';
import { usePlayerStore } from '../stores/usePlayerStore';

export const SettingsPage: React.FC = () => {
  const user = useLibraryStore((s) => s.user);
  const profile = useLibraryStore((s) => s.profile);
  const capabilities = useLibraryStore((s) => s.capabilities);
  const updateProfile = useLibraryStore((s) => s.updateProfile);
  const ensureSignedIn = useLibraryStore((s) => s.ensureSignedIn);
  const player = usePlayerStore();
  const [bio, setBio] = useState(profile?.bio || '');

  return (
    <div>
      <div className="kicker">Account &amp; Preferences</div>
      <h1 className="page-title">Settings</h1>

      <div style={{ display: 'grid', gap: 18, maxWidth: 680, marginTop: 20 }}>
        <section className="surface-card">
          <div className="kicker" style={{ marginBottom: 10 }}>Identity</div>
          {!user ? (
            <button type="button" className="btn-ivory" onClick={() => void ensureSignedIn()}>Sign in with Google</button>
          ) : (
            <div style={{ display: 'grid', gap: 10 }}>
              <div style={{ fontWeight: 600 }}>{profile?.displayName || user.displayName}</div>
              <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>{user.email}</div>
              <textarea className="field-textarea" value={bio} onChange={(e) => setBio(e.target.value)} placeholder="Your music profile bio…" />
              <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
                <button type="button" className="btn-primary" onClick={() => void updateProfile({ bio })}>Save Profile</button>
                <label style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: '0.84rem', color: 'var(--text-sand)' }}>
                  <input type="checkbox" checked={Boolean(profile?.pauseHistory)} onChange={(e) => void updateProfile({ pauseHistory: e.target.checked })} />
                  Pause history &amp; Sound DNA
                </label>
              </div>
            </div>
          )}
        </section>

        <section className="surface-card">
          <div className="kicker" style={{ marginBottom: 10 }}>Playback Defaults</div>
          <label style={{ fontSize: '0.84rem', color: 'var(--text-sand)', display: 'block', marginBottom: 12 }}>
            Default Crossfade (Studio tracks): <span className="font-mono">{(player.crossfadeMs / 1000).toFixed(1)}s</span>
            <input type="range" min={0} max={10000} step={500} value={player.crossfadeMs} onChange={(e) => player.setSnapshot({ crossfadeMs: Number(e.target.value) })} className="sonora-range" style={{ marginTop: 6 }} />
          </label>
          <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
            Official YouTube playback uses adaptive audio bitrate managed directly by YouTube and honors creator embedding rules.
          </div>
        </section>

        <section className="surface-card">
          <div className="kicker" style={{ marginBottom: 10 }}>Live Service Capabilities</div>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <span className="badge studio">YouTube Link Player: Active</span>
            <span className={`badge ${capabilities.youtubeApiEnabled ? 'studio' : 'amber'}`}>
              YouTube Keyword Search: {capabilities.youtubeApiEnabled ? 'Active' : 'Needs Server Key'}
            </span>
            <span className={`badge ${capabilities.aiAssistantMode === 'llm' ? 'studio' : 'intel'}`}>
              Assistant: {capabilities.aiAssistantMode === 'llm' ? 'AI Provider Active' : 'Rule Engine Active'}
            </span>
          </div>
        </section>
      </div>
    </div>
  );
};

export const AdminPage: React.FC = () => {
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);
  const reports = useLibraryStore((s) => s.reports);
  const rooms = useLibraryStore((s) => s.rooms);
  const profile = useLibraryStore((s) => s.profile);
  const deleteTrackAdmin = useLibraryStore((s) => s.deleteTrackAdmin);
  const resolveReport = useLibraryStore((s) => s.resolveReport);

  const ytCount = catalogTracks.filter((t) => t.sourceType === 'youtube_embed').length;
  const studioCount = catalogTracks.length - ytCount;

  return (
    <div>
      <div className="kicker">Platform Operations</div>
      <h1 className="page-title">Control Center</h1>
      <p style={{ color: 'var(--text-sand)', maxWidth: 640, marginBottom: 22 }}>
        Inspect catalog licensing state, active listening rooms, and submitted copyright or quality reports. Server-side admin role enforcement protects destructive mutations.
      </p>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(170px, 1fr))', gap: 14, marginBottom: 26 }}>
        <div className="surface-card"><div className="font-mono" style={{ fontSize: '1.8rem' }}>{catalogTracks.length}</div><div className="kicker">Total Tracks</div></div>
        <div className="surface-card"><div className="font-mono" style={{ fontSize: '1.8rem' }}>{studioCount}</div><div className="kicker">Studio DSP</div></div>
        <div className="surface-card"><div className="font-mono" style={{ fontSize: '1.8rem' }}>{ytCount}</div><div className="kicker">YouTube Embeds</div></div>
        <div className="surface-card"><div className="font-mono" style={{ fontSize: '1.8rem' }}>{rooms.length}</div><div className="kicker">Active Rooms</div></div>
        <div className="surface-card"><div className="font-mono" style={{ fontSize: '1.8rem' }}>{reports.filter((r) => r.status === 'open').length}</div><div className="kicker">Open Reports</div></div>
      </div>

      <section className="surface-card" style={{ marginBottom: 24 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 12 }}>
          <ShieldCheck size={16} style={{ color: 'var(--semantic-success)' }} />
          <span className="kicker">Catalog &amp; Rights Registry</span>
        </div>
        <div style={{ display: 'grid', gap: 8 }}>
          {catalogTracks.map((t) => (
            <div key={t.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10, padding: '8px 0', borderBottom: '1px solid var(--border-hairline)', flexWrap: 'wrap' }}>
              <div>
                <div style={{ fontWeight: 500, fontSize: '0.88rem' }}>{t.title}</div>
                <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>{t.artist} · {t.licenseType}</div>
              </div>
              <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                <span className={`badge ${t.sourceType === 'youtube_embed' ? 'yt' : 'studio'}`}>{t.sourceType}</span>
                {profile?.role === 'admin' && t.addedBy !== 'system' && (
                  <button type="button" className="icon-btn" onClick={() => void deleteTrackAdmin(t.id)} aria-label="Delete track">
                    <Trash2 size={14} />
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      </section>

      <section className="surface-card">
        <div className="kicker" style={{ marginBottom: 12 }}>Reports &amp; Moderation Queue</div>
        {reports.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', margin: 0 }}>No reports submitted yet.</p>
        ) : (
          <div style={{ display: 'grid', gap: 10 }}>
            {reports.map((r) => (
              <div key={r.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10, borderBottom: '1px solid var(--border-hairline)', paddingBottom: 10, flexWrap: 'wrap' }}>
                <div>
                  <span className="badge">{r.category}</span>
                  <div style={{ fontSize: '0.86rem', marginTop: 6 }}>{r.details}</div>
                </div>
                <div style={{ display: 'flex', gap: 8 }}>
                  <span className="badge amber">{r.status}</span>
                  {profile?.role === 'admin' && r.status === 'open' && (
                    <button type="button" className="btn-ghost" onClick={() => void resolveReport(r.id, 'resolved')}>Resolve</button>
                  )}
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};
