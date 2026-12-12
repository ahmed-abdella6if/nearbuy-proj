import { createContext, useCallback, useContext, useEffect, useState } from 'react'
import { supabase } from './supabase'

const AuthContext = createContext(null)

// Keeps the Supabase session and the supermarket owned by the signed-in user.
// A user counts as a supermarket when supermarkets.owner_id = their user id,
// the same check the phone app's login screen uses.
export function AuthProvider({ children }) {
  const [session, setSession] = useState(undefined) // undefined = still loading
  const [market, setMarket] = useState(null)
  const [marketLoading, setMarketLoading] = useState(false)

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => setSession(data.session))
    const { data } = supabase.auth.onAuthStateChange((_event, s) => setSession(s))
    return () => data.subscription.unsubscribe()
  }, [])

  const userId = session?.user?.id

  const loadMarket = useCallback(async () => {
    if (!userId) {
      setMarket(null)
      return
    }
    setMarketLoading(true)
    const { data } = await supabase
      .from('supermarkets')
      .select('*')
      .eq('owner_id', userId)
      .maybeSingle()
    setMarket(data ?? null)
    setMarketLoading(false)
  }, [userId])

  useEffect(() => {
    loadMarket()
  }, [loadMarket])

  const signIn = (email, password) => supabase.auth.signInWithPassword({ email, password })
  const signOut = () => supabase.auth.signOut()

  const loading = session === undefined || (Boolean(userId) && marketLoading && !market)

  return (
    <AuthContext.Provider value={{ session, market, loading, signIn, signOut, reloadMarket: loadMarket }}>
      {children}
    </AuthContext.Provider>
  )
}

// eslint-disable-next-line react-refresh/only-export-components
export const useAuth = () => useContext(AuthContext)
