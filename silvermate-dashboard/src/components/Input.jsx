import s from './Input.module.css'
export default function Input({ label, error, as, children, className='', ...props }) {
  const cls = `${s.input} ${error ? s.err : ''}`
  return (
    <div className={`${s.group} ${className}`}>
      {label && <label className={s.label}>{label}</label>}
      {as==='select' ? <select className={cls} {...props}>{children}</select>
                     : <input  className={cls} {...props} />}
      {error && <span className={s.errMsg}>{error}</span>}
    </div>
  )
}
