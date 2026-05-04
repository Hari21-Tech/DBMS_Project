import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api';
import EcoScoreBadge from '../components/EcoScoreBadge';

export default function Reports() {
  const [rankings, setRankings] = useState([]);
  const [annual, setAnnual] = useState(null);
  const [auditLog, setAuditLog] = useState([]);
  const [year, setYear] = useState(2024);
  const [tab, setTab] = useState('rankings');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    setLoading(true);
    Promise.all([
      api.getRankings(),
      api.getAuditLog(),
    ])
      .then(([r, a]) => { setRankings(r); setAuditLog(a); })
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  }, []);

  const loadAnnual = () => {
    setLoading(true);
    api.getAnnualSummary(year)
      .then(setAnnual)
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  };

  if (loading && tab !== 'annual') return <p className="p-8 text-center text-gray-500">Loading…</p>;
  if (error) return <p className="p-8 text-center text-red-500">{error}</p>;

  const tabs = [
    { key: 'rankings', label: 'Eco Rankings' },
    { key: 'annual',   label: 'Annual Summary' },
    { key: 'audit',    label: 'Audit Log' },
  ];

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-800 mb-6">Reports</h1>

      {/* Tab bar */}
      <div className="flex gap-1 mb-6 bg-white rounded-lg shadow-sm p-1 w-fit">
        {tabs.map((t) => (
          <button
            key={t.key}
            onClick={() => setTab(t.key)}
            className={`px-4 py-2 rounded-md text-sm font-medium transition-colors ${
              tab === t.key ? 'bg-green-600 text-white' : 'text-gray-500 hover:text-gray-700'
            }`}
          >
            {t.label}
          </button>
        ))}
      </div>

      {/* Rankings tab */}
      {tab === 'rankings' && (
        <div className="bg-white rounded-xl shadow-sm overflow-hidden">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-xs text-gray-500 uppercase">
              <tr>
                <th className="px-5 py-3 text-center">Rank</th>
                <th className="px-5 py-3 text-left">Event</th>
                <th className="px-5 py-3 text-left">Organizer</th>
                <th className="px-5 py-3 text-right">Participants</th>
                <th className="px-5 py-3 text-right">Total Waste (kg)</th>
                <th className="px-5 py-3 text-right">Energy (kWh)</th>
                <th className="px-5 py-3 text-center">Score</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-50">
              {rankings.map((r) => (
                <tr key={r.event_id} className="hover:bg-gray-50">
                  <td className="px-5 py-3 text-center font-bold text-gray-400">#{r.rank}</td>
                  <td className="px-5 py-3">
                    <Link to={`/events/${r.event_id}`} className="text-green-700 font-medium hover:underline">
                      {r.event_name}
                    </Link>
                  </td>
                  <td className="px-5 py-3 text-gray-600">{r.organizer_name}</td>
                  <td className="px-5 py-3 text-right text-gray-600">{r.participant_count}</td>
                  <td className="px-5 py-3 text-right font-mono text-gray-600">{r.total_waste_kg.toFixed(1)}</td>
                  <td className="px-5 py-3 text-right font-mono text-gray-600">{r.energy_kwh.toFixed(1)}</td>
                  <td className="px-5 py-3 text-center">
                    <EcoScoreBadge category={r.eco_category} score={r.eco_score} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {/* Annual summary tab */}
      {tab === 'annual' && (
        <div className="space-y-5">
          <div className="flex items-center gap-3">
            <select
              value={year}
              onChange={(e) => setYear(Number(e.target.value))}
              className="border border-gray-300 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-green-400"
            >
              {[2024, 2025].map((y) => <option key={y}>{y}</option>)}
            </select>
            <button
              onClick={loadAnnual}
              className="bg-green-600 text-white px-4 py-2 rounded-lg text-sm hover:bg-green-700"
            >
              Load Summary
            </button>
          </div>

          {annual && (
            <>
              <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
                <div className="bg-white rounded-xl shadow-sm p-4">
                  <p className="text-xs text-gray-400 uppercase mb-1">Total Events</p>
                  <p className="text-2xl font-bold text-gray-800">{annual.total_events}</p>
                </div>
                <div className="bg-white rounded-xl shadow-sm p-4">
                  <p className="text-xs text-gray-400 uppercase mb-1">Total Waste</p>
                  <p className="text-2xl font-bold text-gray-800">{annual.total_waste_kg} kg</p>
                </div>
                <div className="bg-white rounded-xl shadow-sm p-4">
                  <p className="text-xs text-gray-400 uppercase mb-1">Total Energy</p>
                  <p className="text-2xl font-bold text-gray-800">{annual.total_energy_kwh} kWh</p>
                </div>
                <div className="bg-white rounded-xl shadow-sm p-4">
                  <p className="text-xs text-gray-400 uppercase mb-1">Avg Eco Score</p>
                  <p className="text-2xl font-bold text-gray-800">{annual.avg_eco_score ?? '—'}</p>
                </div>
              </div>

              <div className="bg-white rounded-xl shadow-sm overflow-hidden">
                <div className="px-5 py-3 border-b border-gray-100">
                  <h3 className="font-semibold text-gray-700">Events in {annual.year}</h3>
                </div>
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 text-xs text-gray-500 uppercase">
                    <tr>
                      <th className="px-5 py-3 text-left">Event</th>
                      <th className="px-5 py-3 text-right">Waste (kg)</th>
                      <th className="px-5 py-3 text-right">Energy (kWh)</th>
                      <th className="px-5 py-3 text-center">Eco Score</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-gray-50">
                    {annual.events.map((e) => (
                      <tr key={e.event_id} className="hover:bg-gray-50">
                        <td className="px-5 py-3">
                          <Link to={`/events/${e.event_id}`} className="text-green-700 hover:underline">
                            {e.event_name}
                          </Link>
                        </td>
                        <td className="px-5 py-3 text-right font-mono text-gray-600">{e.total_waste_kg.toFixed(1)}</td>
                        <td className="px-5 py-3 text-right font-mono text-gray-600">{e.energy_kwh.toFixed(1)}</td>
                        <td className="px-5 py-3 text-center">
                          <EcoScoreBadge category={e.eco_category} score={e.eco_score} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </>
          )}
        </div>
      )}

      {/* Audit log tab */}
      {tab === 'audit' && (
        <div className="bg-white rounded-xl shadow-sm overflow-hidden">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-xs text-gray-500 uppercase">
              <tr>
                <th className="px-5 py-3 text-left">ID</th>
                <th className="px-5 py-3 text-left">Event</th>
                <th className="px-5 py-3 text-center">Action</th>
                <th className="px-5 py-3 text-right">Timestamp</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-50">
              {auditLog.map((a) => (
                <tr key={a.log_id} className="hover:bg-gray-50">
                  <td className="px-5 py-3 text-gray-400 font-mono">#{a.log_id}</td>
                  <td className="px-5 py-3 text-gray-700">{a.event_name ?? '—'}</td>
                  <td className="px-5 py-3 text-center">
                    <span className={`px-2 py-0.5 rounded text-xs font-semibold ${
                      a.action === 'INSERT' ? 'bg-blue-100 text-blue-700' :
                      a.action === 'UPDATE' ? 'bg-yellow-100 text-yellow-700' :
                      'bg-red-100 text-red-700'
                    }`}>{a.action}</span>
                  </td>
                  <td className="px-5 py-3 text-right text-gray-500 font-mono text-xs">{a.log_timestamp}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
