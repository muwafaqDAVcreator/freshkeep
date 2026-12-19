"""Draws the report diagrams (architecture, sync, data model, navigation, wireframes)."""
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Rectangle, Circle

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
plt.rcParams["font.family"] = "DejaVu Sans"

DARK = "#1E6B4E"
MID = "#9FD8BC"
LIGHT = "#E3F4EA"
GREY = "#F1F3F2"
EDGE = "#3B4A43"
BLUE = "#DCE9F7"
AMBER = "#FCEBCB"


def box(ax, x, y, w, h, text, fc=LIGHT, ec=EDGE, fs=9, bold=False, tc="#111", r=0.02):
    p = FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0,rounding_size={r}",
                       fc=fc, ec=ec, lw=1.1)
    ax.add_patch(p)
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fs,
            fontweight="bold" if bold else "normal", color=tc, wrap=True)


def arrow(ax, x1, y1, x2, y2, text=None, style="-|>", ls="-", fs=7.5, color=EDGE, off=(0, 0)):
    ax.annotate("", xy=(x2, y2), xytext=(x1, y1),
                arrowprops=dict(arrowstyle=style, color=color, lw=1.1, linestyle=ls,
                                shrinkA=0, shrinkB=0))
    if text:
        ax.text((x1 + x2) / 2 + off[0], (y1 + y2) / 2 + off[1], text, fontsize=fs,
                ha="center", va="center", color="#333",
                bbox=dict(fc="white", ec="none", pad=1))


def canvas(w, h):
    fig = plt.figure(figsize=(w, h), dpi=200)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, w)
    ax.set_ylim(0, h)
    ax.axis("off")
    return fig, ax


