import { Fragment, useCallback, useContext, useEffect, useState } from 'react'
import type { ReactNode } from 'react'
import { Alert, Button, Container, Modal } from 'react-bootstrap'
import { accessEvents, admitBrowserAccess, clearBrowserAccess, ApiError, isHosted, request, sessionIdentity } from './api'
import { SessionContext } from './sessionContext'

interface SessionInfo { mode: 'Local' | 'Hosted'; identity: string }
const logoutUrl = '/.auth/logout?post_logout_redirect_uri=%2F'

export function SessionSignOut() {
  const { hosted, requestSignOut } = useContext(SessionContext)
  return hosted ? <Button size="sm" variant="outline-secondary" onClick={requestSignOut}>Sign out</Button> : null
}

export function SessionBoundary({ children }: { children: ReactNode }) {
  const hosted = isHosted()
  const [session, setSession] = useState<SessionInfo | null>(hosted ? null : { mode: 'Local', identity: 'local-dev' })
  const [error, setError] = useState('')
  const [status, setStatus] = useState(0)
  const [attempt, setAttempt] = useState(0)
  const [unfinished, setUnfinished] = useState(false)
  const [confirm, setConfirm] = useState(false)
  const reportUnfinished = useCallback((value: boolean) => setUnfinished(value), [])
  useEffect(() => {
    if (!hosted) return
    const lost = (event: Event) => {
      const code: unknown = event instanceof CustomEvent ? event.detail : 401
      setSession(null); setUnfinished(false); setConfirm(false)
      setStatus(code === 403 ? 403 : 401)
      setError('Your private workspace and unsent work were cleared. Saved work remains safe. Sign-in does not repeat interrupted requests.')
      document.title = 'Collage studio'
    }
    accessEvents.addEventListener('lost', lost)
    return () => accessEvents.removeEventListener('lost', lost)
  }, [hosted])
  useEffect(() => {
    if (!hosted) return
    const controller = new AbortController()
    void request('api/session', controller.signal).then((value: unknown) => {
      if (controller.signal.aborted) return
      const identity = sessionIdentity(value)
      admitBrowserAccess(identity)
      setSession({ mode: 'Hosted', identity }); setError(''); setStatus(0)
    }).catch((cause: unknown) => {
      if (controller.signal.aborted) return
      setStatus(cause instanceof ApiError ? cause.status : 0)
      setError(cause instanceof ApiError && [401, 403].includes(cause.status)
        ? 'Private views and unsent work were cleared. Saved work remains safe.'
        : cause instanceof Error ? cause.message : 'Could not establish the application session.')
    })
    return () => controller.abort()
  }, [hosted, attempt])
  const logout = () => {
    clearBrowserAccess()
    setSession(null); setConfirm(false); setUnfinished(false)
    document.title = 'Collage studio'
    window.location.assign(logoutUrl)
  }
  if (!session) return <Container className="app-shell">
    <h1>Collage studio</h1>
    {!error ? <p role="status">Checking application access...</p>
      : <>
        <h2>{status === 403 ? 'Access restricted' : status === 401 ? 'Sign in to continue' : 'Could not check access'}</h2>
        <Alert variant="warning" role="alert">{status === 403 ? 'This application is invitation-only. ' : ''}{error}</Alert>
        {status === 401 ? <a className="btn btn-primary" href="/.auth/login/aad?post_login_redirect_uri=%2F">Sign in with Microsoft</a>
          : status === 403 ? <a className="btn btn-primary" href={logoutUrl}>Use a different account</a>
            : <Button onClick={() => { setError(''); setAttempt((value) => value + 1) }}>Check access again</Button>}
      </>}
  </Container>
  return <SessionContext.Provider value={{ hosted, reportUnfinished,
    requestSignOut: () => unfinished ? setConfirm(true) : logout() }}>
    <Fragment key={session.identity}>{children}</Fragment>
    <Modal show={confirm} onHide={() => setConfirm(false)} aria-labelledby="sign-out-title">
      <Modal.Header closeButton><Modal.Title id="sign-out-title">Sign out?</Modal.Title></Modal.Header>
      <Modal.Body>Signing out discards unsent text and unsubmitted photos. Saved work remains safe.
        Running server work is not cancelled and may still finish; check saved status after signing in again.</Modal.Body>
      <Modal.Footer>
        <Button variant="outline-secondary" onClick={() => setConfirm(false)}>Keep working</Button>
        <Button onClick={logout}>Sign out and discard drafts</Button>
      </Modal.Footer>
    </Modal>
  </SessionContext.Provider>
}
