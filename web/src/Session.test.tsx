import { act, fireEvent, render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import App from './App'
import { admitBrowserAccess, clearBrowserAccess } from './api'
import { SessionBoundary, SessionSignOut } from './Session'
import { useUnfinishedWork } from './sessionContext'
import { blobOrigin, conversation, json, operation, requestId, transcript } from './test/conversation'

const identity = 'u-' + 'a'.repeat(64)
const detail = {
  project_id: 'trip', canvas: { width: 1200, height: 1800 },
  photos: [{ photo_id: 1, width: 20, height: 10 }, { photo_id: 2, width: 10, height: 20 }],
}
const session = () => json({ mode: 'Hosted', identity })
function Unfinished({ value }: { value: boolean }) {
  useUnfinishedWork(value)
  return <><p>Private workspace</p><SessionSignOut /></>
}

beforeEach(() => {
  vi.stubEnv('VITE_APP_MODE', 'Hosted')
  vi.stubEnv('VITE_BLOB_ORIGIN', blobOrigin)
  clearBrowserAccess()
  admitBrowserAccess(identity)
  history.replaceState(null, '', '/')
  let number = 0
  vi.spyOn(URL, 'createObjectURL').mockImplementation(() => `blob:private-photo-${++number}`)
  vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => {})
  vi.spyOn(crypto, 'randomUUID').mockReturnValue(requestId)
})
afterEach(() => { vi.unstubAllEnvs() })

