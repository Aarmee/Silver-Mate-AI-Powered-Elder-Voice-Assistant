import { useEffect } from 'react'
import s from './Modal.module.css'

export default function Modal({ open, onClose, title, children, width=440 }) {
  useEffect(() => {
    if (!open) return
    const fn = e => { if (e.key==='Escape') onClose?.() }
    window.addEventListener('keydown', fn)
    return () => window.removeEventListener('keydown', fn)
  }, [open, onClose])
  if (!open) return null
  return (
    <div className={s.backdrop} onClick={e=>{ if(e.target===e.currentTarget) onClose?.() }}>
      <div className={`${s.modal} scale-in`} style={{maxWidth:width}}>
        {title && <h2 className={s.title}>{title}</h2>}
        {children}
      </div>
    </div>
  )
}
export function ModalFooter({ children }) {
  return <div className={s.footer}>{children}</div>
}
