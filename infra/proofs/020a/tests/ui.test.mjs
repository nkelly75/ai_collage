import test from 'node:test';
import assert from 'node:assert/strict';
import { Ledger, readJson, safeFixture, refreshPaths, runCoreChecks, readObservations } from '../ui/proof-core.mjs';
import { readFileSync } from 'node:fs';

function storage() {
  const values = new Map();
  return { getItem: key => values.get(key) ?? null, setItem: (key, value) => values.set(key, value),
    removeItem: key => values.delete(key) };
}
test('request allowances persist across reload, failed dispatch consumes, exact caps', async () => {
  const store = storage();
  const first = new Ledger(store, 'offline-test');
  await first.consume({ api: 1, delay: 1 });
  const reload = new Ledger(store, 'offline-test');
  assert.equal(reload.read().api, 1);
  await reload.consume({ api: 79 });
  await assert.rejects(reload.consume({ api: 1 }), /exhausted/);
  for (const kind of ['signin', 'refresh', 'delay']) {
    const remaining = { signin: 12, refresh: 8, delay: 3 }[kind];
    await reload.consume({ [kind]: remaining });
    await assert.rejects(reload.consume({ [kind]: 1 }), /exhausted/);
  }
});
test('invalid/unpersistable counters fail closed', async () => {
  const store = storage();
  store.setItem('020a:x:counters-v1', '{"api":-1}');
  assert.throws(() => new Ledger(store, 'x').read(), /invalid/);
  await assert.rejects(new Ledger({ getItem: () => null, setItem: () => { throw new Error('blocked'); } }, 'x').consume({ api: 1 }), /blocked/);
});
test('401/403, redirects, HTML, unexpected statuses never display body', async () => {
  for (const status of [401, 403, 302, 404, 500]) {
    await assert.rejects(readJson(new Response('<secret>not displayed</secret>', {
      status, headers: { 'Content-Type': 'text/html' }
    })));
  }
  await assert.rejects(readJson(new Response('<html>', { headers: { 'Content-Type': 'text/html' } })));
});
test('JSON response bounded by actual stream bytes', async () => {
  await assert.rejects(readJson(new Response('x'.repeat(16385), { headers: { 'Content-Type': 'application/json' } })), /16 KiB/);
  await assert.rejects(readJson(new Response('invalid', { headers: { 'Content-Type': 'application/json' } })), /Invalid JSON/);
  const value = await readJson(new Response('{"synthetic":true}', { headers: { 'Content-Type': 'application/json' } }));
  assert.equal(safeFixture(value), '{\n  "synthetic": true\n}');
});
test('output admits minimal synthetic fields only, not raw claims/tokens', () => {
  assert.throws(() => safeFixture({ claims: [], token: 'do-not-display' }), /Unexpected/);
  assert.throws(() => safeFixture({ owner: '<script>' }), /Invalid/);
  assert.throws(() => safeFixture({ instance: 'raw-host-name' }), /Invalid/);
  assert.match(safeFixture({ synthetic: true, label: '<img src=x>' }), /<img/); // escaped only by textContent, no HTML insertion
});
test('refresh rewrite model covers exact decoded case-insensitive path only', () => {
  const paths = Object.values(refreshPaths());
  for (const path of paths) assert.ok(['/.auth/refresh', '/.auth/refresh/'].includes(decodeURIComponent(path).toLowerCase()));
  for (const path of ['/.auth/refresh-more', '/.auth/login/aad', '/api/proof/data']) {
    assert.ok(!['/.auth/refresh', '/.auth/refresh/'].includes(decodeURIComponent(path).toLowerCase()));
  }
  // URLDecode/Lowercase model is offline; does not establish actual AFD routing/rewrite normalization.
});
test('UI has no HTML injection, automatic fixture/poll/retry and uses native cookies', () => {
  const source = readFileSync(new URL('../ui/proof.js', import.meta.url), 'utf8');
  assert.doesNotMatch(source, /innerHTML|setInterval|Bearer|document\.cookie/);
  assert.match(source, /credentials: 'same-origin'/);
  assert.match(source, /target\.src = '\/api\/proof\/image'/);
  assert.match(source, /link\.href = '\/api\/proof\/download'/);
  assert.match(source, /pageshow.*clearPrivate/);
  assert.match(source, /pagehide.*clearPrivate/);
  assert.match(source, /version !== generation/);
});
test('actual UI module starts without requests and clears private state on 401 and pageshow', async () => {
  const nodes = new Map();
  function element() {
    return {
      textContent: '', hidden: true, attrs: {}, listeners: {},
      addEventListener(name, work) { this.listeners[name] = work; },
      removeAttribute(name) { delete this.attrs[name]; },
      append() {}, remove() {}, click() {}
    };
  }
  for (const id of ['status', 'result', 'private-image', 'counter', 'checks']) nodes.set(id, element());
  const button = element();
  button.dataset = { action: 'data' };
  const windowListeners = {};
  const originals = Object.fromEntries(['document', 'window', 'localStorage', 'sessionStorage', 'location', 'navigator', 'fetch']
    .map(key => [key, Object.getOwnPropertyDescriptor(globalThis, key)]));
  let requests = 0;
  const globals = {
    document: { getElementById: id => nodes.get(id), querySelectorAll: () => [button], createElement: element, body: element() },
    window: { addEventListener: (name, work) => { windowListeners[name] = work; } },
    localStorage: storage(), sessionStorage: storage(), location: { protocol: 'https:', origin: 'https://offline.invalid', assign() {} },
    navigator: { locks: { request: async (_name, work) => work() } },
    fetch: async () => { requests++; return new Response('not displayed', { status: 401 }); }
  };
  for (const [key, value] of Object.entries(globals)) Object.defineProperty(globalThis, key, { value, configurable: true });
  try {
    const coreUrl = new URL('../ui/proof-core.mjs', import.meta.url).href;
    const source = readFileSync(new URL('../ui/proof.js', import.meta.url), 'utf8')
      .replace("from './proof-core.mjs'", `from '${coreUrl}'`)
      .replace("import { proofRun } from './proof-config.js';", "const proofRun = 'offline-dom-test';");
    await import(`data:text/javascript;base64,${Buffer.from(source).toString('base64')}`);
    assert.equal(requests, 0, 'no automatic request on module load');
    nodes.get('result').textContent = 'stale private synthetic output';
    nodes.get('private-image').attrs.src = '/api/proof/image';
    await button.listeners.click();
    assert.equal(requests, 1);
    assert.equal(nodes.get('result').textContent, '');
    assert.equal(nodes.get('private-image').attrs.src, undefined);
    assert.match(nodes.get('status').textContent, /Access lost/);
    assert.match(nodes.get('counter').textContent, /API 1\/80/);
    nodes.get('result').textContent = 'bfcache stale';
    windowListeners.pageshow();
    assert.equal(nodes.get('result').textContent, '');
    assert.equal(requests, 1, 'pageshow does not retry/poll');
  } finally {
    for (const [key, descriptor] of Object.entries(originals)) {
      if (descriptor) Object.defineProperty(globalThis, key, descriptor);
      else delete globalThis[key];
    }
  }
});

