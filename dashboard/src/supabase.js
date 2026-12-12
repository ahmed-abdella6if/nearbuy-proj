import { createClient } from '@supabase/supabase-js'

// Same Supabase project and public (anon) key as the NearBuy phone app.
// The anon key is safe to ship in a website: access is limited by the
// database's row-level-security policies.
const SUPABASE_URL =
  import.meta.env.VITE_SUPABASE_URL || 'https://tutziwqtgjmvyfxbylus.supabase.co'
const SUPABASE_ANON_KEY =
  import.meta.env.VITE_SUPABASE_ANON_KEY ||
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InR1dHppd3F0Z2ptdnlmeGJ5bHVzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE2MDAyNjMsImV4cCI6MjA3NzE3NjI2M30.ylfDpcWlDDt3G6Q7IA3cDKKYfezGiDHqWzFiP0irnpU'

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY)
