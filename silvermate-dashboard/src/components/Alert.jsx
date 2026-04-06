import s from './Alert.module.css'
const ICONS = { error:'⚠', success:'✓', info:'ℹ', warning:'◆' }
export default function Alert({ type='error', children, className='' }) {
  return (
    <div className={`${s.alert} ${s[type]} ${className}`}>
      <span className={s.icon}>{ICONS[type]}</span>
      <span>{children}</span>
    </div>
  )
}
