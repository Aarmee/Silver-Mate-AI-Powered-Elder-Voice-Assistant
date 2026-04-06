import Spinner from './Spinner'
import s from './Button.module.css'
export default function Button({ children, variant='primary', size='md', loading=false, disabled=false, onClick, type='button', className='', style={} }) {
  return (
    <button type={type} className={`${s.btn} ${s[variant]} ${s[size]} ${className}`}
      disabled={disabled||loading} onClick={onClick} style={style}>
      {loading ? <Spinner size="sm"/> : children}
    </button>
  )
}
