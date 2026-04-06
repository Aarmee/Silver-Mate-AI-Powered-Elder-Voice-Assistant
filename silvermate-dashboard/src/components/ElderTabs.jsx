import s from './ElderTabs.module.css'

export default function ElderTabs({ elders=[], selectedId, onChange }) {
  if (!elders.length) return null
  return (
    <div className={s.tabs}>
      {elders.map(e => (
        <button key={e.id}
          className={`${s.tab} ${selectedId===e.id ? s.active : ''}`}
          onClick={() => onChange(e.id)}>
          <span className={s.av}>{e.name[0].toUpperCase()}</span>
          {e.name}
        </button>
      ))}
    </div>
  )
}
