# icefelix_tray v0.1.0 — design spec

**Status:** approved 2026-05-27
**Target release:** v0.1.0 (alpha — feature-complete on macOS + Windows + Linux, with documented Linux desktop-environment caveats)
**Maintainer:** ICE Felix
**License:** BSD-3-Clause

---

## 1. Purpose

A cross-platform Flutter plugin for system tray icons + native context menus.

**Why a new plugin** (and not `tray_manager` etc.):
- Same architectural pattern as `icefelix_window_manager` — one reactive snapshot, sealed events, Pigeon schema as single source of truth, honest cross-platform scoping.
- Bundled CLI generator (`dart run icefelix_tray`) produces all per-platform icon formats from a single PNG source — same UX as `flutter_launcher_icons`.
- Modern Linux backend (StatusNotifierItem via DBus) — no legacy libappindicator dependency.

Pair this plugin with `icefelix_window_manager` to cover the two most-requested Flutter desktop primitives.

## 2. Repo + package layout

Sister repo to icefelix-window-manager:

```
icefelix-tray/                                      (github.com/ICE-Felix/icefelix-tray)
├── CHANGELOG.md, README.md, LICENSE
├── docs/
│   └── specs/2026-05-27-icefelix-tray-v0.1.0-design.md   (this file)
└── packages/
    └── icefelix_tray/
        ├── pubspec.yaml                            flutter.plugin.platforms.{macos,windows,linux}
        ├── pigeons/tray_api.dart                   Pigeon schema (cross-platform contract)
        ├── bin/icefelix_tray.dart                  CLI generator entry point
        ├── lib/
        │   ├── icefelix_tray.dart                  public exports
        │   └── src/
        │       ├── tray.dart                       IceFelixTray singleton + create()
        │       ├── tray_icon.dart                  per-icon handle (snapshot + setters + events)
        │       ├── tray_snapshot.dart              POD: icon path, tooltip, menu, visible
        │       ├── tray_event.dart                 sealed: LeftClick, RightClick, DoubleClick, MenuItemActivated
        │       ├── tray_menu.dart                  TrayMenu + MenuItem variants
        │       ├── generator/
        │       │   ├── pubspec_config.dart         parse icefelix_tray: section from pubspec.yaml
        │       │   ├── png_to_ico.dart             Windows .ico (multi-size, alpha-preserving)
        │       │   ├── png_to_icns.dart            macOS .icns + template variants
        │       │   └── png_to_linux.dart           sized PNG sets per freedesktop spec
        │       └── messages.g.dart                 Pigeon-generated Dart bindings
        ├── macos/Classes/
        │   ├── IcefelixTrayPlugin.swift            NSStatusBar + NSMenu impl
        │   └── Messages.g.swift                    Pigeon-generated
        ├── windows/
        │   ├── icefelix_tray_plugin*.cpp/h         Shell_NotifyIcon + TrackPopupMenu impl
        │   └── messages.g.{h,cpp}                  Pigeon-generated
        ├── linux/
        │   ├── icefelix_tray_plugin*.cc/h          StatusNotifierItem via DBus + dbusmenu
        │   └── messages.g.{h,cc}                   Pigeon-generated
        └── example/                                 testbed app with 3 tray icons
            ├── lib/main.dart                       multi-icon demo + menu showcase
            └── integration_test/                   per-platform real-tray tests
```

Single mono package, single `dart pub publish`. No federation.

## 3. Public API

### 3.1 Singleton + create

```dart
// Same shape as WindowManager.instance
IceFelixTray.instance

// Create a tray icon. Returns a handle. IDs must be unique per-app.
final mainIcon = await IceFelixTray.instance.create(id: 'main');

// Enumerate all icons created by this app
List<TrayIcon> icons = IceFelixTray.instance.icons;
```

### 3.2 TrayIcon handle

All setters are async, idempotent, atomic.

