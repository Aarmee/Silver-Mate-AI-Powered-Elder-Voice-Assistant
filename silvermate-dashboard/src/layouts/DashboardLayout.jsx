import { Outlet } from 'react-router-dom'
import { useEffect } from 'react'
import { useElders } from '../context/ElderContext'
import Sidebar from '../components/Sidebar'
import s from './DashboardLayout.module.css'

export default function DashboardLayout() {
  const { loadElders } = useElders()
  useEffect(() => { loadElders() }, [])
  return (
    <div className={s.layout}>
      <Sidebar />
      <main className={s.main}><Outlet /></main>
    </div>
  )
}
