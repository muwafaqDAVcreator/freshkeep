// Builds the FreshKeep technical report (CW2, CI6330) as a .docx.
// Usage: node report.js <freshkeep-root> <out.docx>
const fs = require("fs");
const path = require("path");
const {
  Document, Packer, Paragraph, TextRun, HeadingLevel, AlignmentType, ImageRun, Table, TableRow,
  TableCell, WidthType, BorderStyle, ShadingType, PageBreak, Footer, PageNumber, TableOfContents,
  LevelFormat, VerticalAlign, TabStopType, HighlightColor,
} = require("docx");

const ROOT = process.argv[2];
const OUT = process.argv[3];
const D = (f) => path.join(ROOT, "docs", "diagrams", f);
const S = (f) => path.join(ROOT, "docs", "screens", f);
const FONT = "Times New Roman";
const MONO = "Consolas";
const GREEN = "1E6B4E";
const CONTENT_W = 9026; // A4 width 11906 - 2 x 1440 margins

// ------------------------------------------------------------------ helpers
let fig = 0;
let tab = 0;

function runs(text, base = {}) {
  // **bold**, `code` and [[placeholder]] markup inside a paragraph
  const out = [];
  const re = /(\*\*[^*]+\*\*|`[^`]+`|\[\[[^\]]+\]\])/g;
  let last = 0;
  let m;
  while ((m = re.exec(text))) {
    if (m.index > last) out.push(new TextRun({ text: text.slice(last, m.index), ...base }));
    const t = m[0];
    if (t.startsWith("**")) out.push(new TextRun({ text: t.slice(2, -2), bold: true, ...base }));
    else if (t.startsWith("`")) out.push(new TextRun({ text: t.slice(1, -1), font: MONO, size: 19, ...base }));
    else out.push(new TextRun({ text: t.slice(2, -2), highlight: HighlightColor.YELLOW, bold: true, ...base }));
    last = m.index + t.length;
  }
  if (last < text.length) out.push(new TextRun({ text: text.slice(last), ...base }));
  return out;
}

const P = (text, opts = {}) => new Paragraph({
  children: runs(text), spacing: { after: 120, line: 276 }, alignment: opts.align ?? AlignmentType.JUSTIFIED, ...opts.p,
});
const H1 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)], pageBreakBefore: true });
const H1n = (t) => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [new TextRun(t)] });
const H2 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [new TextRun(t)] });
const H3 = (t) => new Paragraph({ heading: HeadingLevel.HEADING_3, children: [new TextRun(t)] });
const B = (t, level = 0) => new Paragraph({ numbering: { reference: "bullets", level }, children: runs(t), spacing: { after: 60, line: 264 } });
const N = (t, ref = "num1") => new Paragraph({ numbering: { reference: ref, level: 0 }, children: runs(t), spacing: { after: 60, line: 264 } });
const pageBreak = () => new Paragraph({ children: [new PageBreak()] });

function pngSize(file) {
  const b = fs.readFileSync(file);
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20) };
}

function caption(kind, text) {
  const n = kind === "Figure" ? ++fig : ++tab;
  return new Paragraph({
    alignment: AlignmentType.CENTER, spacing: { before: 60, after: 200 }, keepLines: true,
    children: [new TextRun({ text: `${kind} ${n}: `, bold: true, italics: true, size: 20 }),
      new TextRun({ text, italics: true, size: 20 })],
  });
}

function figure(file, text, widthPx = 600) {
  const isPng = file.endsWith(".png");
  const { w, h } = isPng ? pngSize(file) : { w: 469, h: 1015 };
  const height = Math.round((widthPx * h) / w);
  return [
    new Paragraph({
      alignment: AlignmentType.CENTER, keepNext: true, spacing: { before: 120, after: 0 },
      children: [new ImageRun({ type: isPng ? "png" : "jpg", data: fs.readFileSync(file),
        transformation: { width: widthPx, height }, altText: { title: text, description: text, name: path.basename(file) } })],
    }),
    caption("Figure", text),
  ];
}

const NONE = { style: BorderStyle.NONE, size: 0, color: "FFFFFF" };
const NOB = { top: NONE, bottom: NONE, left: NONE, right: NONE, insideHorizontal: NONE, insideVertical: NONE };

// screenshots side by side, each with its own caption
function shots(items, widthPx = 215) {
  const cols = items.length;
  const colW = Math.floor(CONTENT_W / cols);
  const cells = items.map(([file, text]) => {
    const height = Math.round((widthPx * 1015) / 469);
    const n = ++fig;
    return new TableCell({
      borders: NOB, width: { size: colW, type: WidthType.DXA }, verticalAlign: VerticalAlign.TOP,
      children: [
        new Paragraph({ alignment: AlignmentType.CENTER, children: [new ImageRun({ type: "jpg", data: fs.readFileSync(file),
          transformation: { width: widthPx, height }, altText: { title: text, description: text, name: path.basename(file) } })] }),
        new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 60, after: 120 }, children: [
          new TextRun({ text: `Figure ${n}: `, bold: true, italics: true, size: 20 }), new TextRun({ text, italics: true, size: 20 })] }),
      ],
    });
  });
  return new Table({ width: { size: colW * cols, type: WidthType.DXA }, columnWidths: Array(cols).fill(colW), borders: NOB,
    alignment: AlignmentType.CENTER, rows: [new TableRow({ cantSplit: true, children: cells })] });
}

const thin = { style: BorderStyle.SINGLE, size: 4, color: "9AA5A0" };
const BORDERS = { top: thin, bottom: thin, left: thin, right: thin };

function table(headers, rows, widths, opts = {}) {
  const total = widths.reduce((a, b) => a + b, 0);
  const fs_ = opts.size ?? 19;
  const mk = (text, header, i) => new TableCell({
    borders: BORDERS, width: { size: widths[i], type: WidthType.DXA },
    shading: header ? { fill: GREEN, type: ShadingType.CLEAR, color: "auto" } : undefined,
    margins: { top: 60, bottom: 60, left: 90, right: 90 },
    children: String(text).split("\n").map((line) => new Paragraph({ spacing: { after: 0, line: 252 },
      children: header ? [new TextRun({ text: line, bold: true, color: "FFFFFF", size: fs_ })] : runs(line, { size: fs_ }) })),
  });
  return new Table({
    width: { size: total, type: WidthType.DXA }, columnWidths: widths,
    rows: [new TableRow({ tableHeader: true, cantSplit: true, children: headers.map((h, i) => mk(h, true, i)) }),
      ...rows.map((r) => new TableRow({ cantSplit: true, children: r.map((c, i) => mk(c, false, i)) }))],
  });
}

