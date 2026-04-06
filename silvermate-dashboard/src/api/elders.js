import client from './client'

export const getElders    = ()        => client.get('/api/elders/').then(r => r.data)
export const createElder  = (data)    => client.post('/api/elders/', data).then(r => r.data)
export const updateElder  = (id, data)=> client.put(`/api/elders/${id}`, data).then(r => r.data)
export const deleteElder  = (id)      => client.delete(`/api/elders/${id}`)
