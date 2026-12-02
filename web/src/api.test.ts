import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { acceptImageAssets, accessEvents, admitBrowserAccess, apiUrl, assetUrl, cachedImageAsset, clearBrowserAccess,
  ApiError, fetchImagePng, listProjects, loadProject, request, resolveImageAsset, saveProject } from './api'
import { clearDiagnostics, diagnosticsSnapshot } from './diagnostics'
import { blobOrigin, imageAssets } from './test/conversation'

const size = { width: 1600, height: 900 }
const detail = {
  project_id: 'trip', canvas: size,
  photos: [{ photo_id: 1, width: 20, height: 10 }, { photo_id: 2, width: 10, height: 20 }],
}
const files = [new File(['a'], 'a.jpg'), new File(['b'], 'b.png')]
function signal() { return new AbortController().signal }
function response(value: unknown, status = 200) {
  return new Response(JSON.stringify(value), { status })
}
beforeEach(() => { vi.useFakeTimers(); clearDiagnostics() })
afterEach(() => { vi.unstubAllEnvs() })

describe('bounded API requests', () => {
  it('includes response parsing in the read deadline', async () => {
    vi.mocked(fetch).mockResolvedValue({
      status: 200, headers: new Headers(), json: () => new Promise(() => {}),
    } as Response)
    const result = expect(listProjects(signal())).rejects.toMatchObject({ message: 'Backend request timed out.' })
    await vi.advanceTimersByTimeAsync(19_999)
    expect(vi.mocked(fetch).mock.calls[0][1]?.signal?.aborted).toBe(false)
    await vi.advanceTimersByTimeAsync(1)
    await result
    expect(vi.mocked(fetch).mock.calls[0][1]?.signal?.aborted).toBe(true)
    expect(diagnosticsSnapshot().events.at(-1)).toMatchObject({
      event: 'request_failed', route: 'collection', status: 200, error: 'timeout', duration_ms: 20_000,
    })
  })

  it('records safe fetch stages and correlation without exporting paths, queries, bodies or response payloads', async () => {
    const requestId = '12345678-1234-4234-8234-123456789abc'
    const edge = '20261201T130000Z-safe-reference'
    vi.mocked(fetch).mockResolvedValueOnce(new Response(JSON.stringify({ private: 'private-response' }), {
      headers: { 'X-Collage-Request-Id': requestId, 'X-Azure-Ref': edge },
    }))
    await request('/api/projects/private-project?secret=private-query', signal())
    const rows = diagnosticsSnapshot().events.filter(row => row.route === 'detail')
    expect(rows.map(row => row.event)).toEqual(['request_started', 'response_received', 'request_completed'])
    expect(new Set(rows.map(row => row.request)).size).toBe(1)
    expect(rows[1]).toMatchObject({ status: 200, request_id: requestId, edge_reference: edge })
    expect(JSON.stringify(diagnosticsSnapshot())).not.toContain('private')

    vi.mocked(fetch).mockResolvedValueOnce(new Response('private-platform-error', { status: 503,
      headers: { 'X-Azure-Ref': edge } }))
    await expect(request('/api/projects/private-project', signal())).rejects.toMatchObject({ status: 503 })
    expect(diagnosticsSnapshot().events.at(-1)).toMatchObject({
      event: 'request_failed', route: 'detail', status: 503, error: 'http',
    })
    expect(JSON.stringify(diagnosticsSnapshot())).not.toContain('private')
  })

  describe('hosted request boundary', () => {
    const identity = 'u-' + 'a'.repeat(64)
    beforeEach(() => {
      vi.stubEnv('VITE_APP_MODE', 'Hosted'); vi.stubEnv('VITE_BLOB_ORIGIN', blobOrigin)
      clearBrowserAccess(); admitBrowserAccess(identity)
    })

    it('uses same-origin metadata requests and authorized direct Blob images', async () => {
      const assets = imageAssets()
      vi.mocked(fetch).mockResolvedValueOnce(response({ ...detail, assets }))
      const project = await loadProject('trip', signal())
      expect(fetch).toHaveBeenCalledWith(location.origin + '/api/projects/trip', expect.objectContaining({
        credentials: 'same-origin', mode: 'same-origin', redirect: 'error', cache: 'no-store',
        headers: { 'X-Collage-Identity': identity },
      }))
      expect(project.photos[0].src).toBe(assets['photo:1'].url)
      expect(assetUrl('/api/projects/trip/proposals/P001/preview')).toContain('?session_identity=' + identity)
      vi.stubEnv('VITE_API_BASE_URL', 'https://other.example')
      expect(() => apiUrl('api/projects')).toThrow('same-origin')
    })

    it.each([401, 403])('clears private access for non-JSON platform HTTP %s without retrying a mutation', async (status) => {
      const lost = vi.fn()
      accessEvents.addEventListener('lost', lost)
      try {
        vi.mocked(fetch).mockResolvedValueOnce(new Response('<html>platform</html>', { status }))
        await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ status })
        expect(lost).toHaveBeenCalledTimes(1)
        await expect(listProjects(signal())).rejects.toMatchObject({ name: 'AbortError' })
        expect(fetch).toHaveBeenCalledTimes(1)
      } finally { accessEvents.removeEventListener('lost', lost) }
    })

    it('does not confuse Origin rejection with authentication loss', async () => {
      const lost = vi.fn()
      accessEvents.addEventListener('lost', lost)
      try {
        vi.mocked(fetch).mockResolvedValueOnce(response({ error: { code: 'forbidden_origin' } }, 403))
          .mockResolvedValueOnce(response({ projects: [] }))
        await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ code: 'forbidden_origin' })
        expect(await listProjects(signal())).toEqual([])
        expect(lost).not.toHaveBeenCalled()
      } finally { accessEvents.removeEventListener('lost', lost) }
    })

    it.each([200, 401])('discards late parsed responses from a prior account (HTTP %s)', async (status) => {
      let finish!: (value: unknown) => void
      let fail!: (cause: Error) => void
      vi.mocked(fetch).mockResolvedValueOnce({
        status, headers: new Headers(), json: () => new Promise((resolve, reject) => { finish = resolve; fail = reject }),
      } as Response)
      const result = expect(listProjects(signal())).rejects.toMatchObject({ name: 'AbortError' })
      await vi.advanceTimersByTimeAsync(1)
      clearBrowserAccess()
      admitBrowserAccess('u-' + 'b'.repeat(64))
      const lost = vi.fn()
      accessEvents.addEventListener('lost', lost)
      try {
        if (status === 200) finish({ projects: [{ project_id: 'old-account', canvas: size, photo_count: 2 }] })
        else fail(new SyntaxError('old HTML'))
        await result
        expect(lost).not.toHaveBeenCalled()
      } finally { accessEvents.removeEventListener('lost', lost) }
    })

    it('shares one renewal batch and clears access on renewal session expiry', async () => {
      vi.mocked(fetch).mockResolvedValueOnce(response({}, 401))
      const lost = vi.fn()
      accessEvents.addEventListener('lost', lost)
      try {
        const one = resolveImageAsset('trip', 'photo:1', signal())
        const two = resolveImageAsset('trip', 'photo:2', signal())
        await Promise.all([expect(one).rejects.toMatchObject({ name: 'AbortError' }),
          expect(two).rejects.toMatchObject({ name: 'AbortError' })])
        expect(fetch).toHaveBeenCalledTimes(1)
        expect(vi.mocked(fetch).mock.calls[0][0]).toBe(location.origin + '/api/projects/trip/assets')
        expect(lost).toHaveBeenCalledTimes(1)
      } finally { accessEvents.removeEventListener('lost', lost) }
    })

    it('does nothing while idle, renews on demand, and preserves unchanged valid URLs', async () => {
      const first = imageAssets()
      acceptImageAssets('trip', first)
      await vi.advanceTimersByTimeAsync(60_000)
      acceptImageAssets('trip', imageAssets())
      expect(cachedImageAsset('trip', 'photo:1')?.url).toBe(first['photo:1'].url)
      await vi.advanceTimersByTimeAsync(2 * 60 * 60_000)
      expect(fetch).not.toHaveBeenCalled()
      const fresh = imageAssets()
      vi.mocked(fetch).mockResolvedValueOnce(response({ project_id: 'trip', assets: fresh }))
      const values = await Promise.all([resolveImageAsset('trip', 'photo:1', signal()),
        resolveImageAsset('trip', 'photo:2', signal())])
      expect(fetch).toHaveBeenCalledTimes(1)
      expect(values[0].url).toBe(fresh['photo:1'].url)
      expect(values[1].url).toBe(fresh['photo:2'].url)
      clearBrowserAccess()
      expect(cachedImageAsset('trip', 'photo:1')).toBeUndefined()
    })

    it('downloads PNG bytes directly without credentials and does not sign out on a Blob failure', async () => {
      const assets = imageAssets()
      acceptImageAssets('trip', assets)
      vi.mocked(fetch).mockResolvedValueOnce(new Response('png-bytes', { headers: { 'Content-Type': 'image/png' } }))
      const png = await fetchImagePng('trip', 'preview:P001', signal())
      expect(await png.text()).toBe('png-bytes')
      expect(fetch).toHaveBeenCalledWith(assets['preview:P001'].url, expect.objectContaining({
        credentials: 'omit', mode: 'cors', redirect: 'error', referrerPolicy: 'no-referrer', cache: 'no-store',
      }))
      const lost = vi.fn()
      accessEvents.addEventListener('lost', lost)
      try {
        vi.mocked(fetch).mockResolvedValueOnce(new Response('private-sig-failure', { status: 403 }))
        await expect(fetchImagePng('trip', 'preview:P001', signal())).rejects.toThrow('Stored PNG')
        expect(lost).not.toHaveBeenCalled()
        expect(fetch).toHaveBeenCalledTimes(2)
        expect(JSON.stringify(diagnosticsSnapshot())).not.toMatch(/sig=|private-sig|blob.core/)
      } finally { accessEvents.removeEventListener('lost', lost) }
    })

    it('rejects unexpected signed origins and discards late renewal after an account switch', async () => {
      const invalid = imageAssets()
      invalid['photo:1'].url = invalid['photo:1'].url.replace(blobOrigin, 'https://other.blob.core.windows.net')
      expect(() => acceptImageAssets('trip', invalid)).toThrow('image access URL')
      let finish!: (value: Response) => void
      vi.mocked(fetch).mockImplementationOnce(() => new Promise(resolve => { finish = resolve }))
      const pending = resolveImageAsset('trip', 'photo:1', signal())
      admitBrowserAccess('u-' + 'b'.repeat(64))
      finish(response({ project_id: 'trip', assets: imageAssets() }))
      await expect(pending).rejects.toMatchObject({ name: 'AbortError' })
      expect(cachedImageAsset('trip', 'photo:1')).toBeUndefined()
    })
  })

  it('allows a slow PNG body to finish beyond ten seconds without another fetch', async () => {
    let finish: (body: Blob) => void = () => {}
    vi.mocked(fetch).mockResolvedValue({
      status: 200, headers: new Headers({ 'Content-Type': 'image/png' }),
      blob: () => new Promise<Blob>((resolve) => { finish = resolve }),
    } as Response)
    const controller = new AbortController()
    const pending = request('/api/projects/trip/proposals/P001/preview', controller.signal, { binary: true })
    await vi.advanceTimersByTimeAsync(10_500)
    expect(vi.mocked(fetch).mock.calls[0][1]?.signal?.aborted).toBe(false)
    const png = new Blob(['png'], { type: 'image/png' })
    finish(png)
    expect(await pending).toBe(png)
    expect(fetch).toHaveBeenCalledTimes(1)
    expect(vi.getTimerCount()).toBe(0)
  })

  it('marks a timed-out create as uncertain without retrying', async () => {
    vi.mocked(fetch).mockImplementation(() => new Promise(() => {}))
    const result = expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ uncertain: true })
    await vi.advanceTimersByTimeAsync(59_999)
    expect(fetch).toHaveBeenCalledTimes(1)
    await vi.advanceTimersByTimeAsync(1)
    await result
    expect(fetch).toHaveBeenCalledTimes(1)
    expect(vi.getTimerCount()).toBe(0)
  })

  it('cancels requests, clears timers and never sends an already-aborted request', async () => {
    vi.mocked(fetch).mockImplementation(() => new Promise(() => {}))
    const controller = new AbortController()
    const result = expect(listProjects(controller.signal)).rejects.toMatchObject({ name: 'AbortError' })
    controller.abort()
    await result
    expect(vi.getTimerCount()).toBe(0)
    await expect(listProjects(controller.signal)).rejects.toMatchObject({ name: 'AbortError' })
    expect(fetch).toHaveBeenCalledTimes(1)
  })

  it('handles host HTML, useful application errors and lost create responses honestly', async () => {
    vi.mocked(fetch).mockResolvedValueOnce(new Response('<html>too large</html>', { status: 413 }))
      .mockResolvedValueOnce(new Response('', { status: 500 }))
      .mockResolvedValueOnce(response({ error: { code: 'project_exists', message: 'Already saved.' } }, 409))
      .mockRejectedValueOnce(new TypeError('disconnected'))
    await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ status: 413, uncertain: false })
    await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ status: 500, uncertain: true })
    await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({
      status: 409, code: 'project_exists', message: 'Already saved.',
    })
    await expect(saveProject('trip', size, files, signal())).rejects.toMatchObject({ uncertain: true })
    expect(fetch).toHaveBeenCalledTimes(4)
  })

  it('rejects malformed, mismatched and out-of-order success DTOs', async () => {
    for (const value of [
      { ...detail, canvas: { width: '1600', height: 900 } },
      { ...detail, project_id: '../trip' },
      { ...detail, photos: [...detail.photos].reverse() },
      { ...detail, photos: [{ photo_id: 1, width: 40_000_000, height: 2 }, detail.photos[1]] },
      { ...detail, project_id: 'other' },
    ]) {
      vi.mocked(fetch).mockResolvedValueOnce(response(value, 201))
      await expect(saveProject('trip', size, files, signal())).rejects.toBeInstanceOf(ApiError)
    }
    vi.mocked(fetch).mockResolvedValueOnce(response({
      projects: [1, 2].map(() => ({ project_id: 'trip', canvas: size, photo_count: 2 })),
    }))
    await expect(listProjects(signal())).rejects.toThrow('Unexpected project-list')
  })

  it('validates independently loaded identity and omits credentials/storage paths', async () => {
    vi.mocked(fetch).mockResolvedValueOnce(response(detail))
    expect(await loadProject('trip', signal())).toEqual({
      id: 'trip', canvas: size, photos: [
        { number: 1, src: 'http://127.0.0.1:7071/api/projects/trip/photos/1' },
        { number: 2, src: 'http://127.0.0.1:7071/api/projects/trip/photos/2' },
      ],
    })
    expect(fetch).toHaveBeenCalledWith('http://127.0.0.1:7071/api/projects/trip', expect.objectContaining({
      credentials: 'omit', cache: 'no-store', redirect: 'error', mode: 'cors',
    }))
    expect(vi.getTimerCount()).toBe(0)
  })
})
