import { useState } from 'react'
import { Button } from 'react-bootstrap'
import { diagnosticsSnapshot } from './diagnostics'

export function DiagnosticsPanel() {
  const [error, setError] = useState('')
  const download = () => {
    setError('')
    let url: string | undefined
    try {
      url = URL.createObjectURL(new Blob([JSON.stringify(diagnosticsSnapshot(), null, 2)], { type: 'application/json' }))
      const anchor = document.createElement('a')
      anchor.href = url
      anchor.download = 'collage-load-diagnostics.json'
      anchor.click()
    }
    catch { setError('Could not download diagnostics. Try again from this page.') }
    finally {
      if (url) {
        const downloadedUrl = url
        setTimeout(() => URL.revokeObjectURL(downloadedUrl), 1000)
      }
    }
  }
  return <details className="container-fluid py-2">
    <summary>Load diagnostics</summary>
    <p>Recent request and image timings are kept only in this page, not sent anywhere automatically.
      The report omits private URLs, account/project identifiers, photo contents and credentials.</p>
    <Button size="sm" variant="outline-secondary" onClick={download}>Download diagnostics</Button>
    {error && <p role="alert">{error}</p>}
  </details>
}
