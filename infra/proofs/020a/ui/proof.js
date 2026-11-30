import { Ledger, readJson, safeFixture, refreshPaths } from './proof-core.mjs';
import { proofRun } from './proof-config.js';

const status = document.getElementById('status');
const result = document.getElementById('result');
const image = document.getElementById('private-image');
const counter = document.getElementById('counter');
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
  if (location.protocol !== 'https:' || proofRun === 'offline-authoring-only') {
    throw new Error('Use the explicitly published HTTPS proof. No request dispatched.');
  }
}
async function jsonRequest(path, options = {}, delayed = false, refreshing = false) {
  if (inFlight >= 2) throw new Error('At most two simultaneous requests; no queue/retry.');
  inFlight++;
  const version = generation;
  const controller = new AbortController();
  active.add(controller);
  const timer = setTimeout(() => controller.abort(), 150000);
  const started = performance.now();
  try {
    await ledger.consume({ api: 1, ...(delayed ? { delay: 1 } : {}), ...(refreshing ? { refresh: 1 } : {}) });
    showCounter();
    const response = await fetch(path, {
      ...options, credentials: 'same-origin', redirect: 'manual', cache: 'no-store', signal: controller.signal
    });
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
  if (action === 'logout') {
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
    location.assign('/.auth/login/aad?post_login_redirect_uri=' + encodeURIComponent(location.origin + '/'));
    return;
  }
  const start = Number(localStorage.getItem(`020a:${proofRun}:signin-start`));
  if (start > 0) {
    const remaining = start + 300000 - Date.now();
    if (remaining > 0) privateDeadline = setTimeout(clearPrivate, remaining);
    // Do not block explicit expiry/removal checks; never retain private output
    // after the original conservative display deadline.
  }
  if (action in refreshPaths()) {
    await jsonRequest(refreshPaths()[action], {}, false, true);
    status.textContent = 'WARNING: refresh returned 200. Bounded-session criterion NOT established.';
    clearPrivate();
    return;
  }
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
  if (action.startsWith('csrf-')) {
    // Browsers forbid setting a foreign Origin directly. A sandboxed opaque
    // iframe produces Origin:null; foreign-origin tests must use browser tools
    // or the bounded unauthenticated script (not cookie exports).
    status.textContent = 'Use browser DevTools Edit and Resend on ONE reserved action request: delete Origin or replace with https://example.invalid. Inspect 403. No request sent by this button.';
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
document.querySelectorAll('[data-action]').forEach(button => button.addEventListener('click', async () => {
  try { await dispatch(button.dataset.action); }
  catch (error) { clearPrivate(); status.textContent = error.message; }
}));
try { showCounter(); }
catch { clearPrivate(); status.textContent = 'Persistent counter unavailable/invalid. Stop; do not reset the allowance.'; }
