import { useState } from 'react'
import { useElders } from '../context/ElderContext'
import { createElder, updateElder, deleteElder, regenCreds } from '../api/index'
import PageHeader from '../components/PageHeader'
import Button from '../components/Button'
import Input from '../components/Input'
import Modal, { ModalFooter } from '../components/Modal'
import Alert from '../components/Alert'
import s from './EldersPage.module.css'

const LANGS = { en:'English', hi:'Hindi', mr:'Marathi', gu:'Gujarati', ta:'Tamil', te:'Telugu', bn:'Bengali' }
const GRADS = ['linear-gradient(135deg,#7B2FBE,#4A1280)','linear-gradient(135deg,#0D9488,#0F766E)',
               'linear-gradient(135deg,#B45309,#78350F)','linear-gradient(135deg,#9F1239,#881337)',
               'linear-gradient(135deg,#1D4ED8,#1E3A8A)']
const BLANK = { name:'', age:'', phone:'', language:'hi' }

export default function EldersPage() {
  const { elders, loadElders } = useElders()
  const [modal,   setModal]    = useState(false)
  const [credModal,setCredModal]= useState(false)
  const [editing, setEditing]  = useState(null)
  const [form,    setForm]     = useState(BLANK)
  const [busy,    setBusy]     = useState(false)
  const [err,     setErr]      = useState('')
  const [newCred, setNewCred]  = useState(null) // { name, username, app_password }

  const up = k => e => setForm(p=>({...p,[k]:e.target.value}))

  function openAdd()  { setEditing(null); setForm(BLANK); setErr(''); setModal(true) }
  function openEdit(e){ setEditing(e); setForm({name:e.name,age:e.age||'',phone:e.phone_number||'',language:e.language}); setErr(''); setModal(true) }

  async function save() {
    if (!form.name.trim()) { setErr('Name is required'); return }
    setBusy(true); setErr('')
    try {
      const payload = { name:form.name.trim(), age:form.age?+form.age:null, phone_number:form.phone||null, language:form.language }
      if (editing) {
        await updateElder(editing.id, payload)
      } else {
        const created = await createElder(payload)
        // Show credentials modal if returned
        if (created.username && created.app_password) {
          setNewCred({ name: created.name, username: created.username, app_password: created.app_password })
          setCredModal(true)
        }
      }
      setModal(false)
      await loadElders()
    } catch(e) { setErr(e.message) }
    finally { setBusy(false) }
  }

  async function remove(elder) {
    if (!confirm(`Remove "${elder.name}"? This cannot be undone.`)) return
    await deleteElder(elder.id).catch(()=>{})
    await loadElders()
  }

  async function regen(elder) {
    if (!confirm(`Generate new credentials for "${elder.name}"? Old password will stop working.`)) return
    try {
      const r = await regenCreds(elder.id)
      alert(`New credentials sent to your email.\n\nMessage: ${r.message}`)
    } catch(e) { alert('Error: ' + e.message) }
  }

  return (
    <div className={`${s.page} slide-up`}>
      <PageHeader title="Elders" subtitle={`${elders.length} profile${elders.length!==1?'s':''} registered`}
        action={<Button onClick={openAdd} variant="amber">+ Add Elder</Button>}/>

      {elders.length===0 ? (
        <div className={s.empty}>
          <span>👴</span><h3>No elders yet</h3>
          <p>Add the first elder profile to get started.</p>
          <Button onClick={openAdd} variant="amber" style={{marginTop:20}}>Add First Elder</Button>
        </div>
      ) : (
        <div className={s.grid}>
          {elders.map((elder,i) => (
            <div key={elder.id} className={`${s.card} slide-up`} style={{animationDelay:`${i*.06}s`}}>
              <div className={s.cardAccent} style={{background:GRADS[i%GRADS.length]}}/>
              <div className={s.cardTop}>
                <div className={s.avatar} style={{background:GRADS[i%GRADS.length]}}>
                  {elder.name[0].toUpperCase()}
                </div>
                <div>
                  <div className={s.elderName}>{elder.name}</div>
                  <div className={s.elderId}>ID #{elder.id}</div>
                </div>
              </div>
              <div className={s.details}>
                {[['🎂', elder.age?`${elder.age} years old`:'Age not set'],
                  ['📱', elder.phone_number||'Phone not set'],
                  ['🗣', LANGS[elder.language]||elder.language]].map(([icon,text])=>(
                  <div key={text} className={s.detailRow}>
                    <span>{icon}</span><span className={s.detailText}>{text}</span>
                  </div>
                ))}
              </div>
              <div className={s.actions}>
                <Button variant="secondary" size="sm" onClick={()=>openEdit(elder)} style={{flex:1,justifyContent:'center'}}>✏ Edit</Button>
                <Button variant="ghost"     size="sm" onClick={()=>regen(elder)}    style={{flex:1,justifyContent:'center'}}>🔑 Creds</Button>
                <Button variant="danger"    size="sm" onClick={()=>remove(elder)}   style={{flex:1,justifyContent:'center'}}>✕</Button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Add / Edit modal */}
      <Modal open={modal} onClose={()=>setModal(false)} title={editing?'Edit Elder':'Add New Elder'}>
        <Input label="Full Name *" type="text" placeholder="Ramesh Patel" value={form.name} onChange={up('name')}/>
        <Input label="Age" type="number" placeholder="72" value={form.age} onChange={up('age')} min={0} max={120}/>
        <Input label="Phone Number" type="tel" placeholder="9876543210" value={form.phone} onChange={up('phone')}/>
        <Input label="Language" as="select" value={form.language} onChange={up('language')}>
          {Object.entries(LANGS).map(([c,l])=><option key={c} value={c}>{l}</option>)}
        </Input>
        {!editing && (
          <Alert type="info">
            Login credentials will be auto-generated and emailed to you after adding.
          </Alert>
        )}
        {err && <Alert type="error">{err}</Alert>}
        <ModalFooter>
          <Button variant="secondary" onClick={()=>setModal(false)} style={{flex:1,justifyContent:'center'}}>Cancel</Button>
          <Button variant="amber" loading={busy} onClick={save} style={{flex:2,justifyContent:'center'}}>
            {editing ? 'Save Changes' : 'Add Elder'}
          </Button>
        </ModalFooter>
      </Modal>

      {/* Credentials modal — shown once after elder creation */}
      <Modal open={credModal} onClose={()=>setCredModal(false)} title="🔑 Elder App Credentials" width={420}>
        <Alert type="success">Elder created! Share these credentials with {newCred?.name}.</Alert>
        <div className={s.credBox}>
          <div className={s.credRow}>
            <span className={s.credLabel}>Elder Name</span>
            <span className={s.credVal}>{newCred?.name}</span>
          </div>
          <div className={s.credRow}>
            <span className={s.credLabel}>Username</span>
            <span className={`${s.credVal} ${s.credMono}`}>{newCred?.username}</span>
          </div>
          <div className={s.credRow}>
            <span className={s.credLabel}>Password</span>
            <span className={`${s.credVal} ${s.credMono}`}>{newCred?.app_password}</span>
          </div>
        </div>
        <p className={s.credNote}>These credentials have also been sent to your email. The elder uses them to log in to the Silver-Mate mobile app.</p>
        <ModalFooter>
          <Button variant="amber" onClick={()=>setCredModal(false)} style={{flex:1,justifyContent:'center'}}>Got it!</Button>
        </ModalFooter>
      </Modal>
    </div>
  )
}