function code(text, title) {
  const lines = text.replace(/\t/g, "  ").split("\n");
  const cell = new TableCell({
    borders: { top: thin, bottom: thin, left: { style: BorderStyle.SINGLE, size: 18, color: GREEN }, right: thin },
    width: { size: CONTENT_W, type: WidthType.DXA },
    shading: { fill: "F4F6F5", type: ShadingType.CLEAR, color: "auto" },
    margins: { top: 80, bottom: 80, left: 140, right: 100 },
    children: lines.map((l) => new Paragraph({ spacing: { after: 0, line: 228 },
      children: [new TextRun({ text: l.length ? l : " ", font: MONO, size: 16 })] })),
  });
  return [
    new Table({ width: { size: CONTENT_W, type: WidthType.DXA }, columnWidths: [CONTENT_W], rows: [new TableRow({ children: [cell] })] }),
    new Paragraph({ alignment: AlignmentType.CENTER, spacing: { before: 60, after: 200 }, children: [
      new TextRun({ text: `Listing: `, bold: true, italics: true, size: 20 }), new TextRun({ text: title, italics: true, size: 20 })] }),
  ];
}

// ------------------------------------------------------------------ content
const body = [];
const add = (...xs) => xs.flat().forEach((x) => body.push(x));

// ---------- cover
add(
  new Paragraph({ spacing: { before: 1400, after: 120 }, alignment: AlignmentType.CENTER,
    children: [new TextRun({ text: "Kingston University  |  ESOFT Metro Campus", size: 26 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 600 },
    children: [new TextRun({ text: "CI6330 Mobile Application Development", size: 26 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 160 },
    children: [new TextRun({ text: "FreshKeep", bold: true, size: 64, color: GREEN })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 160 },
    children: [new TextRun({ text: "Smart Pantry, Expiry Tracker and Zero-Waste Meal Planner", size: 32 })] }),
  new Paragraph({ alignment: AlignmentType.CENTER, spacing: { after: 900 },
    children: [new TextRun({ text: "Coursework 2: Flutter Mobile Application with Backend Integration - Technical Report", italics: true, size: 24 })] }),
  ...(() => {
    const rows = [
      ["Student name", "[[Your full name]]"],
      ["ESOFT student ID", "E297031"],
      ["Kingston University ID", "[[Your KU ID]]"],
      ["Project area", "2 - Food and Drink (2+9+7+0+3+1 = 22; 22 mod 5 = 2)"],
      ["Module leader", "Ms. Deshani Ranasingha"],
      ["Submission date", "[[Submission date]]"],
    ];
    return [table(["Item", "Details"], rows, [3000, 6026], { size: 22 })];
  })(),
  pageBreak(),
);

// ---------- TOC
add(
  new Paragraph({ children: [new TextRun({ text: "Table of Contents", bold: true, size: 32, font: FONT })], spacing: { after: 200 } }),
  new TableOfContents("Table of Contents", { hyperlink: true, headingStyleRange: "1-2" }),
);

// ---------- 1 overview
add(
  H1("1. Project Overview"),
  H2("1.1 Problem and idea"),
  P("Households throw away a large share of the food they buy, usually because it is forgotten at the back of the fridge until it has expired. The UNEP Food Waste Index Report 2024 estimates that about 1.05 billion tonnes of food were wasted in 2022, and that households were responsible for roughly 60% of it (UNEP, 2024). Most of this waste can be prevented if people know what they have, when it expires and what they could cook with it."),
  P("**FreshKeep** is a Flutter app for the Food and Drink area (project area 2). It combines four features that are normally separate apps (a pantry inventory, an expiry tracker, a recipe book and a meal planner with a shopping list) and links them so that each one feeds the others:"),
  B("Food that is close to expiry is highlighted on the dashboard and pushes recipes that use it to the top of the suggestions."),
  B("Each recipe checks its ingredients against the pantry (\"4/5 at home\") and adds the missing ones to the shopping list in one tap."),
  B("Ticked shopping items are moved back into the pantry with an expiry date, which closes the loop."),
  B("Everything works offline and syncs to a REST API when a connection is available, so the app is usable in a supermarket with poor signal."),
  H2("1.2 Objectives"),
  table(["Requirement (brief)", "How FreshKeep meets it"], [
    ["Backend integration", "Own Node.js/Express REST API with JWT authentication, validation and a JSON database (Section 4)."],
    ["Offline capability", "Offline-first: every screen reads from Hive; writes are queued and synced later, with conflict handling (Section 3)."],
    ["5+ functional screens with CRUD", "11 screens besides login/register; full CRUD on pantry items, recipes, meals and shopping items (Table 2)."],
    ["Custom components", "FreshnessRing (CustomPainter), WeekStrip, QuantityStepperField, DatePickerField, DynamicListField, ChoiceChipsField, SyncStatusBanner (Section 2.4)."],
    ["State management", "Provider with ChangeNotifier view models (MVVM) (Section 2.3)."],
    ["Flutter and Dart", "Flutter 3.38.5, Dart 3.10.4; release APK built."],
  ], [3000, 6026]),
  caption("Table", "Brief requirements and how they are met"),
  H2("1.3 Application features"),
  table(["Screen", "Main functionality", "CRUD"], [
    ["Login / Register", "JWT sign-in and sign-up with client and server validation; configurable server address.", "-"],
    ["Dashboard", "Pantry-health ring, use-soon / expired / to-buy / meals-today cards, \"Use it up\" list, recipe suggestions.", "R"],
    ["Pantry list", "Search, filter by location and category, sorted by expiry; swipe right to use one, swipe left to delete with undo.", "R, U, D"],
    ["Pantry form", "Add or edit an item with a quantity stepper, unit, expiry date picker and quick shelf-life chips.", "C, U, D"],
    ["Recipe list", "Search by title, tag or ingredient; favourites filter; ring showing how many ingredients are at home.", "R, U"],
    ["Recipe detail", "Ingredient check against the pantry, \"use soon\" hints, add missing to shopping list, plan the meal.", "R, D"],
    ["Recipe form", "Dynamic ingredient and step lists, prep time, servings and tags with validation.", "C, U"],
    ["Meal planner", "Custom week strip, meals per day, swipe to delete with undo, shop for the whole week.", "R, D"],
    ["Meal form", "Date, meal type, optional linked recipe and notes.", "C, U, D"],
    ["Shopping list", "Quick add, tick off, edit sheet, clear bought items, move bought items into the pantry.", "C, R, U, D"],
    ["Settings", "Sync status, pending changes, conflicts resolved, Sync now, server URL, dark mode, sample data, sign out.", "-"],
  ], [1900, 6026, 1100]),
  caption("Table", "Screens, functionality and CRUD operations"),
);

// ---------- 2 architecture
add(
  H1("2. Application Architecture"),
  H2("2.1 Architecture overview (MVVM + Repository)"),
  P("FreshKeep uses the **Model-View-ViewModel (MVVM)** pattern with a **repository** layer, which matches Flutter's own architecture guidance of separating a UI layer (views and view models) from a data layer (repositories and services) (Flutter, 2026a). Figure 1 shows the layers and the direction of the dependencies. Each layer only knows about the layer below it, so a screen never calls the network and a repository never touches a widget."),
  ...figure(D("architecture.png"), "FreshKeep architecture diagram (MVVM, repository, Provider)"),
  P("Data flows in one direction. A screen calls a method on a view model (for example `pantry.save(item)`). The view model applies business rules and calls the generic `OfflineRepository<T>`. The repository writes to Hive and adds the change to the sync queue. The view model then calls `notifyListeners()`, and every widget that watches it rebuilds. Changes that arrive from the server travel the other way: `SyncService` merges them into Hive and emits the resource name on its `changedResources` stream, and the matching view model reloads."),
  H2("2.2 Layers and folders"),
  table(["Folder", "Layer", "Responsibility"], [
    ["lib/core", "Shared", "Constants, Material 3 theme, form validators, typed exceptions, date helpers. No Flutter state."],
    ["lib/data/models", "Model", "Plain Dart entities (PantryItem, Recipe, ShoppingItem, MealPlan, User) with fromJson, toJson and copyWith. All implement Entity (id + updatedAt)."],
    ["lib/data/local", "Data", "LocalStore: Hive boxes for records, the session, pull cursors and the sync queue."],
    ["lib/data/remote", "Data", "ApiClient (HTTP, JWT header, JSON, error mapping) and ConnectivityService."],
    ["lib/data/sync", "Data", "SyncQueue (persistent, coalescing outbox) and SyncService (push, pull, conflict handling)."],
    ["lib/data/repositories", "Data", "OfflineRepository<T> (generic offline-first CRUD) and AuthRepository."],
    ["lib/viewmodels", "ViewModel", "UI state and business logic: filtering, sorting, expiry status, recipe matching, cross-feature actions."],
    ["lib/views/screens", "View", "Screens. They only read view-model state and call view-model methods."],
    ["lib/views/widgets", "View", "Reusable and custom components."],
    ["lib/app.dart", "Composition root", "Creates every dependency once and exposes it through MultiProvider."],
  ], [2300, 1500, 5226]),
  caption("Table", "Project folders and their responsibilities"),
  H2("2.3 State management with Provider"),
  P("Provider was chosen because it is the approach the Flutter team documents for simple app state (Flutter, 2026b), it has very little boilerplate, and its `ChangeNotifier` maps directly onto a view model. All view models are created once in the composition root and registered in a `MultiProvider` (Listing below). Screens use `context.watch<T>()` to rebuild when state changes and `context.read<T>()` to call actions without rebuilding. The four resource view models share one generic base class, `ResourceViewModel<T>`, so loading, saving, deleting and reloading after sync are written once."),
  ...code(`return MultiProvider(
  providers: [
    Provider<ApiClient>.value(value: d.api),
    ChangeNotifierProvider.value(value: d.auth),
    ChangeNotifierProvider.value(value: d.sync),
    ChangeNotifierProvider.value(value: d.settings),
    ChangeNotifierProvider.value(value: d.pantry),
    ChangeNotifierProvider.value(value: d.recipes),
    ChangeNotifierProvider.value(value: d.shopping),
    ChangeNotifierProvider.value(value: d.meals),
  ],
  child: Consumer<SettingsViewModel>(builder: (context, settings, _) => MaterialApp(...)),
);`, "lib/app.dart - view models exposed with Provider"),
  H2("2.4 Custom components"),
  P("Several components were written from scratch rather than taken from a library. The most important is **FreshnessRing**, an animated gauge drawn with a `CustomPainter`. Its colour moves from red through amber to green, and the same widget shows item freshness, recipe match percentage and overall pantry health. The others are form fields that extend `FormField`, so they take part in normal form validation."),
  table(["Component", "Type", "Used in"], [
    ["FreshnessRing", "CustomPainter + implicit animation", "Pantry tiles, recipe list, dashboard health card"],
    ["WeekStrip", "Stateless widget with callbacks", "Meal planner (7-day selector with meal-count dots)"],
    ["QuantityStepperField", "FormField<double>", "Pantry form, shopping edit sheet"],
    ["DatePickerField", "FormField<DateTime>", "Pantry form (\"in 3 d\" / \"2 d ago\"), meal form"],
    ["DynamicListField", "FormField<List<String>>", "Recipe form (ingredients and steps)"],
    ["ChoiceChipsField<T>", "Generic FormField", "Location, category and meal type pickers"],
    ["SyncStatusBanner", "Animated widget bound to SyncViewModel", "Home shell (offline / pending / syncing)"],
    ["PantryTile, ExpiryBadge, StatCard, EmptyState", "Reusable widgets", "Lists and dashboard"],
  ], [2600, 2900, 3526]),
  caption("Table", "Custom components"),
  ...code(`void paint(Canvas canvas, Size size) {
  final arcRect = (Offset.zero & size).deflate(strokeWidth / 2);
  final base = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round;
  canvas.drawArc(arcRect, 0, math.pi * 2, false, base..color = track);
  if (value > 0) {
    final sweep = math.max(value, 0.02) * math.pi * 2;   // always show a small cap
    canvas.drawArc(arcRect, -math.pi / 2, sweep, false, base..color = color);
  } else {
    canvas.drawArc(arcRect, -math.pi / 2, 0.15, false, base..color = AppTheme.danger);
  }
}`, "lib/views/widgets/freshness_ring.dart - custom painter"),
);

// ---------- 3 online/offline
add(
  H1("3. Online and Offline Implementation"),
  H2("3.1 Offline-first approach"),
  P("FreshKeep is **offline-first**: the local database is the source of truth for the UI and the server is a backup and a way to share data between devices. This is the pattern Android's architecture guidance recommends for apps that must work with unreliable connectivity (Android Developers, 2025). In practice:"),
  B("**Reads** always come from Hive, so every screen opens instantly with or without a connection."),
  B("**Writes** go to Hive first and are then added to a persistent outbox (`SyncQueue`). The UI never waits for the network."),
  B("**Ids are UUIDs generated on the device**, so records can be created offline. The server treats a repeated POST with the same id as the same record (idempotent)."),
  B("**The session is cached**, so the app opens straight to the dashboard when the phone is offline."),
  table(["Feature", "Online", "Offline"], [
    ["View pantry, recipes, planner, shopping list", "Yes", "Yes (from Hive)"],
    ["Create, edit, delete any record", "Yes, synced within ~1 s", "Yes, queued and synced later"],
    ["Recipe matching, suggestions, dashboard", "Yes", "Yes (computed on device)"],
    ["Sign in / create account", "Yes", "No (needs the server); an existing session keeps working"],
    ["Data from another device", "Pulled on every sync", "Shown after reconnecting"],
  ], [3900, 2400, 2726]),
  caption("Table", "Features available online and offline"),
  H2("3.2 Synchronisation design"),
  P("Figure 2 shows what happens when the user saves an item. Sync runs when connectivity returns (`connectivity_plus`), 0.8 s after any local change, every 45 s, on pull-to-refresh, when the offline banner is tapped and when \"Sync now\" is pressed in Settings. Concurrent triggers share one run."),
  ...figure(D("sync_sequence.png"), "Online/offline data synchronisation sequence"),
  P("**Push** sends queued operations in the order they were made. **Pull** then asks each resource for records changed since the last cursor and merges them, skipping any record that still has a local change waiting. Key design decisions:"),
  B("**Coalescing queue.** There is at most one operation per record. \"Create, then edit five times\" becomes one POST with the final values; \"edit, then delete\" becomes one DELETE. This keeps the queue small and avoids replaying stale states."),
  B("**Conflict handling (last write wins).** Every record carries `updatedAt` in milliseconds. If the server already holds a newer copy, it rejects the update with **409 Conflict** and returns its copy; the client adopts it and counts it under \"Conflicts resolved\" in Settings."),
  B("**Tombstones.** Deletes are soft on the server (`deleted: true`), so other devices learn about them when they pull."),
  B("**Server-time cursor.** The pull cursor uses the server's own `syncedAt` time, not the client's `updatedAt`. Without this, an edit made offline yesterday and uploaded today would carry an old timestamp and be missed by other devices (see Issue 3 in Section 8)."),
  H2("3.3 Data model and field descriptions"),
  ...figure(D("data_model.png"), "Data model (server collections)", 560),
  table(["Field", "Type", "Description"], [
    ["id", "String (UUID v4)", "Primary key, generated on the device so items can be created offline."],
    ["userId", "String", "Owner. Set by the server from the JWT; users can only read their own records."],
    ["updatedAt", "int (ms epoch)", "Time of the last local change. Used for last-write-wins conflict resolution."],
    ["syncedAt", "int (ms epoch)", "Server time when the record was last stored. Used as the pull cursor."],
    ["deleted", "bool", "Tombstone flag for soft deletes, so deletes reach other devices."],
    ["pantry.name / category / location", "String", "Item name; category (Dairy, Meat & Fish, ...); location (fridge, freezer, pantry)."],
    ["pantry.quantity / unit", "double / String", "Amount and unit (pcs, g, kg, ml, L, pack ...). Quantity must be greater than 0."],
    ["pantry.expiryDate", "String yyyy-MM-dd", "Expiry date; drives the freshness ring, badges and recipe suggestions."],
    ["recipes.ingredients[] / steps[]", "List<String>", "Free-text ingredient lines and method steps."],
    ["recipes.prepMinutes / servings / tags[] / favourite", "int / int / List / bool", "Recipe metadata used for search, filters and display."],
    ["shopping.checked", "bool", "Whether the item is in the basket; checked items can be moved to the pantry."],
    ["meals.date / mealType / recipeId?", "String / String / String?", "Planned day, breakfast/lunch/dinner/snack, optional link to a recipe."],
  ], [3000, 1900, 4126], { size: 18 }),
  caption("Table", "Stored fields"),
  H2("3.4 How the code works offline and online"),
  P("The generic repository is the only place where screens' changes enter the data layer. It writes locally and queues the change, and it never calls the API:"),
  ...code(`class OfflineRepository<T extends Entity> {
  List<T> getAll() => store.all(resource).map(fromJson).toList();   // always local

  Future<void> create(T item) async {
    final json = item.toJson();
    await store.put(resource, json);                              // 1. save in Hive
    await queue.enqueue(resource, SyncOpType.create, json);       // 2. add to outbox
  }

  Future<void> delete(String id) async {
    await store.remove(resource, id);
    await queue.enqueue(resource, SyncOpType.delete,
        {'id': id, 'updatedAt': DateTime.now().millisecondsSinceEpoch});
  }
}`, "lib/data/repositories/offline_repository.dart"),
  P("The queue merges a new change into an existing operation for the same record. A record created offline and then edited is still a \"create\" for the server:"),
  ...code(`final existing = SyncOp.fromJson(jsonDecode(existingRaw));
// A record created offline and then edited is still a "create" for the server.
final mergedType = (existing.type == SyncOpType.create && type == SyncOpType.update)
    ? SyncOpType.create : type;
op = existing.copyWith(type: mergedType, payload: payload, updatedAt: updatedAt, attempts: 0);
await _box.put(key, jsonEncode(op.toJson()));`, "lib/data/sync/sync_queue.dart - coalescing"),
  P("When the device is online, `SyncService` pushes the queue. Each HTTP outcome is handled differently; a network failure stops the run and leaves everything queued for the next attempt:"),
  ...code(`for (final op in queue.pending()) {
  try {
    switch (op.type) {
      case SyncOpType.create: await api.post('/\${op.resource}', op.payload);
      case SyncOpType.update: await api.put(path, op.payload);
      case SyncOpType.delete: await api.delete(path, query: {'updatedAt': '\${op.updatedAt}'});
    }
    await queue.remove(op);                                  // 2xx: done
  } on ApiException catch (e) {
    if (e.isUnauthorized) { result.authExpired = true; return; }   // 401: sign in again
    if (e.isConflict) {                                      // 409: server copy is newer
      await store.put(op.resource, _clean(e.body!['server']));
      await queue.remove(op);
      result.conflicts++;
    } else if (e.statusCode < 500) {                         // 400/404: can never succeed
      await queue.remove(op);
    } else {                                                 // 5xx: retry later
      await queue.markFailed(op, e.message);
      return;
    }
  }
  // NetworkException bubbles up: everything stays queued.
}`, "lib/data/sync/sync_service.dart - push step (simplified)"),
  P("The user always sees the sync state. Figures 4 to 7 show the real app with the server stopped: a new shopping item is saved locally, the banner says the server is unreachable and one change is waiting, Settings explains the problem, and when the server is back \"Sync now\" sends the change and reports \"1 sent, 1 received\"."),
  shots([[S("14_offline_banner.jpg"), "Offline: item saved, 1 change waiting"], [S("15_offline_settings.jpg"), "Settings while the server is down"]]),
  shots([[S("16_synced.jpg"), "Back online: \"Synced: 1 sent, 1 received\""], [S("12_settings.jpg"), "Settings when online and fully synced"]]),
);

// ---------- 4 API
add(
  H1("4. API Implementation"),
  H2("4.1 Backend overview"),
  P("The backend is a small REST API written with **Node.js 22 and Express**. It follows REST principles (Fielding, 2000): resources are nouns in the URL, HTTP methods express the action, and responses use standard status codes. Passwords are hashed with bcryptjs and sessions use stateless **JSON Web Tokens** (Jones, Bradley and Sakimura, 2015) that expire after 30 days. Data is stored in a JSON file that is written atomically, which keeps the project easy to run on any PC without installing a database server. Every request body is validated on the server, and every resource query is filtered by the `userId` taken from the token, so users cannot see each other's data."),
  table(["Method", "Endpoint", "Purpose", "Status codes"], [
    ["GET", "/api/health", "Health check (used by the server-settings Test button)", "200"],
    ["POST", "/api/auth/register", "Create account, returns {token, user}", "201, 400, 409"],
    ["POST", "/api/auth/login", "Sign in, returns {token, user}", "200, 401"],
    ["GET", "/api/auth/me", "Current user", "200, 401"],
    ["GET", "/api/:resource?since=ms", "Records changed since cursor (incl. tombstones) + serverTime", "200, 401"],
    ["GET", "/api/:resource/:id", "One record", "200, 404"],
    ["POST", "/api/:resource", "Create (idempotent by id; restores a deleted record for undo)", "201, 200, 400"],
    ["PUT", "/api/:resource/:id", "Update or upsert, last write wins", "200, 201, 400, 409"],
    ["DELETE", "/api/:resource/:id?updatedAt=ms", "Soft delete (tombstone)", "204, 409"],
  ], [900, 2900, 3726, 1500], { size: 18 }),
  caption("Table", "REST API endpoints (resource = pantry | recipes | shopping | meals)"),
  H2("4.2 Server-side conflict handling"),
  P("The PUT handler shows how validation, upsert and conflict detection fit together. An update for a record the server has never seen (because it was created offline and its POST was coalesced away) becomes a create:"),
  ...code(`app.put('/api/:resource/:id', auth, (req, res) => {
  const body = { ...req.body, id: req.params.id };
  const errors = validate(resource, body);
  if (Object.keys(errors).length) return res.status(400).json({ message: 'Validation failed', errors });

  const idx = req.collection.findIndex((r) => r.id === id && r.userId === req.user.id);
  if (idx === -1) {                      // upsert: created offline, never seen by the server
    const item = stamp({ ...pick(resource, body), userId: req.user.id, deleted: false });
    req.collection.push(item); db.save();
    return res.status(201).json(strip(item));
  }
  const current = req.collection[idx];
  if (current.updatedAt > body.updatedAt) {           // last write wins
    return res.status(409).json({ message: 'Server has a newer version', server: strip(current) });
  }
  const updated = stamp({ ...current, ...pick(resource, body), deleted: false });
  req.collection[idx] = updated; db.save();
  res.json(strip(updated));
});`, "backend/src/app.js - PUT with validation, upsert and 409 conflict"),
  H2("4.3 Calling the API from Flutter and handling errors"),
  P("All HTTP traffic goes through `ApiClient`. It builds the URL from the configurable server address, attaches the JWT, encodes and decodes JSON, and turns every failure into one of three typed exceptions. This lets each caller react correctly: forms show field errors from an `ApiException`, the sync banner shows \"offline\" for a `NetworkException`, and a corrupt response does not crash the app."),
  ...code(`try {
  final streamed = await _client.send(req).timeout(AppConstants.requestTimeout);
  res = await http.Response.fromStream(streamed).timeout(AppConstants.requestTimeout);
} on TimeoutException {
  throw NetworkException('The server took too long to respond.');
} catch (e) {
  throw NetworkException();            // no network, DNS failure, connection refused
}
dynamic decoded;
if (res.body.isNotEmpty) {
  try { decoded = jsonDecode(res.body); }
  on FormatException { throw InvalidResponseException(); }     // server sent bad JSON
}
if (res.statusCode >= 200 && res.statusCode < 300) return decoded;
throw ApiException(res.statusCode, map['message'] ?? 'Request failed', errors: errors, body: map);`, "lib/data/remote/api_client.dart - request and error mapping"),
  table(["Error", "Cause", "What the user sees"], [
    ["NetworkException", "No connection, timeout, server down", "Amber/red banner \"Server unreachable - n change(s) waiting. Tap to retry\"; data stays queued."],
    ["ApiException 400", "Invalid input rejected by the server", "Field error under the form field (e.g. \"Email is already registered\")."],
    ["ApiException 401", "Wrong password or expired token", "Login error, or signed out with a message during sync."],
    ["ApiException 409", "Newer copy on the server", "Server copy is kept; counted under \"Conflicts resolved\"."],
    ["ApiException 5xx", "Server error", "Change kept in the queue and retried; message in Settings."],
    ["InvalidResponseException", "Response is not valid JSON", "\"The server sent an unexpected response\" snackbar."],
  ], [2300, 2600, 4126], { size: 18 }),
  caption("Table", "Error handling"),
);

// ---------- 5 libraries
add(
  H1("5. Third-Party Libraries"),
  P("Libraries were kept to a small set of widely used, actively maintained packages. Each one replaces code that would be large or risky to write by hand."),
  table(["Package", "Version", "Purpose and reason for selection"], [
    ["provider", "^6.1.6", "State management. Recommended in the Flutter documentation for app state, small API, works naturally with ChangeNotifier view models (MVVM)."],
    ["http", "^1.7.0", "HTTP client. Lightweight and official; its MockClient made it possible to test the whole sync engine against a fake server (Section 7)."],
    ["hive_ce / hive_ce_flutter", "^2.25.1 / ^2.3.4", "Local NoSQL database for offline storage and the sync queue. Fast key-value boxes, no native setup, works on Android, iOS and web. The community edition is the maintained fork of Hive."],
    ["connectivity_plus", "^7.3.2", "Detects network changes so sync starts as soon as the device reconnects."],
    ["uuid", "^4.7.0", "Generates record ids on the device, which offline creation requires."],
    ["intl", "^0.20.3", "Date formatting for expiry dates and the planner."],
    ["express (backend)", "^4", "Minimal, well-documented web framework for the REST routes and middleware."],
    ["jsonwebtoken (backend)", "^9", "Signs and verifies JWTs for stateless authentication."],
    ["bcryptjs (backend)", "^2", "Password hashing in pure JavaScript, so no native build tools are needed on Windows."],
    ["cors (backend)", "^2", "Allows the Flutter web build to call the API during development."],
  ], [2400, 1500, 5126], { size: 18 }),
  caption("Table", "Third-party libraries"),
);

// ---------- 6 UI/UX
add(
  H1("6. UI/UX Design"),
  H2("6.1 Wireframes"),
  P("Low-fidelity wireframes were drawn first to fix the layout of the key screens before any styling: the record-entry form with validation, the list screen with search and filters, and the dashboard summary that the brief asks for."),
  ...figure(D("wireframes.png"), "Low-fidelity wireframes of six key screens", 540),
  H2("6.2 Navigation flow"),
  P("The app uses a bottom **NavigationBar** with five destinations, the Material 3 pattern for three to five top-level sections (Google, 2025). Forms and details open on top of the current tab, so the back button always returns to where the user came from. An **AuthGate** decides at start-up whether to show the login screen or go straight to the dashboard using the cached session, which is what makes the app usable offline."),
  ...figure(D("navigation.png"), "Navigation flow", 560),
  H2("6.3 Design decisions"),
  B("**Colour scheme.** A Material 3 colour scheme is generated from a single fresh-green seed (#2E7D5B), which suits the food and sustainability theme and keeps all colours consistent and accessible in light and dark mode. Three semantic colours carry meaning across the app: green (#2E9E5B) for fresh, amber (#F2A007) for use soon and red (#D64545) for expired. Colour is never the only signal: every badge also has text (\"Expires today\")."),
  B("**Icons.** Material icons identify storage locations (fridge, freezer, cupboard), categories and meal types, so lists can be scanned without reading every word."),
  B("**Feedback.** Every action gives feedback: snackbars with Undo after deletes, inline validation messages, a loading state on buttons, and the sync banner."),
  B("**Touch targets and forms.** Buttons are at least 52 dp tall, quantity uses a stepper instead of the keyboard, and expiry dates have one-tap chips (3 days, 1 week, 2 weeks, 1 month, 6 months)."),
  B("**Platform guidelines.** The app uses Material 3 components throughout, which also behave correctly on iOS (safe areas, back swipe on pushed routes). A dark theme follows the same seed colour."),
  H2("6.4 Final screenshots"),
  shots([[S("01_login.jpg"), "Login"], [S("02_register_validation.jpg"), "Register with validation errors"]]),
  shots([[S("03_dashboard.jpg"), "Dashboard"], [S("13_dark_mode.jpg"), "Dashboard in dark mode"]]),
  shots([[S("04_pantry_list.jpg"), "Pantry list sorted by expiry"], [S("05_pantry_form.jpg"), "Pantry form (edit item)"]]),
  shots([[S("06_recipe_list.jpg"), "Recipe list with match rings"], [S("07_recipe_detail.jpg"), "Recipe detail with pantry check"]]),
  shots([[S("08_recipe_form.jpg"), "Recipe form with dynamic lists"], [S("09_planner.jpg"), "Meal planner with week strip"]]),
  shots([[S("10_meal_form.jpg"), "Meal form"], [S("11_shopping.jpg"), "Shopping list"]]),
);

// ---------- 7 tests
add(
  H1("7. Testing"),
  P("Testing was done at three levels: automated API tests with the Node test runner, automated Flutter unit, sync and widget tests (the sync tests run the real `SyncService` against an in-memory fake server built with `MockClient`), and manual end-to-end tests of the running app against the real API. All 22 automated tests pass (Figures 22 and 23)."),
  H2("7.1 Test cases"),
  table(["Test ID", "Test scenario", "Input", "Expected result", "Actual result", "Status"], [
    ["TC-API-01", "Register validates input", "Name \"A\", email \"bad\", password \"123\"", "400 with an error for each field", "400, three field errors", "Pass"],
    ["TC-API-02", "Register and log in", "New user; same email again; wrong password; correct password", "201; 409; 401; 200 with token", "As expected", "Pass"],
    ["TC-API-03", "Resources need auth", "GET /api/pantry without token", "401", "401", "Pass"],
    ["TC-API-04", "Full pantry CRUD", "POST, repeat POST, GET, PUT, DELETE, GET ?since", "All succeed; repeat POST idempotent; tombstone in pull", "As expected", "Pass"],
    ["TC-API-05", "Invalid record rejected", "quantity -1, expiryDate \"tomorrow\"", "400 with field errors", "400", "Pass"],
    ["TC-API-06", "Stale update", "PUT with older updatedAt", "409 with server copy", "409 + server copy", "Pass"],
    ["TC-API-07", "Data isolation", "Second user lists recipes", "Empty list", "Empty list", "Pass"],
    ["TC-SYNC-01", "Create while offline", "Add item, network down", "Saved locally, queued, still queued after failed sync", "As expected", "Pass"],
    ["TC-SYNC-02", "Back online", "Run sync with server up", "POST sent, queue empty", "As expected", "Pass"],
    ["TC-SYNC-03", "Coalescing", "Create + 2 edits offline", "One request with final values", "One POST", "Pass"],
    ["TC-SYNC-04", "Delete propagates", "Delete a synced item", "Server tombstone, removed locally", "As expected", "Pass"],
    ["TC-SYNC-05", "Conflict", "Local edit older than server copy", "Server copy kept, conflict counted", "As expected", "Pass"],
    ["TC-SYNC-06", "Pull from other device", "Record added directly on server", "Appears in local store", "As expected", "Pass"],
    ["TC-VAL-01..03", "Form validators", "Bad email, short password, mismatch, negative number, bad URL", "Correct messages", "As expected", "Pass"],
    ["TC-EXP-01", "Expiry status", "Items expiring -1, 0, 2, 30 days", "expired / today / soon / fresh", "As expected", "Pass"],
    ["TC-MATCH-01..02", "Recipe matching", "\"2 eggs\" vs pantry \"Egg\"; expired item", "Plural matches; expired ignored", "As expected", "Pass"],
    ["TC-UI-01", "Login validation", "Empty fields, then bad email", "Messages under fields", "Shown", "Pass"],
    ["TC-UI-02", "Valid login", "Valid email and password", "Dashboard opens", "Dashboard shown", "Pass"],
    ["TC-UI-03", "Add pantry item", "Empty name, then \"Yoghurt\"", "Error, then item in list and queued", "As expected", "Pass"],
    ["TC-MAN-01", "Offline create (real app)", "Stop API, add \"Olive oil\" to shopping list", "Item shown, banner \"1 change(s) waiting\"", "As expected (Fig. 4)", "Pass"],
    ["TC-MAN-02", "Recovery after outage", "Restart API, tap Sync now", "\"1 sent\", item in db.json", "\"Synced: 1 sent, 1 received\" (Fig. 6)", "Pass"],
    ["TC-MAN-03", "Restore on sign-in", "Sign out, sign in again", "All data downloaded from server", "Dashboard shows the same 10 items", "Pass"],
  ], [1080, 1500, 1800, 1750, 1650, 646], { size: 16 }),
  caption("Table", "Test cases"),
  H2("7.2 Test evidence"),
  ...figure(D("test_api.png"), "Backend API tests: 7 passed, 0 failed", 600),
  ...figure(D("test_flutter.png"), "Flutter tests: all 15 passed", 600),
  H2("7.3 Device testing"),
  P("The release APK was built successfully (`flutter build apk --release`, 50.2 MB). The manual tests above were run on the Flutter web build at a phone-sized viewport (375 x 812) against the real API. [[Add a note and screenshots of testing the APK on your phone or emulator here.]]"),
);

// ---------- 8 issues
add(
  H1("8. Issues, Errors and Fixes"),
  table(["#", "Problem", "Cause", "Fix"], [
    ["1", "Gradle build failed: \"Unsupported class file major version 69\"", "Android Studio's bundled Java 25 is newer than Gradle 8.14 supports", "Pointed Gradle at JDK 23 with org.gradle.java.home in android/gradle.properties."],
    ["2", "\"Android NDK Clang could not be found\"", "The newest installed NDK (29.x) was incomplete and Flutter picks the newest by default", "Set ANDROID_NDK_HOME to the complete NDK 28.2 before building."],
    ["3", "Edits made offline were not seen by other devices", "The pull cursor used the client's updatedAt, so a late upload with an old timestamp fell behind the cursor", "Added a server-side syncedAt stamped on every write and used it for ?since."],
    ["4", "Undo after delete did not restore the item on the server", "The server ignored a POST for an id that existed as a tombstone", "POST for a deleted record now restores it."],
    ["5", "RenderFlex overflow on the login screen and in dropdowns on small phones", "A Row with fixed-width children; long dropdown labels", "Replaced the Row with a Wrap and set isExpanded: true on every DropdownButtonFormField; caught by widget tests."],
    ["6", "Dialog buttons stretched across the whole dialog", "The theme gave FilledButton a full-width minimum size", "Changed minimumSize to Size(64, 52) and wrapped only the buttons that should be full width."],
    ["7", "Windows build failed writing files in a long folder path", "Windows MAX_PATH (260 characters) limit", "Built from a short path; recommended keeping the project near the drive root."],
    ["8", "Emulator showed as \"offline\" in adb", "Emulator/adb state issue on the development PC", "[[Describe how you resolved this, or how you tested on a phone.]]"],
  ], [400, 2600, 2900, 3126], { size: 18 }),
  caption("Table", "Significant issues and fixes"),
);

// ---------- 9 version control
add(
  H1("9. Version Control"),
  P("The project is managed with Git, and the repository is published at [[https://github.com/<your-account>/freshkeep]]. Work was committed in logical steps that follow the architecture: backend first, then models, the data layer, view models, screens and tests. Generated files (build output, node_modules, the local database and the APK) are excluded with .gitignore."),
  table(["Commit", "Message"], [
    ["63bdf4c", "Add Node/Express REST API with JWT auth, CRUD, sync and conflict handling"],
    ["7ba3784", "Scaffold Flutter app with theme, constants, validators and data models"],
    ["bef3989", "Add offline data layer: Hive store, API client, sync queue and sync service"],
    ["dec4593", "Add view models for auth, sync, pantry, recipes, shopping and meal plans"],
    ["83434ba", "Add screens, custom widgets and app wiring with Provider"],
    ["e6d974d", "Add unit, sync and widget tests with a fake API server"],
    ["a51f9bb", "Configure Android build (permissions, cleartext, JDK) and add README"],
    ["(this)", "Add technical report, diagrams and screenshots"],
  ], [1400, 7626]),
  caption("Table", "Commit history"),
  ...figure(D("git_log.png"), "git log of the repository", 600),
  P("[[Add later commits here (bug fixes, improvements) and a screenshot of the GitHub commit page.]]"),
);

// ---------- 10 conclusion
add(
  H1("10. Conclusion"),
  P("FreshKeep meets all the core requirements of the brief. It is a Flutter application with eleven functional screens besides login and registration, full CRUD on four resources through a custom REST API, and a clear MVVM architecture with Provider. The strongest part of the project is the offline-first data layer: every action works without a connection, changes are queued and coalesced, and a sync engine pushes and pulls them with last-write-wins conflict handling and tombstones for deletes. Twenty-two automated tests and the manual offline tests confirm that this works."),
  P("The main limitations are that conflict handling works per record rather than per field, so two devices editing different fields of the same item at the same time keep only the newer edit, and that the JSON file database suits a coursework demo but not many users. Future work would be field-level merging, expiry reminders with local notifications, barcode scanning to add products, and moving the backend to a managed database such as PostgreSQL."),
  H1n("References"),
  ...[
    "Android Developers (2025) Build an offline-first app. Available at: https://developer.android.com/topic/architecture/data-layer/offline-first (Accessed: 19 December 2026).",
    "Fielding, R.T. (2000) Architectural styles and the design of network-based software architectures. PhD thesis. University of California, Irvine.",
    "Flutter (2026a) Guide to app architecture. Available at: https://docs.flutter.dev/app-architecture (Accessed: 19 December 2026).",
    "Flutter (2026b) Simple app state management. Available at: https://docs.flutter.dev/data-and-backend/state-mgmt/simple (Accessed: 19 December 2026).",
    "Google (2025) Material Design 3: Navigation bar. Available at: https://m3.material.io/components/navigation-bar/overview (Accessed: 19 December 2026).",
    "Jones, M., Bradley, J. and Sakimura, N. (2015) JSON Web Token (JWT). RFC 7519. Internet Engineering Task Force. Available at: https://www.rfc-editor.org/rfc/rfc7519 (Accessed: 19 December 2026).",
    "Kleppmann, M. (2017) Designing data-intensive applications. Sebastopol, CA: O'Reilly Media.",
    "OpenJS Foundation (2026) Express: Fast, unopinionated, minimalist web framework for Node.js. Available at: https://expressjs.com/ (Accessed: 19 December 2026).",
    "pub.dev (2026) provider, hive_ce, connectivity_plus, http and uuid package pages. Available at: https://pub.dev/ (Accessed: 19 December 2026).",
    "United Nations Environment Programme (2024) Food Waste Index Report 2024. Nairobi: UNEP.",
  ].map((r) => new Paragraph({ children: runs(r), spacing: { after: 100 }, indent: { left: 400, hanging: 400 } })),
);

// ---------- appendices
add(
  H1("Appendices"),
  H2("Appendix A - Demonstration video"),
  P("Google Drive link (Anyone with the link - Viewer): [[paste video link]]"),
  H2("Appendix B - Release APK"),
  P("Google Drive link (Anyone with the link - Viewer): [[paste APK link]]  (file: FreshKeep-v1.0.0.apk, 50.2 MB)"),
  H2("Appendix C - Source code"),
  P("Repository: [[https://github.com/<your-account>/freshkeep]]"),
  P("To run: `cd backend && npm install && npm start`, then `cd app && flutter run`. On a real phone, open Server settings on the login screen and enter `http://<PC-IP>:3000`."),
  H2("Appendix D - Final presentation"),
  P("Google Drive link (Anyone with the link - Viewer): [[paste presentation link]]"),
  H2("Appendix E - Additional evidence"),
  P("Additional evidence includes the diagrams in `docs/diagrams`, all screenshots in `docs/screens`, and the automated test output in Section 7.2. [[Optional: add a screenshot of db.json, the GitHub repository and Google Drive sharing settings.]]"),
  H2("Academic Integrity Declaration"),
  P("I have read and accepted all points in the Academic Integrity / Similarity Declaration 2026/7."),
  H2("Acknowledgement of Generative AI (GAI) Contribution"),
  P("[[Review and rewrite this section in your own words so that it accurately describes your use. It must be complete and honest.]]"),
  P("Generative AI (Claude, by Anthropic, used through Claude Code) was used in this submission. Its use included:"),
  B("generating large parts of the Flutter application source code, the Node.js backend, and the automated tests;"),
  B("helping to diagnose build problems (Java and NDK versions, Windows path length);"),
  B("producing the architecture, sequence, data-model, navigation and wireframe diagrams, and capturing screenshots of the running app;"),
  B("drafting the structure and text of this technical report."),
  P("[[Describe what you did yourself: e.g. choosing the idea, reviewing and testing the code, the changes you made, what you learned, and how you checked the AI output.]]"),
);

// ------------------------------------------------------------------ document
const doc = new Document({
  creator: "E297031",
  title: "FreshKeep - CW2 Technical Report",
  description: "CI6330 Coursework 2 technical report",
  styles: {
    default: { document: { run: { font: FONT, size: 22 } } },
    paragraphStyles: [
      { id: "Heading1", name: "Heading 1", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 32, bold: true, color: GREEN },
        paragraph: { spacing: { before: 240, after: 160 }, keepNext: true, keepLines: true, outlineLevel: 0 } },
      { id: "Heading2", name: "Heading 2", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 28, bold: true, color: "222222" },
        paragraph: { spacing: { before: 240, after: 120 }, keepNext: true, keepLines: true, outlineLevel: 1 } },
      { id: "TOC1", name: "toc 1", basedOn: "Normal", next: "Normal", run: { font: FONT, size: 22, bold: true },
        paragraph: { spacing: { before: 60, after: 0, line: 240 } } },
      { id: "TOC2", name: "toc 2", basedOn: "Normal", next: "Normal", run: { font: FONT, size: 21 },
        paragraph: { spacing: { before: 0, after: 0, line: 240 }, indent: { left: 280 } } },
      { id: "Heading3", name: "Heading 3", basedOn: "Normal", next: "Normal", quickFormat: true,
        run: { font: FONT, size: 24, bold: true },
        paragraph: { spacing: { before: 180, after: 80 }, keepNext: true, outlineLevel: 2 } },
    ],
  },
  numbering: {
    config: [
      { reference: "bullets", levels: [
        { level: 0, format: LevelFormat.BULLET, text: "\u2022", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 270 } } } },
        { level: 1, format: LevelFormat.BULLET, text: "\u2013", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 1080, hanging: 270 } } } }] },
      { reference: "num1", levels: [{ level: 0, format: LevelFormat.DECIMAL, text: "%1.", alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 540, hanging: 300 } } } }] },
    ],
  },
  features: { updateFields: true },
  sections: [{
    properties: { page: { size: { width: 11906, height: 16838 }, margin: { top: 1440, bottom: 1440, left: 1440, right: 1440 } } },
    footers: { default: new Footer({ children: [new Paragraph({
      tabStops: [{ type: TabStopType.RIGHT, position: CONTENT_W }],
      border: { top: { style: BorderStyle.SINGLE, size: 4, color: "C5CCC8", space: 4 } },
      children: [new TextRun({ text: "FreshKeep - CI6330 CW2 Technical Report  |  E297031", size: 18, color: "666666" }),
        new TextRun({ children: ["\tPage ", PageNumber.CURRENT, " of ", PageNumber.TOTAL_PAGES], size: 18, color: "666666" })],
    })] }) },
    titlePage: true,
    children: body,
  }],
});

Packer.toBuffer(doc).then((buf) => {
  fs.writeFileSync(OUT, buf);
  console.log("written", OUT, buf.length, "bytes; figures:", fig, "tables:", tab);
});