# ---------------------------------------------------------------- architecture
def architecture():
    fig, ax = canvas(10, 8.4)
    # layer bands
    layers = [
        (6.55, 1.5, "VIEW  (lib/views)", GREY),
        (4.55, 1.7, "VIEWMODEL  (lib/viewmodels)  -  ChangeNotifier exposed with Provider", GREY),
        (1.55, 2.75, "DATA  (lib/data)", GREY),
    ]
    for y, h, label, c in layers:
        ax.add_patch(Rectangle((0.25, y), 9.5, h, fc=c, ec="#C5CCC8", lw=1))
        ax.text(0.4, y + h - 0.2, label, fontsize=9, fontweight="bold", color=DARK, va="center")

    # view
    box(ax, 0.6, 6.75, 4.2, 0.85, "Screens\nDashboard, Pantry, Recipes, Planner,\nShopping, Settings, Login/Register", fs=8)
    box(ax, 5.2, 6.75, 4.2, 0.85, "Custom widgets\nFreshnessRing (CustomPainter), WeekStrip,\nQuantityStepperField, DynamicListField ...", fs=8)
    arrow(ax, 4.8, 7.18, 5.2, 7.18)

    # viewmodels
    box(ax, 0.6, 4.75, 2.3, 1.0, "AuthViewModel\nsign in / up / out", fs=8)
    box(ax, 3.1, 4.75, 3.6, 1.0, "Pantry / Recipe / Shopping /\nMealPlan ViewModels\n(extend ResourceViewModel<T>)", fs=8)
    box(ax, 6.9, 4.75, 2.5, 1.0, "SyncViewModel\nstatus, pending count,\nconflicts, Sync now", fs=8)
    box(ax, 7.0, 5.82, 2.4, 0.4, "SettingsViewModel", fs=7.5)

    arrow(ax, 2.7, 6.75, 2.7, 5.75, "context.watch / read", off=(0, 0.05))

    # data
    box(ax, 0.6, 3.25, 2.3, 0.7, "AuthRepository", fs=8.5)
    box(ax, 3.1, 3.25, 3.6, 0.7, "OfflineRepository<T>\n(generic offline-first CRUD)", fs=8.5)
    box(ax, 6.9, 3.25, 2.5, 0.7, "SyncService\npush queue, pull changes", fs=8.5)
    box(ax, 3.1, 1.8, 1.7, 0.85, "LocalStore\n(Hive boxes)", fc=AMBER, fs=8.5)
    box(ax, 5.0, 1.8, 1.7, 0.85, "SyncQueue\n(Hive outbox)", fc=AMBER, fs=8.5)
    box(ax, 0.6, 1.8, 2.3, 0.85, "ApiClient (http)\nJWT, JSON, typed errors", fc=BLUE, fs=8)
    box(ax, 6.9, 1.8, 2.5, 0.85, "ConnectivityService\n(connectivity_plus)", fc=BLUE, fs=8)

    arrow(ax, 1.75, 4.75, 1.75, 3.95)
    arrow(ax, 4.9, 4.75, 4.9, 3.95)
    arrow(ax, 8.15, 4.75, 8.15, 3.95)
    arrow(ax, 1.75, 3.25, 1.75, 2.65)
    arrow(ax, 3.95, 3.25, 3.95, 2.65)
    ax.text(3.6, 3.1, "read/write", fontsize=7, color="#333", ha="right")
    arrow(ax, 5.85, 3.25, 5.85, 2.65)
    ax.text(6.0, 3.1, "enqueue", fontsize=7, color="#333", ha="left")
    arrow(ax, 7.3, 3.25, 6.7, 2.65)
    arrow(ax, 8.6, 3.25, 8.6, 2.65)
    # SyncService -> ApiClient routed through the gap between the rows
    ax.plot([7.05, 7.05, 2.3], [3.25, 2.95, 2.95], color=EDGE, lw=1.1)
    arrow(ax, 2.3, 2.95, 2.3, 2.65)
    ax.text(4.9, 2.82, "HTTP calls (push / pull)", fontsize=7, color="#333", ha="center",
            bbox=dict(fc=GREY, ec="none", pad=0.5))
    # stream back to VMs
    ax.annotate("", xy=(6.7, 5.0), xytext=(7.4, 3.95),
                arrowprops=dict(arrowstyle="-|>", color=DARK, lw=1.1, ls="--"))
    ax.text(7.05, 4.38, "changedResources\nstream", fontsize=7, color=DARK, ha="center",
            bbox=dict(fc=GREY, ec="none", pad=0.5))

    # backend
    box(ax, 0.6, 0.2, 8.8, 0.85,
        "Node.js + Express REST API   |   JWT auth (bcryptjs, jsonwebtoken)   |   validators   |   JSON file database",
        fc=DARK, tc="white", fs=8.5, bold=True)
    arrow(ax, 1.75, 1.8, 1.75, 1.05, "HTTP + JSON + Bearer JWT", off=(1.25, 0))
    fig.savefig(OUT / "architecture.png")
    plt.close(fig)


