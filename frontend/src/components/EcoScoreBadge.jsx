const styles = {
  Green:  'bg-green-100 text-green-800 border border-green-300',
  Yellow: 'bg-yellow-100 text-yellow-800 border border-yellow-300',
  Red:    'bg-red-100 text-red-800 border border-red-300',
};

export default function EcoScoreBadge({ category, score }) {
  if (!category) {
    return (
      <span className="px-2 py-0.5 rounded-full text-xs bg-gray-100 text-gray-500 border border-gray-200">
        Pending
      </span>
    );
  }
  return (
    <span className={`px-2 py-0.5 rounded-full text-xs font-semibold ${styles[category] ?? styles.Red}`}>
      {category}{score != null ? ` · ${score}` : ''}
    </span>
  );
}
