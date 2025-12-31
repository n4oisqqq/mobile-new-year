import React, { useState } from 'react';
import { AlertTriangle, MapPin, Map, Phone, Send, Users } from 'lucide-react';

import IncidentManagement from './admin/IncidentManagement';
import TyphoonManagement from './admin/TyphoonManagement';
import MapManagement from './admin/MapManagement';
import HotlineManagement from './admin/HotlineManagement';
import UserManagement from './admin/UserManagement';
import BroadcastManagement from './admin/BroadcastManagement';

export default function AdminDashboard() {
  const [activeTab, setActiveTab] = useState('incident');

  const tabs = [
    { id: 'incident', label: 'Incident Report', icon: AlertTriangle },
    { id: 'typhoon', label: 'Typhoon Tracking', icon: MapPin },
    { id: 'map', label: 'Interactive Map', icon: Map },
    { id: 'hotline', label: 'Hotline Numbers', icon: Phone },
    { id: 'broadcast', label: 'Broadcast', icon: Send },
    { id: 'users', label: 'User Management', icon: Users },
  ];

  const renderContent = () => {
    switch (activeTab) {
      case 'incident': return <IncidentManagement />;
      case 'typhoon': return <TyphoonManagement />;
      case 'map': return <MapManagement />;
      case 'hotline': return <HotlineManagement />;
      case 'users': return <UserManagement />;
      case 'broadcast': return <BroadcastManagement />;
      default: return <IncidentManagement />;
    }
  };

  return (
    <div className="min-h-screen bg-slate-50 flex flex-col mx-auto w-full">
      {/* Header */}
      <header className="bg-blue-950 text-white p-4 shadow-lg flex items-center justify-center relative">
        <h1 className="text-xl font-bold text-center">Admin Dashboard</h1>
      </header>

      {/* Tab Navigation - Scrollable on mobile, centered on desktop */}
      <nav className="bg-white border-b border-slate-200 px-4 py-2 sticky top-0 z-10 shadow-sm overflow-x-auto">
        <div className="flex justify-start md:justify-center gap-2 min-w-max md:min-w-0">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const isActive = activeTab === tab.id;
            return (
              <button
                key={tab.id}
                onClick={() => setActiveTab(tab.id)}
                className={`flex flex-col md:flex-row items-center gap-2 px-4 py-2 rounded-lg transition-all duration-200
                  ${isActive 
                    ? 'text-blue-600 bg-blue-50 shadow-sm ring-1 ring-blue-100' 
                    : 'text-slate-500 hover:bg-slate-50 hover:text-slate-700'
                  }`}
              >
                <Icon className={`w-5 h-5 ${isActive ? 'stroke-2' : 'stroke-1.5'}`} />
                <span className={`text-xs md:text-sm font-medium ${isActive ? 'font-semibold' : ''}`}>{tab.label}</span>
              </button>
            );
          })}
        </div>
      </nav>

      {/* Main Content */}
      <main className="flex-1 p-4 md:p-8 max-w-7xl mx-auto w-full">
        <div className="bg-white rounded-xl shadow-sm border border-slate-200 p-6 min-h-[500px]">
          {renderContent()}
        </div>
      </main>
    </div>
  );
}
