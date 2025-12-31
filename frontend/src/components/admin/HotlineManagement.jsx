import React, { useState, useEffect } from 'react';
import api from '../../lib/api';
import { Plus, Trash2, Phone } from 'lucide-react';

export default function HotlineManagement() {
  const [hotlines, setHotlines] = useState([]);
  const [loading, setLoading] = useState(true);
  const [showForm, setShowForm] = useState(false);
  const [formData, setFormData] = useState({
    label: '',
    number: '',
    category: 'emergency',
    description: ''
  });

  const fetchHotlines = async () => {
    try {
      const res = await api.get('/hotlines');
      setHotlines(res.data);
    } catch (error) {
      console.error("Failed to fetch hotlines", error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchHotlines();
  }, []);

  const handleSubmit = async (e) => {
    e.preventDefault();
    try {
      await api.post('/hotlines', formData);
      setShowForm(false);
      setFormData({ label: '', number: '', category: 'emergency', description: '' });
      fetchHotlines();
    } catch (error) {
      console.error("Failed to create hotline", error);
    }
  };

  const deleteHotline = async (id) => {
    if(!window.confirm("Delete this hotline?")) return;
    try {
      await api.delete(`/hotlines/${id}`);
      fetchHotlines();
    } catch (error) {
      console.error("Failed to delete", error);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <h2 className="text-xl font-bold flex items-center gap-2">
          <Phone className="w-5 h-5" /> Emergency Hotlines
        </h2>
        <button 
          onClick={() => setShowForm(!showForm)}
          className="bg-blue-600 text-white px-3 py-2 rounded-lg text-sm flex items-center gap-1 hover:bg-blue-700"
          data-testid="add-hotline-btn"
        >
          <Plus className="w-4 h-4" /> Add Hotline
        </button>
      </div>

      {showForm && (
        <form onSubmit={handleSubmit} className="bg-slate-50 p-4 rounded-lg border border-slate-200 space-y-4">
          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Label</label>
              <input 
                type="text" 
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.label}
                onChange={e => setFormData({...formData, label: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Number</label>
              <input 
                type="text" 
                required
                className="w-full p-2 border rounded text-sm"
                value={formData.number}
                onChange={e => setFormData({...formData, number: e.target.value})}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Category</label>
              <select 
                className="w-full p-2 border rounded text-sm"
                value={formData.category}
                onChange={e => setFormData({...formData, category: e.target.value})}
              >
                <option value="emergency">Emergency</option>
                <option value="police">Police</option>
                <option value="fire">Fire</option>
                <option value="medical">Medical</option>
                <option value="local">Local LGU</option>
                <option value="other">Other</option>
              </select>
            </div>
            <div>
              <label className="block text-xs font-medium text-slate-500 mb-1">Description</label>
              <input 
                type="text" 
                className="w-full p-2 border rounded text-sm"
                value={formData.description}
                onChange={e => setFormData({...formData, description: e.target.value})}
              />
            </div>
          </div>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setShowForm(false)} className="px-3 py-2 text-sm text-slate-600 hover:bg-slate-200 rounded">Cancel</button>
            <button type="submit" className="px-3 py-2 text-sm bg-blue-600 text-white rounded hover:bg-blue-700">Save Hotline</button>
          </div>
        </form>
      )}

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {hotlines.map((hotline) => (
          <div key={hotline.id} className="p-4 border rounded-lg hover:shadow-md transition-shadow flex justify-between items-start bg-white">
            <div>
              <div className="font-bold text-lg text-blue-900">{hotline.number}</div>
              <div className="font-medium text-slate-800">{hotline.label}</div>
              <div className="text-xs text-slate-500 mt-1 uppercase tracking-wider">{hotline.category}</div>
              {hotline.description && <div className="text-sm text-slate-600 mt-1">{hotline.description}</div>}
            </div>
            <button 
              onClick={() => deleteHotline(hotline.id)}
              className="text-slate-400 hover:text-red-500"
            >
              <Trash2 className="w-4 h-4" />
            </button>
          </div>
        ))}
         {hotlines.length === 0 && !loading && (
          <div className="col-span-2 text-center py-8 text-slate-400">No hotlines configured</div>
        )}
      </div>
    </div>
  );
}
