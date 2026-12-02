type Route = 'session' | 'collection' | 'detail' | 'photo' | 'conversation'
  | 'requests' | 'operation' | 'generate' | 'selections' | 'selection' | 'preview' | 'thumbnail' | 'assets'

interface DiagnosticFields {
  event: 'diagnostics_started' | 'navigation' | 'access_cleared' | 'page_loaded' | 'visibility'
    | 'request_started' | 'response_received' | 'request_completed' | 'request_failed'
    | 'image_attached' | 'image_source_changed' | 'image_loaded' | 'image_error'
    | 'resource_completed' | 'observer_unavailable'
  route?: Route
  view?: 'projects' | 'new' | 'workspace' | 'other'
  request?: number
  method?: 'GET' | 'POST'
  status?: number
  request_id?: string
  edge_reference?: string
  error?: 'timeout' | 'aborted' | 'http' | 'transport_or_payload'
  duration_ms?: number
  start_ms?: number
  request_start_ms?: number
  response_start_ms?: number
  response_end_ms?: number
  bytes?: number
  initiator?: 'fetch' | 'img' | 'other'
  protocol?: 'h2' | 'h3' | 'http/1.1' | 'other'
  image?: number
  photo?: number
  complete?: boolean
  decoded?: boolean
  connected?: boolean
  cors?: 'anonymous' | 'use-credentials' | 'none'
  observer?: 'resource' | 'images'
  visibility?: DocumentVisibilityState
}

const limit = 300
const rows: (DiagnosticFields & { sequence: number; at_ms: number })[] = []
let sequence = 0
let requestSequence = 0
let dropped = 0
let installed = false
const directAssets = new Map<string, { route: 'photo' | 'preview' | 'thumbnail'; photo?: number }>()
const round = (value: number) => Math.round(value * 10) / 10

export function registerAssetDiagnostic(url: string, key: string) {
  const [kind, number] = key.split(':')
  if (kind !== 'photo' && kind !== 'preview' && kind !== 'thumbnail') return
  directAssets.set(url, { route: kind, ...(kind === 'photo' ? { photo: Number(number) } : {}) })
  if (directAssets.size > 1024) directAssets.delete(directAssets.keys().next().value!)
}

export function clearAssetDiagnostics() { directAssets.clear() }

export function recordDiagnostic(fields: DiagnosticFields) {
  rows.push({ ...fields, sequence: ++sequence, at_ms: round(performance.now()) })
  if (rows.length > limit) { rows.shift(); ++dropped }
}

export function clearDiagnostics() {
  rows.length = 0
  dropped = 0
  recordDiagnostic({ event: 'access_cleared' })
}

export function diagnosticView(path: string) {
  const view = path === '/' ? 'projects' : path === '/new' ? 'new'
    : /^\/projects\/[^/]+$/.test(path) ? 'workspace' : 'other'
  recordDiagnostic({ event: 'navigation', view })
}

function resourceRoute(value: string): { route: Route; photo?: number } | null {
  const direct = directAssets.get(value)
  if (direct) return direct
  const url = new URL(value, location.origin + '/')
  if (url.origin !== location.origin && !(url.protocol === 'http:' && url.hostname === '127.0.0.1')) return null
  const path = url.pathname
  if (path === '/api/session') return { route: 'session' }
  if (path === '/api/projects') return { route: 'collection' }
  if (/^\/api\/projects\/[^/]+$/.test(path)) return { route: 'detail' }
  if (/^\/api\/projects\/[^/]+\/assets$/.test(path)) return { route: 'assets' }
  const photo = path.match(/^\/api\/projects\/[^/]+\/photos\/([1-6])$/)
  if (photo) return { route: 'photo', photo: Number(photo[1]) }
  const conversation = path.match(/^\/api\/projects\/[^/]+\/conversation(?:\/(requests|selections)(?:\/[^/]+(\/generate)?)?)?$/)
  if (conversation) {
    if (conversation[2]) return { route: 'generate' }
    if (!conversation[1]) return { route: 'conversation' }
    const item = path.split('/').length > 6
    return { route: conversation[1] === 'requests' ? item ? 'operation' : 'requests' : item ? 'selection' : 'selections' }
  }
  const image = path.match(/^\/api\/projects\/[^/]+\/proposals\/[^/]+\/(preview|thumbnail)$/)
  return image ? { route: image[1] === 'preview' ? 'preview' : 'thumbnail' } : null
}

