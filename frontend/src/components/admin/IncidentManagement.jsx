import React, { useState, useEffect } from 'react';
import api from '../../lib/api';
import { CheckCircle, XCircle, AlertTriangle, Loader2 } from 'lucide-react';

export default function IncidentManagement() {
  const [incidents, setIncidents] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetchIncidents = async () => {
    try {
      const res = await api.get('/incidents');
      setIncidents(res.data);
    } catch (error) {
      console.error("Failed to fetch incidents", error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchIncidents();
  }, []);

  const updateStatus = async (id, status) => {
    try {
      await api.patch(`/incidents/${id}`, { status });
      fetchIncidents();
    } catch (error) {
      console.error("Failed to update status", error);
    }
  };

  const deleteIncident = async (id) => {
    if(!window.confirm("Are you sure?")) return;
    try {
      await api.delete(`/incidents/${id}`);
      fetchIncidents();
    } catch (error) {
      console.error("Failed to delete", error);
    }
  };

  if (loading) return <div className="flex justify-center p-8"><Loader2 className="animate-spin h-8 w-8 text-blue-500" /></div>;

  return (
    <div className="space-y-4">
      <div className="flex justify-between items-center">
        <h2 className="text-xl font-bold">Incident Reports</h2>
        <button onClick={fetchIncidents} className="text-sm text-blue-600 hover:underline">Refresh</button>
      </div>

      <div className="overflow-x-auto border rounded-lg">
        <table className="w-full text-sm text-left">
          <thead className="bg-slate-100 text-slate-600 uppercase">
            <tr>
              <th className="px-4 py-3">Type</th>
              <th className="px-4 py-3">Reporter</th>
              <th className="px-4 py-3">Description</th>
              <th className="px-4 py-3">Status</th>
              <th className="px-4 py-3">Actions</th>
            </tr>
          </thead>
          <tbody>
            {incidents.map((incident) => (
              <tr key={incident.id} className="border-b hover:bg-slate-50">
                <td className="px-4 py-3 font-medium">{incident.incident_type}</td>
                <td className="px-4 py-3">
                  <div className="font-medium">{incident.reporter_name}</div>
                  <div className="text-xs text-slate-400">{incident.reporter_phone}</div>
                </td>
                <td className="px-4 py-3 truncate max-w-xs" title={incident.description}>
                  {incident.description}
                </td>
                <td className="px-4 py-3">
                  <span className={`px-2 py-1 rounded-full text-xs font-semibold
                    ${incident.status === 'new' ? 'bg-yellow-100 text-yellow-800' : ''}
                    ${incident.status === 'in-progress' ? 'bg-blue-100 text-blue-800' : ''}
                    ${incident.status === 'resolved' ? 'bg-green-100 text-green-800' : ''}
                  `}>
                    {incident.status}
                  </span>
                </td>
                <td className="px-4 py-3 flex gap-2">
                  {incident.status === 'new' && (
                    <button 
                      onClick={() => updateStatus(incident.id, 'in-progress')}
                      className="p-1 hover:bg-blue-100 rounded text-blue-600"
                      title="Mark In Progress"
                      data-testid={`verify-btn-${incident.id}`}
                    >
                      <CheckCircle className="w-4 h-4" />
                    </button>
                  )}
                  {incident.status !== 'resolved' && (
                    <button 
                      onClick={() => updateStatus(incident.id, 'resolved')}
                      className="p-1 hover:bg-green-100 rounded text-green-600"
                      title="Resolve"
                      data-testid={`resolve-btn-${incident.id}`}
                    >
                      <CheckCircle className="w-4 h-4" />
                    </button>
                  )}
                  <button 
                    onClick={() => deleteIncident(incident.id)}
                    className="p-1 hover:bg-red-100 rounded text-red-600"
                    title="Delete"
                    data-testid={`delete-btn-${incident.id}`}
                  >
                    <XCircle className="w-4 h-4" />
                  </button>
                </td>
              </tr>
            ))}
            {incidents.length === 0 && (
              <tr>
                <td colSpan="5" className="px-4 py-8 text-center text-slate-400">No incidents reported</td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
