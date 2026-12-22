// PlaYGrid social server: unique usernames, profiles, follow, friend
// requests and PG ROOM invites.
// Run: npm i express && node username_server.js   (PORT env supported)
// Data lives in db.json next to this file (use a persistent disk on Render,
// or swap load()/save() for a real database).
const express = require('express');
const fs = require('fs');
const path = require('path');

const FILE = path.join(__dirname, 'db.json');
const load = () => {
  try { return JSON.parse(fs.readFileSync(FILE, 'utf8')); }
  catch { return { users: {} }; }
};
const save = (d) => fs.writeFileSync(FILE, JSON.stringify(d));
const NAME = /^[A-Za-z0-9_.]{3,20}$/;
const key = (n) => String(n || '').toLowerCase();

const app = express();
app.use(express.json({ limit: '300kb' }));

function user(db, name) {
  const u = db.users[key(name)];
  return u || null;
}
function pub(u) {
  return { username: u.username, avatar: u.avatar || '',
    followers: u.followers.length, following: u.following.length };
}

// Claim a unique username (same device may re-claim its own).
app.post('/claim', (req, res) => {
  const { username, deviceId } = req.body || {};
  if (!NAME.test(username || '') || !deviceId) return res.status(400).json({ error: 'invalid' });
  const db = load();
  const u = user(db, username);
  if (u && u.deviceId !== deviceId) return res.status(409).json({ error: 'taken' });
  if (!u) {
    db.users[key(username)] = { username, deviceId, avatar: '', followers: [],
      following: [], friends: [], incoming: [], outgoing: [], invites: [] };
    save(db);
  }
  res.json({ ok: true });
});

// Profile (avatar is a small data: URL / https URL set by the owner).
app.post('/profile/avatar', (req, res) => {
  const { username, deviceId, avatar } = req.body || {};
  const db = load(); const u = user(db, username);
  if (!u || u.deviceId !== deviceId) return res.status(403).json({});
  u.avatar = String(avatar || '').slice(0, 250000);
  save(db); res.json({ ok: true });
});
app.get('/profile/:name', (req, res) => {
  const u = user(load(), req.params.name);
  if (!u) return res.status(404).json({});
  res.json(pub(u));
});

// Follow / unfollow.
app.post('/follow', (req, res) => {
  const { from, deviceId, to, unfollow } = req.body || {};
  const db = load(); const a = user(db, from); const b = user(db, to);
  if (!a || !b || a.deviceId !== deviceId || a === b) return res.status(400).json({});
  a.following = a.following.filter((x) => x !== key(to));
  b.followers = b.followers.filter((x) => x !== key(from));
  if (!unfollow) { a.following.push(key(to)); b.followers.push(key(from)); }
  save(db); res.json({ ok: true });
});

// Friend requests.
app.post('/friends/request', (req, res) => {
  const { from, deviceId, to } = req.body || {};
  const db = load(); const a = user(db, from); const b = user(db, to);
  if (!a || a.deviceId !== deviceId) return res.status(403).json({});
  if (!b) return res.status(404).json({ error: 'nouser' });
  if (a === b) return res.status(400).json({});
  if (a.friends.includes(key(to))) return res.json({ ok: true });
  if (a.incoming.includes(key(to))) { // they already asked: auto-accept
    a.incoming = a.incoming.filter((x) => x !== key(to));
    b.outgoing = b.outgoing.filter((x) => x !== key(from));
    a.friends.push(key(to)); b.friends.push(key(from));
  } else if (!b.incoming.includes(key(from))) {
    b.incoming.push(key(from)); a.outgoing.push(key(to));
  }
  save(db); res.json({ ok: true });
});
app.post('/friends/accept', (req, res) => {
  const { me, deviceId, from, decline } = req.body || {};
  const db = load(); const a = user(db, me); const b = user(db, from);
  if (!a || !b || a.deviceId !== deviceId) return res.status(403).json({});
  a.incoming = a.incoming.filter((x) => x !== key(from));
  b.outgoing = b.outgoing.filter((x) => x !== key(me));
  if (!decline) { a.friends.push(key(from)); b.friends.push(key(me)); }
  save(db); res.json({ ok: true });
});
app.get('/friends/:name', (req, res) => {
  const db = load(); const u = user(db, req.params.name);
  if (!u) return res.status(404).json({});
  const map = (l) => l.map((k) => db.users[k]).filter(Boolean).map(pub);
  res.json({ friends: map(u.friends), incoming: map(u.incoming),
    outgoing: map(u.outgoing), ...pub(u) });
});

// PG ROOM invites.
app.post('/invite', (req, res) => {
  const { from, deviceId, to, code } = req.body || {};
  const db = load(); const a = user(db, from); const b = user(db, to);
  if (!a || !b || a.deviceId !== deviceId || !a.friends.includes(key(to))) return res.status(403).json({});
  b.invites = b.invites.filter((i) => i.from !== a.username).slice(-9);
  b.invites.push({ from: a.username, code: String(code).slice(0, 32), at: Date.now() });
  save(db); res.json({ ok: true });
});
app.post('/invites/take', (req, res) => {
  const { me, deviceId } = req.body || {};
  const db = load(); const u = user(db, me);
  if (!u || u.deviceId !== deviceId) return res.status(403).json({});
  const fresh = u.invites.filter((i) => Date.now() - i.at < 10 * 60 * 1000);
  u.invites = []; save(db); res.json({ invites: fresh });
});

app.listen(process.env.PORT || 3000);
