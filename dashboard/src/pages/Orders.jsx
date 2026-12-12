import { useCallback, useEffect, useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { supabase } from '../supabase'
import { useAuth } from '../auth'
import { useI18n } from '../i18n'
import { distanceKm, formatDate, formatMoney, orderItems } from '../utils'

const ORDER_FIELDS =
  'id, created_at, user_name, customer_name, governorate, items, total_price, user_lat, user_lng, final_status'

export default function Orders() {
  const { market } = useAuth()
  const { t, lang } = useI18n()
  const [orders, setOrders] = useState([])
  const [answered, setAnswered] = useState(new Set())
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [myGovOnly, setMyGovOnly] = useState(false)
  const [tab, setTab] = useState('open') // open | answered
  const [toast, setToast] = useState('')

  const load = useCallback(async () => {
    setLoading(true)
    setError('')
    const [o, r] = await Promise.all([
      supabase
        .from('orders')
        .select(ORDER_FIELDS)
        .eq('final_status', 'pending')
        .order('created_at', { ascending: false }),
      supabase.from('order_responses').select('order_id').eq('supermarket_id', market.id),
    ])
    if (o.error || r.error) setError((o.error || r.error).message)
    setOrders(o.data ?? [])
    setAnswered(new Set((r.data ?? []).map((x) => x.order_id)))
    setLoading(false)
  }, [market.id])

  useEffect(() => {
    load()
  }, [load])

  // Live updates: new orders appear, orders that get an offer chosen disappear.
  useEffect(() => {
    const channel = supabase
      .channel('dashboard-orders')
      .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'orders' }, (payload) => {
        const row = payload.new
        if (row.final_status && row.final_status !== 'pending') return
        setOrders((prev) => [row, ...prev.filter((x) => x.id !== row.id)])
        setToast(t('newOrder'))
        setTimeout(() => setToast(''), 4000)
      })
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'orders' }, (payload) => {
        const row = payload.new
        setOrders((prev) =>
          row.final_status === 'pending'
            ? prev.map((x) => (x.id === row.id ? { ...x, ...row } : x))
            : prev.filter((x) => x.id !== row.id),
        )
      })
      .subscribe()
    return () => {
      supabase.removeChannel(channel)
    }
  }, [t])

  const visible = useMemo(
    () =>
      orders
        .filter((o) => (tab === 'open' ? !answered.has(o.id) : answered.has(o.id)))
        .filter((o) => !myGovOnly || !market.governorate || o.governorate === market.governorate),
    [orders, answered, tab, myGovOnly, market.governorate],
  )

  const openCount = orders.filter((o) => !answered.has(o.id)).length
  const answeredCount = orders.length - openCount

  return (
    <div className="page">
      <header className="page-head">
        <div>
          <h1>
            {t('ordersTitle')} <span className="live-pill"><span className="pulse" />{t('live')}</span>
          </h1>
          <p className="muted">{t('ordersSubtitle')}</p>
        </div>
        <label className="switch">
          <input type="checkbox" checked={myGovOnly} onChange={(e) => setMyGovOnly(e.target.checked)} />
          <span className="track" />
          {t('onlyMyGov')}
          {market.governorate ? ` (${market.governorate})` : ''}
        </label>
      </header>

      <div className="tabs">
        <button className={tab === 'open' ? 'active' : ''} onClick={() => setTab('open')}>
          {t('notResponded')} <span className="count">{openCount}</span>
        </button>
        <button className={tab === 'answered' ? 'active' : ''} onClick={() => setTab('answered')}>
          {t('responded')} <span className="count">{answeredCount}</span>
        </button>
      </div>

      {error && (
        <div className="alert">
          {t('error')}: {error} <button className="btn ghost sm" onClick={load}>{t('retry')}</button>
        </div>
      )}

      {loading ? (
        <p className="muted">{t('loading')}</p>
      ) : visible.length === 0 ? (
        <div className="empty">{t('noOrders')}</div>
      ) : (
        <div className="order-grid">
          {visible.map((o) => {
            const items = orderItems(o)
            const km = distanceKm(market.lat, market.lng, o.user_lat, o.user_lng)
            return (
              <article key={o.id} className="card order-card">
                <div className="row between">
                  <strong>{o.customer_name || o.user_name || t('customer')}</strong>
                  <span className="muted sm">{formatDate(o.created_at, lang)}</span>
                </div>
                <div className="meta">
                  {o.governorate && <span className="tag">{o.governorate}</span>}
                  {km !== null && <span className="tag green">{km} {t('away')}</span>}
                  <span className="tag">{items.length} {t(items.length === 1 ? 'item' : 'items')}</span>
                </div>
                <div className="thumbs">
                  {items.slice(0, 5).map((it, i) =>
                    it.photoUrl ? <img key={i} src={it.photoUrl} alt={it.name} title={it.name} loading="lazy" /> : null,
                  )}
                  {items.length > 5 && <span className="more">+{items.length - 5}</span>}
                </div>
                <p className="item-names">{items.map((it) => `${it.name} ×${it.quantity}`).join(' · ')}</p>
                <div className="row between">
                  <span className="muted sm">
                    {t('total')}: <strong className="ink">{formatMoney(o.total_price, lang)}</strong>
                  </span>
                  <Link to={`/orders/${o.id}`} className={`btn sm ${answered.has(o.id) ? 'ghost' : 'primary'}`}>
                    {answered.has(o.id) ? t('viewOffer') : t('respond')}
                  </Link>
                </div>
              </article>
            )
          })}
        </div>
      )}

      {toast && <div className="toast">{toast}</div>}
    </div>
  )
}
