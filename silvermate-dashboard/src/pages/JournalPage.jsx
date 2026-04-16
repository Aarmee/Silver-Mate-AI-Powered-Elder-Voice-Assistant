import { useState, useEffect } from 'react'
import { useElders } from '../context/ElderContext'
import { getJournalEntries } from '../api/index'
import PageHeader from '../components/PageHeader'
import ElderTabs from '../components/ElderTabs'
import Card from '../components/Card'
import s from './JournalPage.module.css'

const fmtDT = d => d
  ? new Date(d).toLocaleString('en-IN', {
      weekday: 'short', day: 'numeric', month: 'short',
      hour: '2-digit', minute: '2-digit',
    })
  : ''

export default function JournalPage() {
  const { elders, loading: eldersLoading, loadElders } = useElders()
  const [selId,      setSel]        = useState(null)
  const [entries,    setEntries]    = useState([])
  const [loading,    setLoading]    = useState(false)
  const [lastUpdated,setLastUpdated]= useState(null)
  const [refreshKey, setRefreshKey] = useState(0)

  // Load elders if not loaded yet
  useEffect(() => {
    if (elders.length === 0 && !eldersLoading) loadElders()
  }, [])

  // Set first elder once loaded
  useEffect(() => {
    if (elders.length > 0 && !selId) setSel(elders[0].id)
  }, [elders, selId])

  // Fetch journal entries — only those with ai_summary
  useEffect(() => {
    if (!selId) return
    const load = () => {
      setLoading(true)
      getJournalEntries(selId, 50)
        .then(data => {
          // Only show entries with real AI summaries (not old mood-based ones)
          const withSummary = (data || []).filter(e =>
            e.ai_summary &&
            e.ai_summary.trim().length > 20 &&
            !e.ai_summary.startsWith("Elder's mood") &&
            !e.ai_summary.startsWith("Elder appears")
          )
          setEntries(withSummary)
          setLastUpdated(new Date())
        })
        .catch(() => setEntries([]))
        .finally(() => setLoading(false))
    }
    load()
    // Auto-refresh every 15 seconds — picks up new sessions immediately
    const interval = setInterval(() => setRefreshKey(k => k + 1), 15_000)
    return () => clearInterval(interval)
  }, [selId, refreshKey])

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader
        title="Journal Summaries"
        subtitle="AI-generated summaries of your elder's voice journaling sessions"
      />

      <ElderTabs elders={elders} selectedId={selId} onChange={v => setSel(v)} />

      {/* Toolbar */}
      <div className={s.toolbar}>
        <span className={s.toolLabel}>{entries.length} session{entries.length !== 1 ? 's' : ''}</span>
        <button
          className={s.pill}
          style={{ borderColor: 'var(--teal)', color: 'var(--teal)' }}
          onClick={() => setRefreshKey(k => k + 1)}
        >🔄 Refresh</button>
        <span className={s.updated}>
          {loading ? '⟳ Loading...' : lastUpdated
            ? `Updated ${lastUpdated.toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' })}`
            : ''}
        </span>
      </div>

      {/* Entries */}
      {loading ? (
        <div className={s.list}>
          {[0,1,2].map(i => <div key={i} className="skel" style={{height:120,borderRadius:18}}/>)}
        </div>
      ) : entries.length === 0 ? (
        <div className={s.empty}>
          <span>📖</span>
          <h3>No journal summaries yet</h3>
          <p>Ask the elder to use the "Talk to AI" feature in the app. When they close the session, a summary will appear here automatically.</p>
        </div>
      ) : (
        <div className={s.list}>
          {entries.map(entry => (
            <Card key={entry.id} className={s.entryCard}>
              <div className={s.entryHeader}>
                <div className={s.entryDateBig}>
                  {new Date(entry.recorded_at).toLocaleDateString('en-IN', {
                    weekday: 'long', day: 'numeric', month: 'long', year: 'numeric'
                  })}
                </div>
                <div className={s.entryTime}>
                  🕐 {new Date(entry.recorded_at).toLocaleTimeString('en-IN', {
                    hour: '2-digit', minute: '2-digit'
                  })}
                </div>
              </div>
              <p className={s.summary}>{entry.ai_summary}</p>
            </Card>
          ))}
        </div>
      )}
    </div>
  )
}
