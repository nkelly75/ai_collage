import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import 'bootstrap/dist/css/bootstrap.min.css'
import './index.css'
import App from './App.tsx'
import { DiagnosticsPanel } from './DiagnosticsPanel'
import { installDiagnostics } from './diagnostics'

installDiagnostics()

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
    <DiagnosticsPanel />
  </StrictMode>,
)
