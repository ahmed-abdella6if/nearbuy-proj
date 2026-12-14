import { useEffect, useMemo, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { supabase } from '../supabase'
import { useAuth } from '../auth'
import { useI18n } from '../i18n'
import { distanceKm, formatDate, formatMoney, mapsLink, orderItems } from '../utils'

function statusFor(lines) {
  const avail = lines.filter((l) => l.available).length
  if (avail === 0) return 'declined'
  if (avail === lines.length) return 'accepted'
  return 'partially_accepted'
}

export default function Respond() {
  const { orderId } = useParams()
  const navigate = useNavigate()
  const { market } = useAuth()
  const { t, lang } = useI18n()

  const [order, setOrder] = useState(null)
  const [existing, setExisting] = useState(null)
  const [lines, setLines] = useState([])
  const [delivery, setDelivery] = useState('')
  const [notes, setNotes] = useState('')
  const [loading, setLoading] = useState(true)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')

  useEffect(() => {
    let cancelled = false
    async function load() {
      setLoading(true)
      const [o, r] = await Promise.all([
        supabase.from('orders').select('*').eq('id', orderId).maybeSingle(),
        supabase
          .from('order_responses')
          .select('*')
          .eq('order_id', orderId)
          .eq('supermarket_id', market.id)
          .maybeSingle(),
      ])
      if (cancelled) return
      setOrder(o.data ?? null)
      setExisting(r.data ?? null)
      setLines(
        orderItems(o.data).map((it) => ({
          ...it,
          available: true,
          myPrice: it.price === '' || it.price == null ? '' : String(it.price),
        })),
      )
      if (o.error) setError(o.error.message)
      setLoading(false)
    }
    load()
    return () => {
      cancelled = true
    }
  }, [orderId, market.id])

  const km = order ? distanceKm(market.lat, market.lng, order.user_lat, order.user_lng) : null
  const status = statusFor(lines)
  const total = useMemo(
    () =>
      lines
        .filter((l) => l.available)
        .reduce((sum, l) => sum + (Number(l.myPrice) || 0) * l.quantity, 0),
    [lines],
  )

  function update(i, patch) {
    setLines((prev) => prev.map((l, idx) => (idx === i ? { ...l, ...patch } : l)))
  }

  async function submit(declineAll = false) {
    setError('')
    const finalLines = declineAll ? lines.map((l) => ({ ...l, available: false })) : lines
    const finalStatus = statusFor(finalLines)

    if (finalStatus !== 'declined') {
      if (finalLines.some((l) => l.available && !(Number(l.myPrice) > 0))) {
        setError(t('priceRequired'))
        return
      }
      if (!delivery.trim()) {
        setError(t('deliveryRequired'))
        return
      }
    }
    if (declineAll && !window.confirm(t('declineConfirm'))) return

    setBusy(true)
    // Same shape the original dashboard saved, which the phone app reads.
    const response_items = finalLines.map((l) => ({
      id: l.id,
      name: l.name,
      price: l.available ? String(l.myPrice) : '',
      photoUrl: l.photoUrl,
      quantity: l.quantity,
      available: l.available,
    }))
    const totalPrice = finalLines
      .filter((l) => l.available)
      .reduce((s, l) => s + (Number(l.myPrice) || 0) * l.quantity, 0)

    const { error } = await supabase.from('order_responses').insert({
      order_id: order.id,
      supermarket_id: market.id,
      status: finalStatus,
      response_items,
      total_price: Math.round(totalPrice * 100) / 100,
      notes: notes.trim() || null,
      distance_km: km,
      estimated_delivery_time: finalStatus === 'declined' ? null : delivery.trim(),
    })
    setBusy(false)
    if (error) {
      setError(error.message)
      return
    }
    navigate('/offers', { state: { flash: t('offerSent') } })
  }

  if (loading) return <div className="page muted">{t('loading')}</div>
  if (!order)
    return (
      <div className="page">
        <Link to="/orders" className="back">{lang === 'ar' ? '→' : '←'} {t('back')}</Link>
        <div className="empty">{t('orderNotFound')}</div>
      </div>
    )

  const closed = order.final_status !== 'pending'
  const readOnly = Boolean(existing) || closed
  const map = mapsLink(order.user_lat, order.user_lng)

  return (
    <div className="page">
      <Link to="/orders" className="back">{lang === 'ar' ? '→' : '←'} {t('back')}</Link>

      <header className="page-head">
        <div>
          <h1>
            {t('orderFrom')} {order.customer_name || order.user_name || t('customer')}
          </h1>
          <div className="meta">
            <span className="tag">{t('placed')}: {formatDate(order.created_at, lang)}</span>
            {order.governorate && <span className="tag">{t('governorate')}: {order.governorate}</span>}
            {km !== null && <span className="tag green">{km} {t('away')}</span>}
            {order.customer_phone && <span className="tag">{t('phone')}: {order.customer_phone}</span>}
            {order.delivery_address && <span className="tag">{t('address')}: {order.delivery_address}</span>}
            {map && (
              <a className="tag link" href={map} target="_blank" rel="noreferrer">
                {t('openMap')} ↗
              </a>
            )}
          </div>
        </div>
      </header>

      {existing && (
        <div className="alert info">
          {t('alreadyResponded')} <strong>{t(existing.status)}</strong> · {formatMoney(existing.total_price, lang)}
          {existing.estimated_delivery_time ? ` · ${existing.estimated_delivery_time}` : ''}
        </div>
      )}
      {!existing && closed && <div className="alert info">{t('orderClosed')}</div>}

      <div className="card table-card">
        <table className="lines">
          <thead>
            <tr>
              <th>{t('product')}</th>
              <th className="num">{t('qty')}</th>
              <th className="num">{t('customerPrice')}</th>
              <th className="c">{t('available')}</th>
              <th className="num">{t('yourPrice')}</th>
              <th className="num">{t('lineTotal')}</th>
            </tr>
          </thead>
          <tbody>
            {(existing ? existing.response_items ?? [] : lines).map((l, i) => {
              const available = l.available
              const price = existing ? l.price : l.myPrice
              return (
                <tr key={`${l.id}-${i}`} className={available ? '' : 'off'}>
                  <td>
                    <div className="prod">
                      {l.photoUrl ? <img src={(l.photoUrl || '').split(/\s+/)[0]} alt="" loading="lazy" /> : <span className="ph" />}
                      <span>{l.name}</span>
                    </div>
                  </td>
                  <td className="num">{l.quantity}</td>
                  <td className="num muted">{existing ? '—' : formatMoney(l.price, lang)}</td>
                  <td className="c">
                    <input
                      type="checkbox"
                      className="check"
                      checked={Boolean(available)}
                      disabled={readOnly}
                      onChange={(e) => update(i, { available: e.target.checked })}
                    />
                  </td>
                  <td className="num">
                    {readOnly ? (
                      formatMoney(price, lang)
                    ) : (
                      <input
                        type="number"
                        min="0"
                        step="0.05"
                        inputMode="decimal"
                        className="price-input"
                        value={price}
                        disabled={!available}
                        onChange={(e) => update(i, { myPrice: e.target.value })}
                      />
                    )}
                  </td>
                  <td className="num">
                    {available ? formatMoney((Number(price) || 0) * l.quantity, lang) : '—'}
                  </td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>

      {!readOnly && (
        <div className="respond-foot">
          <div className="card form">
            <label>
              {t('deliveryTime')}
              <input
                value={delivery}
                placeholder={t('deliveryPlaceholder')}
                onChange={(e) => setDelivery(e.target.value)}
              />
            </label>
            <label>
              {t('notes')}
              <textarea
                rows={2}
                value={notes}
                placeholder={t('notesPlaceholder')}
                onChange={(e) => setNotes(e.target.value)}
              />
            </label>
          </div>

          <div className="card summary">
            <div className="row between">
              <span className="muted">{t('statusWillBe')}</span>
              <span className={`status ${status}`}>{t(status)}</span>
            </div>
            <div className="row between big">
              <span>{t('offerTotal')}</span>
              <strong>{formatMoney(total, lang)}</strong>
            </div>
            {error && <div className="alert">{error}</div>}
            <button className="btn primary block" disabled={busy} onClick={() => submit(false)}>
              {busy ? t('sending') : t('sendOffer')}
            </button>
            <button className="btn danger-ghost block" disabled={busy} onClick={() => submit(true)}>
              {t('decline')}
            </button>
          </div>
        </div>
      )}
    </div>
  )
}
