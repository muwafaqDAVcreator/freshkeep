// API tests using Node's built-in test runner (node --test). No extra packages.
process.env.NODE_ENV = 'test';
process.env.DATA_FILE = require('path').join(require('os').tmpdir(), `freshkeep-test-${Date.now()}.json`);

const { test, before, after } = require('node:test');
const assert = require('node:assert');
const app = require('../src/app');

let server;
let base;
let token;

async function call(method, path, body, tk = token) {
  const res = await fetch(base + path, {
    method,
    headers: { 'Content-Type': 'application/json', ...(tk ? { Authorization: `Bearer ${tk}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null };
}

before(async () => {
  server = app.listen(0);
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
});
after(() => server.close());

const milk = () => ({
  id: 'p1', name: 'Milk', category: 'Dairy', location: 'Fridge', quantity: 1, unit: 'L',
  expiryDate: '2026-12-25', updatedAt: 1000,
});

test('TC-API-01 register validates input', async () => {
  const r = await call('POST', '/api/auth/register', { name: 'A', email: 'bad', password: '1' }, null);
  assert.equal(r.status, 400);
  assert.ok(r.body.errors.email && r.body.errors.password && r.body.errors.name);
});

test('TC-API-02 register + login returns a token', async () => {
  const reg = await call('POST', '/api/auth/register', { name: 'Test User', email: 't@x.com', password: 'secret1' }, null);
  assert.equal(reg.status, 201);
  const dup = await call('POST', '/api/auth/register', { name: 'Test User', email: 'T@x.com', password: 'secret1' }, null);
  assert.equal(dup.status, 409);
  const bad = await call('POST', '/api/auth/login', { email: 't@x.com', password: 'wrong' }, null);
  assert.equal(bad.status, 401);
  const ok = await call('POST', '/api/auth/login', { email: 't@x.com', password: 'secret1' }, null);
  assert.equal(ok.status, 200);
  token = ok.body.token;
});

test('TC-API-03 resources require auth', async () => {
  const r = await call('GET', '/api/pantry', null, null);
  assert.equal(r.status, 401);
});

test('TC-API-04 full CRUD on pantry', async () => {
  assert.equal((await call('POST', '/api/pantry', milk())).status, 201);
  // retrying the same create is idempotent
  assert.equal((await call('POST', '/api/pantry', milk())).status, 200);
  const list = await call('GET', '/api/pantry');
  assert.equal(list.body.items.length, 1);
  const upd = await call('PUT', '/api/pantry/p1', { ...milk(), quantity: 2, updatedAt: 2000 });
  assert.equal(upd.status, 200);
  assert.equal(upd.body.quantity, 2);
  const cursor = (await call('GET', '/api/pantry')).body.serverTime;
  assert.equal((await call('DELETE', '/api/pantry/p1?updatedAt=3000')).status, 204);
  assert.equal((await call('GET', '/api/pantry/p1')).status, 404);
  // tombstone is still returned to sync clients
  const since = await call('GET', `/api/pantry?since=${cursor}`);
  assert.equal(since.body.items[0].deleted, true);
});

test('TC-API-05 invalid record is rejected', async () => {
  const r = await call('POST', '/api/pantry', { ...milk(), id: 'p2', quantity: -5, expiryDate: 'nope' });
  assert.equal(r.status, 400);
  assert.ok(r.body.errors.quantity && r.body.errors.expiryDate);
});

test('TC-API-06 stale update returns 409 conflict with server copy', async () => {
  await call('POST', '/api/recipes', {
    id: 'r1', title: 'Omelette', ingredients: ['eggs'], steps: ['cook'], prepMinutes: 10, servings: 1, updatedAt: 5000,
  });
  const r = await call('PUT', '/api/recipes/r1', {
    title: 'Old', ingredients: ['eggs'], steps: ['cook'], prepMinutes: 10, servings: 1, updatedAt: 4000,
  });
  assert.equal(r.status, 409);
  assert.equal(r.body.server.title, 'Omelette');
});

test('TC-API-07 users cannot see each other\'s data', async () => {
  const other = await call('POST', '/api/auth/register', { name: 'Other', email: 'o@x.com', password: 'secret1' }, null);
  const r = await call('GET', '/api/recipes', null, other.body.token);
  assert.equal(r.body.items.length, 0);
});