let domRun = 0;
async function withNativeUi(action, start, lock, work, fetcher) {
  const run = `offline-native-${++domRun}`;
  const nodes = new Map();
  const created = [];
  function element(tag = 'existing') {
    const value = {
      tag, textContent: '', hidden: true, attrs: {}, listeners: {}, clicks: 0,
      addEventListener(name, callback) { this.listeners[name] = callback; },
      removeEventListener(name, callback) { if (this.listeners[name] === callback) delete this.listeners[name]; },
      removeAttribute(name) { delete this.attrs[name]; }, append() {}, remove() {},
      click() { this.clicks++; }
    };
    Object.defineProperty(value, 'src', { set(path) { this.attrs.src = path; } });
    return value;
  }
  for (const id of ['status', 'result', 'private-image', 'counter', 'checks']) nodes.set(id, element());
  const button = element();
  button.dataset = { action };
  const events = {};
  const store = storage();
  store.setItem(`020a:${run}:signin-start`, String(start));
  const originals = Object.fromEntries(['document', 'window', 'localStorage', 'sessionStorage', 'location', 'navigator', 'fetch']
    .map(key => [key, Object.getOwnPropertyDescriptor(globalThis, key)]));
  let requests = 0;
  const globals = {
    document: {
      getElementById: id => nodes.get(id), querySelectorAll: () => [button],
      createElement: tag => { const node = element(tag); created.push(node); return node; }, body: element()
    },
    window: { addEventListener: (name, callback) => { events[name] = callback; } },
    localStorage: store, sessionStorage: storage(), location: { protocol: 'https:', origin: 'https://offline.invalid', assign() {} },
    navigator: { locks: { request: lock ?? (async (_name, callback) => callback()) } },
    fetch: async (...args) => {
      requests++;
      if (fetcher) return fetcher(...args);
      return new Response(JSON.stringify({
        tid: '11111111-1111-1111-1111-111111111111', oid: '22222222-2222-2222-2222-222222222222', owner: 'a'.repeat(24)
      }), { headers: { 'Content-Type': 'application/json' } });
    }
  };
  for (const [key, value] of Object.entries(globals)) Object.defineProperty(globalThis, key, { value, configurable: true });
  try {
    const coreUrl = new URL('../ui/proof-core.mjs', import.meta.url).href;
    const source = readFileSync(new URL('../ui/proof.js', import.meta.url), 'utf8')
      .replace("from './proof-core.mjs'", `from '${coreUrl}'`)
      .replace("import { proofRun } from './proof-config.js';", `const proofRun = '${run}';`);
    await import(`data:text/javascript;base64,${Buffer.from(source).toString('base64')}`);
    await work({ nodes, created, button, events, store, runKey: `020a:${run}`, requestCount: () => requests });
  } finally {
    events.pagehide?.();
    for (const [key, descriptor] of Object.entries(originals)) {
      if (descriptor) Object.defineProperty(globalThis, key, descriptor);
      else delete globalThis[key];
    }
  }
}

