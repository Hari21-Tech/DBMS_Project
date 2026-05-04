const BASE = '/api';

async function req(path, options = {}) {
  const res = await fetch(`${BASE}${path}`, {
    headers: { 'Content-Type': 'application/json' },
    ...options,
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({ detail: res.statusText }));
    throw new Error(err.detail || 'Request failed');
  }
  return res.json();
}

export const api = {
  getOrganizers:    ()           => req('/organizers'),
  getEvents:        ()           => req('/events'),
  getEvent:         (id)         => req(`/events/${id}`),
  createEvent:      (data)       => req('/events', { method: 'POST', body: JSON.stringify(data) }),
  addWasteLog:      (data)       => req('/waste-log', { method: 'POST', body: JSON.stringify(data) }),
  addEnergyLog:     (data)       => req('/energy-log', { method: 'POST', body: JSON.stringify(data) }),
  getRankings:      ()           => req('/reports/rankings'),
  getAnnualSummary: (year)       => req(`/reports/annual/${year}`),
  getAuditLog:      ()           => req('/audit-log'),
  recalcScore:      (id)         => req(`/events/${id}/recalculate-score`, { method: 'POST' }),
};
