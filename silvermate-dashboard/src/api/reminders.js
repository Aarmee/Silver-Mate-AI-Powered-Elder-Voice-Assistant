import client from './client'

export const getReminders    = (elderId)      => client.get(`/api/reminders/elder/${elderId}`).then(r => r.data)
export const createReminder  = (data)         => client.post('/api/reminders/', data).then(r => r.data)
export const updateReminder  = (id, data)     => client.put(`/api/reminders/${id}`, data).then(r => r.data)
export const deleteReminder  = (id)           => client.delete(`/api/reminders/${id}`)