export function startRequestDiagnostic(path: string, method: 'GET' | 'POST') {
  const route = resourceRoute(path)
  const request = ++requestSequence
  if (route) recordDiagnostic({ event: 'request_started', ...route, request, method })
  return { ...route, request }
}

export function responseDiagnostic(headers: Headers) {
  const requestId = headers.get('X-Collage-Request-Id')
  const edgeReference = headers.get('X-Azure-Ref')
  return {
    request_id: requestId && /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i.test(requestId) ? requestId : undefined,
    edge_reference: edgeReference && /^[a-zA-Z0-9+/_=: .-]{1,256}$/.test(edgeReference) ? edgeReference : undefined,
  }
}

export function diagnosticsSnapshot() {
  return {
    diagnostics_version: 1,
    captured_at: new Date().toISOString(),
    page_started_at: new Date(performance.timeOrigin).toISOString(),
    dropped_events: dropped,
    events: rows.map(row => ({ ...row })),
  }
}

export function installDiagnostics() {
  if (installed) return
  installed = true
  recordDiagnostic({ event: 'diagnostics_started' })
  window.addEventListener('load', () => recordDiagnostic({ event: 'page_loaded' }))
  document.addEventListener('visibilitychange', () => recordDiagnostic({ event: 'visibility', visibility: document.visibilityState }))

  if (typeof PerformanceObserver !== 'undefined' && PerformanceObserver.supportedEntryTypes.includes('resource')) {
    const resources = new PerformanceObserver(list => {
      for (const entry of list.getEntries()) {
        if (entry.entryType !== 'resource') continue
        const timing = entry as PerformanceResourceTiming
        const route = resourceRoute(timing.name)
        if (!route) continue
        recordDiagnostic({
          event: 'resource_completed', ...route,
          start_ms: round(timing.startTime), duration_ms: round(timing.duration),
          request_start_ms: round(timing.requestStart), response_start_ms: round(timing.responseStart),
          response_end_ms: round(timing.responseEnd), status: timing.responseStatus || undefined,
          bytes: timing.transferSize,
          initiator: timing.initiatorType === 'fetch' || timing.initiatorType === 'img' ? timing.initiatorType : 'other',
          protocol: ['h2', 'h3', 'http/1.1'].includes(timing.nextHopProtocol)
            ? timing.nextHopProtocol as 'h2' | 'h3' | 'http/1.1' : 'other',
        })
      }
    })
    resources.observe({ type: 'resource', buffered: true })
  } else recordDiagnostic({ event: 'observer_unavailable', observer: 'resource' })

  let nextImage = 0
  const images = new WeakMap<HTMLImageElement, number>()
  const imageEvent = (image: HTMLImageElement, event: 'image_attached' | 'image_source_changed' | 'image_loaded' | 'image_error') => {
    const route = resourceRoute(image.currentSrc || image.src)
    if (!route) return
    if (!images.has(image)) images.set(image, ++nextImage)
    recordDiagnostic({
      event, ...route, image: images.get(image), connected: image.isConnected,
      complete: image.complete, decoded: image.naturalWidth > 0,
      cors: image.crossOrigin === 'anonymous' || image.crossOrigin === 'use-credentials' ? image.crossOrigin : 'none',
    })
  }
  for (const event of ['load', 'error']) {
    document.addEventListener(event, value => {
      if (value.target instanceof HTMLImageElement) imageEvent(value.target, event === 'load' ? 'image_loaded' : 'image_error')
    }, true)
  }
  if (typeof MutationObserver !== 'undefined') {
    new MutationObserver(changes => {
      for (const change of changes) {
        if (change.type === 'attributes' && change.target instanceof HTMLImageElement) {
          imageEvent(change.target, 'image_source_changed')
        }
        for (const node of change.addedNodes) {
          if (!(node instanceof Element)) continue
          if (node instanceof HTMLImageElement) imageEvent(node, 'image_attached')
          for (const image of node.querySelectorAll('img')) imageEvent(image, 'image_attached')
        }
      }
    }).observe(document, { subtree: true, childList: true, attributes: true, attributeFilter: ['src', 'srcset'] })
  } else recordDiagnostic({ event: 'observer_unavailable', observer: 'images' })
}
