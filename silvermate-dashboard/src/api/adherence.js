import client from './client'

export const getAdherenceStats = (elderId, days = 30) => client.get(`/api/adherence/stats/${elderId}?days=${days}`).then(r => r.data)
export const getAdherenceLogs  = (elderId, days = 7)  => client.get(`/api/adherence/elder/${elderId}?days=${days}`).then(r => r.data)

export const adherenceApi = {
  getStreak: (elderId) => client.get(`/api/adherence/streak/${elderId}`).then(r => r.data),
}