describe('hosted application session', () => {
  it('does not mount private routes until admission and keeps platform HTML out of the shell', async () => {
    let finish!: (response: Response) => void
    vi.mocked(fetch).mockImplementationOnce(() => new Promise((resolve) => { finish = resolve }))
    render(<App />)
    expect(screen.getByRole('status')).toHaveTextContent('Checking application access')
    expect(fetch).toHaveBeenCalledTimes(1)
    expect(screen.queryByRole('link', { name: 'New project' })).not.toBeInTheDocument()
    await act(async () => { finish(new Response('<html>private platform failure</html>', { status: 401 })) })
    expect(screen.getByRole('heading', { name: 'Sign in to continue' })).toBeVisible()
    expect(screen.getByRole('link', { name: 'Sign in with Microsoft' }))
      .toHaveAttribute('href', '/.auth/login/aad?post_login_redirect_uri=%2F')
    expect(screen.queryByText(/private platform failure/)).not.toBeInTheDocument()
    expect(fetch).toHaveBeenCalledTimes(1)
  })

  it('distinguishes restricted users and configuration failures without private fetches', async () => {
    vi.mocked(fetch).mockResolvedValueOnce(new Response('', { status: 403 }))
    const view = render(<App />)
    expect(await screen.findByRole('heading', { name: 'Access restricted' })).toBeVisible()
    expect(screen.getByRole('link', { name: 'Use a different account' })).toHaveAttribute('href',
      '/.auth/logout?post_logout_redirect_uri=%2F')
    view.unmount()
    vi.mocked(fetch).mockResolvedValueOnce(json({ error: { code: 'configuration_error', message: 'Configuration invalid.' } }, 500))
    render(<App />)
    expect(await screen.findByRole('heading', { name: 'Could not check access' })).toBeVisible()
    expect(screen.getByRole('button', { name: 'Check access again' })).toBeVisible()
    expect(fetch).toHaveBeenCalledTimes(2)
  })

  it('clears selected photos/text and aborts an upload on access loss, ignoring its late response', async () => {
    history.replaceState(null, '', '/new')
    let finish!: (response: Response) => void
    vi.mocked(fetch).mockResolvedValueOnce(session())
      .mockImplementationOnce(() => new Promise((resolve) => { finish = resolve }))
    render(<App />)
    await screen.findByLabelText('Project ID')
    const user = userEvent.setup()
    await user.type(screen.getByLabelText('Project ID'), 'trip')
    await user.upload(screen.getByLabelText('Choose 2-6 photos'), [
      new File(['a'], 'a.jpg', { type: 'image/jpeg' }), new File(['b'], 'b.png', { type: 'image/png' }),
    ])
    fireEvent.load(screen.getByAltText('Selected photo 1'))
    fireEvent.load(screen.getByAltText('Selected photo 2'))
    fireEvent.click(screen.getByRole('button', { name: 'Create project' }))
    const signal = vi.mocked(fetch).mock.calls[1][1]?.signal
    act(clearBrowserAccess)
    expect(screen.queryByLabelText('Project ID')).not.toBeInTheDocument()
    expect(screen.queryByAltText('Selected photo 1')).not.toBeInTheDocument()
    expect(URL.revokeObjectURL).toHaveBeenCalledTimes(2)
    expect(signal?.aborted).toBe(true)
    await act(async () => { finish(json(detail, 201)) })
    expect(screen.getByRole('heading', { name: 'Sign in to continue' })).toBeVisible()
    expect(screen.queryByText(/may have finished after you left/)).not.toBeInTheDocument()
    expect(fetch).toHaveBeenCalledTimes(2)
  })

  it.each(['interpret', 'generate', 'select'])('clears private workspace/dialogs on %s expiry without another mutation', async (stage) => {
    history.replaceState(null, '', '/projects/trip')
    vi.mocked(fetch).mockResolvedValueOnce(session()).mockResolvedValueOnce(json(detail))
      .mockResolvedValueOnce(json(conversation({ baseline: { proposal_id: 'P002' }, messages: transcript('Old history', 'P001') })))
    render(<App />)
    await waitFor(() => expect(screen.getByLabelText('Your message')).toBeEnabled())
    const expired = () => new Response('', { status: 401 })
    if (stage === 'select') {
      fireEvent.click(screen.getByRole('button', { name: 'View collage P001' }))
      expect(screen.getByRole('dialog')).toBeVisible()
      vi.mocked(fetch).mockResolvedValueOnce(expired())
      fireEvent.click(screen.getByRole('button', { name: 'Edit from this collage' }))
    } else {
      if (stage === 'generate') vi.mocked(fetch).mockResolvedValueOnce(json(operation(), 201))
      vi.mocked(fetch).mockResolvedValueOnce(expired())
      fireEvent.change(screen.getByLabelText('Your message'), { target: { value: 'Private draft' } })
      fireEvent.submit(screen.getByRole('button', { name: 'Send' }).closest('form')!)
    }
    expect(await screen.findByRole('heading', { name: 'Sign in to continue' })).toBeVisible()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(screen.queryByRole('log')).not.toBeInTheDocument()
    expect(screen.queryByAltText('Photo 1')).not.toBeInTheDocument()
    expect(document.title).toBe('Collage studio')
    expect(vi.mocked(fetch).mock.calls.filter((call) => call[1]?.method === 'POST')).toHaveLength(stage === 'generate' ? 2 : 1)
    expect(fetch).toHaveBeenCalledTimes(stage === 'generate' ? 5 : 4)
  })

  it('requires manual status before continuing restored prepared work and never automatically POSTs', async () => {
    history.replaceState(null, '', '/projects/trip')
    const saved = conversation({ operation: operation() })
    vi.mocked(fetch).mockResolvedValueOnce(session()).mockResolvedValueOnce(json(detail)).mockResolvedValueOnce(json(saved))
    render(<App />)
    expect(await screen.findByText(/Check status before continuing interrupted work/)).toBeVisible()
    expect(screen.queryByRole('button', { name: 'Continue generation' })).not.toBeInTheDocument()
    expect(screen.getByLabelText('Your message')).toBeDisabled()
    vi.mocked(fetch).mockResolvedValueOnce(json(saved))
    fireEvent.click(screen.getByRole('button', { name: 'Check status' }))
    expect(await screen.findByRole('button', { name: 'Continue generation' })).toBeEnabled()
    expect(vi.mocked(fetch).mock.calls.every((call) => call[1]?.method === 'GET')).toBe(true)
    expect(Storage.prototype.setItem).not.toHaveBeenCalled()
  })

  it.each([false, true])('warns on logout only when unfinished work exists (%s)', async (unfinished) => {
    const assign = vi.fn()
    vi.stubGlobal('location', { origin: window.location.origin, assign })
    vi.mocked(fetch).mockResolvedValueOnce(session())
    render(<SessionBoundary><Unfinished value={unfinished} /></SessionBoundary>)
    await screen.findByText('Private workspace')
    fireEvent.click(screen.getByRole('button', { name: 'Sign out' }))
    if (unfinished) {
      expect(screen.getByRole('dialog')).toHaveTextContent('Running server work is not cancelled')
      expect(assign).not.toHaveBeenCalled()
      fireEvent.click(screen.getByRole('button', { name: 'Keep working' }))
      expect(screen.getByText('Private workspace')).toBeVisible()
      fireEvent.click(screen.getByRole('button', { name: 'Sign out' }))
      fireEvent.click(screen.getByRole('button', { name: 'Sign out and discard drafts' }))
    }
    expect(screen.queryByText('Private workspace')).not.toBeInTheDocument()
    expect(assign).toHaveBeenCalledExactlyOnceWith('/.auth/logout?post_logout_redirect_uri=%2F')
  })

  it('discards the previous account before showing the newly established account', async () => {
    vi.mocked(fetch).mockResolvedValueOnce(session()).mockResolvedValueOnce(json({ projects: [
      { project_id: 'private-a', canvas: detail.canvas, photo_count: 2 },
    ] }))
    const view = render(<App />)
    expect(await screen.findByRole('link', { name: 'private-a' })).toBeVisible()
    act(clearBrowserAccess)
    expect(screen.queryByRole('link', { name: 'private-a' })).not.toBeInTheDocument()
    view.unmount()
    vi.mocked(fetch).mockResolvedValueOnce(json({ mode: 'Hosted', identity: 'u-' + 'b'.repeat(64) }))
      .mockResolvedValueOnce(json({ projects: [] }))
    render(<App />)
    expect(await screen.findByText('No saved projects yet.')).toBeVisible()
    expect(screen.queryByText('private-a')).not.toBeInTheDocument()
    expect(vi.mocked(fetch).mock.calls.at(-1)?.[1]?.headers).toEqual({ 'X-Collage-Identity': 'u-' + 'b'.repeat(64) })
  })

  it('keeps sign out in the application header without the explanatory banner', async () => {
    vi.mocked(fetch).mockResolvedValueOnce(session()).mockResolvedValueOnce(json({ projects: [] }))
    render(<App />)
    const signOut = await screen.findByRole('button', { name: 'Sign out' })
    expect(signOut.closest('header')).toHaveClass('app-header')
    expect(screen.queryByText(/Private project storage|Conversations use the backend/)).not.toBeInTheDocument()
  })
})
