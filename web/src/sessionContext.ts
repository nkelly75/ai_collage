import { createContext, useContext, useEffect } from 'react'

export const SessionContext = createContext({
  hosted: false,
  reportUnfinished: (_value: boolean) => {},
  requestSignOut: () => {},
})

export function useUnfinishedWork(value: boolean) {
  const { reportUnfinished } = useContext(SessionContext)
  useEffect(() => {
    reportUnfinished(value)
    return () => reportUnfinished(false)
  }, [value, reportUnfinished])
}

export function useHostedSession() { return useContext(SessionContext).hosted }