```dart
await mainIcon.setIcon('path/to/icon.png');     // logical path; plugin appends platform suffix (see §3.6)
await mainIcon.setIcon(null);                    // remove icon — tray slot disappears entirely
await mainIcon.setTooltip('My App — running');
await mainIcon.setTooltip(null);                 // clear tooltip
await mainIcon.setVisible(true);                 // default true on create
await mainIcon.setMenu(TrayMenu(items: [...]));
await mainIcon.setMenu(null);                    // remove menu entirely
await mainIcon.destroy();                        // remove from tray; handle unusable after
```

### 3.3 Reactive snapshot

```dart
mainIcon.snapshot;        // ValueListenable<TraySnapshot>
mainIcon.snapshot.value;  // TraySnapshot(iconPath, tooltip, menu, visible)

class TraySnapshot {
  final String? iconPath;
  final String? tooltip;
  final TrayMenu? menu;
  final bool visible;
}
```

Snapshot updates atomically after any setter call completes. Listeners are notified on the Dart isolate main thread.

### 3.4 Sealed event stream

```dart
mainIcon.events.listen((event) {
  switch (event) {
    case TrayLeftClickEvent(:final position):       // OffsetRaw — screen coords
    case TrayRightClickEvent(:final position):      // Win + Linux; macOS routes to menu directly
    case TrayDoubleClickEvent(:final position):     // mostly Windows convention
    case TrayMenuItemActivatedEvent(:final menuItemId):
      // also delivered to MenuItem.onTap if registered
  }
});
```

`events` stream uses `sync: true` so synchronous side-effects in handlers are observed in order (mirrors window_manager contract).

### 3.5 Menu DSL

```dart
TrayMenu(items: [
  MenuItem.label('Open', onTap: () => ...),
  MenuItem.label('Settings', onTap: () => ..., icon: 'assets/settings.png'),
  MenuItem.submenu('Recent files', items: [
    MenuItem.label('file1.txt', onTap: () => ...),
    MenuItem.label('file2.txt', onTap: () => ...),
  ]),
  MenuItem.separator(),
  MenuItem.checkbox('Show notifications', checked: true, onTap: (newValue) => ...),
  MenuItem.label('Quit', onTap: () => ..., enabled: false),
])
```

**MenuItem ID generation:** each `MenuItem` accepts an optional `id` parameter (String). If omitted, the plugin assigns a positional ID at `setMenu()` time: `menu.0`, `menu.1`, `menu.2.submenu.0`, etc. Stable across rebuilds *if* menu structure is identical. Consumers wanting cross-rebuild ID stability should pass explicit `id` values.

**Activation delivery:** the plugin routes a single user activation to BOTH the `MenuItem.onTap` callback (if provided) AND the `events` stream as `TrayMenuItemActivatedEvent`. Each fires exactly once per click. Consumers may use either pattern or both — they are not mutually exclusive.

### 3.6 Generator CLI

Consumer app's `pubspec.yaml`:

```yaml
icefelix_tray:
  source: assets/raw/tray_master.png   # 1024x1024 PNG with alpha
  template: true                       # macOS template mode (auto adapts to dark/light)
  output_dir: assets/tray/             # generated files land here
```

Consumer runs:

```bash
dart run icefelix_tray
```

Output:
- `assets/tray/tray_master.ico` — multi-size ICO (16, 32, 48, 64, 128, 256)
- `assets/tray/tray_master.icns` — macOS ICNS bundle (16, 32, 64, 128, 256, 512, 1024 + @2x)
- `assets/tray/tray_master_22.png`, `tray_master_24.png`, `tray_master_32.png`, ... — freedesktop sized PNG set for Linux

Runtime code then uses a logical (extensionless) path:

```dart
await mainIcon.setIcon('assets/tray/tray_master');  // no extension — plugin appends per platform
```

**Path resolution rules:**

