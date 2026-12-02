import { fireEvent, render, screen } from '@testing-library/react'
import { beforeEach, expect, it, vi } from 'vitest'
import { DiagnosticsPanel } from './DiagnosticsPanel'
import { clearAssetDiagnostics, clearDiagnostics, diagnosticsSnapshot, installDiagnostics,
  recordDiagnostic, registerAssetDiagnostic, responseDiagnostic } from './diagnostics'

beforeEach(() => {
  clearDiagnostics()
  history.replaceState(null, '', '/')
})

it.each(['', '?diagnostics=0', '?diagnostics=true'])('hides controls by default or without the exact flag (%s)', (query) => {
  history.replaceState(null, '', '/' + query)
  render(<DiagnosticsPanel />)
  expect(screen.queryByRole('button', { name: 'Load diagnostics' })).not.toBeInTheDocument()
  recordDiagnostic({ event: 'navigation', view: 'workspace' })
  expect(diagnosticsSnapshot().events.at(-1)?.event).toBe('navigation')
})

it('retains the page opt-in through navigation and closes the overlay', async () => {
  history.replaceState(null, '', '/?diagnostics=1')
  const view = render(<DiagnosticsPanel />)
  history.pushState(null, '', '/projects/trip')
  view.rerender(<DiagnosticsPanel />)
  fireEvent.click(screen.getByRole('button', { name: 'Load diagnostics' }))
  expect(screen.getByRole('dialog')).toBeVisible()
  fireEvent.click(screen.getByLabelText('Close', { selector: 'button' }))
  await vi.waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
})

it('bounds the page-only report and clears previous access history', () => {
  for (let index = 0; index < 305; ++index) recordDiagnostic({ event: 'request_started', route: 'detail', request: index })
  expect(diagnosticsSnapshot()).toMatchObject({ dropped_events: 6, events: expect.any(Array) })
  expect(diagnosticsSnapshot().events).toHaveLength(300)
  const saved = diagnosticsSnapshot()
  clearDiagnostics()
  expect(diagnosticsSnapshot().events.map(row => row.event)).toEqual(['access_cleared'])
  expect(saved.events).toHaveLength(300)
  expect(responseDiagnostic(new Headers({ 'X-Collage-Request-Id': 'private/path', 'X-Azure-Ref': 'private/path?token=x' })))
    .toEqual({ request_id: undefined, edge_reference: undefined })
  expect(fetch).not.toHaveBeenCalled()
})

it('observes native image and resource failures without changing URLs or making diagnostic requests', async () => {
  let resourceCallback!: PerformanceObserverCallback
  const observe = vi.fn()
  class Observer implements PerformanceObserver {
    static supportedEntryTypes = ['resource']
    constructor(callback: PerformanceObserverCallback) { resourceCallback = callback }
    observe = observe
    disconnect() {}
    takeRecords() { return [] }
  }
  vi.stubGlobal('PerformanceObserver', Observer)
  installDiagnostics()
  const deliverResource = resourceCallback
  expect(observe).toHaveBeenCalledWith({ type: 'resource', buffered: true })
  const photo = document.createElement('img')
  const src = location.origin + '/api/projects/private-project/photos/2?session_identity=private-account'
  photo.src = src
  photo.crossOrigin = 'anonymous'
  document.body.append(photo)
  await Promise.resolve()
  photo.dispatchEvent(new Event('error'))
  const timing = {
    entryType: 'resource', name: src, startTime: 500, duration: 60_400, requestStart: 503,
    responseStart: 60_895, responseEnd: 60_900, responseStatus: 503, transferSize: 327,
    initiatorType: 'img', nextHopProtocol: 'h2',
  } as PerformanceResourceTiming
  deliverResource({
    getEntries: () => [timing], getEntriesByName: () => [timing], getEntriesByType: () => [timing],
  }, new Observer(() => {}))
  const rows = diagnosticsSnapshot().events
  expect(rows).toEqual(expect.arrayContaining([
    expect.objectContaining({ event: 'image_attached', route: 'photo', photo: 2, cors: 'anonymous', connected: true }),
    expect.objectContaining({ event: 'image_error', route: 'photo', photo: 2 }),
    expect.objectContaining({ event: 'resource_completed', route: 'photo', photo: 2, status: 503,
      duration_ms: 60_400, request_start_ms: 503, response_start_ms: 60_895, bytes: 327 }),
  ]))
  expect(photo.src).toBe(src)
  expect(photo.crossOrigin).toBe('anonymous')
  const signed = 'https://private.blob.core.windows.net/collage/private-owner/private-project.png?sig=private-secret'
  registerAssetDiagnostic(signed, 'thumbnail:P001')
  photo.src = signed
  photo.dispatchEvent(new Event('error'))
  const direct = { ...timing, name: signed, responseStatus: 403 } as PerformanceResourceTiming
  deliverResource({
    getEntries: () => [direct], getEntriesByName: () => [direct], getEntriesByType: () => [direct],
  }, new Observer(() => {}))
  expect(diagnosticsSnapshot().events).toEqual(expect.arrayContaining([
    expect.objectContaining({ event: 'image_error', route: 'thumbnail' }),
    expect.objectContaining({ event: 'resource_completed', route: 'thumbnail', status: 403 }),
  ]))
  expect(JSON.stringify(diagnosticsSnapshot())).not.toContain('private')
  expect(fetch).not.toHaveBeenCalled()
  clearAssetDiagnostics()
  photo.remove()
})

it('offers a user-triggered JSON download, not automatic upload', () => {
  history.replaceState(null, '', '/projects/trip?diagnostics=1')
  const create = vi.fn(() => 'blob:diagnostics')
  const revoke = vi.fn()
  const OriginalURL = URL
  vi.stubGlobal('URL', class extends OriginalURL {
    static createObjectURL = create
    static revokeObjectURL = revoke
  })
  vi.useFakeTimers()
  const clicked: HTMLAnchorElement[] = []
  vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(function (this: HTMLAnchorElement) { clicked.push(this) })
  render(<DiagnosticsPanel />)
  expect(create).not.toHaveBeenCalled()
  fireEvent.click(screen.getByText('Load diagnostics'))
  fireEvent.click(screen.getByRole('button', { name: 'Download diagnostics' }))
  expect(clicked[0].download).toBe('collage-load-diagnostics.json')
  expect(clicked[0].href).toBe('blob:diagnostics')
  expect(create.mock.calls[0]).toHaveLength(1)
  vi.advanceTimersByTime(1000)
  expect(revoke).toHaveBeenCalledWith('blob:diagnostics')
  create.mockImplementationOnce(() => { throw new Error('private download failure') })
  fireEvent.click(screen.getByRole('button', { name: 'Download diagnostics' }))
  expect(screen.getByRole('alert')).toHaveTextContent('Could not download diagnostics.')
  expect(screen.getByRole('alert')).not.toHaveTextContent('private')
  expect(fetch).not.toHaveBeenCalled()
})
