# FreshKeep: Smart Pantry & Zero-Waste Meal Planner

**Project area:** 2, Food and Drink (ESOFT ID E297031: 2+9+7+0+3+1 = 22, and 22 % 5 = 2)

FreshKeep tracks the food you have at home and when it expires. It points you to recipes that use up food before it goes off, plans your week's meals, and builds your shopping list from what's missing. It works fully offline and syncs to a REST API when a connection is available.

```
freshkeep/
├── backend/   Node.js + Express REST API (JWT auth, CRUD, sync with conflict handling)
└── app/       Flutter app (MVVM + Provider, Hive offline store, sync queue)
```

---

## 1. Features

| Screen | What it does | CRUD |
|---|---|---|
| Login / Register | JWT sign-in with server and client validation, configurable server address | |
| **Dashboard** | Pantry health ring, use-soon/expired counts, "Use it up" list, recipe suggestions, today's meals | R |
| **Pantry list** | Search, filter by location (Fridge/Freezer/Pantry) and category, sorted by expiry. Swipe right = use 1, swipe left = delete with undo | R, D |
| **Pantry form** | Add/edit with validation, quantity stepper, expiry date picker, quick shelf-life chips, add to shopping list | C, U, D |
| **Recipe list** | Search title/tag/ingredient, favourites filter, "x/y ingredients at home" ring | R, U (favourite) |
| **Recipe detail** | Checks each ingredient against the pantry, flags items to use soon, adds missing items to the shopping list, plans the meal | R, D |
| **Recipe form** | Dynamic ingredient and step lists, validated prep time and servings, tags | C, U |
| **Meal planner** | Custom week strip, meals per day, swipe to delete with undo, "Shop for this week" | R, D |
| **Meal form** | Date, meal type, optional linked recipe | C, U, D |
| **Shopping list** | Quick add, tick off, edit sheet, clear bought, **move bought items into the pantry** | C, R, U, D |
| **Settings** | Online/offline status, pending changes, conflicts resolved, manual sync, server URL, dark mode, sample data, sign out | |

**What makes it different:** the pantry, recipes, planner and shopping list are linked to each other.
- Food that is about to expire pushes matching recipes to the top of the suggestions.
- A recipe's missing ingredients go to the shopping list in one tap.
- Bought items go back into the pantry with an expiry date.

---

## 2. Architecture (MVVM + Repository + Provider)

```mermaid
flowchart TD
  subgraph View["View layer (lib/views)"]
    S[Screens] --> W[Custom widgets]
  end
  subgraph VM["ViewModel layer (lib/viewmodels) - ChangeNotifier + Provider"]
    AVM[AuthViewModel]
    RVM[Pantry / Recipe / Shopping / MealPlan ViewModels]
    SVM[SyncViewModel]
  end
  subgraph Data["Data layer (lib/data)"]
    REPO[OfflineRepository&lt;T&gt;]
    AREPO[AuthRepository]
    LS[(LocalStore - Hive)]
    Q[(SyncQueue - Hive outbox)]
    SS[SyncService]
    API[ApiClient - http]
    CS[ConnectivityService]
  end
  BE[(Node/Express REST API + JSON DB)]

  S -- context.watch / read --> VM
  RVM --> REPO
  AVM --> AREPO --> API
  REPO --> LS
  REPO --> Q
  SVM --> SS
  SVM --> CS
  SS --> Q
  SS --> LS
  SS --> API
  API -- HTTPS/JSON + JWT --> BE
  SS -. changedResources stream .-> RVM
```

| Folder | Responsibility |
|---|---|
| `lib/core` | Constants, theme, validators, typed exceptions, date helpers. No Flutter state. |
| `lib/data/models` | Plain Dart entities with `fromJson`, `toJson` and `copyWith`. All implement `Entity` (id + updatedAt). |
| `lib/data/local` | `LocalStore`: Hive boxes for records, session, sync cursors and the sync queue. |
| `lib/data/remote` | `ApiClient` (HTTP, JWT, JSON, error mapping) and `ConnectivityService`. |
| `lib/data/sync` | `SyncQueue` (persistent outbox with coalescing) and `SyncService` (push and pull, conflict resolution). |
| `lib/data/repositories` | `OfflineRepository<T>` (generic offline-first CRUD) and `AuthRepository`. |
| `lib/viewmodels` | Business logic and UI state (`ChangeNotifier`): filtering, sorting, recipe matching, cross-feature actions. |
| `lib/views/screens` | Screens. They only read view-model state and call view-model methods. |
| `lib/views/widgets` | Reusable and custom components. |
| `lib/app.dart` | Composition root (dependency wiring) and `MultiProvider`. |

