import s from './Spinner.module.css'
export default function Spinner({ size = 'md' }) {
  return <div className={`${s.spin} ${s[size]}`} />
}
