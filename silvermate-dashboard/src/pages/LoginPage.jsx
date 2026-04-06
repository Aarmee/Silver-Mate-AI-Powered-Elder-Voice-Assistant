import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { login, register } from '../api/index'
import { useAuth } from '../context/AuthContext'
import Input from '../components/Input'
import Alert from '../components/Alert'
import s from './LoginPage.module.css'

export default function LoginPage() {
  const [tab,  setTab]  = useState('login')
  const [form, setForm] = useState({ name:'', email:'', phone:'', password:'', confirm:'' })
  const [busy, setBusy] = useState(false)
  const [err,  setErr]  = useState('')
  const [ok,   setOk]   = useState('')
  const { saveAuth } = useAuth()
  const navigate     = useNavigate()

  const up = k => e => setForm(p => ({ ...p, [k]: e.target.value }))

  async function submit(e) {
    e.preventDefault()
    setErr(''); setOk(''); setBusy(true)
    try {
      if (tab === 'login') {
        const d = await login(form.email, form.password)
        saveAuth(d)
        navigate('/dashboard')
      } else {
        if (!form.name.trim())              { setErr('Name is required'); return }
        if (form.password.length < 8)       { setErr('Password must be at least 8 characters'); return }
        if (form.password !== form.confirm) { setErr('Passwords do not match'); return }
        const d = await register(form.name, form.email, form.password, form.phone)
        saveAuth(d)
        setOk('Account created! Redirecting…')
        setTimeout(() => navigate('/dashboard'), 1000)
      }
    } catch (e) { setErr(e.message) }
    finally { setBusy(false) }
  }

  function switchTab(t) { setTab(t); setErr(''); setOk('') }

  return (
    <div className={s.page}>
      <div className={s.blob1} /><div className={s.blob2} />

      <div className={s.box}>
        {/* Logo */}
        <div className={s.logoWrap}>
          <div className={s.logoRing}>
            <div className={s.logoInner}>
              <svg viewBox="0 0 24 24" fill="none" width="32" height="32">
                <path d="M12 21.593c-5.63-5.539-11-10.297-11-14.402 0-3.791 3.068-5.191 5.281-5.191 1.312 0 4.151.501 5.719 4.457 1.59-3.968 4.464-4.447 5.726-4.447 2.54 0 5.274 1.621 5.274 5.181 0 4.069-5.136 8.625-11 14.402z"
                  fill="url(#lg)"/>
                <defs><linearGradient id="lg" x1="1" y1="2" x2="23" y2="22" gradientUnits="userSpaceOnUse">
                  <stop stopColor="#B57BFF"/><stop offset="1" stopColor="#E8A020"/>
                </linearGradient></defs>
              </svg>
            </div>
          </div>
          <div className={`${s.logoTitle} fade-in`}>Silver-Mate</div>
          <div className={`${s.logoSub} fade-in`}>Caregiver Dashboard</div>
        </div>

        {/* Card */}
        <div className={`${s.card} fade-in`}>
          {/* Tabs */}
          <div className={s.tabs}>
            {['login','register'].map(t => (
              <button key={t} className={`${s.tabBtn} ${tab===t ? s.tabOn : ''}`} onClick={() => switchTab(t)}>
                {t === 'login' ? 'Sign In' : 'Register'}
              </button>
            ))}
          </div>

          <form onSubmit={submit}>
            {tab === 'register' && <>
              <Input label="Full Name" type="text" placeholder="Dr. Priya Sharma" value={form.name} onChange={up('name')} required />
              <Input label="Phone (optional)" type="tel" placeholder="9876543210" value={form.phone} onChange={up('phone')} />
            </>}
            <Input label="Email Address" type="email" placeholder="you@example.com" value={form.email} onChange={up('email')} required />
            <Input label="Password" type="password" placeholder="••••••••" value={form.password} onChange={up('password')} required />
            {tab === 'register' &&
              <Input label="Confirm Password" type="password" placeholder="••••••••" value={form.confirm} onChange={up('confirm')} required />
            }

            {err && <Alert type="error">{err}</Alert>}
            {ok  && <Alert type="success">{ok}</Alert>}

            <button type="submit" className={s.submitBtn} disabled={busy}>
              {busy
                ? <span className={s.btnSpinner} />
                : tab === 'login' ? 'Sign In →' : 'Create Account →'
              }
            </button>
          </form>

          {tab === 'register' && (
            <p className={s.note}>
              After registering, add your elders and set up medicine reminders from the dashboard.
            </p>
          )}
        </div>
      </div>
    </div>
  )
}