# ---------------------------------------------------------------- sync sequence
def sync_sequence():
    fig, ax = canvas(10, 8.2)
    parts = ["Screen", "ViewModel", "Offline\nRepository", "Hive\n(local)", "SyncQueue", "SyncService", "REST API"]
    xs = [0.75 + i * 1.42 for i in range(len(parts))]
    top = 7.7
    for x, p in zip(xs, parts):
        box(ax, x - 0.6, top - 0.25, 1.2, 0.55, p, fc=MID if p != "REST API" else DARK,
            tc="white" if p == "REST API" else "#111", fs=8, bold=True)
        ax.plot([x, x], [0.95, top - 0.25], color="#9AA5A0", lw=0.9, ls=(0, (4, 3)))

    def msg(i, j, y, text, dashed=False):
        arrow(ax, xs[i], y, xs[j], y, None, ls="--" if dashed else "-")
        ax.text((xs[i] + xs[j]) / 2, y + 0.11, text, fontsize=7.2, ha="center", va="bottom")

    y = 7.0
    msg(0, 1, y, "save item"); y -= 0.45
    msg(1, 2, y, "create(item)"); y -= 0.45
    msg(2, 3, y, "put(json)  - instant, works offline"); y -= 0.45
    msg(2, 4, y, "enqueue(create, json)"); y -= 0.45
    msg(1, 0, y, "notifyListeners() - UI updates", dashed=True); y -= 0.45
    msg(4, 5, y, "queue changed -> debounce 0.8 s", dashed=True); y -= 0.35

    # alt online
    alt_top = y + 0.05
    ax.text(xs[3] - 0.68, y - 0.17, "alt  [online]", fontsize=8, fontweight="bold", color=DARK)
    y -= 0.5
    msg(5, 6, y, "POST / PUT / DELETE (queue order)"); y -= 0.45
    msg(6, 5, y, "2xx: remove op   |   409: server copy", dashed=True); y -= 0.45
    msg(5, 6, y, "GET /resource?since=cursor"); y -= 0.45
    msg(6, 5, y, "changed items + tombstones + serverTime", dashed=True); y -= 0.45
    msg(5, 3, y, "merge (skip ids with pending ops)"); y -= 0.45
    msg(5, 1, y, "changedResources -> reload", dashed=True); y -= 0.25
    split = y
    ax.plot([xs[1] - 0.75, xs[6] + 0.7], [y, y], color=DARK, lw=1, ls=(0, (5, 3)))
    ax.text(xs[1] - 0.68, y - 0.2, "[offline / server down]", fontsize=8, fontweight="bold", color="#A33")
    y -= 0.6
    msg(5, 4, y, "NetworkException -> keep all ops queued", dashed=True); y -= 0.2
    ax.add_patch(Rectangle((xs[1] - 0.75, y), xs[6] - xs[1] + 1.45, alt_top - y,
                           fc="none", ec=DARK, lw=1.2))
    ax.text(xs[0] - 0.55, 0.2, "Sync triggers: reconnect, 0.8 s after a change, every 45 s, pull-to-refresh, banner tap, \"Sync now\"",
            fontsize=7.8, ha="left", color="#333",
            bbox=dict(fc=LIGHT, ec=EDGE, boxstyle="round,pad=0.4"))
    fig.savefig(OUT / "sync_sequence.png")
    plt.close(fig)


# ---------------------------------------------------------------- data model
def data_model():
    fig, ax = canvas(10, 6.2)
    ents = [
        ("users", ["id", "name", "email", "passwordHash", "createdAt"], 0.3, 3.95),
        ("pantry", ["id", "userId", "name", "category", "location", "quantity", "unit",
                    "expiryDate", "notes", "updatedAt", "syncedAt", "deleted"], 2.75, 0.35),
        ("recipes", ["id", "userId", "title", "description", "ingredients[]", "steps[]",
                     "prepMinutes", "servings", "tags[]", "favourite", "updatedAt",
                     "syncedAt", "deleted"], 5.1, 0.2),
        ("meals", ["id", "userId", "date", "mealType", "title", "recipeId?", "notes",
                   "updatedAt", "syncedAt", "deleted"], 7.5, 2.0),
        ("shopping", ["id", "userId", "name", "quantity", "unit", "category", "checked",
                      "updatedAt", "syncedAt", "deleted"], 0.3, 0.1),
    ]
    pos = {}
    for name, fields, x, y in ents:
        w = 2.1
        rh = 0.32
        h = rh * (len(fields) + 1)
        ax.add_patch(Rectangle((x, y), w, h, fc="white", ec=EDGE, lw=1.1))
        ax.add_patch(Rectangle((x, y + h - rh), w, rh, fc=DARK, ec=EDGE, lw=1.1))
        ax.text(x + w / 2, y + h - rh / 2, name, color="white", fontsize=9, fontweight="bold",
                ha="center", va="center")
        for i, f in enumerate(fields):
            fy = y + h - rh * (i + 1.5)
            key = "PK " if f == "id" else ("FK " if f in ("userId", "recipeId?") else "")
            ax.text(x + 0.1, fy, key, fontsize=7, color="#A05A00", va="center", fontweight="bold")
            ax.text(x + 0.42, fy, f, fontsize=7.8, va="center")
        pos[name] = (x, y, w, h)
    ux, uy, uw, uh = pos["users"]
    for n in ("pantry", "shopping"):
        x, y, w, h = pos[n]
    arrow(ax, ux + uw, uy + uh * 0.6, pos["pantry"][0], pos["pantry"][1] + pos["pantry"][3] - 0.5, "1 : many", style="-")
    arrow(ax, ux + uw / 2, uy, ux + uw / 2, pos["shopping"][1] + pos["shopping"][3], style="-")
    ax.text(ux + uw / 2 + 0.1, uy - 0.15, "1 : many", fontsize=7.5, va="center")
    rx, ry, rw, rh_ = pos["recipes"]
    mx, my, mw, mh = pos["meals"]
    arrow(ax, mx, my + mh - 1.3, rx + rw, ry + rh_ - 1.3, "0..1 recipe", style="-")
    ax.text(2.75, 6.0, "users own every record through userId (also recipes and meals)",
            fontsize=7.5, ha="left", color="#333")
    fig.savefig(OUT / "data_model.png")
    plt.close(fig)


