import { useEffect, useEffectEvent, useRef, useState } from 'react'
import type { ImgHTMLAttributes } from 'react'
import { imageAssetExpired, resolveImageAsset } from './api'
import type { ImageAsset } from './api'

interface Props extends Omit<ImgHTMLAttributes<HTMLImageElement>, 'onError'> {
  asset?: { projectId: string; key: string }
  onError: () => void
}

export function AssetImage({ asset, src, onError, ...props }: Props) {
  const [url, setUrl] = useState(asset ? '' : src)
  const current = useRef<ImageAsset | null>(null)
  const retried = useRef(false)
  const active = useRef<AbortController | null>(null)
  const projectId = asset?.projectId
  const assetKey = asset?.key
  const reportFailure = useEffectEvent(onError)
  useEffect(() => {
    const controller = new AbortController()
    active.current = controller
    if (projectId && assetKey) {
      void resolveImageAsset(projectId, assetKey, controller.signal).then(value => {
        if (!controller.signal.aborted) { current.current = value; setUrl(value.url) }
      }, () => { if (!controller.signal.aborted) reportFailure() })
    }
    return () => controller.abort()
  }, [projectId, assetKey])

  const failed = () => {
    const controller = active.current
    if (asset && current.current && imageAssetExpired(current.current) && !retried.current && controller) {
      retried.current = true
      void resolveImageAsset(asset.projectId, asset.key, controller.signal).then(value => {
        if (!controller.signal.aborted) { current.current = value; setUrl(value.url) }
      }, () => { if (!controller.signal.aborted) onError() })
    } else onError()
  }
  return url ? <img {...props} src={url} crossOrigin="anonymous" referrerPolicy="no-referrer" onError={failed} /> : null
}
