import { useEffect } from 'react'
import { useAuthStore } from '../store'

/** Restaura a sessão do Supabase quando o aplicativo é aberto. */
export function useAuthInitialization() {
  const initialize = useAuthStore((state) => state.initialize)

  useEffect(() => {
    void initialize()
  }, [initialize])
}
