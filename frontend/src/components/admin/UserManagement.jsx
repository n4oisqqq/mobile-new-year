import React, { useState, useEffect } from 'react';
import api from '../../lib/api';
import { Trash2, User, Users } from 'lucide-react';

export default function UserManagement() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);

  const fetchUsers = async () => {
    try {
      const res = await api.get('/users');
      setUsers(res.data);
    } catch (error) {
      console.error("Failed to fetch users", error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchUsers();
  }, []);

  const toggleRole = async (user) => {
    const newRole = user.role === 'admin' ? 'user' : 'admin';
    if(!window.confirm(`Change role to ${newRole}?`)) return;
    try {
      await api.patch(`/users/${user.id}`, { role: newRole });
      fetchUsers();
    } catch (error) {
      console.error("Failed to update role", error);
    }
  };

  const deleteUser = async (id) => {
    if(!window.confirm("Delete this user?")) return;
    try {
      await api.delete(`/users/${id}`);
      fetchUsers();
    } catch (error) {
      console.error("Failed to delete", error);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <h2 className="text-xl font-bold flex items-center gap-2">
          <Users className="w-5 h-5" /> User Management
        </h2>
      </div>

      <div className="overflow-x-auto border rounded-lg">
        <table className="w-full text-sm text-left">
          <thead className="bg-slate-100 text-slate-600 uppercase">
            <tr>
              <th className="px-4 py-3">User</th>
              <th className="px-4 py-3">Role</th>
              <th className="px-4 py-3">Status</th>
              <th className="px-4 py-3">Action</th>
            </tr>
          </thead>
          <tbody>
            {users.map((user) => (
              <tr key={user.id} className="border-b hover:bg-slate-50">
                <td className="px-4 py-3">
                  <div className="font-medium flex items-center gap-2">
                    <div className="w-8 h-8 rounded-full bg-slate-200 flex items-center justify-center">
                      <User className="w-4 h-4 text-slate-500" />
                    </div>
                    <div>
                      <div>{user.full_name || 'Unnamed User'}</div>
                      <div className="text-xs text-slate-400">{user.email}</div>
                    </div>
                  </div>
                </td>
                <td className="px-4 py-3">
                  <button 
                    onClick={() => toggleRole(user)}
                    className={`px-2 py-1 rounded text-xs font-semibold uppercase transition-colors
                      ${user.role === 'admin' ? 'bg-purple-100 text-purple-800 hover:bg-purple-200' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'}
                    `}
                  >
                    {user.role}
                  </button>
                </td>
                <td className="px-4 py-3">
                  <span className={`w-2 h-2 rounded-full inline-block mr-2 ${user.is_active ? 'bg-green-500' : 'bg-red-500'}`}></span>
                  {user.is_active ? 'Active' : 'Inactive'}
                </td>
                <td className="px-4 py-3">
                  <button 
                    onClick={() => deleteUser(user.id)}
                    className="text-slate-400 hover:text-red-500"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </td>
              </tr>
            ))}
             {users.length === 0 && !loading && (
              <tr><td colSpan="4" className="text-center py-8 text-slate-400">No users found</td></tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