# ---------------------------------------------------------------- navigation
def navigation():
    fig, ax = canvas(10, 5.4)
    box(ax, 0.3, 4.2, 1.6, 0.7, "Splash /\nAuthGate", fc=MID, fs=8.5, bold=True)
    box(ax, 2.5, 4.55, 1.6, 0.55, "Login", fs=8.5)
    box(ax, 2.5, 3.75, 1.6, 0.55, "Register", fs=8.5)
    box(ax, 4.7, 3.95, 2.3, 0.95, "Home shell\nbottom NavigationBar\n+ sync banner", fc=DARK, tc="white", fs=8.5, bold=True)
    arrow(ax, 1.9, 4.55, 2.5, 4.82, "no session", off=(0, 0.17))
    ax.plot([1.1, 1.1, 5.85], [4.9, 5.28, 5.28], color=EDGE, lw=1.1)
    arrow(ax, 5.85, 5.28, 5.85, 4.9)
    ax.text(3.4, 5.28, "cached session (works offline)", fontsize=7.5, ha="center", va="center",
            bbox=dict(fc="white", ec="none", pad=1))
    arrow(ax, 3.3, 4.55, 3.3, 4.3, style="<|-|>")
    arrow(ax, 4.1, 4.82, 4.7, 4.6)

    tabs = [("Dashboard", ["Settings"]), ("Pantry", ["Pantry form"]),
            ("Recipes", ["Recipe detail", "Recipe form"]), ("Planner", ["Meal form"]),
            ("Shopping", ["Edit sheet"])]
    for i, (t, subs) in enumerate(tabs):
        x = 0.35 + i * 1.95
        box(ax, x, 2.45, 1.6, 0.6, t, fc=LIGHT, fs=8.5, bold=True)
        arrow(ax, 5.85, 3.95, x + 0.8, 3.05)
        for j, s in enumerate(subs):
            box(ax, x, 1.45 - j * 0.8, 1.6, 0.55, s, fc="white", fs=8)
            arrow(ax, x + 0.8, 2.45 - j * 0.8 if j == 0 else 1.45 - (j - 1) * 0.8, x + 0.8, 2.0 - j * 0.8)
    ax.text(8.0, 4.55, "Cross-links:\n- Recipe detail -> Meal form\n- Recipe detail -> Shopping\n- Shopping -> Pantry\n- Dashboard -> any tab",
            fontsize=7.5, va="center", color="#333",
            bbox=dict(fc=LIGHT, ec=EDGE, boxstyle="round,pad=0.4"))
    fig.savefig(OUT / "navigation.png")
    plt.close(fig)


# ---------------------------------------------------------------- wireframes
def phone(ax, x, y, title, draw, w=2.2, h=4.3):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.18",
                                fc="white", ec="#333", lw=1.4))
    ax.text(x + w / 2, y - 0.22, title, ha="center", fontsize=9, fontweight="bold")
    draw(ax, x + 0.12, y + 0.12, w - 0.24, h - 0.24)


def g(ax, x, y, w, h, label="", fs=6.5, fc="#E4E4E4", ec="#888", r=0.05):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0,rounding_size={r}",
                                fc=fc, ec=ec, lw=0.7))
    if label:
        ax.text(x + w / 2, y + h / 2, label, ha="center", va="center", fontsize=fs, color="#444")


def navbar(ax, x, y, w):
    g(ax, x, y, w, 0.32, "", fc="#D6D6D6")
    for i in range(5):
        ax.add_patch(Circle((x + w * (i + 0.5) / 5, y + 0.16), 0.06, fc="#888", ec="none"))