**State management:** Provider with `ChangeNotifier`. Screens use `context.watch<T>()` to rebuild and `context.read<T>()` for actions. Sync changes reach the view models through a `Stream<String>` of changed resource names, and each view model reloads from local storage.

### Custom components (`lib/views/widgets`)
- **FreshnessRing**: an animated gauge drawn with `CustomPainter`. Its colour fades from red to amber to green. Used for item freshness, recipe match % and pantry health.
- **WeekStrip**: a 7-day selector with dots for the number of meals.
- **QuantityStepperField**: a -/+ quantity input that is a real `FormField`, so it validates.
- **DatePickerField**: a `FormField` date picker that shows "in 3 d" or "2 d ago".
- **DynamicListField**: an add/remove list of text lines with validation, for ingredients and steps.
- **ChoiceChipsField&lt;T&gt;**: a generic single-select chip group with icons.
- **SyncStatusBanner**: an animated offline/pending/syncing banner. Tap it to retry.
- **PantryTile**, **ExpiryBadge**, **StatCard**, **EmptyState**, **SearchField**.

---

## 3. Online / offline design

```mermaid
sequenceDiagram
  participant UI as Screen
  participant VM as ViewModel
  participant R as OfflineRepository
  participant H as Hive (local)
  participant Q as SyncQueue
  participant S as SyncService
  participant API as REST API
  UI->>VM: save item
  VM->>R: create(item)
  R->>H: put(json)  (instant, works offline)
  R->>Q: enqueue(create, json)
  Q-->>S: queue changed -> debounce 0.8s
  alt online
    S->>API: POST/PUT/DELETE (push queue in order)
    API-->>S: 2xx -> remove op / 409 -> take server copy
    S->>API: GET /resource?since=cursor (pull)
    API-->>S: changed items + tombstones + serverTime
    S->>H: merge (skip ids with pending local ops)
    S-->>VM: changedResources -> reload
  else offline / server down
    S-->>Q: NetworkException -> keep everything queued
  end
```

**Key decisions**
- **Offline-first:** reads always come from Hive. Writes go to Hive first, then into the queue. The UI never waits for the network.
- **Client-generated UUIDs**, so records can be created offline. A retried POST is idempotent on the server.
- **Coalescing queue:** one op per record. "Create then edit 5 times" becomes a single POST. "Edit then delete" becomes a DELETE.
- **Conflict handling, last write wins:** each record carries `updatedAt` (ms). The server rejects an older update with **409** and returns its copy. The client adopts that copy and counts it under "conflicts resolved" in Settings.
- **Tombstones:** deletes are soft on the server, so other devices learn about them when they pull.
- **Server-time pull cursor (`syncedAt`)**, so offline edits that carry old client timestamps are never missed by other devices.
- **Sync triggers:** reconnect (`connectivity_plus`), 0.8 s after any local change, every 45 s, pull-to-refresh, and "Sync now".
- **Error handling:**
  - `NetworkException`: no network, timeout or DNS failure. Shown as the offline banner.
  - `ApiException`: 4xx/5xx with field errors, shown under form fields.
  - `InvalidResponseException`: the server sent bad JSON.
  - A 401 during sync signs the user out with a message.
- **Session cached locally**, so the app opens straight to the dashboard when offline.

**Stored fields** (all resources also have `id`, `updatedAt`, and on the server `userId`, `deleted`, `syncedAt`):
- pantry: `name, category, location, quantity, unit, expiryDate (yyyy-MM-dd), notes`
- recipes: `title, description, ingredients[], steps[], prepMinutes, servings, tags[], favourite`
- shopping: `name, quantity, unit, category, checked`
- meals: `date, mealType, title, recipeId?, notes`

---

## 4. REST API (`backend/`)

