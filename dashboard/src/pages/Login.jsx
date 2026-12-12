import { useState } from 'react'
import { useAuth } from '../auth'
import { useI18n } from '../i18n'

export default function Login() {
  const { session, market, signIn, signOut } = useAuth()
  const { t, toggle } = useI18n()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  const notMarket = Boolean(session) && !market

  async function onSubmit(e) {
    e.preventDefault()
    setBusy(true)
    setError('')
    const { error } = await signIn(email.trim(), password)
    if (error) setError(error.message)
    setBusy(false)
  }

  return (
    <div className="login-page">
      <button className="btn ghost lang-corner" onClick={toggle}>
        {t('language')}
      </button>
      <div className="login-card">
        <img src="/logo.jpeg" alt="NearBuy" className="login-logo" />
        <h1>{t('loginTitle')}</h1>
        <p className="muted">{t('loginSubtitle')}</p>

        {notMarket ? (
          <>
            <div className="alert">{t('notSupermarket')}</div>
            <button className="btn primary block" onClick={signOut}>
              {t('signOut')}
            </button>
          </>
        ) : (
          <form onSubmit={onSubmit} className="form">
            <label>
              {t('email')}
              <input
                type="email"
                autoComplete="username"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
            </label>
            <label>
              {t('password')}
              <input
                type="password"
                autoComplete="current-password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
            </label>
            {error && <div className="alert">{error}</div>}
            <button className="btn primary block" disabled={busy}>
              {busy ? t('signingIn') : t('signIn')}
            </button>
          </form>
        )}
      </div>
    </div>
  )
}
