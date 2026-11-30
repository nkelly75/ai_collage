import { Ledger, readJson, safeFixture, responseMetadata, runCoreChecks, readObservations } from './proof-core.mjs';
import { proofRun } from './proof-config.js';

const status = document.getElementById('status');
const result = document.getElementById('result');
const image = document.getElementById('private-image');
const counter = document.getElementById('counter');
const checks = document.getElementById('checks');
const observations = [];
let persistentReady = false;
function report(value) {
  observations.push(value);
  if (observations.length > 30) observations.shift();
  checks.textContent = JSON.stringify(observations, null, 2);
  sessionStorage.setItem(`020a:${proofRun}:http-observations`, checks.textContent);
}
const lock = async (name, work) => {
  if (!navigator.locks) throw new Error('Web Locks required to share counters safely across tabs.');
  return navigator.locks.request(name, work);
};
const ledger = new Ledger(localStorage, proofRun, lock);
const active = new Set();
const nativePending = new Set();
let inFlight = 0;
let generation = 0;
let privateDeadline;

function showCounter() {
  const value = ledger.read();
  counter.textContent = `Profile used: API ${value.api}/80; sign-in ${value.signin}/12; refresh ${value.refresh}/8; delay ${value.delay}/4. Shared operator ledger remains authoritative.`;
}
function clearPrivate() {
  generation++;
  for (const controller of active) controller.abort();
  active.clear();
  for (const cancel of nativePending) cancel();
  nativePending.clear();
  clearTimeout(privateDeadline);
  result.textContent = '';
  image.removeAttribute('src');
  image.hidden = true;
}
function displayExpired() {
  const originalStart = Number(localStorage.getItem(`020a:${proofRun}:signin-start`));
  return originalStart > 0 && Date.now() >= originalStart + 300000;
}
function armPrivateDeadline() {
  const start = Number(localStorage.getItem(`020a:${proofRun}:signin-start`));
  const remaining = start + 300000 - Date.now();
  if (start > 0 && remaining > 0) privateDeadline = setTimeout(clearPrivate, remaining);
}
function nativeImageRequest(display) {
  if (inFlight >= 2) throw new Error('At most two simultaneous requests; no queue/retry.');
  if (display && displayExpired()) { clearPrivate(); return; }
  const target = display ? image : document.createElement('img');
  const version = generation;
  let finished = false;
  inFlight++;
  const finish = () => {
    if (finished) return;
    finished = true;
    inFlight--;
    clearTimeout(timer);
    nativePending.delete(cancel);
    target.removeEventListener('load', loaded);
    target.removeEventListener('error', failed);
  };
  const cancel = () => {
    finish();
    target.removeAttribute('src');
    target.hidden = true;
  };
  const loaded = () => {
    finish();
    if (!display) {
      target.removeAttribute('src');
      status.textContent = 'Native expiry probe completed; inspect Network status. No image retained.';
    } else if (version !== generation || displayExpired()) {
      clearPrivate();
    }
  };
  const failed = () => {
    cancel();
    clearPrivate();
    status.textContent = 'Native image failed/access lost. Private display cleared; no retry.';
  };
  const timer = setTimeout(failed, 150000);
  target.addEventListener('load', loaded);
  target.addEventListener('error', failed);
  nativePending.add(cancel);
  target.hidden = !display;
  target.src = '/api/proof/image';
}
function requireConfigured() {
  if (!persistentReady) throw new Error('Persistent proof state invalid/unavailable. No request dispatched.');
  if (location.protocol !== 'https:' || proofRun === 'offline-authoring-only') {
    throw new Error('Use the explicitly published HTTPS proof. No request dispatched.');
  }
}
async function jsonRequest(path, options = {}, delayed = false) {
  if (inFlight >= 2) throw new Error('At most two simultaneous requests; no queue/retry.');
  inFlight++;
  const version = generation;
  const controller = new AbortController();
  active.add(controller);
  const timer = setTimeout(() => controller.abort(), 150000);
  const started = performance.now();
  try {
    await ledger.consume({ api: 1, ...(delayed ? { delay: 1 } : {}) });
    showCounter();
    const response = await fetch(path, {
      ...options, credentials: 'same-origin', redirect: 'manual', cache: 'no-store', signal: controller.signal
    });
    report({ check: path, ...responseMetadata(response), milliseconds: Math.round(performance.now() - started) });
    const value = await readJson(response);
    if (version !== generation) throw new Error('Private display was cleared; late response discarded.');
    if (displayExpired()) {
      clearPrivate();
      status.textContent = 'Original display expiry reached. Response status observed but private body not retained.';
      return null;
    }
    status.textContent = `200 JSON, ${Math.round(performance.now() - started)} ms; no automatic retry.`;
    result.textContent = safeFixture(value);
    return value;
  } catch (error) {
    clearPrivate();
    throw error;
  } finally {
    inFlight--;
    clearTimeout(timer);
    active.delete(controller);
  }
}

