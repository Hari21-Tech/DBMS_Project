import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { api } from '../api';
import EcoScoreBadge from '../components/EcoScoreBadge';

function Field({ label, children }) {
  return (
    <div>
      <label className="block text-sm font-medium text-gray-700 mb-1">{label}</label>
      {children}
    </div>
  );
}

const inputCls = 'w-full border border-gray-300 rounded-lg px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-green-400';

export default function AddEvent() {
  const navigate = useNavigate();
  const [organizers, setOrganizers] = useState([]);
  const [form, setForm] = useState({
    event_name: '', event_date: '', participant_count: '', organizer_id: '',
  });
  const [waste, setWaste] = useState({ waste_type: 'Food', weight: '' });
  const [energy, setEnergy] = useState({ units_consumed: '' });
  const [created, setCreated] = useState(null);
  const [ecoScore, setEcoScore] = useState(null);
  const [loading, setLoading] = useState(false);
  const [errors, setErrors] = useState({});

  useEffect(() => {
    api.getOrganizers().then(setOrganizers);
  }, []);

  const set = (key) => (e) => setForm((f) => ({ ...f, [key]: e.target.value }));

  const validate = () => {
    const errs = {};
    if (!form.event_name.trim())    errs.event_name = 'Required';
    if (!form.event_date)           errs.event_date = 'Required';
    if (!form.participant_count || Number(form.participant_count) <= 0)
      errs.participant_count = 'Must be > 0';
    if (!form.organizer_id)         errs.organizer_id = 'Required';
    return errs;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const errs = validate();
    if (Object.keys(errs).length) { setErrors(errs); return; }
    setLoading(true);
    try {
      const event = await api.createEvent({
        event_name: form.event_name,
        event_date: form.event_date,
        participant_count: Number(form.participant_count),
        organizer_id: Number(form.organizer_id),
      });
      setCreated(event);

      if (waste.weight) {
        await api.addWasteLog({
          event_id: event.event_id,
          waste_type: waste.waste_type,
          weight: Number(waste.weight),
        });
      }
      if (energy.units_consumed) {
        await api.addEnergyLog({
          event_id: event.event_id,
          units_consumed: Number(energy.units_consumed),
        });
      }
      if (waste.weight || energy.units_consumed) {
        const sc = await api.recalcScore(event.event_id);
        setEcoScore(sc);
      }
    } catch (err) {
      alert('Error: ' + err.message);
    } finally {
      setLoading(false);
    }
  };

  if (created) {
    return (
      <div className="max-w-xl mx-auto px-4 py-12 text-center">
        <div className="bg-white rounded-xl shadow-sm p-8">
          <div className="text-4xl mb-4">✅</div>
          <h2 className="text-xl font-bold text-gray-800 mb-1">Event Created!</h2>
          <p className="text-gray-600 mb-4">{created.event_name}</p>
          {ecoScore && (
            <div className="mb-6">
              <p className="text-sm text-gray-500 mb-2">Eco Score Computed:</p>
              <EcoScoreBadge category={ecoScore.category} score={ecoScore.score} />
            </div>
          )}
          <div className="flex gap-3 justify-center">
            <button
              onClick={() => navigate(`/events/${created.event_id}`)}
              className="bg-green-600 text-white px-4 py-2 rounded-lg text-sm hover:bg-green-700"
            >
              View Event
            </button>
            <button
              onClick={() => { setCreated(null); setEcoScore(null); setForm({ event_name:'', event_date:'', participant_count:'', organizer_id:'' }); setWaste({ waste_type:'Food', weight:'' }); setEnergy({ units_consumed:'' }); }}
              className="border border-gray-300 text-gray-600 px-4 py-2 rounded-lg text-sm hover:bg-gray-50"
            >
              Add Another
            </button>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-2xl mx-auto px-4 py-8">
      <h1 className="text-2xl font-bold text-gray-800 mb-6">Add New Event</h1>
      <form onSubmit={handleSubmit} className="space-y-6">
        {/* Event details */}
        <div className="bg-white rounded-xl shadow-sm p-6 space-y-4">
          <h2 className="font-semibold text-gray-700">Event Details</h2>
          <Field label="Event Name">
            <input className={inputCls} value={form.event_name} onChange={set('event_name')} />
            {errors.event_name && <p className="text-red-500 text-xs mt-1">{errors.event_name}</p>}
          </Field>
          <div className="grid grid-cols-2 gap-4">
            <Field label="Event Date">
              <input type="date" className={inputCls} value={form.event_date} onChange={set('event_date')} />
              {errors.event_date && <p className="text-red-500 text-xs mt-1">{errors.event_date}</p>}
            </Field>
            <Field label="Participant Count">
              <input type="number" min="1" className={inputCls} value={form.participant_count} onChange={set('participant_count')} />
              {errors.participant_count && <p className="text-red-500 text-xs mt-1">{errors.participant_count}</p>}
            </Field>
          </div>
          <Field label="Organizer">
            <select className={inputCls} value={form.organizer_id} onChange={set('organizer_id')}>
              <option value="">Select organizer…</option>
              {organizers.map((o) => (
                <option key={o.organizer_id} value={o.organizer_id}>{o.name}</option>
              ))}
            </select>
            {errors.organizer_id && <p className="text-red-500 text-xs mt-1">{errors.organizer_id}</p>}
          </Field>
        </div>

        {/* Waste data */}
        <div className="bg-white rounded-xl shadow-sm p-6 space-y-4">
          <h2 className="font-semibold text-gray-700">Waste Data <span className="text-gray-400 font-normal text-sm">(optional)</span></h2>
          <div className="grid grid-cols-2 gap-4">
            <Field label="Waste Type">
              <select className={inputCls} value={waste.waste_type} onChange={(e) => setWaste((w) => ({ ...w, waste_type: e.target.value }))}>
                <option>Food</option>
                <option>Plastic</option>
                <option>Paper</option>
                <option>Electronic</option>
                <option>Other</option>
              </select>
            </Field>
            <Field label="Weight (kg)">
              <input type="number" min="0.01" step="0.01" className={inputCls} value={waste.weight}
                onChange={(e) => setWaste((w) => ({ ...w, weight: e.target.value }))} />
            </Field>
          </div>
        </div>

        {/* Energy data */}
        <div className="bg-white rounded-xl shadow-sm p-6 space-y-4">
          <h2 className="font-semibold text-gray-700">Energy Data <span className="text-gray-400 font-normal text-sm">(optional)</span></h2>
          <Field label="Units Consumed (kWh)">
            <input type="number" min="0" step="0.1" className={inputCls} value={energy.units_consumed}
              onChange={(e) => setEnergy({ units_consumed: e.target.value })} />
          </Field>
        </div>

        <button
          type="submit"
          disabled={loading}
          className="w-full bg-green-600 text-white py-2.5 rounded-lg font-medium hover:bg-green-700 disabled:opacity-50 transition-colors"
        >
          {loading ? 'Creating…' : 'Create Event'}
        </button>
      </form>
    </div>
  );
}
