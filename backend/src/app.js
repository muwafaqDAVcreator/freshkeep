// FreshKeep REST API
//   POST   /api/auth/register         create account   -> { token, user }
//   POST   /api/auth/login            sign in          -> { token, user }
//   GET    /api/auth/me               current user
//   GET    /api/:resource?since=ms    list records changed since a timestamp (incl. tombstones)
//   GET    /api/:resource/:id         one record
//   POST   /api/:resource             create
//   PUT    /api/:resource/:id         update (last-write-wins on updatedAt; 409 if server copy is newer)
//   DELETE /api/:resource/:id         soft delete (tombstone kept so other devices learn about it)
// resource = pantry | recipes | shopping | meals
const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const db = require('./db');
const { validate, pick } = require('./validators');

const JWT_SECRET = process.env.JWT_SECRET || 'freshkeep-dev-secret-change-me';
const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const app = express();
app.use(cors());
app.use(express.json({ limit: '1mb' }));

// Tiny request logger (useful for the demo / report evidence).
app.use((req, _res, next) => {
  if (process.env.NODE_ENV !== 'test') console.log(new Date().toISOString(), req.method, req.originalUrl);
  next();
});

app.get('/api/health', (_req, res) => res.json({ status: 'ok', time: Date.now() }));

// ---------- Auth ----------
const publicUser = (u) => ({ id: u.id, name: u.name, email: u.email });
const signToken = (u) => jwt.sign({ sub: u.id }, JWT_SECRET, { expiresIn: '30d' });

app.post('/api/auth/register', async (req, res) => {
  const { name, email, password } = req.body || {};
  const errors = {};
  if (typeof name !== 'string' || name.trim().length < 2) errors.name = 'Name must be at least 2 characters';
  if (typeof email !== 'string' || !EMAIL_RE.test(email)) errors.email = 'Enter a valid email';
  if (typeof password !== 'string' || password.length < 6) errors.password = 'Password must be at least 6 characters';
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Validation failed', errors });

  const normalized = email.trim().toLowerCase();
  if (db.data.users.some((u) => u.email === normalized)) {
    return res.status(409).json({ message: 'An account with this email already exists' });
  }
  const user = {
    id: crypto.randomUUID(),
    name: name.trim(),
    email: normalized,
    passwordHash: await bcrypt.hash(password, 10),
    createdAt: Date.now(),
  };
  db.data.users.push(user);
  db.save();
  res.status(201).json({ token: signToken(user), user: publicUser(user) });
});

app.post('/api/auth/login', async (req, res) => {
  const { email, password } = req.body || {};
  const user = db.data.users.find((u) => u.email === String(email || '').trim().toLowerCase());
  if (!user || !(await bcrypt.compare(String(password || ''), user.passwordHash))) {
    return res.status(401).json({ message: 'Incorrect email or password' });
  }
  res.json({ token: signToken(user), user: publicUser(user) });
});

function auth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ message: 'Missing token' });
  try {
    const { sub } = jwt.verify(token, JWT_SECRET);
    const user = db.data.users.find((u) => u.id === sub);
    if (!user) return res.status(401).json({ message: 'User no longer exists' });
    req.user = user;
    next();
  } catch {
    res.status(401).json({ message: 'Invalid or expired token' });
  }
}

app.get('/api/auth/me', auth, (req, res) => res.json({ user: publicUser(req.user) }));

// ---------- Generic CRUD for every resource ----------
const strip = ({ userId, ...rest }) => rest;
// syncedAt = server clock time of the last change. Used as the pull cursor so
// offline edits with old client timestamps are never missed by other devices.
const stamp = (item) => Object.assign(item, { syncedAt: Date.now() });

app.param('resource', (req, res, next, resource) => {
  if (!db.RESOURCES.includes(resource)) return res.status(404).json({ message: `Unknown resource '${resource}'` });
  req.collection = db.data[resource];
  next();
});

app.get('/api/:resource', auth, (req, res) => {
  const since = Number(req.query.since) || 0;
  const items = req.collection
    .filter((r) => r.userId === req.user.id && (r.syncedAt ?? r.updatedAt) > since)
    .map(strip);
  // -1 so a write landing in this same millisecond is included in the next pull.
  res.json({ items, serverTime: Date.now() - 1 });
});

app.get('/api/:resource/:id', auth, (req, res) => {
  const item = req.collection.find((r) => r.id === req.params.id && r.userId === req.user.id && !r.deleted);
  if (!item) return res.status(404).json({ message: 'Not found' });
  res.json(strip(item));
});

app.post('/api/:resource', auth, (req, res) => {
  const { resource } = req.params;
  const errors = validate(resource, req.body);
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Validation failed', errors });

  const existing = req.collection.find((r) => r.id === req.body.id);
  if (existing) {
    // Client retried a create that already succeeded (e.g. response lost offline). Idempotent.
    if (existing.userId !== req.user.id) return res.status(409).json({ message: 'Id already in use' });
    if (existing.deleted && req.body.updatedAt >= existing.updatedAt) {
      // "Undo delete": re-creating a deleted record restores it.
      Object.assign(existing, stamp({ ...pick(resource, req.body), deleted: false }));
      db.save();
    }
    return res.status(200).json(strip(existing));
  }
  const item = stamp({ ...pick(resource, req.body), userId: req.user.id, deleted: false });
  req.collection.push(item);
  db.save();
  res.status(201).json(strip(item));
});

app.put('/api/:resource/:id', auth, (req, res) => {
  const { resource, id } = req.params;
  const body = { ...req.body, id };
  const errors = validate(resource, body);
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Validation failed', errors });

  const idx = req.collection.findIndex((r) => r.id === id && r.userId === req.user.id);
  if (idx === -1) {
    // Upsert: an update for a record the server never saw (created offline) becomes a create.
    const item = stamp({ ...pick(resource, body), userId: req.user.id, deleted: false });
    req.collection.push(item);
    db.save();
    return res.status(201).json(strip(item));
  }
  const current = req.collection[idx];
  // Conflict handling: last write wins. If the server copy is newer, reject and return it.
  if (current.updatedAt > body.updatedAt) {
    return res.status(409).json({ message: 'Server has a newer version', server: strip(current) });
  }
  const updated = stamp({ ...current, ...pick(resource, body), deleted: false });
  req.collection[idx] = updated;
  db.save();
  res.json(strip(updated));
});

app.delete('/api/:resource/:id', auth, (req, res) => {
  const item = req.collection.find((r) => r.id === req.params.id && r.userId === req.user.id);
  if (!item) return res.status(204).end(); // already gone: deleting is idempotent
  const ts = Number(req.query.updatedAt) || Date.now();
  if (item.updatedAt > ts) {
    return res.status(409).json({ message: 'Server has a newer version', server: strip(item) });
  }
  item.deleted = true;
  item.updatedAt = ts;
  stamp(item);
  db.save();
  res.status(204).end();
});

// ---------- Errors ----------
app.use((req, res) => res.status(404).json({ message: 'Route not found' }));
// eslint-disable-next-line no-unused-vars
app.use((err, _req, res, _next) => {
  if (err.type === 'entity.parse.failed') return res.status(400).json({ message: 'Malformed JSON' });
  console.error(err);
  res.status(500).json({ message: 'Internal server error' });
});

module.exports = app;
