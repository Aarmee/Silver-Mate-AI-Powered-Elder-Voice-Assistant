import { useState, useEffect } from 'react'
import { useElders } from '../context/ElderContext'
import { getJournalEntries, getMoodSummary } from '../api/index'
import PageHeader from '../components/PageHeader'
import ElderTabs from '../components/ElderTabs'
import Card from '../components/Card'
import { MoodBadge } from '../components/Badge'
import s from './JournalPage.module.css'

const MOOD_COLOR = { happy:'#22C55E', neutral:'#B57BFF', sad:'#F43F5E', anxious:'#E8A020' }
const MOODS      = ['all','happy','neutral','sad','anxious']
const fmtDT      = d => d ? new Date(d).toLocaleString('en-IN',{day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}) : ''

export default function JournalPage() {
  const { elders }           = useElders()
  const [selId,  setSel]     = useState(null)
  const [entries,setEntries] = useState([])
  const [mood,   setMood]    = useState(null)
  const [loading,setLoading] = useState(false)
  const [filter, setFilter]  = useState('all')

  useEffect(() => { if (elders.length && !selId) setSel(elders[0].id) }, [elders])

  useEffect(() => {
    if (!selId) return
    setLoading(true)
    Promise.all([
      getJournalEntries(selId,40).catch(()=>[]),
      getMoodSummary(selId,7).catch(()=>null),
    ]).then(([e,m]) => { setEntries(e||[]); setMood(m) })
    .finally(() => setLoading(false))
  }, [selId])

  const filtered = filter==='all' ? entries : entries.filter(e=>e.mood_label===filter)

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader title="Journal" subtitle="Voice conversation entries from the AI companion"/>

      <ElderTabs elders={elders} selectedId={selId} onChange={v=>{setSel(v);setFilter('all')}}/>

      {/* Mood summary strip */}
      {mood && (
        <div className={`${s.moodStrip} slide-up d1`}>
          {[
            { l:'Total Entries', v:mood.total_entries||0,    c:'var(--violet-lt)' },
            { l:'Dominant Mood', v:mood.dominant_mood||'—',  c:MOOD_COLOR[mood.dominant_mood]||'var(--t1)' },
            { l:'Avg Score',     v:(mood.avg_mood_score||0).toFixed(2), c:'var(--teal)' },
            { l:'Period',        v:'Last 7 days',             c:'var(--amber-lt)' },
          ].map(st => (
            <div key={st.l} className={s.moodChip}>
              <span style={{fontSize:22,fontWeight:900,color:st.c}}>{st.v}</span>
              <span style={{fontSize:10.5,color:'var(--t2)',textTransform:'uppercase',letterSpacing:'.7px',fontWeight:800}}>{st.l}</span>
            </div>
          ))}
        </div>
      )}

      {/* Mood filter pills */}
      <div className={s.filters}>
        {MOODS.map(m => (
          <button key={m}
            className={`${s.filterBtn} ${filter===m?s.filterOn:''}`}
            style={filter===m ? {'--fc':MOOD_COLOR[m]||'var(--violet)'} : {}}
            onClick={() => setFilter(m)}>
            {m==='all' ? 'All Moods' : m}
          </button>
        ))}
      </div>

      {loading
        ? <div className={s.list}>{[0,1,2,3].map(i=><div key={i} className="skel" style={{height:90,borderRadius:18}}/>)}</div>
        : filtered.length===0
          ? <div className={s.empty}><span>📖</span><h3>No entries</h3>
              <p>{filter==='all'?'No journal entries yet.':`No "${filter}" mood entries found.`}</p></div>
          : <Card>
              {filtered.map(j => (
                <div key={j.id} className={s.entry}>
                  <div className={s.entryTop}>
                    <div className={s.entryMeta}>
                      <MoodBadge mood={j.mood_label}/>
                      {j.mood_score!=null && <span className={s.score}>score: {j.mood_score.toFixed(2)}</span>}
                    </div>
                    <span className={s.entryTime}>{fmtDT(j.recorded_at)}</span>
                  </div>
                  <p className={s.entryText}>"{j.raw_text}"</p>
                  {j.ai_summary && <div className={s.entrySummary}>{j.ai_summary}</div>}
                </div>
              ))}
            </Card>
      }
    </div>
  )
}
