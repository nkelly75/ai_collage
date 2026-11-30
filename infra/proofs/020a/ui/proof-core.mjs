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

export async function readJson(response) {
  if ([401, 403].includes(response.status)) {
    await response.body?.cancel();
    throw new ProofError('Access lost/denied; private display cleared. Sign-in is manual.', response.status);
  }
  if (response.status !== 200 || response.redirected ||
      !/^application\/json(?:\s*;|$)/i.test(response.headers.get('content-type') || '')) {
    await response.body?.cancel();
    throw new ProofError('Unexpected status/HTML/content type; raw response not displayed.', response.status);
  }
  const reader = response.body?.getReader();
  if (!reader) throw new ProofError('Missing JSON body.');
  const chunks = [];
  let bytes = 0;
  try {
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      bytes += value.byteLength;
      if (bytes > 16384) throw new ProofError('JSON response exceeds 16 KiB.');
      chunks.push(value);
    }
  } catch (error) {
    await reader.cancel();
    throw error;
  } finally { reader.releaseLock(); }
  const body = new Uint8Array(bytes);
  let offset = 0;
  for (const chunk of chunks) { body.set(chunk, offset); offset += chunk.length; }
  let data;
  try { data = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(body)); }
  catch { throw new ProofError('Invalid JSON; raw response not displayed.'); }
  if (!data || Array.isArray(data) || typeof data !== 'object') throw new ProofError('Invalid fixture schema.');
  return data;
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
