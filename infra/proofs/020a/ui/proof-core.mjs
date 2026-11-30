export const limits = Object.freeze({ api: 80, signin: 12, refresh: 8, delay: 4 });

export class Ledger {
  constructor(storage, run, lock = async (_name, work) => work()) {
    this.storage = storage;
    this.key = `020a:${run}:counters-v1`;
    this.lock = lock;
  }
  read() {
    const raw = this.storage.getItem(this.key);
    if (raw === null) return { api: 0, signin: 0, refresh: 0, delay: 0 };
    const value = JSON.parse(raw);
    if (Object.keys(value).sort().join() !== Object.keys(limits).sort().join() ||
        Object.keys(limits).some(k => !Number.isInteger(value[k]) || value[k] < 0 || value[k] > limits[k])) {
      throw new Error('Counter ledger invalid. Stop; do not reset allowances.');
    }
    return value;
  }
  async consume(counts) {
    return this.lock(this.key, async () => {
      const value = this.read();
      for (const [key, count] of Object.entries(counts)) {
        if (!(key in limits) || !Number.isInteger(count) || count < 1 || value[key] + count > limits[key]) {
          throw new Error('Allowance exhausted; no request dispatched.');
        }
      }
      for (const [key, count] of Object.entries(counts)) value[key] += count;
      this.storage.setItem(this.key, JSON.stringify(value)); // fail closed if persistence is unavailable
      return value;
    });
  }
}

export class ProofError extends Error {
  constructor(message, status = 0) { super(message); this.status = status; }
}

export async function readBytes(response, limit) {
  const reader = response.body?.getReader();
  if (!reader) throw new ProofError('Missing response body.');
  const chunks = [];
  let bytes = 0;
  try {
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      bytes += value.byteLength;
      if (bytes > limit) throw new ProofError(`Response exceeds ${limit / 1024} KiB.`);
      chunks.push(value);
    }
  } catch (error) {
    await reader.cancel();
    throw error;
  } finally { reader.releaseLock(); }
  const body = new Uint8Array(bytes);
  let offset = 0;
  for (const chunk of chunks) { body.set(chunk, offset); offset += chunk.length; }
  return body;
}

export async function readJson(response, onBytes) {
  if ([401, 403].includes(response.status)) {
    await response.body?.cancel();
    throw new ProofError('Access lost/denied; private display cleared. Sign-in is manual.', response.status);
  }
  if (response.status !== 200 || response.redirected ||
      !/^application\/json(?:\s*;|$)/i.test(response.headers.get('content-type') || '')) {
    await response.body?.cancel();
    throw new ProofError('Unexpected status/HTML/content type; raw response not displayed.', response.status);
  }
  const body = await readBytes(response, 16384);
  onBytes?.(body.length);
  let data;
  try { data = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(body)); }
  catch { throw new ProofError('Invalid JSON; raw response not displayed.'); }
  if (!data || Array.isArray(data) || typeof data !== 'object') throw new ProofError('Invalid fixture schema.');
  return data;
}

export function responseMetadata(response) {
  return {
    status: response.status,
    contentType: (response.headers.get('content-type') || '').slice(0, 128),
    noStore: /\bno-store\b/i.test(response.headers.get('cache-control') || '')
  };
}

export function readObservations(raw) {
  if (raw === null) return [];
  const rows = JSON.parse(raw);
  const allowed = ['check', 'status', 'contentType', 'noStore', 'bytes', 'milliseconds', 'passed', 'secondsAfterConfirmedAuthentication'];
  if (!Array.isArray(rows) || rows.length > 30 || rows.some(row => !row || typeof row !== 'object' || Array.isArray(row) ||
      Object.keys(row).some(key => !allowed.includes(key)) ||
      Object.values(row).some(value => value !== null && !['string', 'number', 'boolean'].includes(typeof value)) ||
      Object.values(row).some(value => (typeof value === 'string' && value.length > 128) ||
        (typeof value === 'number' && !Number.isFinite(value))))) {
    throw new ProofError('Saved HTTP observations invalid; stop rather than displaying private/unexpected fields.');
  }
  return rows;
}