async function dispatch(action) {
  if (action === 'clear') { clearPrivate(); status.textContent = 'Private display cleared; counters retained.'; return; }
  requireConfigured();
  if ((action === 'delay' && ledger.read().delay > 0) || (action === 'refresh' && ledger.read().refresh > 0)) {
    throw new Error('This profile already consumed its single delay/refresh attempt. Stop; do not reset counters or retry.');
  }
  if (action === 'logout') {
    const start = Number(localStorage.getItem(`020a:${proofRun}:signin-start`));
    if (!start || Date.now() - start > 270000) throw new Error('Sign in first; logout check needs time before expiry.');
    const verified = await jsonRequest('/api/proof/identity');
    if (!verified) throw new Error('Active session not established; logout check stopped.');
    localStorage.setItem(`020a:${proofRun}:logout-start`, String(Date.now()));
    localStorage.removeItem(`020a:${proofRun}:authenticated-at`);
    clearPrivate();
    location.assign('/.auth/logout?post_logout_redirect_uri=' + encodeURIComponent(location.origin + '/'));
    return;
  }
  if (action === 'signin') {
    clearPrivate();
    await ledger.consume({ signin: 1 });
    showCounter();
    // Display-only deadline, not a custom server session or refresh mechanism.
    localStorage.setItem(`020a:${proofRun}:signin-start`, String(Date.now()));
    localStorage.removeItem(`020a:${proofRun}:logout-start`);
    localStorage.removeItem(`020a:${proofRun}:authenticated-at`);
    location.assign('/.auth/login/aad?post_login_redirect_uri=' + encodeURIComponent(location.origin + '/'));
    return;
  }
  if (action === 'core') {
    if (!Number(localStorage.getItem(`020a:${proofRun}:signin-start`)) || displayExpired()) {
      throw new Error('Use Sign in first; core checks require a fresh conservative display window.');
    }
    clearPrivate();
    armPrivateDeadline();
    const version = generation;
    const controller = new AbortController();
    active.add(controller);
    const timer = setTimeout(() => controller.abort(), 150000);
    try {
      const identity = await runCoreChecks(async (path, options = {}) => {
        await ledger.consume({ api: 1 });
        showCounter();
        if (version !== generation || controller.signal.aborted) throw new Error('Core checks cleared; no further request dispatched.');
        return fetch(path, { ...options, credentials: 'same-origin', redirect: 'manual', cache: 'no-store', signal: controller.signal });
      }, report);
      if (version !== generation || displayExpired()) throw new Error('Core checks finished after display clearing/expiry; identity discarded.');
      result.textContent = safeFixture(identity);
      localStorage.setItem(`020a:${proofRun}:authenticated-at`, String(Date.now()));
      status.textContent = `PASS: seven core checks. Confirm the intended main/guest identity. Expiry check after ${new Date(Date.now() + 305000).toLocaleTimeString()} without another sign-in/logout. Native buttons demonstrate delivery separately.`;
    } finally {
      clearTimeout(timer);
      active.delete(controller);
    }
    return;
  }
  if (action === 'expiry' || action === 'signed-out' || action === 'refresh') {
    const authenticated = Number(localStorage.getItem(`020a:${proofRun}:authenticated-at`));
    if (action === 'expiry' && (!authenticated || Date.now() - authenticated < 305000 ||
        localStorage.getItem(`020a:${proofRun}:logout-start`))) {
      throw new Error('Expiry needs successful core checks, then 305 seconds without sign-in/logout; anonymous or logout 401 is not expiry evidence.');
    }
    if (action === 'refresh' && (!authenticated || displayExpired())) throw new Error('Run core checks first, then refresh while the session is active.');
    if (action === 'signed-out') {
      const logout = Number(localStorage.getItem(`020a:${proofRun}:logout-start`));
      if (!logout || Date.now() - logout > 30000) throw new Error('Check signed out within 30 seconds of the active-session logout.');
    }
    clearPrivate();
    await ledger.consume({ api: 1, ...(action === 'refresh' ? { refresh: 1 } : {}) });
    showCounter();
    const controller = new AbortController();
    active.add(controller);
    const timer = setTimeout(() => controller.abort(), 90000);
    try {
      const response = await fetch(action === 'refresh' ? '/.auth/refresh' : '/api/proof/data', {
        credentials: 'same-origin', redirect: 'manual', cache: 'no-store', signal: controller.signal
      });
      const metadata = responseMetadata(response);
      await response.body?.cancel();
      const expected = action === 'refresh' ? 403 : 401;
      const passed = metadata.status === expected && metadata.noStore;
      report({ check: action, ...metadata, passed, ...(action === 'expiry' ? {
        secondsAfterConfirmedAuthentication: Math.floor((Date.now() - authenticated) / 1000)
      } : {}) });
      if (!passed) throw new Error(`HTTP ${metadata.status}, no-store=${metadata.noStore}; expected ${expected}/no-store. No pass or retry.`);
      status.textContent = `PASS: ${action}, HTTP ${expected}. No private body retained; no exact expiry/refresh-alias claim.`;
    } finally {
      clearTimeout(timer);
      active.delete(controller);
    }
    return;
  }
  armPrivateDeadline();
  if (action === 'image-probe') {
    clearPrivate();
    const version = generation;
    await ledger.consume({ api: 1 });
    showCounter();
    if (version !== generation) return;
    nativeImageRequest(false); // explicit cookie request; detached, never displayed
    return;
  }
  if (action === 'image' || action === 'download') {
    const version = generation;
    const verified = await jsonRequest('/api/proof/identity'); // counted precheck, not ingress proof
    if (!verified || version !== generation) return;
    await ledger.consume({ api: 1 }); // native cookie request consumed before src/click
    showCounter();
    if (version !== generation) return;
    if (displayExpired()) { clearPrivate(); return; }
    if (action === 'image') {
      nativeImageRequest(true);
    } else {
      const link = document.createElement('a');
      link.href = '/api/proof/download';
      link.download = '020a-synthetic.png';
      document.body.append(link);
      link.click();
      link.remove();
    }
    return;
  }
  if (action === 'action') {
    await jsonRequest('/api/proof/action', {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{"operation":"acknowledge"}'
    });
  } else if (['health', 'identity', 'data', 'delay'].includes(action)) {
    await jsonRequest(`/api/proof/${action}`, {}, action === 'delay');
  } else { throw new Error('Unknown manual action.'); }
}
window.addEventListener('pageshow', () => { clearPrivate(); showCounter(); });
window.addEventListener('pagehide', clearPrivate);
window.addEventListener('storage', () => {
  clearPrivate();
  try { showCounter(); } catch { status.textContent = 'Counter ledger invalid. Stop.'; }
});
let busy = false;
document.querySelectorAll('[data-action]').forEach(button => button.addEventListener('click', async () => {
  if (busy) { status.textContent = 'One action is already running; no duplicate request dispatched.'; return; }
  busy = true;
  try { await dispatch(button.dataset.action); }
  catch (error) { clearPrivate(); status.textContent = `${error.status ? `HTTP ${error.status}: ` : ''}${error.message}`; }
  finally { busy = false; }
}));
try {
  showCounter();
  observations.push(...readObservations(sessionStorage.getItem(`020a:${proofRun}:http-observations`)));
  checks.textContent = JSON.stringify(observations, null, 2);
  persistentReady = true;
} catch (error) {
  clearPrivate();
  status.textContent = `Persistent counter/HTTP observations unavailable or invalid. Stop; do not reset the allowance. ${error.message}`;
}