| Input | macOS opens | Windows opens | Linux opens |
|---|---|---|---|
| `'foo/bar'` (no extension) | `foo/bar.icns` (or `.png` if `.icns` missing) | `foo/bar.ico` | `foo/bar.png` (closest size in PNG set) |
| `'foo/bar.png'` (explicit) | `foo/bar.png` | rejects with `FormatException` (Windows wants `.ico`) | `foo/bar.png` |
| `'foo/bar.ico'` (explicit) | rejects | `foo/bar.ico` | rejects |

If a file is missing, plugin throws `FileSystemException` immediately at `setIcon()` (sync validation on Dart side via `File.existsSync()`).

## 4. Platform implementation matrix

| Feature | macOS | Windows | Linux |
|---|---|---|---|
| Show/hide icon | `NSStatusBar.statusItem` | `Shell_NotifyIcon(NIM_ADD/NIM_DELETE)` | `StatusNotifierItem` registered on DBus |
| Set icon | `button.image` (PNG or template PNG) | `NOTIFYICONDATA.hIcon` from `.ico` | SNI `IconName` / `IconPixmap` properties |
| Tooltip | `button.toolTip` | `NOTIFYICONDATA.szTip` | SNI `ToolTip` property |
| Native menu | `NSMenu` attached to button | `TrackPopupMenu` on right-click | `com.canonical.dbusmenu` interface |
| Submenus | `NSMenu` nested | `CreatePopupMenu` + `MF_POPUP` | dbusmenu nested |
| Separators | `NSMenuItem.separator()` | `AppendMenu(MF_SEPARATOR)` | dbusmenu type=separator |
| Checkboxes | `NSMenuItem.state` | `MF_CHECKED` + state tracking | dbusmenu toggle-type=checkmark |
| Item icons | `NSMenuItem.image` | `MENUITEMINFO.hbmpItem` | dbusmenu icon-data |
| Left-click event | NSStatusBarButton action | WM_LBUTTONUP on NotifyIcon callback | SNI `Activate(x, y)` method |
| Right-click event | (macOS shows menu directly on any click) | WM_RBUTTONUP | SNI `ContextMenu(x, y)` |
| Double-click | (uncommon on macOS) | WM_LBUTTONDBLCLK | (uncommon) |

### 4.1 macOS specifics

- Use `NSStatusBar.system.statusItem(withLength: NSVariableStatusItemLength)`.
- Template icons (`NSImage.template = true`) auto-adapt to dark/light menu bar.
- Menu attachment via `statusItem.menu = nsMenu` shows the menu automatically on any click — macOS does not distinguish left/right click for status items.
- Event emission contract on macOS:
  - If `menu == null`: clicks emit `TrayLeftClickEvent`. No menu opens.
  - If `menu != null`: macOS opens the menu immediately. Plugin emits `TrayLeftClickEvent` synchronously *before* the menu opens, so consumers can pre-compute menu state if needed.
- `TrayRightClickEvent` and `TrayDoubleClickEvent` never fire on macOS (no native equivalent).
- Multi-display: status item appears on the menu bar of the screen with the menu bar. No per-display tray.

### 4.2 Windows specifics

- `Shell_NotifyIcon` v4 (Windows 7+). Use `NIF_GUID` for stable identity across app restarts.
- Icon loaded from `.ico` file via `LoadImage(..., IMAGE_ICON, ...)`.
- Right-click → `TrackPopupMenu` at cursor position with `TPM_RETURNCMD`. Selected command ID maps back to MenuItem.
- DPI scaling: detect via `GetSystemMetricsForDpi(SM_CXSMICON)` for correct icon size.
- Win11 vs Win10 tray rendering differs but Shell_NotifyIcon API is stable.

### 4.3 Linux specifics

