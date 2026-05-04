import { BrowserRouter, Routes, Route } from 'react-router-dom';
import Navbar from './components/Navbar';
import Dashboard from './pages/Dashboard';
import Events from './pages/Events';
import AddEvent from './pages/AddEvent';
import Reports from './pages/Reports';

export default function App() {
  return (
    <BrowserRouter>
      <div className="min-h-screen bg-slate-100">
        <Navbar />
        <main>
          <Routes>
            <Route path="/"             element={<Dashboard />} />
            <Route path="/events"       element={<Events />} />
            <Route path="/events/:id"   element={<Events />} />
            <Route path="/add"          element={<AddEvent />} />
            <Route path="/reports"      element={<Reports />} />
          </Routes>
        </main>
      </div>
    </BrowserRouter>
  );
}
