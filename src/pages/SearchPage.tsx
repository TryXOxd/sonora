import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Search } from 'lucide-react';
import { TrackRow } from '../components/common/TrackRow';
import { YouTubeImporter } from '../components/common/YouTubeImporter';
import { searchCatalogFuzzy } from '../lib/catalog';
import { useLibraryStore } from '../stores/useLibraryStore';

export const SearchPage: React.FC = () => {
  const [params, setParams] = useSearchParams();
  const [query, setQuery] = useState(params.get('q') || '');
  const catalogTracks = useLibraryStore((s) => s.catalogTracks);

  useEffect(() => {
    const q = params.get('q');
    if (q !== null) setQuery(q);
  }, [params]);

  const hits = searchCatalogFuzzy(catalogTracks, query);

  return (
    <div>
      <div className="kicker">Smart Search &amp; Stream Importer</div>
      <h1 className="page-title">Search</h1>

      <div style={{ margin: '20px 0 28px' }}>
        <YouTubeImporter />
      </div>

      <div style={{ position: 'relative', marginBottom: 18 }}>
        <Search size={17} style={{ position: 'absolute', left: 16, top: 15, color: 'var(--text-muted)' }} />
        <input
          value={query}
          onChange={(e) => {
            setQuery(e.target.value);
            setParams(e.target.value ? { q: e.target.value } : {}, { replace: true });
          }}
          placeholder="Filter your SONORA catalog by title, artist, mood, genre, or phrase (e.g. 'rainy night')…"
          className="field-input"
          style={{ paddingLeft: 44, height: 48 }}
        />
      </div>

      <div className="kicker" style={{ marginBottom: 10 }}>
        {hits.length} Catalog Matches {query ? `for "${query}"` : ''}
      </div>

      <div className="surface-card" style={{ padding: '10px 12px' }}>
        {hits.length === 0 ? (
          <p style={{ color: 'var(--text-muted)', padding: 16 }}>
            Nothing matched locally. Use the Official YouTube Stream Loader above to pull in any song immediately.
          </p>
        ) : (
          hits.map((t) => <TrackRow key={t.id} track={t} queueContext={hits} />)
        )}
      </div>
    </div>
  );
};
