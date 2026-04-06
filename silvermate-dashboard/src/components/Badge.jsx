import s from './Badge.module.css'
export default function Badge({ children, variant='default' }) {
  return <span className={`${s.badge} ${s[variant]}`}>{children}</span>
}
export function MoodBadge({ mood }) {
  if (!mood) return null
  return <Badge variant={mood}>{mood}</Badge>
}
