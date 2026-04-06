import { Routes, Route, Navigate } from 'react-router-dom'
import { AuthProvider, useAuth } from './context/AuthContext'
import { ElderProvider } from './context/ElderContext'
import DashboardLayout from './layouts/DashboardLayout'
import LoginPage     from './pages/LoginPage'
import OverviewPage  from './pages/OverviewPage'
import EldersPage    from './pages/EldersPage'
import RemindersPage from './pages/RemindersPage'
import JournalPage   from './pages/JournalPage'
import ReportsPage   from './pages/ReportsPage'
import Spinner from './components/Spinner'

function Guard({ children }) {
  const { user, loading } = useAuth()
  if (loading) return (
    <div style={{display:'flex',alignItems:'center',justifyContent:'center',minHeight:'100vh'}}>
      <Spinner size="xl"/>
    </div>
  )
  return user ? children : <Navigate to="/login" replace/>
}

function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage/>}/>
      <Route path="/dashboard" element={
        <Guard>
          <ElderProvider>
            <DashboardLayout/>
          </ElderProvider>
        </Guard>
      }>
        <Route index              element={<OverviewPage/>}/>
        <Route path="elders"     element={<EldersPage/>}/>
        <Route path="reminders"  element={<RemindersPage/>}/>
        <Route path="journal"    element={<JournalPage/>}/>
        <Route path="reports"    element={<ReportsPage/>}/>
      </Route>
      <Route path="*" element={<Navigate to="/login" replace/>}/>
    </Routes>
  )
}

export default function App() {
  return (
    <AuthProvider>
      <AppRoutes/>
    </AuthProvider>
  )
}
