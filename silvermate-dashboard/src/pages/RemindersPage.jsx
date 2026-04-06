import { useState, useEffect } from 'react'
import { useElders } from '../context/ElderContext'
import { getReminders, createReminder, deleteReminder } from '../api/index'
import PageHeader from '../components/PageHeader'
import ElderTabs from '../components/ElderTabs'
import Badge from '../components/Badge'
import Button from '../components/Button'
import Input from '../components/Input'
import Modal, { ModalFooter } from '../components/Modal'
import Alert from '../components/Alert'
import s from './RemindersPage.module.css'

const DAY_L  = ['M','T','W','T','F','S','S']
const DAY_N  = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun']
const ALL    = '1,2,3,4,5,6,7'

export default function RemindersPage() {
  const { elders }             = useElders()
  const [selId,  setSel]       = useState(null)
  const [rems,   setRems]      = useState([])
  const [loading,setLoading]   = useState(false)
  const [modal,  setModal]     = useState(false)
  const [form,   setForm]      = useState({ name:'', time:'08:00', days:[1,2,3,4,5,6,7] })
  const [busy,   setBusy]      = useState(false)
  const [err,    setErr]       = useState('')

  useEffect(() => { if (elders.length && !selId) setSel(elders[0].id) }, [elders])

  const load = id => {
    setLoading(true)
    getReminders(id).then(setRems).catch(()=>setRems([])).finally(()=>setLoading(false))
  }
  useEffect(() => { if (selId) load(selId) }, [selId])

  const toggleDay = n => setForm(p => ({
    ...p, days: p.days.includes(n) ? p.days.filter(d=>d!==n) : [...p.days,n].sort((a,b)=>a-b)
  }))

  async function save() {
    if (!form.name.trim()) { setErr('Medicine name is required'); return }
    if (!form.days.length) { setErr('Select at least one day');   return }
    setBusy(true); setErr('')
    try {
      await createReminder({
        elder_id: selId, medicine_name: form.name.trim(),
        reminder_time: form.time+':00',
        days_of_week: form.days.join(','), is_recurring: true
      })
      setModal(false)
      setForm({ name:'', time:'08:00', days:[1,2,3,4,5,6,7] })
      load(selId)
    } catch(e) { setErr(e.message) }
    finally { setBusy(false) }
  }

  async function remove(id) {
    if (!confirm('Delete this reminder?')) return
    await deleteReminder(id).catch(()=>{})
    load(selId)
  }

  const daysLabel = str => {
    if (!str || str===ALL) return 'Every day'
    return str.split(',').map(d=>DAY_N[+d-1]).join(', ')
  }

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader title="Medicine Reminders"
        subtitle="Scheduled voice reminders for each elder"
        action={
          <Button variant="amber" onClick={()=>{setErr('');setModal(true)}} disabled={!selId}>
            + Add Reminder
          </Button>
        }
      />

      <ElderTabs elders={elders} selectedId={selId} onChange={setSel}/>

      {loading
        ? <div className={s.list}>{[0,1,2].map(i=><div key={i} className="skel" style={{height:82,borderRadius:18}}/>)}</div>
        : rems.length===0
          ? <div className={s.empty}><span>💊</span><h3>No reminders</h3><p>Add a medicine schedule for this elder.</p></div>
          : <div className={s.list}>
              {rems.map((r,i) => (
                <div key={r.id} className={`${s.item} slide-up`} style={{animationDelay:`${i*.05}s`}}>
                  <div className={s.itemLeft}>
                    <div className={s.pillIcon}>💊</div>
                    <div>
                      <div className={s.medName}>{r.medicine_name}</div>
                      <div className={s.metaRow}>
                        <span className={s.metaChip}>🕐 {r.reminder_time}</span>
                        <span className={s.metaChip}>📅 {daysLabel(r.days_of_week)}</span>
                      </div>
                    </div>
                  </div>
                  <div className={s.itemRight}>
                    <Badge variant={r.is_active?'active':'inactive'}>{r.is_active?'Active':'Inactive'}</Badge>
                    <Button variant="danger" size="icon" onClick={()=>remove(r.id)}>✕</Button>
                  </div>
                </div>
              ))}
            </div>
      }

      <Modal open={modal} onClose={()=>setModal(false)} title="Add Medicine Reminder">
        <Input label="Medicine Name *" type="text" placeholder="e.g. Metformin 500mg" value={form.name} onChange={e=>setForm(p=>({...p,name:e.target.value}))}/>
        <Input label="Reminder Time" type="time" value={form.time} onChange={e=>setForm(p=>({...p,time:e.target.value}))}/>
        <div className={s.dayGroup}>
          <label className={s.dayLabel}>Repeat Days</label>
          <div className={s.dayRow}>
            {DAY_L.map((l,i)=>(
              <button key={i} type="button"
                className={`${s.dayBtn} ${form.days.includes(i+1)?s.dayOn:''}`}
                onClick={()=>toggleDay(i+1)}>{l}</button>
            ))}
          </div>
        </div>
        {err && <Alert type="error">{err}</Alert>}
        <ModalFooter>
          <Button variant="secondary" onClick={()=>setModal(false)} style={{flex:1,justifyContent:'center'}}>Cancel</Button>
          <Button variant="amber" loading={busy} onClick={save} style={{flex:2,justifyContent:'center'}}>Add Reminder</Button>
        </ModalFooter>
      </Modal>
    </div>
  )
}
