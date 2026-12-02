import { act, fireEvent, render, screen, waitFor } from '@testing-library/react'
import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import { AssetImage } from './AssetImage'
import { acceptImageAssets, admitBrowserAccess, clearBrowserAccess } from './api'
import { blobOrigin, imageAssets, json } from './test/conversation'

beforeEach(() => {
  vi.stubEnv('VITE_APP_MODE', 'Hosted')
  vi.stubEnv('VITE_BLOB_ORIGIN', blobOrigin)
  clearBrowserAccess()
  admitBrowserAccess('u-' + 'a'.repeat(64))
})
afterEach(() => { clearBrowserAccess(); vi.unstubAllEnvs() })

it('retains a displayed image while idle and across ordinary metadata refreshes', async () => {
  const first = imageAssets()
  acceptImageAssets('trip', first)
  const failed = vi.fn()
  const { rerender } = render(<AssetImage alt="photo" asset={{ projectId: 'trip', key: 'photo:1' }} onError={failed} />)
  const img = await screen.findByAltText('photo')
  vi.spyOn(Date, 'now').mockReturnValue(Date.now() + 2 * 60 * 60_000)
  acceptImageAssets('trip', imageAssets())
  rerender(<AssetImage alt="photo" asset={{ projectId: 'trip', key: 'photo:1' }} onError={failed} />)
  expect(img).toHaveAttribute('src', first['photo:1'].url)
  expect(fetch).not.toHaveBeenCalled()
  expect(failed).not.toHaveBeenCalled()
  vi.restoreAllMocks()
})

it('renews an expired failed image once, then exposes replacement failure without a session storm', async () => {
  const first = imageAssets()
  acceptImageAssets('trip', first)
  const failed = vi.fn()
  render(<AssetImage alt="photo" asset={{ projectId: 'trip', key: 'photo:1' }} onError={failed} />)
  const img = await screen.findByAltText('photo')
  vi.spyOn(Date, 'now').mockReturnValue(Date.now() + 601_000)
  const fresh = imageAssets()
  vi.mocked(fetch).mockResolvedValueOnce(json({ project_id: 'trip', assets: fresh }))
  await act(async () => { fireEvent.error(img) })
  await waitFor(() => expect(img).toHaveAttribute('src', fresh['photo:1'].url))
  fireEvent.error(img)
  expect(fetch).toHaveBeenCalledTimes(1)
  expect(failed).toHaveBeenCalledTimes(1)
  expect(img).toHaveAttribute('crossorigin', 'anonymous')
  expect(img).toHaveAttribute('referrerpolicy', 'no-referrer')
  vi.restoreAllMocks()
})
