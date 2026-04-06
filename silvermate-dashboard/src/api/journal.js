import client from './client'

export const getJournalEntries = (elderId, limit = 30) => client.get(`/api/journal/elder/${elderId}?limit=${limit}`).then(r => r.data)
export const getMoodSummary    = (elderId, days = 7)   => client.get(`/api/journal/summary/${elderId}?days=${days}`).then(r => r.data)
