import { createContext, useContext, useState, useCallback } from 'react'
import { getElders } from '../api/index'

const Ctx = createContext(null)

export function ElderProvider({ children }) {
  const [elders,  setElders]  = useState([])
  const [loading, setLoading] = useState(false)

  const loadElders = useCallback(async () => {
    setLoading(true)
    try { setElders(await getElders() || []) }
    catch { setElders([]) }
    finally { setLoading(false) }
  }, [])

  return <Ctx.Provider value={{ elders, loading, loadElders }}>{children}</Ctx.Provider>
}

export const useElders = () => useContext(Ctx)
