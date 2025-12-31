import React, { useState } from 'react';
import api from '../../lib/api';
import { Send, Radio } from 'lucide-react';

export default function BroadcastManagement() {
  const [formData, setFormData] = useState({
    title: '',
    message: '',
    type: 'info'
  });
  const [status, setStatus] = useState(null); // success, error

  const handleSubmit = async (e) => {
    e.preventDefault();
    setStatus('sending');
    try {
      await api.post('/broadcasts', formData);
      setStatus('success');
      setFormData({ title: '', message: '', type: 'info' });
      setTimeout(() => setStatus(null), 3000);
    } catch (error) {
      console.error("Failed to send broadcast", error);
      setStatus('error');
    }
  };

  return (
    <div className="space-y-6 max-w-2xl mx-auto">
      <div className="text-center">
        <h2 className="text-xl font-bold flex items-center justify-center gap-2">
          <Radio className="w-6 h-6 text-blue-600" /> Public Broadcast System
        </h2>
        <p className="text-sm text-slate-500 mt-2">Send alerts and notifications to all registered users via SMS/App.</p>
      </div>

      <div className="bg-white p-6 rounded-xl border border-slate-200 shadow-sm">
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-1">Broadcast Title</label>
            <input 
              type="text" 
              required
              className="w-full p-2 border rounded-lg"
              placeholder="e.g. Typhoon Warning Signal #1"
              value={formData.title}
              onChange={e => setFormData({...formData, title: e.target.value})}
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-1">Alert Level</label>
            <div className="flex gap-4">
              {['info', 'warning', 'alert'].map((type) => (
                <label key={type} className="flex items-center gap-2 cursor-pointer">
                  <input 
                    type="radio" 
                    name="type" 
                    value={type}
                    checked={formData.type === type}
                    onChange={e => setFormData({...formData, type: e.target.value})}
                    className="text-blue-600"
                  />
                  <span className="capitalize text-sm">{type}</span>
                </label>
              ))}
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-1">Message Content</label>
            <textarea 
              required
              rows="4"
              className="w-full p-2 border rounded-lg"
              placeholder="Enter your message here..."
              value={formData.message}
              onChange={e => setFormData({...formData, message: e.target.value})}
            ></textarea>
            <p className="text-xs text-slate-400 text-right mt-1">{formData.message.length} characters</p>
          </div>

          <button 
            type="submit" 
            disabled={status === 'sending'}
            className="w-full bg-blue-600 text-white py-3 rounded-lg font-semibold hover:bg-blue-700 transition-colors flex items-center justify-center gap-2"
          >
            {status === 'sending' ? 'Sending...' : <><Send className="w-4 h-4" /> Send Broadcast</>}
          </button>

          {status === 'success' && (
            <div className="p-3 bg-green-50 text-green-700 rounded-lg text-center text-sm">
              Broadcast sent successfully!
            </div>
          )}
          {status === 'error' && (
            <div className="p-3 bg-red-50 text-red-700 rounded-lg text-center text-sm">
              Failed to send broadcast. Please try again.
            </div>
          )}
        </form>
      </div>
    </div>
  );
}
