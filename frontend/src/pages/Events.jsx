import { useEffect, useState } from 'react';
import { Link, useParams, useNavigate } from 'react-router-dom';
import { api } from '../api';
import EcoScoreBadge from '../components/EcoScoreBadge';

function EventDetail({ id }) {
  const [event, setEvent] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [recalculating, setRecalculating] = useState(false);

  const load = () => {
    setLoading(true);
    api.getEvent(id)
      .then(setEvent)
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  };

  useEffect(() => { load(); }, [id]);

  const recalc = async () => {
    setRecalculating(true);
    try {
      await api.recalcScore(id);
      await load();
    } catch (e) {
      alert(e.message);
    } finally {
      setRecalculating(false);
    }
  };

  if (loading) return <p className="p-8 text-gray-500">Loading event…</p>;
  if (error)   return <p className="p-8 text-red-500">{error}</p>;
  if (!event)  return null;

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="bg-white rounded-xl shadow-sm p-5">
        <div className="flex items-start justify-between flex-wrap gap-3">
          <div>
            <h2 className="text-xl font-bold text-gray-800">{event.event_name}</h2>
            <p className="text-sm text-gray-500 mt-1">
              {event.event_date} · {event.participant_count} participants · {event.organizer_name}
            </p>
          </div>
          <div className="flex items-center gap-3">
            <EcoScoreBadge category={event.eco_score?.category} score={event.eco_score?.score} />
            <button
              onClick={recalc}
              disabled={recalculating}
              className="text-xs bg-green-600 text-white px-3 py-1.5 rounded hover:bg-green-700 disabled:opacity-50"
            >
              {recalculating ? 'Recalculating…' : 'Recalculate Score'}
            </button>
          </div>
        </div>
      </div>

      <div className="grid md:grid-cols-2 gap-5">
        {/* Waste Logs */}
        <div className="bg-white rounded-xl shadow-sm p-5">
          <h3 className="font-semibold text-gray-700 mb-3">Waste Log</h3>
          {event.waste_logs.length === 0 ? (
            <p className="text-sm text-gray-400">No waste entries.</p>
          ) : (
            <table className="w-full text-sm">
              <thead className="text-xs text-gray-500 border-b">
                <tr><th className="text-left pb-2">Type</th><th className="text-right pb-2">Weight (kg)</th></tr>
              </thead>
              <tbody className="divide-y divide-gray-50">
                {event.waste_logs.map((w) => (
                  <tr key={w.waste_id}>
                    <td className="py-2 text-gray-700">{w.waste_type}</td>
                    <td className="py-2 text-right font-mono text-gray-600">{w.weight}</td>
                  </tr>
                ))}
                <tr className="font-semibold text-gray-800">
                  <td className="pt-2">Total</td>
                  <td className="pt-2 text-right font-mono">
                    {event.waste_logs.reduce((s, w) => s + w.weight, 0).toFixed(2)}
                  </td>
                </tr>
              </tbody>
            </table>
          )}
        </div>

        {/* Energy Logs */}
        <div className="bg-white rounded-xl shadow-sm p-5">
          <h3 className="font-semibold text-gray-700 mb-3">Energy Log</h3>
          {event.energy_logs.length === 0 ? (
            <p className="text-sm text-gray-400">No energy entries.</p>
          ) : (
            <table className="w-full text-sm">
              <thead className="text-xs text-gray-500 border-b">
                <tr><th className="text-left pb-2">Entry</th><th className="text-right pb-2">kWh</th></tr>
              </thead>
              <tbody className="divide-y divide-gray-50">
                {event.energy_logs.map((el, i) => (
                  <tr key={el.energy_id}>
                    <td className="py-2 text-gray-700">Record #{i + 1}</td>
                    <td className="py-2 text-right font-mono text-gray-600">{el.units_consumed}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>

        {/* Resources */}
        <div className="bg-white rounded-xl shadow-sm p-5 md:col-span-2">
          <h3 className="font-semibold text-gray-700 mb-3">Resources</h3>
          {event.resources.length === 0 ? (
            <p className="text-sm text-gray-400">No resource entries.</p>
          ) : (
            <table className="w-full text-sm">
              <thead className="text-xs text-gray-500 border-b">
                <tr>
                  <th className="text-left pb-2">Type</th>
                  <th className="text-center pb-2">Eco-Friendly</th>
                  <th className="text-right pb-2">Expected</th>
                  <th className="text-right pb-2">Actual</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-50">
                {event.resources.map((r) => (
                  <tr key={r.resource_id}>
                    <td className="py-2 text-gray-700">{r.type_name}</td>
                    <td className="py-2 text-center">
                      {r.eco_flag === 'Y'
                        ? <span className="text-green-600 font-bold">Yes</span>
                        : <span className="text-red-500">No</span>}
                    </td>
                    <td className="py-2 text-right font-mono text-gray-600">{r.quantity_expected}</td>
                    <td className="py-2 text-right font-mono text-gray-600">{r.quantity_actual ?? '—'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </div>
  );
}

export default function Events() {
  const { id } = useParams();
  const navigate = useNavigate();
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

  return (
    <div className="max-w-6xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-800 mb-6">All Events</h1>

      <div className="grid md:grid-cols-3 gap-6">
        {/* Events list */}
        <div className="md:col-span-1 space-y-2">
          {events.map((e) => (
            <button
              key={e.event_id}
              onClick={() => navigate(`/events/${e.event_id}`)}
              className={`w-full text-left px-4 py-3 rounded-lg border transition-all ${
                String(id) === String(e.event_id)
                  ? 'bg-green-50 border-green-400 shadow-sm'
                  : 'bg-white border-gray-200 hover:border-green-300'
              }`}
            >
              <p className="font-medium text-gray-800 text-sm">{e.event_name}</p>
              <p className="text-xs text-gray-400 mt-0.5">{e.event_date}</p>
              <div className="mt-1.5">
                <EcoScoreBadge category={e.eco_category} score={e.eco_score} />
              </div>
            </button>
          ))}
        </div>

        {/* Detail panel */}
        <div className="md:col-span-2">
          {id ? (
            <EventDetail id={id} />
          ) : (
            <div className="bg-white rounded-xl shadow-sm p-10 text-center text-gray-400">
              Select an event to view details
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
