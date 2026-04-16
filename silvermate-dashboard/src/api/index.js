import client from './client'

// Auth
export const login    = (email,pw)        => client.post('/api/auth/login',    {email,password:pw}).then(r=>r.data)
export const register = (name,email,pw,phone) => client.post('/api/auth/register', {name,email,password:pw,phone}).then(r=>r.data)
export const getMe    = ()                => client.get('/api/auth/me').then(r=>r.data)

// Elders
export const getElders    = ()        => client.get('/api/elders/').then(r=>r.data)
export const createElder  = d         => client.post('/api/elders/',d).then(r=>r.data)
export const updateElder  = (id,d)    => client.put(`/api/elders/${id}`,d).then(r=>r.data)
export const deleteElder  = id        => client.delete(`/api/elders/${id}`)
export const regenCreds   = id        => client.post(`/api/elders/${id}/regenerate-credentials`).then(r=>r.data)

// Reminders
export const getReminders   = id      => client.get(`/api/reminders/elder/${id}`).then(r=>r.data)
export const createReminder = d       => client.post('/api/reminders/',d).then(r=>r.data)
export const updateReminder = (id,d)  => client.put(`/api/reminders/${id}`,d).then(r=>r.data)
export const deleteReminder = id      => client.delete(`/api/reminders/${id}`)

// Adherence
export const getAdherenceStats = (id,days=30) => client.get(`/api/adherence/stats/${id}?days=${days}`).then(r=>r.data)
export const getAdherenceLogs  = (id,days=7)  => client.get(`/api/adherence/elder/${id}?days=${days}`).then(r=>r.data)

// Journal
export const getJournalEntries = (id,limit=30) => client.get(`/api/journal/elder/${id}?limit=${limit}`).then(r=>r.data)
export const getMoodSummary    = (id,days=7)   => client.get(`/api/journal/summary/${id}?days=${days}`).then(r=>r.data)
export const getDailyDigest    = (id,days=7)   => client.get(`/api/journal/daily-digest/${id}?days=${days}`).then(r=>r.data)

// Reports
export const getLatestReport  = id  => client.get(`/api/reports/weekly/${id}`).then(r=>r.data)
export const generateReport   = id  => client.post(`/api/reports/generate/${id}`).then(r=>r.data)
export const getReportHistory = (id,limit=8) => client.get(`/api/reports/history/${id}?limit=${limit}`).then(r=>r.data)