def wf_login(ax, x, y, w, h):
    g(ax, x + 0.15, y + h - 1.0, 0.4, 0.4, "logo")
    ax.text(x + 0.15, y + h - 1.35, "Welcome back", fontsize=8, fontweight="bold")
    g(ax, x + 0.1, y + h - 1.95, w - 0.2, 0.32, "Email")
    g(ax, x + 0.1, y + h - 2.4, w - 0.2, 0.32, "Password")
    g(ax, x + 0.1, y + h - 2.9, w - 0.2, 0.34, "SIGN IN", fc="#9A9A9A")
    ax.text(x + w / 2, y + h - 3.2, "Create one  |  Server settings", fontsize=6, ha="center", color="#555")


def wf_dash(ax, x, y, w, h):
    ax.text(x + 0.05, y + h - 0.2, "Good afternoon", fontsize=6.5)
    g(ax, x + 0.05, y + h - 1.25, w - 0.1, 0.9, "")
    ax.add_patch(Circle((x + 0.45, y + h - 0.8), 0.3, fc="none", ec="#666", lw=2))
    ax.text(x + 1.15, y + h - 0.7, "Pantry health", fontsize=6.5)
    for i in range(2):
        for j in range(2):
            g(ax, x + 0.05 + j * (w / 2), y + h - 1.95 - i * 0.62, w / 2 - 0.1, 0.55, "stat")
    for k in range(2):
        g(ax, x + 0.05, y + h - 3.05 - k * 0.38, w - 0.1, 0.32, "use-it-up item")
    navbar(ax, x, y, w)


def wf_list(ax, x, y, w, h):
    ax.text(x + 0.05, y + h - 0.2, "Pantry", fontsize=8, fontweight="bold")
    g(ax, x + 0.05, y + h - 0.65, w - 0.1, 0.3, "Search...")
    for i, lab in enumerate(["All", "Fridge", "Freezer"]):
        g(ax, x + 0.05 + i * 0.62, y + h - 1.0, 0.56, 0.22, lab, fs=5.5, r=0.1)
    for i in range(5):
        yy = y + h - 1.48 - i * 0.44
        g(ax, x + 0.05, yy, w - 0.1, 0.38, "")
        ax.add_patch(Circle((x + 0.27, yy + 0.19), 0.12, fc="none", ec="#666", lw=1.4))
        ax.text(x + 0.48, yy + 0.19, "Item name", fontsize=6, va="center")
        g(ax, x + w - 0.62, yy + 0.1, 0.5, 0.18, "badge", fs=5, r=0.08)
    g(ax, x + w - 0.85, y + 0.45, 0.8, 0.3, "+ Add", fc="#BDBDBD", r=0.1)
    navbar(ax, x, y, w)


def wf_form(ax, x, y, w, h):
    ax.text(x + 0.05, y + h - 0.2, "<-  Edit item", fontsize=8, fontweight="bold")
    g(ax, x + 0.05, y + h - 0.68, w - 0.1, 0.32, "Item name *")
    ax.text(x + 0.05, y + h - 0.9, "Stored in", fontsize=6)
    for i in range(3):
        g(ax, x + 0.05 + i * 0.63, y + h - 1.2, 0.57, 0.22, "chip", fs=5.5, r=0.1)
    ax.text(x + 0.05, y + h - 1.42, "Category", fontsize=6)
    for r_ in range(2):
        for i in range(3):
            g(ax, x + 0.05 + i * 0.63, y + h - 1.72 - r_ * 0.28, 0.57, 0.22, "chip", fs=5.5, r=0.1)
    g(ax, x + 0.05, y + h - 2.55, w / 2 - 0.1, 0.32, "-  1  +")
    g(ax, x + w / 2 + 0.05, y + h - 2.55, w / 2 - 0.1, 0.32, "Unit v")
    g(ax, x + 0.05, y + h - 2.98, w - 0.1, 0.32, "Expiry date")
    g(ax, x + 0.05, y + h - 3.45, w - 0.1, 0.34, "SAVE", fc="#9A9A9A")


