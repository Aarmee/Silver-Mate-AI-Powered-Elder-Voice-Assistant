import { useState, useEffect } from 'react'
import { useElders } from '../context/ElderContext'
import { getLatestReport, generateReport, getReportHistory } from '../api/index'
import PageHeader from '../components/PageHeader'
import ElderTabs from '../components/ElderTabs'
import Card from '../components/Card'
import Button from '../components/Button'
import Alert from '../components/Alert'
import { MoodBadge } from '../components/Badge'
import s from './ReportsPage.module.css'

const fmtDate = d => d ? new Date(d).toLocaleDateString('en-IN',{day:'numeric',month:'short',year:'numeric'}) : '—'

export default function ReportsPage() {
  const { elders }           = useElders()
  const [selId,  setSel]     = useState(null)
  const [report, setReport]  = useState(null)
  const [history,setHistory] = useState([])
  const [loading,setLoading] = useState(false)
  const [gen,    setGen]     = useState(false)
  const [err,    setErr]     = useState('')

  useEffect(() => { if (elders.length && !selId) setSel(elders[0].id) }, [elders])

  const loadData = id => {
    setLoading(true); setErr('')
    Promise.all([
      getLatestReport(id).catch(()=>null),
      getReportHistory(id).catch(()=>[]),
    ]).then(([r,h]) => { setReport(r); setHistory(h||[]) })
    .finally(() => setLoading(false))
  }
  useEffect(() => { if (selId) loadData(selId) }, [selId])

  async function handleGenerate() {
    if (!selId) return
    setGen(true); setErr('')
    try {
      const r = await generateReport(selId)
      setReport(r)
      getReportHistory(selId).then(h=>setHistory(h||[])).catch(()=>{})
    } catch(e) { setErr(e.message) }
    finally { setGen(false) }
  }

  const elder = elders.find(e=>e.id===selId)

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader title="Weekly Reports"
        subtitle="AI-generated health summaries sent to your email with PDF"
        action={
          <Button variant="amber" loading={gen} disabled={!selId} onClick={handleGenerate}>
            ⚡ Generate Report
          </Button>
        }
      />

      <ElderTabs elders={elders} selectedId={selId} onChange={v=>{setSel(v)}}/>

      {err && <Alert type="error">{err}</Alert>}

      {loading ? (
        <div className={s.skels}>
          <div className="skel" style={{height:260,borderRadius:20}}/>
          <div className="skel" style={{height:90, borderRadius:16}}/>
        </div>
      ) : report ? (
        <>
          {/* Latest report card */}
          <div className={`${s.reportCard} slide-up d1`}>
            <div className={s.reportTop}>
              <div>
                <div className={s.reportBadge}>Latest Report</div>
                <div className={s.reportName}>{elder?.name}</div>
                <div className={s.reportPeriod}>{fmtDate(report.week_start)} → {fmtDate(report.week_end)}</div>
              </div>
              <div className={s.adherBadge}
                style={{
                  background: report.adherence_percent>=80?'rgba(34,197,94,.14)':'rgba(232,160,32,.14)',
                  borderColor: report.adherence_percent>=80?'rgba(34,197,94,.3)':'rgba(232,160,32,.3)',
                  color: report.adherence_percent>=80?'var(--green)':'var(--amber-lt)',
                }}>
                {report.adherence_percent}% adherence
              </div>
            </div>

            {/* Stats chips */}
            <div className={s.statsRow}>
              {[
                { l:'Total',   v:report.total_reminders, c:'var(--t0)' },
                { l:'Taken',   v:report.taken_count,     c:'var(--green)' },
                { l:'Missed',  v:report.missed_count,    c:'var(--rose)' },
                { l:'Mood',    v:report.dominant_mood||'—', c:'var(--violet-lt)' },
                { l:'Sessions',v:0,                      c:'var(--teal)' },
              ].map(st => (
                <div key={st.l} className={s.statChip}>
                  <span style={{fontSize:24,fontWeight:900,color:st.c}}>{st.v}</span>
                  <span style={{fontSize:10.5,color:'var(--t2)',textTransform:'uppercase',letterSpacing:'.7px',fontWeight:800}}>{st.l}</span>
                </div>
              ))}
            </div>

            {/* AI narrative */}
            {report.summary_text && (
              <div className={s.narrative}>
                <div className={s.narrativeLabel}>✨ AI Observations</div>
                <p className={s.narrativeText}>{report.summary_text}</p>
              </div>
            )}

            <div className={s.emailNote}>
              📧 A detailed PDF report has been emailed to your registered email address.
            </div>
          </div>

          {/* History table */}
          {history.length > 1 && (
            <Card className={`slide-up d2`}>
              <div className={s.histTitle}>Report History</div>
              <div style={{overflowX:'auto'}}>
                <table className={s.table}>
                  <thead>
                    <tr>{['Period','Adherence','Taken','Missed','Mood','Generated'].map(h=><th key={h}>{h}</th>)}</tr>
                  </thead>
                  <tbody>
                    {history.slice(1).map(r => (
                      <tr key={r.id}>
                        <td>{fmtDate(r.week_start)} – {fmtDate(r.week_end)}</td>
                        <td style={{color:r.adherence_percent>=80?'var(--green)':'var(--amber-lt)',fontWeight:800}}>{r.adherence_percent}%</td>
                        <td style={{color:'var(--green)',fontWeight:700}}>{r.taken_count}</td>
                        <td style={{color:'var(--rose)', fontWeight:700}}>{r.missed_count}</td>
                        <td><MoodBadge mood={r.dominant_mood}/></td>
                        <td style={{color:'var(--t2)',fontSize:12}}>{fmtDate(r.generated_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </Card>
          )}
        </>
      ) : (
        <div className={s.empty}>
          <span>📊</span>
          <h3>No reports yet</h3>
          <p>Generate the first AI-powered weekly summary for {elder?.name || 'this elder'}.</p>
          <Button variant="amber" loading={gen} onClick={handleGenerate} style={{marginTop:22}}>
            ⚡ Generate First Report
          </Button>
        </div>
      )}
    </div>
  )
}
