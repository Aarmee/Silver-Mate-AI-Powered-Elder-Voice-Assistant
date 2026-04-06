import axios from 'axios'
const BASE = import.meta.env.VITE_API_URL || 'http://localhost:8000'
const client = axios.create({ baseURL: BASE, timeout: 20000, headers: { 'Content-Type': 'application/json' } })
client.interceptors.request.use(cfg => {
  const t = localStorage.getItem('sm_token')
  if (t) cfg.headers.Authorization = `Bearer ${t}`
  return cfg
})
client.interceptors.response.use(r => r, err => {
  if (err.response?.status === 401) { localStorage.clear(); window.location.href = '/login' }
  return Promise.reject(new Error(err.response?.data?.detail || err.message || 'Request failed'))
})
export default client
