import { createContext, useContext, useState, useEffect } from 'react'
import { getMe } from '../api/index'

const Ctx = createContext(null)

export function AuthProvider({ children }) {
  const [user,    setUser]    = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    const t = localStorage.getItem('sm_token')
    if (!t) { setLoading(false); return }
    getMe().then(setUser).catch(()=>localStorage.clear()).finally(()=>setLoading(false))
  }, [])

  const saveAuth = d => {
    localStorage.setItem('sm_token',   d.access_token)
    localStorage.setItem('sm_name',    d.user_name)
    localStorage.setItem('sm_user_id', String(d.user_id))
    setUser({ id: d.user_id, name: d.user_name })
  }
  const logout = () => { localStorage.clear(); setUser(null) }

  return <Ctx.Provider value={{ user, loading, saveAuth, logout }}>{children}</Ctx.Provider>
}

export const useAuth = () => useContext(Ctx)
