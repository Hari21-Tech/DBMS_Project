import { NavLink } from 'react-router-dom';

const links = [
  { to: '/',        label: 'Dashboard' },
  { to: '/events',  label: 'Events' },
  { to: '/add',     label: 'Add Event' },
  { to: '/reports', label: 'Reports' },
];

export default function Navbar() {
  return (
    <nav className="bg-green-700 text-white shadow-md">
      <div className="max-w-6xl mx-auto px-4 flex items-center gap-6 h-14">
        <span className="font-bold text-lg tracking-tight whitespace-nowrap">
          EcoEvent DB
        </span>
        <div className="flex gap-1">
          {links.map(({ to, label }) => (
            <NavLink
              key={to}
              to={to}
              end={to === '/'}
              className={({ isActive }) =>
                `px-3 py-1.5 rounded text-sm font-medium transition-colors ` +
                (isActive
                  ? 'bg-white text-green-700'
                  : 'hover:bg-green-600')
              }
            >
              {label}
            </NavLink>
          ))}
        </div>
      </div>
    </nav>
  );
}
