import s from './Card.module.css'

export default function Card({ children, className='', style={}, noPad=false }) {
  return <div className={`${s.card} ${noPad?'':s.pad} ${className}`} style={style}>{children}</div>
}

export function SectionTitle({ children, action }) {
  return (
    <div className={s.secRow}>
      <span className={s.secTitle}>{children}</span>
      {action}
    </div>
  )
}

export function StatCard({ label, value, sub, accent='var(--violet-lt)', icon, delay=0 }) {
  return (
    <div className={`${s.stat} slide-up d${delay}`} style={{'--acc':accent}}>
      <div className={s.statRow}>
        <div>
          <div className={s.statLabel}>{label}</div>
          <div className={s.statValue}>{value}</div>
          {sub && <div className={s.statSub}>{sub}</div>}
        </div>
        {icon && <div className={s.statIcon}>{icon}</div>}
      </div>
    </div>
  )
}
