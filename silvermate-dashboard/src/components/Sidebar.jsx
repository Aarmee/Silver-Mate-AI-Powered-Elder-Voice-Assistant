import { NavLink, useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'
import s from './Sidebar.module.css'

const NAV = [
  { to:'/dashboard',            end:true,  label:'Overview',   icon:'▦' },
  { to:'/dashboard/elders',               label:'Elders',     icon:'👥' },
  { to:'/dashboard/reminders',            label:'Reminders',  icon:'🔔' },
  { to:'/dashboard/journal',              label:'Journal',    icon:'📖' },
  { to:'/dashboard/reports',              label:'Reports',    icon:'📊' },
]

export default function Sidebar() {
  const { user, logout } = useAuth()
  const navigate = useNavigate()

  return (
    <aside className={s.sidebar}>
      {/* Logo */}
      <div className={s.logo}>
        <div className={s.logoGradient}>
          <div className={s.logoIcon}>👴</div>
          <div>
            <div className={s.logoName}>Silver-Mate</div>
            <div className={s.logoSub}>Caregiver Dashboard</div>
          </div>
        </div>
      </div>

      {/* Nav */}
      <nav className={s.nav}>
        <div className={s.navSection}>MAIN MENU</div>
        {NAV.map(item => (
          <NavLink key={item.to} to={item.to} end={item.end}
            className={({ isActive }) => `${s.link} ${isActive ? s.active : ''}`}>
            <span className={s.linkIcon}>{item.icon}</span>
            {item.label}
          </NavLink>
        ))}
      </nav>

      {/* Footer */}
      <div className={s.foot}>
        <div className={s.userBox}>
          <div className={s.userAvatar}>{(user?.name||'C')[0].toUpperCase()}</div>
          <div className={s.userInfo}>
            <div className={s.userName}>{user?.name || 'Caregiver'}</div>
            <div className={s.userRole}>Caregiver</div>
          </div>
        </div>
        <button className={s.logoutBtn} onClick={() => { logout(); navigate('/login') }}>
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"
            width="15" height="15" strokeLinecap="round" strokeLinejoin="round">
            <path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>
            <polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>
          </svg>
          Sign Out
        </button>
      </div>
    </aside>
  )
}
