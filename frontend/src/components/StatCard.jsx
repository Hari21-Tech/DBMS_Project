export default function StatCard({ label, value, sub, color = 'green' }) {
  const colors = {
    green:  'border-green-400 bg-green-50',
    blue:   'border-blue-400 bg-blue-50',
    yellow: 'border-yellow-400 bg-yellow-50',
    red:    'border-red-400 bg-red-50',
  };
  return (
    <div className={`rounded-xl border-l-4 p-5 shadow-sm bg-white ${colors[color]}`}>
      <p className="text-xs text-gray-500 uppercase tracking-wide mb-1">{label}</p>
      <p className="text-2xl font-bold text-gray-800">{value}</p>
      {sub && <p className="text-xs text-gray-400 mt-1">{sub}</p>}
    </div>
  );
}
