import React, { useState, useEffect } from 'react';
import api from '../../lib/api';
import { Plus, Trash2, Wind } from 'lucide-react';

export default function TyphoonManagement() {
  const [typhoons, setTyphoons] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);
  const [formData, setFormData] = useState({
    name: '',
    latitude: 0,
    longitude: 0,
    intensity: '',
    signal_level: 0,
    max_wind_speed: ''
  });

  const fetchTyphoons = async () => {
    try {
      const res = await api.get('/typhoons');
      setTyphoons(res.data);
    } catch (error) {
      console.error("Failed to fetch typhoons", error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTyphoons();
  }, []);

  const handleSubmit = async (e) => {
    e.preventDefault();
    try {
      await api.post('/typhoons', formData);
      setShowForm(false);
      setFormData({ name: '', latitude: 0, longitude: 0, intensity: '', signal_level: 0, max_wind_speed: '' });
      fetchTyphoons();
    } catch (error) {
      console.error("Failed to create typhoon", error);
    }
  };

  const deleteTyphoon = async (id) => {
    if(!window.confirm("Delete this typhoon tracking?")) return;
    try {
      await api.delete(`/typhoons/${id}`);
      fetchTyphoons();
    } catch (error) {
      console.error("Failed to delete", error);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <h2 className="text-xl font-bold flex items-center gap-2">
          <Wind className="w-5 h-5" /> Typhoon Tracking
        </h2>
        <button 
          onClick={() => setShowForm(!showForm)}
          className="bg-blue-600 text-white px-3 py-2 rounded-lg text-sm flex items-center gap-1 hover:bg-blue-700"
          data-testid="add-typhoon-btn"
        >
          <Plus className="w-4 h-4" /> Add Typhoon
        </button>
      </div>

      {showForm && (
        <form onSubmit={handleSubmit} className="bg-slate-50 p-4 rounded-lg border border-slate-200 space-y-4">
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Name</label>
              <input 
                type="text" 
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.name}
                onChange={e => setFormData({...formData, name: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Intensity</label>
              <input 
                type="text" 
                className="w-full p-2 border rounded text-sm"
                placeholder="e.g. Severe Tropical Storm"
                value={formData.intensity}
                onChange={e => setFormData({...formData, intensity: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Signal Level</label>
              <select 
                className="w-full p-2 border rounded text-sm"
                value={formData.signal_level}
                onChange={e => setFormData({...formData, signal_level: parseInt(e.target.value)})}
              >
                {[0, 1, 2, 3, 4, 5].map(n => <option key={n} value={n}>{n}</option>)}
              </select>
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Wind Speed</label>
              <input 
                type="text" 
                className="w-full p-2 border rounded text-sm"
                placeholder="e.g. 150 km/h"
                value={formData.max_wind_speed}
                onChange={e => setFormData({...formData, max_wind_speed: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Latitude</label>
              <input 
                type="number" step="any"
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.latitude}
                onChange={e => setFormData({...formData, latitude: parseFloat(e.target.value)})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Longitude</label>
              <input 
                type="number" step="any"
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.longitude}
                onChange={e => setFormData({...formData, longitude: parseFloat(e.target.value)})}
              />
            </div>
          </div>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setShowForm(false)} className="px-3 py-2 text-sm text-slate-600 hover:bg-slate-200 rounded">Cancel</button>
            <button type="submit" className="px-3 py-2 text-sm bg-blue-600 text-white rounded hover:bg-blue-700">Save Typhoon</button>
          </div>
        </form>
      )}

      <div className="grid gap-4">
        {typhoons.map(typhoon => (
          <div key={typhoon.id} className="bg-white p-4 rounded-lg border border-slate-200 flex justify-between items-center shadow-sm">
            <div>
              <h3 className="font-bold text-slate-800">{typhoon.name}</h3>
              <p className="text-sm text-slate-500">{typhoon.intensity} • Signal #{typhoon.signal_level}</p>
              <p className="text-xs text-slate-400 mt-1">Wind: {typhoon.max_wind_speed} | Loc: {typhoon.latitude}, {typhoon.longitude}</p>
            </div>
            <button 
              onClick={() => deleteTyphoon(typhoon.id)}
              className="text-red-500 p-2 hover:bg-red-50 rounded-full"
            >
              <Trash2 className="w-5 h-5" />
            </button>
          </div>
        ))}
        {!loading && typhoons.length === 0 && (
          <div className="text-center py-8 text-slate-400">No active typhoons tracked</div>
        )}
      </div>
    </div>
  );
}