- Pure DBus implementation (no `libappindicator` dependency).
- Register a unique bus name `org.kde.StatusNotifierItem-{pid}-{counter}` on the user's session bus per `create()` call.
- Export `/StatusNotifierItem` object on that bus name implementing the `org.kde.StatusNotifierItem` interface.
- Register with the watcher via `org.kde.StatusNotifierWatcher.RegisterStatusNotifierItem(bus_name)`. If no watcher is on the bus, plugin emits the one-shot stderr warning (see §6).
- Expose menu via `com.canonical.dbusmenu` at `/MenuBar` on the same bus.
- Icon: always use `IconPixmap` (ARGB bytes loaded from the PNG file). `IconName` (freedesktop theme name) is not used in v0.1 because most apps want to ship custom icons that won't be in the theme.
- On `destroy()`: send `Closed` signal, unregister from watcher, release bus name.

**Linux desktop-environment compatibility** (documented in README):

| DE | v0.1.0 status | Notes |
|---|---|---|
| KDE Plasma 5+ | Full | SNI native |
| GNOME (default, no extensions) | **Requires AppIndicator extension** | GNOME removed system tray in 3.26 |
| XFCE 4.x | Full | xfce4-panel SNI support |
| MATE | Full | mate-panel SNI support |
| Cinnamon | Full | cinnamon SNI support |
| Pantheon (elementary) | Full | wingpanel SNI support |
| Sway/Wayfire + Waybar | Full | Waybar tray module |

## 5. Hard contracts (won't break in v0.1.x)

1. **`pigeons/tray_api.dart` is the cross-platform contract.** Schema changes require an issue + design doc + sync changes across macOS/Windows/Linux native impls + regenerated Dart bindings.

2. **Snapshot updates are atomic.** All fields in `TraySnapshot` reflect a single consistent moment in time. No partial updates.

3. **`events` stream is `sync: true`.** Synchronous side-effects in event listeners are observed in registration order. Mirrors `WindowManager.events` contract.

4. **MenuItem onTap and TrayMenuItemActivatedEvent both fire per activation.** A single user click delivers the callback once AND emits the event once — exactly one of each, never duplicated. Consumers may listen to either or both; the patterns are not mutually exclusive.

5. **Generated icon paths are stable.** Filenames produced by CLI generator follow `{name}.ico`, `{name}.icns`, `{name}_{size}.png` patterns. Consumers can rely on them.

## 6. Error model

| Condition | Behavior |
|---|---|
| `setIcon('missing/file.png')` | throws `FileSystemException` |
| `setIcon('file.txt')` (wrong format) | throws `FormatException` |
| Any setter on destroyed icon | throws `StateError('Tray icon destroyed')` |
| `create(id: 'existing')` | throws `ArgumentError('Tray icon "existing" already exists')` |
| Linux without DBus session | `create()` throws `UnsupportedError('No DBus session — is this a desktop user session?')` |
| Linux GNOME without AppIndicator | icon registers via DBus successfully but isn't visible. Plugin emits one-shot warning to stderr: `"icefelix_tray: SNI registered, but no host shown on screen. On GNOME, install AppIndicator and KStatusNotifierItem Support extension."` |
| Windows ≤ Win7 SP0 | `create()` throws `UnsupportedError('Windows 7 SP1+ required')` |

## 7. Testing strategy

Mirror the icefelix_window_manager test taxonomy:

### 7.1 Dart unit tests (target ~50)

- Each setter delegates correctly to Pigeon host API (mocked)
- Snapshot atomicity (all fields update together)
- Sealed event pattern matching exhaustiveness
- State errors on use-after-destroy
- ArgumentError on duplicate IDs
- TrayMenu serialization (DSL → Pigeon types and back)

### 7.2 Integration tests on real native tray (per-platform)

**macOS** (`flutter test integration_test/ -d macos`, target 8-10 tests):
- Create icon → verify NSStatusBar item exists (via accessibility query)
- setTooltip → verify button.toolTip via AX
- setMenu → verify NSMenu attached and item count matches
- Item activation → verify TrayMenuItemActivatedEvent fires