test('expired identity precheck cannot redisplay native image or trigger download', async () => {
  for (const action of ['image', 'download']) {
    await withNativeUi(action, Date.now() - 301000, null, async ({ nodes, created, button, requestCount }) => {
      await button.listeners.click();
      assert.equal(requestCount(), 1);
      assert.equal(nodes.get('result').textContent, '');
      assert.equal(nodes.get('private-image').hidden, true);
      assert.equal(nodes.get('private-image').attrs.src, undefined);
      assert.equal(created.filter(node => node.tag === 'a' && node.clicks).length, 0);
      assert.match(nodes.get('counter').textContent, /API 1\/80/);
    });
  }
});

function coreResponse(path, owner = 'a'.repeat(24)) {
  const headers = { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' };
  if (path.endsWith('image') || path.endsWith('download')) {
    return new Response(Uint8Array.from([137, 80, 78, 71, 13, 10, 26, 10]), {
      headers: { ...headers, 'Content-Type': 'image/png', 'Content-Disposition': 'attachment; filename="020a-synthetic.png"' }
    });
  }
  if (path.includes('missing')) return new Response('{}', { status: 404, headers });
  return new Response(JSON.stringify(path.endsWith('identity') ? {
    tid: '11111111-1111-1111-1111-111111111111', oid: '22222222-2222-2222-2222-222222222222', owner
  } : { owner, synthetic: true, acknowledged: true }), { headers });
}

test('core sequence captures real metadata and compares owners in seven bounded requests', async () => {
  const paths = [];
  const rows = [];
  const identity = await runCoreChecks(async (path, options) => {
    paths.push(path);
    if (path.endsWith('action')) assert.equal(options.method, 'POST');
    return coreResponse(path);
  }, row => rows.push(row));
  assert.equal(identity.owner, 'a'.repeat(24));
  assert.equal(paths.length, 7);
  assert.ok(rows.every(row => row.passed && row.noStore));
  assert.equal(rows[3].bytes, 8);
  assert.equal(rows[4].contentType, 'image/png');
  assert.equal(rows[5].status, 404);
  assert.doesNotMatch(JSON.stringify(rows), /owner|oid|tid|Cookie|acknowledged/);
});
test('core checks stop at the first 503, missing cache protection or wrong owner', async () => {
  for (const failure of ['503', 'cache', 'owner']) {
    let requests = 0;
    const rows = [];
    await assert.rejects(runCoreChecks(async path => {
      requests++;
      if (requests === 2) {
        if (failure === '503') return new Response('private body must not be displayed', { status: 503 });
        if (failure === 'cache') return new Response('{}', { headers: { 'Content-Type': 'application/json' } });
        return coreResponse(path, 'b'.repeat(24));
      }
      return coreResponse(path);
    }, row => rows.push(row)));
    assert.equal(requests, 2);
    assert.equal(rows.length, 2);
    assert.equal(rows[1].passed, false);
    if (failure === '503') assert.equal(rows[1].status, 503);
    assert.doesNotMatch(JSON.stringify(rows), /private body/);
  }
});
test('core image reads enforce actual byte limit and download disposition', async () => {
  for (const failure of ['size', 'disposition']) {
    let requests = 0;
    await assert.rejects(runCoreChecks(async path => {
      requests++;
      if (failure === 'size' && path.endsWith('image')) return new Response(new Uint8Array(65537), {
        headers: { 'Content-Type': 'image/png', 'Cache-Control': 'no-store' }
      });
      if (failure === 'disposition' && path.endsWith('download')) {
        const response = coreResponse(path);
        response.headers.set('Content-Disposition', 'inline');
        return response;
      }
      return coreResponse(path);
    }, () => {}), failure === 'size' ? /64 KiB/ : /disposition/);
    assert.equal(requests, failure === 'size' ? 4 : 5);
  }
});
test('actual core UI suppresses duplicate clicks and does not request anything on load', async () => {
  await withNativeUi('core', Date.now(), null, async ({ nodes, button, requestCount, events }) => {
    assert.equal(requestCount(), 0);
    await Promise.all([button.listeners.click(), button.listeners.click()]);
    assert.equal(requestCount(), 7);
    assert.match(nodes.get('status').textContent, /PASS: seven core checks/);
    assert.match(nodes.get('result').textContent, /owner/);
    assert.equal(JSON.parse(nodes.get('checks').textContent).length, 7);
    events.pagehide();
    assert.equal(nodes.get('result').textContent, '');
    assert.doesNotMatch(nodes.get('checks').textContent, /"owner"/);
  }, path => coreResponse(path));
});
test('expiry button cannot claim anonymous or logout denial as session expiry', async () => {
  await withNativeUi('expiry', Date.now() - 400000, null, async ({ nodes, button, requestCount }) => {
    await button.listeners.click();
    assert.equal(requestCount(), 0);
    assert.match(nodes.get('status').textContent, /anonymous or logout 401 is not expiry evidence/);
  });
});
test('only safe HTTP metadata can be restored after navigation', () => {
  assert.equal(readObservations('[{"check":"data","status":200,"noStore":true,"bytes":128}]')[0].status, 200);
  for (const value of ['[{"owner":"private"}]', '[{"cookie":"do-not-display"}]', '[{"check":{"body":"private"}}]', '{}', '[1]']) {
    assert.throws(() => readObservations(value), /invalid/);
  }
});
test('expiry uses confirmed authentication and rejects too-early or logged-out context', async () => {
  for (const context of ['early', 'logout', 'expired']) {
    await withNativeUi('expiry', Date.now() - 400000, null, async ({ nodes, button, requestCount, store, runKey }) => {
      store.setItem(`${runKey}:authenticated-at`, String(Date.now() - (context === 'early' ? 1000 : 306000)));
      if (context === 'logout') store.setItem(`${runKey}:logout-start`, String(Date.now()));
      await button.listeners.click();
      assert.equal(requestCount(), context === 'expired' ? 1 : 0);
      assert.equal(nodes.get('result').textContent, '');
      assert.match(nodes.get('status').textContent, context === 'expired' ? /PASS: expiry, HTTP 401/ : /not expiry evidence/);
    }, () => new Response('discarded', { status: 401, headers: { 'Cache-Control': 'no-store' } }));
  }
});
test('canonical refresh is one counted attempt after authenticated control', async () => {
  await withNativeUi('refresh', Date.now(), null, async ({ nodes, button, requestCount, store, runKey }) => {
    await button.listeners.click();
    assert.equal(requestCount(), 0);
    store.setItem(`${runKey}:authenticated-at`, String(Date.now()));
    await button.listeners.click();
    assert.match(nodes.get('status').textContent, /PASS: refresh, HTTP 403/);
    await button.listeners.click();
    assert.equal(requestCount(), 1);
    assert.match(nodes.get('status').textContent, /single delay\/refresh attempt/);
  }, () => new Response('{}', { status: 403, headers: { 'Cache-Control': 'no-store' } }));
});
test('logout records its marker only after a successful active identity precheck', async () => {
  for (const status of [401, 200]) {
    await withNativeUi('logout', Date.now(), null, async ({ nodes, button, requestCount }) => {
      const navigations = [];
      globalThis.location.assign = value => navigations.push(value);
      await button.listeners.click();
      assert.equal(requestCount(), 1);
      assert.equal(nodes.get('result').textContent, '');
      assert.equal(navigations.length, status === 200 ? 1 : 0);
      if (status === 200) assert.match(navigations[0], /^\/\.auth\/logout/);
      else assert.match(nodes.get('status').textContent, /HTTP 401/);
    }, path => status === 200 ? coreResponse(path) : new Response('{}', { status }));
  }
});
test('explicit native expiry probe sends one counted request without retaining image', async () => {
  await withNativeUi('image-probe', Date.now() - 301000, null, async ({ nodes, created, button, requestCount }) => {
    await button.listeners.click();
    assert.equal(requestCount(), 0, 'probe must be native, not an identity fetch');
    const probe = created.find(node => node.tag === 'img');
    assert.ok(probe);
    assert.equal(probe.attrs.src, '/api/proof/image');
    assert.equal(probe.hidden, true);
    assert.equal(nodes.get('private-image').attrs.src, undefined);
    assert.match(nodes.get('counter').textContent, /API 1\/80/);
    probe.listeners.load();
    assert.equal(probe.attrs.src, undefined);
    assert.equal(nodes.get('result').textContent, '');
  });
});
test('generation clear during native reservation cannot be bypassed by late continuation', async () => {
  let entered;
  let release;
  const reached = new Promise(resolve => { entered = resolve; });
  const blocked = new Promise(resolve => { release = resolve; });
  let locks = 0;
  const lock = async (_name, work) => {
    if (++locks === 2) { entered(); await blocked; }
    return work();
  };
  await withNativeUi('image', Date.now(), lock, async ({ nodes, button, events }) => {
    const pending = button.listeners.click();
    await reached;
    events.pageshow();
    release();
    await pending;
    assert.equal(nodes.get('private-image').hidden, true);
    assert.equal(nodes.get('private-image').attrs.src, undefined);
    assert.equal(nodes.get('result').textContent, '');
  });
});
