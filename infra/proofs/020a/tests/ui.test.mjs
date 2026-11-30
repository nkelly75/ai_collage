import test from 'node:test';
import assert from 'node:assert/strict';
import { Ledger, readJson, safeFixture, refreshPaths } from '../ui/proof-core.mjs';
import { readFileSync } from 'node:fs';

function storage() {
  const values = new Map();
  return { getItem: key => values.get(key) ?? null, setItem: (key, value) => values.set(key, value) };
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
  for (const id of ['status', 'result', 'private-image', 'counter']) nodes.set(id, element());
  const button = element();
  button.dataset = { action: 'data' };
  const windowListeners = {};
  const originals = Object.fromEntries(['document', 'window', 'localStorage', 'location', 'navigator', 'fetch']
    .map(key => [key, Object.getOwnPropertyDescriptor(globalThis, key)]));
  let requests = 0;
  const globals = {
    document: { getElementById: id => nodes.get(id), querySelectorAll: () => [button], createElement: element, body: element() },
    window: { addEventListener: (name, work) => { windowListeners[name] = work; } },
    localStorage: storage(), location: { protocol: 'https:', origin: 'https://offline.invalid', assign() {} },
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
async function withNativeUi(action, start, lock, work) {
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
  for (const id of ['status', 'result', 'private-image', 'counter']) nodes.set(id, element());
  const button = element();
  button.dataset = { action };
  const events = {};
  const store = storage();
  store.setItem(`020a:${run}:signin-start`, String(start));
  const originals = Object.fromEntries(['document', 'window', 'localStorage', 'location', 'navigator', 'fetch']
    .map(key => [key, Object.getOwnPropertyDescriptor(globalThis, key)]));
  let requests = 0;
  const globals = {
    document: {
      getElementById: id => nodes.get(id), querySelectorAll: () => [button],
      createElement: tag => { const node = element(tag); created.push(node); return node; }, body: element()
    },
    window: { addEventListener: (name, callback) => { events[name] = callback; } },
    localStorage: store, location: { protocol: 'https:', origin: 'https://offline.invalid', assign() {} },
    navigator: { locks: { request: lock ?? (async (_name, callback) => callback()) } },
    fetch: async () => {
      requests++;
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
    await work({ nodes, created, button, events, requestCount: () => requests });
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
