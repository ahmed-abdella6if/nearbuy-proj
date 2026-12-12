import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import { AuthProvider, useAuth } from './auth'
import { I18nProvider, useI18n } from './i18n'
import Layout from './components/Layout'
import Login from './pages/Login'
import Orders from './pages/Orders'
import Respond from './pages/Respond'
import Offers from './pages/Offers'
import Profile from './pages/Profile'

function Gate() {
  const { session, market, loading } = useAuth()
  const { t } = useI18n()

  if (loading) return <div className="center-screen muted">{t('loading')}</div>
  if (!session || !market) return <Login />

  return (
    <Routes>
      <Route element={<Layout />}>
        <Route path="/" element={<Navigate to="/orders" replace />} />
        <Route path="/orders" element={<Orders />} />
        <Route path="/orders/:orderId" element={<Respond />} />
        <Route path="/offers" element={<Offers />} />
        <Route path="/profile" element={<Profile />} />
        <Route path="*" element={<Navigate to="/orders" replace />} />
      </Route>
    </Routes>
  )
}

export default function App() {
  return (
    <I18nProvider>
      <AuthProvider>
        <BrowserRouter>
          <Gate />
        </BrowserRouter>
      </AuthProvider>
    </I18nProvider>
  )
}
