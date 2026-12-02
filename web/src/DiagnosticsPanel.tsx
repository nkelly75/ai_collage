import { useState } from 'react'
import { Button, Modal } from 'react-bootstrap'
import { diagnosticsSnapshot } from './diagnostics'

export function DiagnosticsPanel() {
  const [enabled] = useState(() => new URLSearchParams(location.search).get('diagnostics') === '1')
  const [open, setOpen] = useState(false)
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
  if (!enabled) return null
  return <>
    <Button className="diagnostics-toggle" size="sm" variant="outline-secondary"
      onClick={() => setOpen(true)}>Load diagnostics</Button>
    <Modal show={open} onHide={() => setOpen(false)} aria-labelledby="diagnostics-title">
      <Modal.Header closeButton><Modal.Title id="diagnostics-title">Load diagnostics</Modal.Title></Modal.Header>
      <Modal.Body>
        <p>Recent request and image timings are kept only in this page, not sent anywhere automatically.
          The report omits private URLs, account/project identifiers, photo contents and credentials.</p>
        {error && <p role="alert">{error}</p>}
      </Modal.Body>
      <Modal.Footer>
        <Button variant="outline-secondary" onClick={() => setOpen(false)}>Close</Button>
        <Button onClick={download}>Download diagnostics</Button>
      </Modal.Footer>
    </Modal>
  </>
}
