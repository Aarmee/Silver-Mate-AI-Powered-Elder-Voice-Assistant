import client from './client'

export const getLatestReport  = (elderId)          => client.get(`/api/reports/weekly/${elderId}`).then(r => r.data)
export const generateReport   = (elderId)          => client.post(`/api/reports/generate/${elderId}`).then(r => r.data)
export const getReportHistory = (elderId, limit=8) => client.get(`/api/reports/history/${elderId}?limit=${limit}`).then(r => r.data)