export async function runCoreChecks(request, report) {
  const checks = [
    { name: 'identity', path: '/api/proof/identity', kind: 'json' },
    { name: 'data', path: '/api/proof/data', kind: 'json' },
    { name: 'POST', path: '/api/proof/action', kind: 'json', options: {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{"operation":"acknowledge"}'
    } },
    { name: 'image headers/body', path: '/api/proof/image', kind: 'png' },
    { name: 'download headers/body', path: '/api/proof/download', kind: 'png', download: true },
    { name: 'missing API', path: '/api/proof/missing', expected: 404, kind: 'json-error' },
    { name: 'missing static asset', path: '/missing-020a-asset.png', expected: 404 }
  ];
  let identity;
  for (const check of checks) {
    const started = performance.now();
    let response;
    let metadata = { status: 0, contentType: '', noStore: false };
    let bytes = null;
    try {
      response = await request(check.path, check.options);
      metadata = responseMetadata(response);
      if (response.status !== (check.expected ?? 200) || response.redirected) {
        throw new ProofError(`HTTP ${response.status}; expected ${check.expected ?? 200}. Stop; no retry.`, response.status);
      }
      if (!metadata.noStore) throw new ProofError('Missing no-store response header.', response.status);
      if (check.kind?.startsWith('json') && !/^application\/json(?:\s*;|$)/i.test(metadata.contentType)) {
        throw new ProofError('Expected JSON, not HTML.', response.status);
      }
      if (check.kind === 'json') {
        const value = await readJson(response, count => { bytes = count; });
        safeFixture(value);
        if (check.name === 'identity') {
          if (!value.tid || !value.oid || !value.owner) throw new ProofError('Missing verified identity fields.');
          identity = value;
        } else if (value.owner !== identity.owner || value.synthetic !== true ||
            (check.name === 'POST' && value.acknowledged !== true)) {
          throw new ProofError('Synthetic response/owner does not match the signed-in identity.');
        }
      } else if (check.kind === 'png') {
        if (!/^image\/png(?:\s*;|$)/i.test(metadata.contentType)) throw new ProofError('Expected image/png.');
        const body = await readBytes(response, 65536);
        bytes = body.length;
        if (![137, 80, 78, 71, 13, 10, 26, 10].every((value, index) => body[index] === value)) {
          throw new ProofError('Response is not a PNG.');
        }
        if (check.download && !/^attachment;\s*filename="020a-synthetic\.png"$/i.test(response.headers.get('content-disposition') || '')) {
          throw new ProofError('Synthetic download filename/disposition mismatch.');
        }
      } else {
        await response.body?.cancel();
      }
      report({ check: check.name, ...metadata, bytes, milliseconds: Math.round(performance.now() - started), passed: true });
    } catch (error) {
      if (response && !response.bodyUsed) await response.body?.cancel();
      report({ check: check.name, ...metadata, bytes, milliseconds: Math.round(performance.now() - started), passed: false });
      throw error;
    }
  }
  return identity;
}

export function safeFixture(data) {
  const allowed = ['tid', 'oid', 'owner', 'synthetic', 'label', 'items', 'proof', 'ready',
    'acknowledged', 'waitSeconds', 'instance'];
  if (Object.keys(data).some(k => !allowed.includes(k))) throw new ProofError('Unexpected fixture fields.');
  if ('tid' in data || 'oid' in data) {
    const guid = /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/;
    if (!guid.test(data.tid) || !guid.test(data.oid) || !/^[a-f0-9]{24}$/.test(data.owner)) {
      throw new ProofError('Invalid minimal identity schema.');
    }
  }
  if ('owner' in data && !/^[a-f0-9]{24}$/.test(data.owner)) throw new ProofError('Invalid owner label.');
  if ('instance' in data && !/^[a-f0-9]{16}$/.test(data.instance)) throw new ProofError('Invalid hashed instance marker.');
  if ('items' in data && (!Array.isArray(data.items) || data.items.length > 8 ||
      data.items.some(x => typeof x !== 'string' || x.length > 128))) throw new ProofError('Invalid synthetic items.');
  for (const [key, value] of Object.entries(data)) {
    if (key === 'items') continue;
    if (!['string', 'number', 'boolean'].includes(typeof value) ||
        (typeof value === 'string' && value.length > 256)) throw new ProofError('Unexpected fixture value.');
  }
  // textContent, never HTML; no claims, tokens, cookies or response headers.
  return JSON.stringify(data, null, 2);
}

export function refreshPaths() {
  return {
    refresh: '/.auth/refresh',
    'refresh-trailing': '/.auth/refresh/',
    'refresh-mixed': '/.AUTH/ReFrEsH',
    'refresh-encoded': '/%2eauth/%72efresh'
  };
}
