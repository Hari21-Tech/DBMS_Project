import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api';
import StatCard from '../components/StatCard';
import EcoScoreBadge from '../components/EcoScoreBadge';

export default function Dashboard() {
  const [events, setEvents] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    api.getEvents()
      .then(setEvents)
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  }, []);

  if (loading) return <p className="p-8 text-center text-gray-500">Loading…</p>;
  if (error)   return <p className="p-8 text-center text-red-500">{error}</p>;

  const scored = events.filter((e) => e.eco_score != null);
  const avgScore = scored.length
    ? (scored.reduce((s, e) => s + e.eco_score, 0) / scored.length).toFixed(1)
    : '—';
  const greenest = scored.length
    ? scored.reduce((a, b) => (a.eco_score > b.eco_score ? a : b))
    : null;
  const mostParticipants = events.length
    ? events.reduce((a, b) => (a.participant_count > b.participant_count ? a : b))
    : null;

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <div className="mb-6">
        <h1 className="text-2xl font-bold text-gray-800">Sustainability Dashboard</h1>
        <p className="text-gray-500 text-sm mt-1">
          Sustainable Event Management &amp; Eco-Funding System — UCS310
        </p>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-8">
        <StatCard label="Total Events"    value={events.length}   color="blue" />
        <StatCard label="Avg Eco Score"   value={avgScore}        color="green" />
        <StatCard
          label="Greenest Event"
          value={greenest ? greenest.eco_score : '—'}
          sub={greenest?.event_name}
          color="green"
        />
        <StatCard
          label="Largest Event"
          value={mostParticipants ? mostParticipants.participant_count : '—'}
          sub={mostParticipants?.event_name}
          color="blue"
        />
      </div>

      {/* Category breakdown */}
      <div className="grid grid-cols-3 gap-4 mb-8">
        {['Green', 'Yellow', 'Red'].map((cat) => {
          const count = events.filter((e) => e.eco_category === cat).length;
          const color = cat === 'Green' ? 'green' : cat === 'Yellow' ? 'yellow' : 'red';
          return (
            <StatCard key={cat} label={`${cat} Events`} value={count} color={color} />
          );
        })}
      </div>

      {/* Recent events table */}
      <div className="bg-white rounded-xl shadow-sm overflow-hidden">
        <div className="px-5 py-4 border-b border-gray-100 flex items-center justify-between">
          <h2 className="font-semibold text-gray-700">Recent Events</h2>
          <Link to="/events" className="text-sm text-green-600 hover:underline">View all →</Link>
        </div>
        <table className="w-full text-sm">
          <thead className="bg-gray-50 text-gray-500 text-xs uppercase">
            <tr>
              <th className="px-5 py-3 text-left">Event</th>
              <th className="px-5 py-3 text-left">Date</th>
              <th className="px-5 py-3 text-left">Organizer</th>
              <th className="px-5 py-3 text-right">Participants</th>
              <th className="px-5 py-3 text-center">Eco Score</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-50">
            {events.slice(0, 5).map((e) => (
              <tr key={e.event_id} className="hover:bg-gray-50">
                <td className="px-5 py-3">
                  <Link to={`/events/${e.event_id}`} className="text-green-700 font-medium hover:underline">
                    {e.event_name}
                  </Link>
                </td>
                <td className="px-5 py-3 text-gray-500">{e.event_date}</td>
                <td className="px-5 py-3 text-gray-600">{e.organizer_name}</td>
                <td className="px-5 py-3 text-right text-gray-600">{e.participant_count}</td>
                <td className="px-5 py-3 text-center">
                  <EcoScoreBadge category={e.eco_category} score={e.eco_score} />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