**Windows** (`flutter test integration_test/ -d windows`, target 8-10 tests):
- Same coverage via FindWindow + EnumWindows over NotifyIconOverflowWindow
- Verify NOTIFYICONDATA round-trip (Shell_NotifyIconGetRect)

**Linux** (`flutter test integration_test/ -d linux`, target 6-8 tests):
- Verify SNI registered: `dbus-send` query for `/StatusNotifierItem/{n}`
- Verify properties: IconName, ToolTip
- Verify dbusmenu populated: `dbus-send` introspection
- Activate via DBus method call → verify TrayLeftClickEvent

### 7.3 Generator CLI tests (Dart unit, target ~25)

- Parse valid pubspec config
- Reject invalid configs (missing source, bad dimensions)
- ICO output: verify multi-image structure, alpha preserved, sizes correct
- ICNS output: verify magic, types, image data integrity
- Linux PNG set: verify required freedesktop sizes (22, 24, 32, 48, 64, 128, 256)

### 7.4 Headless CI strategy

- macOS: GitHub Actions macos-latest with real NSStatusBar in headless session
- Windows: GitHub Actions windows-latest, Shell_NotifyIcon works in session 0
- Linux: GitHub Actions ubuntu-latest with xvfb + Plasma 5 session (Docker image) for SNI host. Probe-based skip if SNI host unavailable (see icefelix_window_manager precedent for `hasRealWindow` pattern).

## 8. Out of scope for v0.1.0

Explicitly deferred (will document in README + announcement posts):

- **Balloon notifications** (Win10 NIIF_INFO, macOS NSUserNotification, Linux libnotify). Likely a separate plugin: `icefelix_notifications`.
- **Animated tray icons** (frame sequences). Add in v0.2.x if requested.
- **Drag-and-drop onto tray icon** (Win DROPFILES, macOS NSDraggingDestination). v0.2.x.
- **macOS NSPopover / Flutter-rendered popover** (alternative to native NSMenu). v0.2.x.
- **libappindicator backend** (older Linux compatibility). Modern SNI is universally supported by SNI-aware panels.
- **Custom menu item widgets** (Flutter rendering inside menu). Out of scope; native menus only.
- **Watching for theme changes** to swap icons. Consumer responsibility for v0.1.

## 9. Versioning + release plan

| Version | Scope | Estimated |
|---|---|---|
| v0.1.0-dev.* | Dart foundation + Pigeon schema | W1 |
| v0.1.0 | macOS + Windows + Linux native impls + generator CLI | W2-W4 |
| v0.1.1+ | Bug fixes from launch feedback | post-launch |
| v0.2.0 | Notifications API split + animated icons | TBD |

Each platform shipped as its own week, following the icefelix_window_manager cadence:
- W1: Dart foundation (no native code) — publish `v0.1.0-dev.1` to pub.dev for early feedback
- W2: macOS impl + generator CLI for macOS .icns — `v0.1.0-dev.2`
- W3: Windows impl + generator CLI for .ico — `v0.1.0-dev.3`
- W4: Linux impl + generator CLI for PNG sets — `v0.1.0` stable

## 10. Launch playbook (post-W4)

Reuse the icefelix_window_manager posting infra:
- Reddit r/FlutterDev (technical deep-dive, feature-first)
- LinkedIn (with promo image showing multi-icon demo)
- X thread (7 tweets covering reactive API, sealed events, CLI generator, Linux story, polygon-style multi-tray showcase)
- dev.to article (story arc: shipping a second cross-platform Flutter plugin in N weeks, what changed from window_manager learnings)

Tracker spreadsheet: clone the structure from icefelix_window_manager-launch tracker (https://docs.google.com/spreadsheets/d/1kgRSAsoHgWafaYaCXgSqESDAPlsXLxKtLhqPKwhMtVU/edit).
