import { useState, useEffect } from 'react'
import { BarChart, Bar, XAxis, YAxis, Tooltip, CartesianGrid,
         PieChart, Pie, Cell, ResponsiveContainer } from 'recharts'
import { useElders } from '../context/ElderContext'
import { getAdherenceStats, getAdherenceLogs, getMoodSummary, getJournalEntries } from '../api/index'
import PageHeader from '../components/PageHeader'
import Card, { StatCard, SectionTitle } from '../components/Card'
import { MoodBadge } from '../components/Badge'
import s from './OverviewPage.module.css'

const DAYS = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']
const MOOD_COLOR = { happy:'#22C55E', neutral:'#B57BFF', sad:'#F43F5E', anxious:'#E8A020' }
const fmtDT = d => d ? new Date(d).toLocaleString('en-IN',{day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}) : ''

export default function OverviewPage() {
  const { elders }           = useElders()
  const [selId, setSel]       = useState(null)
  const [stats,  setStats]    = useState(null)
  const [mood,   setMood]     = useState(null)
  const [journal,setJournal]  = useState([])
  const [logs,   setLogs]     = useState([])
  const [loading,setLoading]  = useState(false)

  useEffect(() => { if (elders.length && !selId) setSel(elders[0].id) }, [elders])

  useEffect(() => {
    if (!selId) return
    setLoading(true)
    Promise.all([
      getAdherenceStats(selId,30).catch(()=>null),
      getMoodSummary(selId,7).catch(()=>null),
      getJournalEntries(selId,6).catch(()=>[]),
      getAdherenceLogs(selId,7).catch(()=>[]),
    ]).then(([st,mo,jo,lg]) => { setStats(st); setMood(mo); setJournal(jo||[]); setLogs(lg||[]) })
    .finally(() => setLoading(false))
  }, [selId])

  const chartData = (() => {
    const map = {}
    for (let i=6; i>=0; i--) {
      const d = new Date(); d.setDate(d.getDate()-i)
      const k = DAYS[d.getDay()===0?6:d.getDay()-1]
      map[k] = { day:k, taken:0, missed:0 }
    }
    logs.forEach(l => {
      const d = new Date(l.logged_at)
      const k = DAYS[d.getDay()===0?6:d.getDay()-1]
      if (map[k]) { if(l.status==='taken') map[k].taken++; if(l.status==='missed') map[k].missed++ }
    })
    return Object.values(map)
  })()

  const pie  = mood?.mood_distribution
    ? Object.entries(mood.mood_distribution).map(([k,v])=>({name:k,value:v,fill:MOOD_COLOR[k]||'#B57BFF'}))
    : []
  const pct    = stats?.adherence_percent ?? 0
  const elder  = elders.find(e=>e.id===selId)

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader title="Overview"
        subtitle={`${elders.length} elder${elders.length!==1?'s':''} under care`}
        action={
          <div className={s.pills}>
            {elders.map(e => (
              <button key={e.id} className={`${s.pill} ${selId===e.id?s.pillOn:''}`} onClick={()=>setSel(e.id)}>
                {e.name}
              </button>
            ))}
          </div>
        }
      />

      {!loading && !elders.length && (
        <div className={s.empty}>
          <span>👴</span><h3>No elders yet</h3>
          <p>Go to Elders tab to add the first profile.</p>
        </div>
      )}

      {selId && <>
        {/* Stats grid */}
        <div className={s.statsGrid}>
          {loading ? [0,1,2,3].map(i=><div key={i} className="skel" style={{height:105,borderRadius:20}}/>) : [
            { label:'Adherence (30d)', value:`${pct}%`, sub:`${stats?.taken||0}/${stats?.total||0} doses`, accent:'var(--green)', icon:'💊' },
            { label:'Dominant Mood',   value:mood?.dominant_mood||'—', sub:`Avg: ${mood?.avg_mood_score?.toFixed(2)||'—'}`, accent:MOOD_COLOR[mood?.dominant_mood]||'var(--violet-lt)', icon:'💜' },
            { label:'Journal (7d)',    value:mood?.total_entries||0, sub:'Voice sessions', accent:'var(--teal)', icon:'📖' },
            { label:'Missed (30d)',    value:stats?.missed||0, sub:stats?.missed>0?'⚠ Needs attention':'All on track', accent:stats?.missed>0?'var(--rose)':'var(--green)', icon:'⚠️' },
          ].map((st,i) => <StatCard key={st.label} delay={i+1} {...st}/>)}
        </div>

        {/* Adherence bar */}
        {!loading && (
          <Card className={`${s.adherCard} slide-up d1`}>
            <div className={s.adherHead}>
              <div>
                <div className={s.adherLabel}>Medicine Adherence — {elder?.name}</div>
                <div className={s.adherSub}>Last 30 days</div>
              </div>
              <span className={s.adherPct} style={{color:pct>=80?'var(--green)':pct>=50?'var(--amber)':'var(--rose)'}}>
                {pct}%
              </span>
            </div>
            <div className={s.progTrack}>
              <div className={s.progFill} style={{
                width:`${pct}%`,
                background:pct>=80?'var(--green)':pct>=50?'var(--amber)':'var(--rose)'
              }}/>
            </div>
            <div className={s.adherNums}>
              {[['Taken',stats?.taken||0,'var(--green)'],['Missed',stats?.missed||0,'var(--rose)'],
                ['Snoozed',stats?.snoozed||0,'var(--amber-lt)'],['Total',stats?.total||0,'var(--t0)']].map(([l,v,c])=>(
                <div key={l} className={s.numChip}>
                  <span style={{fontSize:22,fontWeight:900,color:c}}>{v}</span>
                  <span style={{fontSize:11,color:'var(--t2)',fontWeight:700,textTransform:'uppercase',letterSpacing:'.5px'}}>{l}</span>
                </div>
              ))}
            </div>
          </Card>
        )}

        {/* Charts */}
        <div className={s.chartsRow}>
          <Card className="slide-up d2">
            <SectionTitle>7-Day Adherence</SectionTitle>
            {loading ? <div className="skel" style={{height:200}}/> : (
              <ResponsiveContainer width="100%" height={200}>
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

          <Card className="slide-up d3">
            <SectionTitle>Mood (7d)</SectionTitle>
            {loading ? <div className="skel" style={{height:200}}/> : pie.length===0
              ? <p className={s.noData}>No journal data yet</p>
              : <>
                <ResponsiveContainer width="100%" height={150}>
                  <PieChart>
                    <Pie data={pie} cx="50%" cy="50%" innerRadius={40} outerRadius={62} paddingAngle={3} dataKey="value">
                      {pie.map((p,i)=><Cell key={i} fill={p.fill}/>)}
                    </Pie>
                    <Tooltip/>
                  </PieChart>
                </ResponsiveContainer>
                <div className={s.legend}>
                  {pie.map(p=>(
                    <div key={p.name} className={s.legItem}>
                      <div className={s.legDot} style={{background:p.fill}}/>
                      <span>{p.name} ({p.value})</span>
                    </div>
                  ))}
                </div>
              </>
            }
          </Card>
        </div>

        {/* Journal feed */}
        <Card className="slide-up d4">
          <SectionTitle>Recent Journal — {elder?.name}</SectionTitle>
          {loading ? [0,1,2].map(i=><div key={i} className="skel" style={{height:70,marginBottom:12}}/>) :
           journal.length===0 ? <p className={s.noData}>No journal entries yet.</p> :
           journal.map(j => (
            <div key={j.id} className={s.jEntry}>
              <div className={s.jTop}>
                <MoodBadge mood={j.mood_label}/>
                <span className={s.jTime}>{fmtDT(j.recorded_at)}</span>
              </div>
              <p className={s.jText}>"{j.raw_text.length>180 ? j.raw_text.slice(0,180)+'…' : j.raw_text}"</p>
              {j.ai_summary && <div className={s.jSummary}>{j.ai_summary}</div>}
            </div>
          ))}
        </Card>
      </>}
    </div>
  )
}
