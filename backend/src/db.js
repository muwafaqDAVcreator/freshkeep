// Simple JSON-file database.
// Keeps the whole dataset in memory and writes it to disk after each change.
// Zero native dependencies, so it runs anywhere (local PC, Render, Railway...).
const fs = require('fs');
const path = require('path');

const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, '..', 'data', 'db.json');

const RESOURCES = ['pantry', 'recipes', 'shopping', 'meals'];

function emptyDb() {
  const db = { users: [] };
  RESOURCES.forEach((r) => (db[r] = []));
  return db;
}

let db = emptyDb();

function load() {
  try {
    if (fs.existsSync(DATA_FILE)) {
      db = { ...emptyDb(), ...JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')) };
    }
  } catch (e) {
    console.error('Could not read database file, starting empty:', e.message);
    db = emptyDb();
  }
}

let writeTimer = null;
function save() {
  // Debounce writes so bursts of sync requests produce a single disk write.
  clearTimeout(writeTimer);
  writeTimer = setTimeout(() => {
    fs.mkdirSync(path.dirname(DATA_FILE), { recursive: true });
    const tmp = DATA_FILE + '.tmp';
    fs.writeFileSync(tmp, JSON.stringify(db, null, 2));
    fs.renameSync(tmp, DATA_FILE);
  }, 50);
}

function reset() {
  db = emptyDb();
}

load();

module.exports = {
  RESOURCES,
  get data() {
    return db;
  },
  save,
  reset,
};