def wf_recipe(ax, x, y, w, h):
    ax.text(x + 0.05, y + h - 0.2, "<-      fav  edit  del", fontsize=6.5)
    ax.text(x + 0.05, y + h - 0.5, "Recipe title", fontsize=8.5, fontweight="bold")
    for i, lab in enumerate(["25 min", "3 serv", "tag"]):
        g(ax, x + 0.05 + i * 0.63, y + h - 0.85, 0.57, 0.22, lab, fs=5.5, r=0.1)
    ax.text(x + 0.05, y + h - 1.1, "Ingredients (4/5 at home)", fontsize=6.5, fontweight="bold")
    for i in range(5):
        yy = y + h - 1.42 - i * 0.3
        ax.add_patch(Circle((x + 0.18, yy + 0.1), 0.07, fc="#888" if i < 4 else "none", ec="#666"))
        ax.text(x + 0.35, yy + 0.1, "ingredient line", fontsize=6, va="center")
    g(ax, x + 0.05, y + h - 3.15, w - 0.1, 0.28, "Add missing to shopping list", fc="white", fs=5.8, r=0.12)
    g(ax, x + w - 1.05, y + 0.1, 1.0, 0.3, "Plan this meal", fc="#BDBDBD", fs=5.8, r=0.1)


def wf_planner(ax, x, y, w, h):
    ax.text(x + 0.05, y + h - 0.2, "Meal planner", fontsize=8, fontweight="bold")
    for i in range(7):
        g(ax, x + 0.05 + i * (w - 0.1) / 7, y + h - 0.72, (w - 0.1) / 7 - 0.04, 0.4, "",
          fc="#9A9A9A" if i == 5 else "#E4E4E4", r=0.06)
    ax.text(x + 0.05, y + h - 0.98, "Sat 19 Dec", fontsize=7, fontweight="bold")
    for i in range(3):
        g(ax, x + 0.05, y + h - 1.48 - i * 0.48, w - 0.1, 0.4, "meal card")
    g(ax, x + w - 0.95, y + 0.45, 0.9, 0.3, "+ Add meal", fc="#BDBDBD", r=0.1)
    navbar(ax, x, y, w)


def wireframes():
    fig, ax = canvas(10, 10)
    items = [("Login", wf_login), ("Dashboard", wf_dash), ("Pantry list", wf_list),
             ("Pantry form", wf_form), ("Recipe detail", wf_recipe), ("Meal planner", wf_planner)]
    for i, (t, fn) in enumerate(items):
        col, row = i % 3, i // 3
        phone(ax, 0.6 + col * 3.2, 5.35 - row * 5.0, t, fn)
    fig.savefig(OUT / "wireframes.png")
    plt.close(fig)


# ---------------------------------------------------------------- terminal renders
def terminal(name, path, title):
    lines = Path(path).read_text(encoding="utf-8", errors="replace").splitlines()
    lines = [l.rstrip()[:110] for l in lines if l.strip()]
    h = 0.6 + 0.2 * len(lines)
    fig, ax = canvas(10, h)
    ax.add_patch(Rectangle((0, 0), 10, h, fc="#1E1E1E"))
    ax.add_patch(Rectangle((0, h - 0.35), 10, 0.35, fc="#333"))
    ax.text(0.15, h - 0.175, title, color="#DDD", fontsize=8, va="center")
    for i, l in enumerate(lines):
        color = "#7FD48A" if ("pass" in l.lower() or "+" in l[:12] or "All tests" in l) else "#E6E6E6"
        if "fail" in l.lower() and "0" not in l:
            color = "#FF8A80"
        ax.text(0.15, h - 0.55 - i * 0.2, l, color=color, fontsize=7.2, family="DejaVu Sans Mono", va="center")
    fig.savefig(OUT / name)
    plt.close(fig)


if __name__ == "__main__":
    which = sys.argv[2] if len(sys.argv) > 2 else "all"
    if which in ("all", "diagrams"):
        architecture(); sync_sequence(); data_model(); navigation(); wireframes()
    if which in ("all", "terminal"):
        for spec in sys.argv[3:]:
            out, src, title = spec.split("|")
            terminal(out, src, title)
    print("done")
