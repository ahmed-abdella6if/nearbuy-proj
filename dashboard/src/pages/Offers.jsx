import { useCallback, useEffect, useState } from 'react'
import { Link, useLocation } from 'react-router-dom'
import { supabase } from '../supabase'
import { useAuth } from '../auth'
import { useI18n } from '../i18n'
import { formatDate, formatMoney } from '../utils'

function outcome(r) {
  const o = r.orders
  if (!o) return 'pending'
  if (o.selected_response_id === r.id) return 'won'
  if (o.selected_response_id) return 'lost'
  return 'pending'
}

export default function Offers() {
  const { market } = useAuth()
  const { t, lang } = useI18n()
  const location = useLocation()
  const [rows, setRows] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [flash, setFlash] = useState(location.state?.flash ?? '')

  const load = useCallback(async () => {
    const { data, error } = await supabase
      .from('order_responses')
      .select(
        'id, created_at, status, total_price, estimated_delivery_time, distance_km, response_items, order_id, orders!order_responses_order_id_fkey ( id, customer_name, user_name, governorate, selected_response_id, final_status )',
      )
      .eq('supermarket_id', market.id)
      .order('created_at', { ascending: false })
    if (error) setError(error.message)
    setRows(data ?? [])
    setLoading(false)
  }, [market.id])

  useEffect(() => {
    load()
  }, [load])

  // When a customer picks an offer, refresh so "Chosen" updates live.
  useEffect(() => {
    const ch = supabase
      .channel('dashboard-offers')
      .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'orders' }, () => load())
      .subscribe()
    return () => {
      supabase.removeChannel(ch)
    }
  }, [load])

  useEffect(() => {
    if (!flash) return
    const id = setTimeout(() => setFlash(''), 4000)
    return () => clearTimeout(id)
  }, [flash])

  const sent = rows.filter((r) => r.status !== 'declined')
  const won = rows.filter((r) => outcome(r) === 'won')
  const decided = sent.filter((r) => outcome(r) !== 'pending')
  const winRate = decided.length ? Math.round((won.length / decided.length) * 100) : 0
  const wonValue = won.reduce((s, r) => s + Number(r.total_price || 0), 0)

  return (
    <div className="page">
      <header className="page-head">
        <div>
          <h1>{t('offersTitle')}</h1>
          <p className="muted">{t('offersSubtitle')}</p>
        </div>
      </header>

      <div className="stats">
        <div className="card stat"><span>{t('offersSent')}</span><strong>{sent.length}</strong></div>
        <div className="card stat"><span>{t('offersWon')}</span><strong>{won.length}</strong></div>
        <div className="card stat"><span>{t('winRate')}</span><strong>{winRate}%</strong></div>
        <div className="card stat"><span>{t('revenueWon')}</span><strong>{formatMoney(wonValue, lang)}</strong></div>
      </div>

      {error && <div className="alert">{t('error')}: {error}</div>}

      {loading ? (
        <p className="muted">{t('loading')}</p>
      ) : rows.length === 0 ? (
        <div className="empty">{t('noOffers')}</div>
      ) : (
        <div className="card table-card">
          <table className="lines">
            <thead>
              <tr>
                <th>{t('customer')}</th>
                <th>{t('sent')}</th>
                <th>{t('items')}</th>
                <th>{t('deliveryTime')}</th>
                <th className="num">{t('offerTotal')}</th>
                <th>{t('statusWillBe')}</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {rows.map((r) => {
                const items = Array.isArray(r.response_items) ? r.response_items : []
                const avail = items.filter((i) => i.available).length
                const out = r.status === 'declined' ? null : outcome(r)
                return (
                  <tr key={r.id}>
                    <td>
                      <strong>{r.orders?.customer_name || r.orders?.user_name || '—'}</strong>
                      <div className="muted sm">{r.orders?.governorate}</div>
                    </td>
                    <td className="muted sm">{formatDate(r.created_at, lang)}</td>
                    <td>{avail}/{items.length}</td>
                    <td>{r.estimated_delivery_time || '—'}</td>
                    <td className="num">{formatMoney(r.total_price, lang)}</td>
                    <td>
                      <span className={`status ${r.status}`}>{t(r.status)}</span>
                      {out && <span className={`status ${out}`}>{t(out)}</span>}
                    </td>
                    <td><Link className="btn ghost sm" to={`/orders/${r.order_id}`}>→</Link></td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      )}

      {flash && <div className="toast">{flash}</div>}
    </div>
  )
}
