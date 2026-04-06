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
        <div className={s.logoIcon}>
          <svg viewBox="0 0 24 24" fill="none" width="22" height="22">
            <path d="M12 21.593c-5.63-5.539-11-10.297-11-14.402 0-3.791 3.068-5.191 5.281-5.191 1.312 0 4.151.501 5.719 4.457 1.59-3.968 4.464-4.447 5.726-4.447 2.54 0 5.274 1.621 5.274 5.181 0 4.069-5.136 8.625-11 14.402z"
              fill="url(#hg)" />
            <defs>
              <linearGradient id="hg" x1="1" y1="2" x2="23" y2="22" gradientUnits="userSpaceOnUse">
                <stop stopColor="#B57BFF"/><stop offset="1" stopColor="#E8A020"/>
              </linearGradient>
            </defs>
          </svg>
        </div>
        <div>
          <div className={s.logoName}>Silver-Mate</div>
          <div className={s.logoSub}>Caregiver Dashboard</div>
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
