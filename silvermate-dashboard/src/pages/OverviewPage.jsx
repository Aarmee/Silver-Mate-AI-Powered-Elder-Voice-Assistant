import { useState, useEffect } from 'react'
import { BarChart, Bar, XAxis, YAxis, Tooltip, CartesianGrid, ResponsiveContainer } from 'recharts'
import { useElders } from '../context/ElderContext'
import { getAdherenceStats, getAdherenceLogs } from '../api/index'
import { adherenceApi } from '../api/adherence'
import PageHeader from '../components/PageHeader'
import Card, { StatCard, SectionTitle } from '../components/Card'
import s from './OverviewPage.module.css'

const DAYS = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']

export default function OverviewPage() {
  const { elders }           = useElders()
  const [selId, setSel]      = useState(null)
  const [stats, setStats]    = useState(null)
  const [streak, setStreak]  = useState(null)
  const [logs,  setLogs]     = useState([])
  const [loading,setLoading] = useState(false)

  useEffect(() => { if (elders.length && !selId) setSel(elders[0].id) }, [elders])

  useEffect(() => {
    if (!selId) return
    setLoading(true)
    Promise.all([
      getAdherenceStats(selId, 30).catch(() => null),
      getAdherenceLogs(selId, 7).catch(() => []),
      adherenceApi.getStreak(selId).catch(() => null),
    ]).then(([st, lg, sk]) => {
      setStats(st)
      setLogs(lg || [])
      setStreak(sk)
    }).finally(() => setLoading(false))
  }, [selId])

  const chartData = (() => {
    const map = {}
    for (let i = 6; i >= 0; i--) {
      const d = new Date(); d.setDate(d.getDate() - i)
      const k = DAYS[d.getDay() === 0 ? 6 : d.getDay() - 1]
      map[k] = { day: k, taken: 0, missed: 0 }
    }
    logs.forEach(l => {
      const d = new Date(l.logged_at)
      const k = DAYS[d.getDay() === 0 ? 6 : d.getDay() - 1]
      if (map[k]) {
        if (l.status === 'taken')  map[k].taken++
        if (l.status === 'missed') map[k].missed++
      }
    })
    return Object.values(map)
  })()

  const pct   = stats?.adherence_percent ?? 0
  const elder = elders.find(e => e.id === selId)
  const streakDays = streak?.streak_days ?? 0

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader
        title="Overview"
        subtitle={`${elders.length} elder${elders.length !== 1 ? 's' : ''} under care`}
        action={
          <div className={s.pills}>
            {elders.map(e => (
              <button
                key={e.id}
                className={`${s.pill} ${selId === e.id ? s.pillOn : ''}`}
                onClick={() => setSel(e.id)}
              >
                {e.name}
              </button>
            ))}
          </div>
        }
      />

      {!loading && !elders.length && (
        <div className={s.empty}>
          <span>👴</span>
          <h3>No elders yet</h3>
          <p>Go to Elders tab to add the first profile.</p>
        </div>
      )}

      {selId && <>
        {/* Stats grid */}
        <div className={s.statsGrid}>
          {loading
            ? [0,1,2,3].map(i => <div key={i} className="skel" style={{height:105,borderRadius:20}}/>)
            : [
                { label:'Adherence (30d)', value:`${pct}%`,        sub:`${stats?.taken||0}/${stats?.total||0} doses`,          accent:'var(--green)',  icon:'💊' },
                { label:'Medicine Streak', value:`${streakDays}d`, sub: streakDays > 0 ? `🔥 ${streakDays} day streak!` : 'No streak yet', accent: streakDays >= 7 ? 'var(--amber)' : streakDays > 0 ? 'var(--green)' : 'var(--t2)', icon:'🔥' },
                { label:'Voice Sessions', value:stats?.total||0,   sub:'Journal entries (30d)',                                accent:'var(--teal)',   icon:'📖' },
                { label:'Missed (30d)',   value:stats?.missed||0,  sub:stats?.missed>0?'⚠ Needs attention':'All on track',     accent:stats?.missed>0?'var(--rose)':'var(--green)', icon:'⚠️' },
              ].map((st, i) => <StatCard key={st.label} delay={i+1} {...st}/>)
          }
        </div>

        {/* Adherence progress bar */}
        {!loading && (
          <Card className={`${s.adherCard} slide-up d1`}>
            <div className={s.adherHead}>
              <div>
                <div className={s.adherLabel}>Medicine Adherence — {elder?.name}</div>
                <div className={s.adherSub}>Last 30 days</div>
              </div>
              <span className={s.adherPct} style={{
                color: pct >= 80 ? 'var(--green)' : pct >= 50 ? 'var(--amber)' : 'var(--rose)'
              }}>
                {pct}%
              </span>
            </div>
            <div className={s.progTrack}>
              <div className={s.progFill} style={{
                width: `${pct}%`,
                background: pct >= 80 ? 'var(--green)' : pct >= 50 ? 'var(--amber)' : 'var(--rose)'
              }}/>
            </div>
            <div className={s.adherNums}>
              {[
                ['Taken',   stats?.taken   || 0, 'var(--green)'],
                ['Missed',  stats?.missed  || 0, 'var(--rose)'],
                ['Snoozed', stats?.snoozed || 0, 'var(--amber-lt)'],
                ['Total',   stats?.total   || 0, 'var(--t0)'],
              ].map(([l, v, c]) => (
                <div key={l} className={s.numChip}>
                  <span style={{fontSize:22, fontWeight:900, color:c}}>{v}</span>
                  <span style={{fontSize:11, color:'var(--t2)', fontWeight:700, textTransform:'uppercase', letterSpacing:'.5px'}}>{l}</span>
                </div>
              ))}
            </div>
          </Card>
        )}

        {/* Streak banner */}
        {!loading && streakDays > 0 && (
          <Card className="slide-up d2" style={{
            background: 'linear-gradient(135deg, rgba(245,158,11,0.15), rgba(16,185,129,0.1))',
            border: '1px solid rgba(245,158,11,0.3)',
            textAlign: 'center',
            padding: '20px'
          }}>
            <div style={{fontSize: 40}}>🔥</div>
            <div style={{fontSize: 28, fontWeight: 900, color: 'var(--amber)', marginTop: 4}}>
              {streakDays} Day Streak!
            </div>
            <div style={{fontSize: 13, color: 'var(--t2)', marginTop: 4}}>
              {elder?.name} has taken all medicines for {streakDays} consecutive day{streakDays !== 1 ? 's' : ''}
            </div>
          </Card>
        )}

        {/* 7-Day Adherence Chart */}
        <div className={s.chartsRow}>
          <Card className="slide-up d3" style={{gridColumn: '1 / -1'}}>
            <SectionTitle>7-Day Medicine Adherence</SectionTitle>
            {loading ? <div className="skel" style={{height:220}}/> : (
              <ResponsiveContainer width="100%" height={220}>
                <BarChart data={chartData} barGap={4} barCategoryGap="30%">
                  <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,.05)" vertical={false}/>
                  <XAxis dataKey="day" tick={{fill:'var(--t2)',fontSize:11}} axisLine={false} tickLine={false}/>
                  <YAxis tick={{fill:'var(--t2)',fontSize:11}} axisLine={false} tickLine={false}/>
                  <Tooltip cursor={{fill:'rgba(255,255,255,.04)'}}/>
                  <Bar dataKey="taken"  name="Taken"  fill="#22C55E" radius={[5,5,0,0]}/>
                  <Bar dataKey="missed" name="Missed" fill="#F43F5E" radius={[5,5,0,0]}/>
                </BarChart>
              </ResponsiveContainer>
            )}
          </Card>
        </div>
      </>}
    </div>
  )
}
