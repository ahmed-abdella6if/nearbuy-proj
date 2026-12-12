import { useAuth } from '../auth'
import { useI18n } from '../i18n'
import { formatDate, mapsLink } from '../utils'

export default function Profile() {
  const { market, session } = useAuth()
  const { t, lang } = useI18n()
  const map = mapsLink(market.lat, market.lng)

  const rows = [
    [t('shopName'), market.name],
    [t('owner'), market.owner_name],
    [t('email'), market.email || session.user.email],
    [t('governorate'), market.governorate],
    [
      t('location'),
      map ? (
        <a href={map} target="_blank" rel="noreferrer">
          {Number(market.lat).toFixed(5)}, {Number(market.lng).toFixed(5)} ↗
        </a>
      ) : (
        '—'
      ),
    ],
    [t('joined'), formatDate(market.created_at, lang)],
  ]

  return (
    <div className="page">
      <header className="page-head">
        <div>
          <h1>{t('profileTitle')}</h1>
        </div>
      </header>
      <div className="card profile">
        <img src="/logo.jpeg" alt="" className="profile-logo" />
        <dl>
          {rows.map(([k, v]) => (
            <div key={k}>
              <dt>{k}</dt>
              <dd>{v || '—'}</dd>
            </div>
          ))}
        </dl>
      </div>
      <p className="muted sm note">{t('profileNote')}</p>
    </div>
  )
}
