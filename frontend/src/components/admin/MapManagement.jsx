import React, { useState, useEffect } from 'react';
import api from '../../lib/api';
import { Plus, Trash2, MapPin } from 'lucide-react';

export default function MapManagement() {
  const [facilities, setFacilities] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);
  const [formData, setFormData] = useState({
    name: '',
    type: 'evacuation',
    address: '',
    latitude: 0,
    longitude: 0,
    capacity: ''
  });

  const fetchFacilities = async () => {
    try {
      const res = await api.get('/facilities');
      setFacilities(res.data);
    } catch (error) {
      console.error("Failed to fetch facilities", error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchFacilities();
  }, []);

  const handleSubmit = async (e) => {
    e.preventDefault();
    try {
      await api.post('/facilities', formData);
      setShowForm(false);
      setFormData({ name: '', type: 'evacuation', address: '', latitude: 0, longitude: 0, capacity: '' });
      fetchFacilities();
    } catch (error) {
      console.error("Failed to create facility", error);
    }
  };

  const deleteFacility = async (id) => {
    if(!window.confirm("Delete this facility?")) return;
    try {
      await api.delete(`/facilities/${id}`);
      fetchFacilities();
    } catch (error) {
      console.error("Failed to delete", error);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <h2 className="text-xl font-bold flex items-center gap-2">
          <MapPin className="w-5 h-5" /> Facility Mapping
        </h2>
        <button 
          onClick={() => setShowForm(!showForm)}
          className="bg-blue-600 text-white px-3 py-2 rounded-lg text-sm flex items-center gap-1 hover:bg-blue-700"
          data-testid="add-facility-btn"
        >
          <Plus className="w-4 h-4" /> Add Facility
        </button>
      </div>

      {showForm && (
        <form onSubmit={handleSubmit} className="bg-slate-50 p-4 rounded-lg border border-slate-200 space-y-4">
          <div className="grid grid-cols-2 gap-4">
            <div className="col-span-2">
              <label className="block text-xs font-medium text-slate-500 mb-1">Facility Name</label>
              <input 
                type="text" 
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.name}
                onChange={e => setFormData({...formData, name: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Type</label>
              <select 
                className="w-full p-2 border rounded text-sm"
                value={formData.type}
                onChange={e => setFormData({...formData, type: e.target.value})}
              >
                <option value="evacuation">Evacuation Center</option>
                <option value="hospital">Hospital/Clinic</option>
                <option value="police">Police Station</option>
                <option value="fire">Fire Station</option>
                <option value="government">Government Office</option>
              </select>
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Capacity</label>
              <input 
                type="text" 
                className="w-full p-2 border rounded text-sm"
                placeholder="e.g. 100 pax"
                value={formData.capacity}
                onChange={e => setFormData({...formData, capacity: e.target.value})}
              />
            </div>
            <div className="col-span-2">
              <label className="block text-xs font-medium text-slate-500 mb-1">Address</label>
              <input 
                type="text" 
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.address}
                onChange={e => setFormData({...formData, address: e.target.value})}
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
            <button type="submit" className="px-3 py-2 text-sm bg-blue-600 text-white rounded hover:bg-blue-700">Save Facility</button>
          </div>
        </form>
      )}

      <div className="overflow-x-auto border rounded-lg">
        <table className="w-full text-sm text-left">
          <thead className="bg-slate-100 text-slate-600 uppercase">
            <tr>
              <th className="px-4 py-3">Name</th>
              <th className="px-4 py-3">Type</th>
              <th className="px-4 py-3">Location</th>
              <th className="px-4 py-3">Action</th>
            </tr>
          </thead>
          <tbody>
            {facilities.map((fac) => (
              <tr key={fac.id} className="border-b hover:bg-slate-50">
                <td className="px-4 py-3">
                  <div className="font-medium">{fac.name}</div>
                  <div className="text-xs text-slate-400">{fac.address}</div>
                </td>
                <td className="px-4 py-3">
                  <span className="capitalize px-2 py-1 bg-slate-100 rounded text-xs">{fac.type}</span>
                </td>
                <td className="px-4 py-3 text-xs text-slate-500">
                  {fac.latitude.toFixed(4)}, {fac.longitude.toFixed(4)}
                </td>
                <td className="px-4 py-3">
                  <button 
                    onClick={() => deleteFacility(fac.id)}
                    className="text-red-500 hover:text-red-700"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </td>
              </tr>
            ))}
            {facilities.length === 0 && !loading && (
              <tr><td colSpan="4" className="text-center py-4 text-slate-400">No facilities found</td></tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