| Method | Endpoint | Purpose | Codes |
|---|---|---|---|
| GET | `/api/health` | Health check | 200 |
| POST | `/api/auth/register` | Create account → `{token, user}` | 201, 400, 409 |
| POST | `/api/auth/login` | Sign in → `{token, user}` | 200, 401 |
| GET | `/api/auth/me` | Current user | 200, 401 |
| GET | `/api/:resource?since=ms` | Changes since cursor (incl. deleted) → `{items, serverTime}` | 200, 401 |
| GET | `/api/:resource/:id` | One record | 200, 404 |
| POST | `/api/:resource` | Create (idempotent by id) | 201, 200, 400 |
| PUT | `/api/:resource/:id` | Update / upsert (last write wins) | 200, 201, 400, **409** |
| DELETE | `/api/:resource/:id?updatedAt=ms` | Soft delete | 204, 409 |

`resource` is one of `pantry | recipes | shopping | meals`. All resource routes need `Authorization: Bearer <JWT>`. Every request body is validated on the server (`src/validators.js`), and each user can only access their own records.

---

## 5. Third-party libraries

| Package | Why |
|---|---|
| `provider` | Officially recommended, simple `ChangeNotifier` state management. Fits MVVM. |
| `http` | Lightweight HTTP client. `MockClient` makes the API layer easy to test. |
| `hive_ce` / `hive_ce_flutter` | Fast NoSQL local database that works on Android, iOS and web without native setup. Maintained community edition of Hive. |
| `connectivity_plus` | Detects network changes so sync can start as soon as the device is back online. |
| `uuid` | Generates ids on the device, which offline creation needs. |
| `intl` | Date formatting. |
| Backend: `express`, `cors`, `jsonwebtoken`, `bcryptjs` | REST routing, cross-origin requests for web builds, stateless auth, password hashing (pure JS, no native build). |

---

## 6. Running it

### Backend
```bash
cd backend
npm install
npm start            # http://localhost:3000   (PORT=4000 npm start to change)
npm test             # 7 API tests
```
Data is saved to `backend/data/db.json`. Set `JWT_SECRET` in production.

### Flutter app
```bash
cd app
flutter pub get
flutter run                          # emulator uses http://10.0.2.2:3000 automatically
flutter test                         # 15 unit + widget tests
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
```
- **Real phone:** phone and PC on the same Wi-Fi. On the login screen tap **Server settings**, enter `http://<your-PC-IP>:3000`, then tap **Test** and **Save**. You may need to allow Node through Windows Firewall.
- **Hosted backend** (e.g. Render/Railway): deploy `backend/` with start command `npm start`, then build with `flutter build apk --release --dart-define=API_URL=https://your-api.onrender.com`.
- **Demo data:** Settings → Load sample data.

---

## 7. Automated test cases

| ID | Scenario | Expected |
|---|---|---|
| TC-API-01 | Register with bad name/email/password | 400 with field errors |
| TC-API-02 | Register, duplicate email, wrong password, correct login | 201, 409, 401, 200 + token |
| TC-API-03 | Access resources without token | 401 |
| TC-API-04 | Full pantry CRUD + idempotent POST + tombstone on pull | All succeed, deleted item returned with `deleted: true` |
| TC-API-05 | Invalid record (negative qty, bad date) | 400 |
| TC-API-06 | Stale update (older `updatedAt`) | 409 with server copy |
| TC-API-07 | Second user lists recipes | Sees none of first user's data |
| TC-SYNC-01 | Create item while offline | Saved locally, queued, stays queued after failed sync |
| TC-SYNC-02 | Back online | Queue uploaded with POST, queue empty |
| TC-SYNC-03 | Create + 2 edits offline | One request with final values |
| TC-SYNC-04 | Delete synced item | Server tombstone, removed locally |
| TC-SYNC-05 | Another device edited newer | Conflict resolved, server copy kept |
| TC-SYNC-06 | Change made on another device | Pulled into local store |
| TC-VAL-01..03 | Email, password, number, URL validators | Correct messages |
| TC-EXP-01 | Expiry status and freshness | Expired / soon / fresh correct |
| TC-MATCH-01..02 | Ingredient matching (plural, expired ignored) | Correct have/missing |
| TC-UI-01 | Submit empty/invalid login | Validation messages shown |
| TC-UI-02 | Valid login | Dashboard opens |
| TC-UI-03 | Add pantry item (empty name, then valid) | Error, then item in list and queued |

**Manual check performed:**
1. Registered and loaded sample data; 21 records reached the server.
2. Stopped the server and added a shopping item. The banner showed "1 change waiting".
3. Reloaded the app with the server still down. It stayed logged in and all data was still there.
4. Restarted the server and tapped retry. The item appeared in `db.json`.
