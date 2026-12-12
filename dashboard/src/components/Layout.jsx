import { NavLink, Outlet } from 'react-router-dom'
import { useAuth } from '../auth'
import { useI18n } from '../i18n'

const Icon = {
  orders: (
    <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 4h2l2.4 10.4a2 2 0 0 0 2 1.6h7.7a2 2 0 0 0 1.9-1.4L21 8H6.2" /><circle cx="10" cy="20" r="1.4" /><circle cx="17" cy="20" r="1.4" /></svg>
  ),
  offers: (
    <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12 12 20l-8-8V4h8z" /><circle cx="8" cy="8" r="1.5" /></svg>
  ),
  profile: (
    <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 9.5 12 4l9 5.5V20H3z" /><path d="M9 20v-6h6v6" /></svg>
  ),
}

export default function Layout() {
  const { market, signOut } = useAuth()
  const { t, toggle } = useI18n()

  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">
          <img src="/logo.jpeg" alt="" />
          <div>
            <strong>{t('appName')}</strong>
            <span>{t('dashboard')}</span>
          </div>
        </div>
        <nav>
          <NavLink to="/orders">{Icon.orders}{t('navOrders')}</NavLink>
          <NavLink to="/offers">{Icon.offers}{t('navOffers')}</NavLink>
          <NavLink to="/profile">{Icon.profile}{t('navProfile')}</NavLink>
        </nav>
        <div className="sidebar-foot">
          <div className="shop-chip">
            <span className="dot" />
            <div>
              <strong>{market?.name}</strong>
              <span>{market?.governorate}</span>
            </div>
          </div>
          <div className="row gap-sm">
            <button className="btn ghost sm" onClick={toggle}>{t('language')}</button>
            <button className="btn ghost sm" onClick={signOut}>{t('signOut')}</button>
          </div>
        </div>
      </aside>
      <main className="content">
        <Outlet />
      </main>
    </div>
  )
}
