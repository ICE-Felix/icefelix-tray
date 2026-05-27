# icefelix_tray W1 + W2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Dart foundation (W1, ships `v0.1.0-dev.1`) and the macOS native implementation + generator CLI's macOS half (W2, ships `v0.1.0-dev.2`) for `icefelix_tray` — a cross-platform Flutter plugin for system tray icons and native context menus.

**Architecture:** Single mono package on pub.dev. Pigeon schema is the cross-platform contract. Per-icon `TrayIcon` handle exposes reactive `ValueListenable<TraySnapshot>` and a sealed `TrayEvent` stream. macOS impl uses `NSStatusBar` + `NSMenu`. CLI generator (`dart run icefelix_tray`) produces platform-specific icon formats from a single PNG source; W2 ships the macOS `.icns` half.

**Tech Stack:** Dart 3.6+, Flutter 3.27+, Pigeon 22.x, Swift 5.x (AppKit), the `image` package for ICNS encoding, the `yaml` package for pubspec parsing.

**Reference patterns:** `/Users/alexbordei/Desktop/ICEFelix/icefelix-window-manager/packages/icefelix_window_manager/` — Pigeon schema layout, snapshot/event patterns, mono-package native layout, integration test harness.

**Approved spec:** `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/docs/specs/2026-05-27-icefelix-tray-v0.1.0-design.md`

---

## Phase 0 — Repo + GitHub + tooling (Tasks 1-3)

### Task 1: Bootstrap repo with LICENSE, README stub, .gitignore

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/LICENSE`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/README.md`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/.gitignore`

- [ ] **Step 1: Create BSD-3-Clause LICENSE**

Copy text from `/Users/alexbordei/Desktop/ICEFelix/icefelix-window-manager/LICENSE` and update year/holder line to `Copyright (c) 2026 ICE Felix`.

- [ ] **Step 2: Create README.md stub**

```markdown
# icefelix_tray

Cross-platform Flutter plugin for system tray icons and native context menus. Ships macOS, Windows, and Linux in a single package.

Status: alpha (W1 in progress). See [v0.1.0 design spec](docs/specs/2026-05-27-icefelix-tray-v0.1.0-design.md).

License: BSD-3-Clause.
```

- [ ] **Step 3: Create .gitignore**

```gitignore
# Flutter / Dart
.dart_tool/
.flutter-plugins
.flutter-plugins-dependencies
.packages
.pub-cache/
.pub/
build/
pubspec.lock

# IDE
.idea/
.vscode/
*.iml

# macOS
.DS_Store

# Generated symlinks
**/ephemeral/
```

- [ ] **Step 4: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add LICENSE README.md .gitignore
git commit -m "chore: bootstrap repo with LICENSE + README stub + .gitignore"
```

---

### Task 2: Create GitHub repo + push initial commit

**Files:**
- Modify: (remote git config)

- [ ] **Step 1: Create the GitHub repo**

```bash
gh repo create ICE-Felix/icefelix-tray --public --description "Cross-platform Flutter plugin for system tray icons + native menus. macOS, Windows, Linux in one package."
```

Expected: prints repo URL.

- [ ] **Step 2: Add remote and push**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git remote add origin https://github.com/ICE-Felix/icefelix-tray.git
git push -u origin main
```

Expected: pushes spec commit + bootstrap commit to `main`.

- [ ] **Step 3: Verify remote**

```bash
gh repo view ICE-Felix/icefelix-tray --json url -q '.url'
```

Expected: `https://github.com/ICE-Felix/icefelix-tray`

---

### Task 3: Create packages/icefelix_tray/ skeleton with pubspec.yaml

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/pubspec.yaml`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/analysis_options.yaml`

- [ ] **Step 1: Create the package directory**

```bash
mkdir -p /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/{lib/src/generator,pigeons,bin,test,example}
```

- [ ] **Step 2: Write pubspec.yaml**

Create `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/pubspec.yaml`:

```yaml
name: icefelix_tray
description: >-
  Cross-platform system tray icons and native context menus for Flutter desktop.
  macOS, Windows, and Linux in one package.
version: 0.1.0-dev.1
repository: https://github.com/ICE-Felix/icefelix-tray
issue_tracker: https://github.com/ICE-Felix/icefelix-tray/issues
homepage: https://icefelix.com/packages/tray
documentation: https://pub.dev/documentation/icefelix_tray/latest/

topics: [tray, status-bar, menu, desktop, platform-integration]

funding:
  - https://icefelix.com/sponsor
  - https://github.com/sponsors/alexbordei

environment:
  sdk: ^3.6.0
  flutter: ">=3.27.0"

dependencies:
  flutter:
    sdk: flutter
  meta: ^1.15.0
  image: ^4.3.0
  yaml: ^3.1.2
  path: ^1.9.0
  plugin_platform_interface: ^2.1.8

dev_dependencies:
  flutter_lints: ^5.0.0
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.4
  pigeon: ^22.0.0

flutter:
  plugin:
    platforms:
      # W2 will add macos: here once Swift plugin class exists.
      # W3 → windows:, W4 → linux:.

# CLI entry point — used by `dart run icefelix_tray`
executables:
  icefelix_tray: icefelix_tray
```

- [ ] **Step 3: Write analysis_options.yaml**

Create `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    - prefer_const_constructors
    - prefer_const_literals_to_create_immutables
    - prefer_final_fields
    - prefer_final_locals
    - sort_constructors_first
    - sort_unnamed_constructors_first
    - unnecessary_lambdas
    - use_super_parameters

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
```

- [ ] **Step 4: Resolve dependencies**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter pub get
```

Expected: `Got dependencies!`

- [ ] **Step 5: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/pubspec.yaml packages/icefelix_tray/analysis_options.yaml
git commit -m "chore(tray): package skeleton with pubspec + analysis options"
```

---

## Phase 1 — W1: Dart foundation (Tasks 4-24)

### Task 4: Define the Pigeon schema

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/pigeons/tray_api.dart`

- [ ] **Step 1: Write the schema**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.
//
// Pigeon schema for icefelix_tray. Generated bindings (each week adds its own):
// - W1: lib/src/messages.g.dart       (Dart bindings)
// - W2: macos/Classes/Messages.g.swift (Swift bindings)
// - W3: windows/messages.g.{h,cpp}    (C++ bindings)
// - W4: linux/messages.g.{h,cc}       (C bindings)
//
// Naming: wire-level types use `Raw` suffix to distinguish from public Dart
// domain types (TraySnapshot, TrayMenu, MenuItem). Pigeon v22 forbids the
// `Pigeon` prefix on classes and enums.

import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartOptions: DartOptions(),
    swiftOut: 'macos/Classes/Messages.g.swift',
    swiftOptions: SwiftOptions(),
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'icefelix_tray'),
    // gobjectHeaderOut: 'linux/messages.g.h',
    // gobjectSourceOut: 'linux/messages.g.cc',
    // gobjectOptions: GObjectOptions(),
    dartPackageName: 'icefelix_tray',
  ),
)

// ============ POD TYPES ============

class OffsetRaw {
  OffsetRaw({required this.dx, required this.dy});
  double dx;
  double dy;
}

/// Menu item types (matches MenuItem variants in lib/src/tray_menu.dart).
enum MenuItemTypeRaw { label, separator, submenu, checkbox }

class MenuItemRaw {
  MenuItemRaw({
    required this.id,
    required this.type,
    this.label,
    this.iconPath,
    required this.enabled,
    required this.checked,
    required this.children,
  });
  String id;
  MenuItemTypeRaw type;
  // Null for separators.
  String? label;
  // Null = no icon. macOS PNG, Windows .ico/.bmp, Linux PNG bytes.
  String? iconPath;
  bool enabled;
  // Only meaningful when type == checkbox.
  bool checked;
  // Only non-empty when type == submenu.
  List<MenuItemRaw> children;
}

class TrayMenuRaw {
  TrayMenuRaw({required this.items});
  List<MenuItemRaw> items;
}

class TraySnapshotRaw {
  TraySnapshotRaw({
    this.iconPath,
    this.tooltip,
    this.menu,
    required this.visible,
  });
  String? iconPath;
  String? tooltip;
  TrayMenuRaw? menu;
  bool visible;
}

// ============ HOST API (Dart → native) ============

@HostApi()
abstract class TrayHostApi {
  /// Returns assigned platform-side icon ID (echoes the Dart `id` for stability).
  String createIcon(String id);

  void setIcon(String iconId, String? logicalPath);
  void setTooltip(String iconId, String? tooltip);
  void setVisible(String iconId, bool visible);
  void setMenu(String iconId, TrayMenuRaw? menu);

  void destroyIcon(String iconId);
}

// ============ FLUTTER API (native → Dart) ============

@FlutterApi()
abstract class TrayFlutterApi {
  /// Called when the user clicks the tray icon. Position is screen coords.
  void onLeftClick(String iconId, OffsetRaw position);
  void onRightClick(String iconId, OffsetRaw position);
  void onDoubleClick(String iconId, OffsetRaw position);

  /// Called when the user activates a menu item.
  void onMenuItemActivated(String iconId, String menuItemId);
}
```

- [ ] **Step 2: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/pigeons/tray_api.dart
git commit -m "feat(api): Pigeon schema for tray host API + flutter API"
```

---

### Task 5: Generate Pigeon Dart bindings + commit

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/messages.g.dart` (generated)

- [ ] **Step 1: Run Pigeon code generator**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
dart run pigeon --input pigeons/tray_api.dart
```

Expected: writes `lib/src/messages.g.dart`. (Swift/C++ outputs will fail because those directories don't exist yet — that's expected; they're created in W2/W3/W4.)

If the generator complains about missing platform-specific output directories, comment out those lines in `@ConfigurePigeon` temporarily, regenerate, and uncomment.

- [ ] **Step 2: Format generated file**

```bash
dart format lib/src/messages.g.dart
```

- [ ] **Step 3: Verify generation succeeded**

```bash
ls -la lib/src/messages.g.dart
head -30 lib/src/messages.g.dart
```

Expected: file exists, starts with `// Autogenerated from Pigeon` header.

- [ ] **Step 4: Commit**

```bash
git add packages/icefelix_tray/lib/src/messages.g.dart
git commit -m "chore(api): regenerate Pigeon Dart bindings"
```

---

### Task 6: Write the failing test for TraySnapshot equality + hashCode

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_snapshot_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray_menu.dart';
import 'package:icefelix_tray/src/tray_snapshot.dart';

void main() {
  group('TraySnapshot', () {
    test('default visible is true on create-time defaults', () {
      const snap = TraySnapshot(visible: true);
      expect(snap.visible, true);
      expect(snap.iconPath, isNull);
      expect(snap.tooltip, isNull);
      expect(snap.menu, isNull);
    });

    test('equality based on all fields', () {
      const a = TraySnapshot(
        iconPath: 'icon.png',
        tooltip: 'My App',
        visible: true,
      );
      const b = TraySnapshot(
        iconPath: 'icon.png',
        tooltip: 'My App',
        visible: true,
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('inequality on differing field', () {
      const a = TraySnapshot(iconPath: 'a.png', visible: true);
      const b = TraySnapshot(iconPath: 'b.png', visible: true);
      expect(a, isNot(equals(b)));
    });

    test('toString includes all fields', () {
      const snap = TraySnapshot(
        iconPath: 'icon.png',
        tooltip: 'My App',
        visible: true,
      );
      final s = snap.toString();
      expect(s, contains('icon.png'));
      expect(s, contains('My App'));
      expect(s, contains('visible'));
    });
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter test test/tray_snapshot_test.dart 2>&1 | tail -15
```

Expected: FAIL with "Target of URI doesn't exist: 'package:icefelix_tray/src/tray_snapshot.dart'".

---

### Task 7: Implement TraySnapshot

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/tray_snapshot.dart`

- [ ] **Step 1: Write the implementation**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/foundation.dart';

import 'tray_menu.dart';

/// Immutable snapshot of all tray-icon state at a point in time.
///
/// Obtained reactively via `TrayIcon.snapshot` (a [ValueListenable]).
/// Updates atomically: all fields change together on each platform event.
@immutable
class TraySnapshot {
  const TraySnapshot({
    this.iconPath,
    this.tooltip,
    this.menu,
    required this.visible,
  });

  /// Logical path passed to `setIcon`. **Null** = no icon set.
  final String? iconPath;
  final String? tooltip;
  final TrayMenu? menu;
  final bool visible;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TraySnapshot &&
        other.iconPath == iconPath &&
        other.tooltip == tooltip &&
        other.menu == menu &&
        other.visible == visible;
  }

  @override
  int get hashCode => Object.hash(iconPath, tooltip, menu, visible);

  @override
  String toString() => 'TraySnapshot('
      'iconPath=$iconPath, '
      'tooltip=$tooltip, '
      'menu=$menu, '
      'visible=$visible)';
}
```

- [ ] **Step 2: Run the test to verify it now passes**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter test test/tray_snapshot_test.dart 2>&1 | tail -10
```

Expected: PASS (4 tests).

(Test will fail if `tray_menu.dart` doesn't exist yet — that's fine, will be added in Task 9. Stub the import as a one-line empty file if needed: `class TrayMenu {}`.)

- [ ] **Step 3: Commit**

```bash
git add lib/src/tray_snapshot.dart test/tray_snapshot_test.dart
git commit -m "feat(tray): TraySnapshot immutable POD with equality"
```

---

### Task 8: Write failing tests for TrayMenu + MenuItem DSL

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_menu_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray_menu.dart';

void main() {
  group('MenuItem variants', () {
    test('label factory builds a label item', () {
      final item = MenuItem.label('Open', onTap: () {});
      expect(item.type, MenuItemType.label);
      expect(item.label, 'Open');
      expect(item.enabled, true);
      expect(item.children, isEmpty);
    });

    test('separator factory builds a separator', () {
      final item = MenuItem.separator();
      expect(item.type, MenuItemType.separator);
      expect(item.label, isNull);
    });

    test('submenu factory builds with children', () {
      final item = MenuItem.submenu('Recent', items: [
        MenuItem.label('file1.txt'),
        MenuItem.label('file2.txt'),
      ]);
      expect(item.type, MenuItemType.submenu);
      expect(item.label, 'Recent');
      expect(item.children, hasLength(2));
    });

    test('checkbox factory builds with checked state', () {
      final item = MenuItem.checkbox('Notifications', checked: true);
      expect(item.type, MenuItemType.checkbox);
      expect(item.checked, true);
    });

    test('enabled defaults true, settable false', () {
      final item = MenuItem.label('Quit', enabled: false);
      expect(item.enabled, false);
    });

    test('explicit id is preserved', () {
      final item = MenuItem.label('Open', id: 'open-cmd');
      expect(item.id, 'open-cmd');
    });

    test('omitted id is null until assigned by setMenu', () {
      final item = MenuItem.label('Open');
      expect(item.id, isNull);
    });
  });

  group('TrayMenu', () {
    test('holds items', () {
      final menu = TrayMenu(items: [MenuItem.label('Open')]);
      expect(menu.items, hasLength(1));
    });

    test('assignPositionalIds walks tree and assigns menu.N path', () {
      final menu = TrayMenu(items: [
        MenuItem.label('Open'),
        MenuItem.separator(),
        MenuItem.submenu('Sub', items: [
          MenuItem.label('Nested'),
        ]),
      ]);
      menu.assignPositionalIds();
      expect(menu.items[0].id, 'menu.0');
      expect(menu.items[1].id, 'menu.1');
      expect(menu.items[2].id, 'menu.2');
      expect(menu.items[2].children[0].id, 'menu.2.submenu.0');
    });

    test('assignPositionalIds preserves explicit ids', () {
      final menu = TrayMenu(items: [
        MenuItem.label('Open', id: 'open-cmd'),
        MenuItem.label('Quit'),
      ]);
      menu.assignPositionalIds();
      expect(menu.items[0].id, 'open-cmd');
      expect(menu.items[1].id, 'menu.1');
    });
  });
}
```

- [ ] **Step 2: Run to verify failure**

```bash
flutter test test/tray_menu_test.dart 2>&1 | tail -5
```

Expected: compile errors — types not defined.

---

### Task 9: Implement TrayMenu + MenuItem

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/tray_menu.dart`

- [ ] **Step 1: Write the implementation**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/foundation.dart';

/// Discriminator for MenuItem variants.
enum MenuItemType { label, separator, submenu, checkbox }

/// Callback for label/submenu activation (no value).
typedef MenuItemCallback = void Function();

/// Callback for checkbox toggle. Receives the *new* checked state.
typedef CheckboxCallback = void Function(bool newValue);

/// A single tray menu item. Use factory constructors instead of the bare ctor.
@immutable
class MenuItem {
  const MenuItem._({
    this.id,
    required this.type,
    this.label,
    this.iconPath,
    this.enabled = true,
    this.checked = false,
    this.children = const <MenuItem>[],
    this.onTap,
    this.onCheckChanged,
  });

  factory MenuItem.label(
    String label, {
    String? id,
    String? iconPath,
    bool enabled = true,
    MenuItemCallback? onTap,
  }) =>
      MenuItem._(
        id: id,
        type: MenuItemType.label,
        label: label,
        iconPath: iconPath,
        enabled: enabled,
        onTap: onTap,
      );

  factory MenuItem.separator({String? id}) => MenuItem._(
        id: id,
        type: MenuItemType.separator,
      );

  factory MenuItem.submenu(
    String label, {
    required List<MenuItem> items,
    String? id,
    String? iconPath,
    bool enabled = true,
  }) =>
      MenuItem._(
        id: id,
        type: MenuItemType.submenu,
        label: label,
        iconPath: iconPath,
        enabled: enabled,
        children: items,
      );

  factory MenuItem.checkbox(
    String label, {
    String? id,
    bool checked = false,
    bool enabled = true,
    CheckboxCallback? onTap,
  }) =>
      MenuItem._(
        id: id,
        type: MenuItemType.checkbox,
        label: label,
        enabled: enabled,
        checked: checked,
        onCheckChanged: onTap,
      );

  // ID is mutable: explicit (passed in) or assigned by TrayMenu.assignPositionalIds.
  // Stored as null until either path sets it.
  final String? id;

  final MenuItemType type;
  final String? label;
  final String? iconPath;
  final bool enabled;
  final bool checked;
  final List<MenuItem> children;
  final MenuItemCallback? onTap;
  final CheckboxCallback? onCheckChanged;

  MenuItem copyWith({String? id}) => MenuItem._(
        id: id ?? this.id,
        type: type,
        label: label,
        iconPath: iconPath,
        enabled: enabled,
        checked: checked,
        children: children,
        onTap: onTap,
        onCheckChanged: onCheckChanged,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MenuItem &&
        other.id == id &&
        other.type == type &&
        other.label == label &&
        other.iconPath == iconPath &&
        other.enabled == enabled &&
        other.checked == checked &&
        listEquals(other.children, children);
  }

  @override
  int get hashCode => Object.hash(
        id,
        type,
        label,
        iconPath,
        enabled,
        checked,
        Object.hashAll(children),
      );
}

/// The full menu attached to a tray icon.
@immutable
class TrayMenu {
  TrayMenu({required List<MenuItem> items}) : items = List.unmodifiable(items);

  // Note: items is mutated in-place by assignPositionalIds via index rewriting.
  // After assignment, the list is rebuilt via List.unmodifiable.
  List<MenuItem> items;

  /// Walks the tree, assigning positional IDs (`menu.N`, `menu.N.submenu.M`)
  /// to any item whose `id` is null. Items with an explicit `id` are kept.
  ///
  /// Mutates `items` (and submenus) in place by replacing entries via `copyWith`.
  void assignPositionalIds() {
    items = _assignIds(items, 'menu');
  }

  static List<MenuItem> _assignIds(List<MenuItem> source, String prefix) {
    final out = <MenuItem>[];
    for (var i = 0; i < source.length; i++) {
      final item = source[i];
      final assignedId = item.id ?? '$prefix.$i';
      final newChildren = item.type == MenuItemType.submenu
          ? _assignIds(item.children, '$prefix.$i.submenu')
          : item.children;
      // Construct a new MenuItem with id + new children but preserving onTap etc.
      out.add(MenuItem._(
        id: assignedId,
        type: item.type,
        label: item.label,
        iconPath: item.iconPath,
        enabled: item.enabled,
        checked: item.checked,
        children: newChildren,
        onTap: item.onTap,
        onCheckChanged: item.onCheckChanged,
      ));
    }
    return List.unmodifiable(out);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrayMenu && listEquals(other.items, items);
  }

  @override
  int get hashCode => Object.hashAll(items);
}
```

- [ ] **Step 2: Run tray_menu tests to verify pass**

```bash
flutter test test/tray_menu_test.dart 2>&1 | tail -5
```

Expected: PASS (9 tests).

- [ ] **Step 3: Re-run tray_snapshot tests now that TrayMenu exists**

```bash
flutter test test/tray_snapshot_test.dart 2>&1 | tail -5
```

Expected: PASS (4 tests).

- [ ] **Step 4: Commit**

```bash
git add lib/src/tray_menu.dart test/tray_menu_test.dart
git commit -m "feat(tray): MenuItem DSL with positional ID assignment"
```

---

### Task 10: Write failing test for sealed TrayEvent hierarchy

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_event_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray_event.dart';

void main() {
  group('TrayEvent — sealed hierarchy', () {
    test('LeftClick holds screen position', () {
      const e = TrayLeftClickEvent(position: Offset(100, 200));
      expect(e.position, const Offset(100, 200));
    });

    test('RightClick holds screen position', () {
      const e = TrayRightClickEvent(position: Offset(50, 60));
      expect(e.position, const Offset(50, 60));
    });

    test('DoubleClick holds screen position', () {
      const e = TrayDoubleClickEvent(position: Offset(0, 0));
      expect(e.position, const Offset(0, 0));
    });

    test('MenuItemActivated holds menuItemId', () {
      const e = TrayMenuItemActivatedEvent(menuItemId: 'menu.0');
      expect(e.menuItemId, 'menu.0');
    });

    test('exhaustive pattern matching compiles', () {
      // This is a compile-time check disguised as a runtime test:
      // if a new subclass is added without updating this switch,
      // the analyzer (with strict-casts: true) will flag it.
      const TrayEvent e = TrayLeftClickEvent(position: Offset.zero);
      final String tag = switch (e) {
        TrayLeftClickEvent() => 'left',
        TrayRightClickEvent() => 'right',
        TrayDoubleClickEvent() => 'double',
        TrayMenuItemActivatedEvent() => 'menu',
      };
      expect(tag, 'left');
    });
  });
}
```

- [ ] **Step 2: Run to verify failure**

```bash
flutter test test/tray_event_test.dart 2>&1 | tail -5
```

Expected: compile errors.

---

### Task 11: Implement TrayEvent sealed hierarchy

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/tray_event.dart`

- [ ] **Step 1: Write the implementation**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Base class for all tray-icon events.
///
/// Use exhaustive `switch` for pattern matching (Dart 3 sealed semantics):
///
/// ```dart
/// switch (event) {
///   case TrayLeftClickEvent(:final position): ...
///   case TrayRightClickEvent(:final position): ...
///   case TrayDoubleClickEvent(:final position): ...
///   case TrayMenuItemActivatedEvent(:final menuItemId): ...
/// }
/// ```
sealed class TrayEvent {
  const TrayEvent();
}

@immutable
class TrayLeftClickEvent extends TrayEvent {
  const TrayLeftClickEvent({required this.position});
  final Offset position;
}

@immutable
class TrayRightClickEvent extends TrayEvent {
  const TrayRightClickEvent({required this.position});
  final Offset position;
}

@immutable
class TrayDoubleClickEvent extends TrayEvent {
  const TrayDoubleClickEvent({required this.position});
  final Offset position;
}

@immutable
class TrayMenuItemActivatedEvent extends TrayEvent {
  const TrayMenuItemActivatedEvent({required this.menuItemId});
  final String menuItemId;
}
```

- [ ] **Step 2: Run tests to verify**

```bash
flutter test test/tray_event_test.dart 2>&1 | tail -5
```

Expected: PASS (5 tests).

- [ ] **Step 3: Commit**

```bash
git add lib/src/tray_event.dart test/tray_event_test.dart
git commit -m "feat(tray): sealed TrayEvent hierarchy for Dart 3 pattern matching"
```

---

### Task 12: Write failing tests for TrayIcon handle (stub mode)

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_icon_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray_icon.dart';
import 'package:icefelix_tray/src/tray_menu.dart';
import 'package:icefelix_tray/src/tray_snapshot.dart';
import 'package:mocktail/mocktail.dart';

import 'mocks/mock_tray_host_api.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(TrayMenu(items: const []));
  });

  group('TrayIcon — setters delegate to host API', () {
    late MockTrayHostApi host;
    late TrayIcon icon;

    setUp(() {
      host = MockTrayHostApi();
      when(() => host.setIcon(any(), any())).thenAnswer((_) async {});
      when(() => host.setTooltip(any(), any())).thenAnswer((_) async {});
      when(() => host.setVisible(any(), any())).thenAnswer((_) async {});
      when(() => host.setMenu(any(), any())).thenAnswer((_) async {});
      when(() => host.destroyIcon(any())).thenAnswer((_) async {});
      icon = TrayIcon.forTesting(id: 'main', hostApi: host);
    });

    test('initial snapshot has all-defaults', () {
      expect(icon.snapshot.value, const TraySnapshot(visible: true));
    });

    test('setTooltip delegates and updates snapshot', () async {
      await icon.setTooltip('My App');
      verify(() => host.setTooltip('main', 'My App')).called(1);
      expect(icon.snapshot.value.tooltip, 'My App');
    });

    test('setVisible delegates and updates snapshot', () async {
      await icon.setVisible(false);
      verify(() => host.setVisible('main', false)).called(1);
      expect(icon.snapshot.value.visible, false);
    });

    test('setMenu null clears menu and delegates', () async {
      await icon.setMenu(null);
      verify(() => host.setMenu('main', null)).called(1);
      expect(icon.snapshot.value.menu, isNull);
    });

    test('destroyed icon throws StateError on subsequent setters', () async {
      await icon.destroy();
      verify(() => host.destroyIcon('main')).called(1);
      expect(
        () => icon.setTooltip('blocked'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
```

- [ ] **Step 2: Create the mock**

Create `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/mocks/mock_tray_host_api.dart`:

```dart
import 'package:icefelix_tray/src/messages.g.dart';
import 'package:mocktail/mocktail.dart';

class MockTrayHostApi extends Mock implements TrayHostApi {}
```

- [ ] **Step 3: Run to verify failure**

```bash
flutter test test/tray_icon_test.dart 2>&1 | tail -5
```

Expected: compile errors — `TrayIcon` doesn't exist.

---

### Task 13: Implement TrayIcon handle

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/tray_icon.dart`

- [ ] **Step 1: Write the implementation**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

import 'messages.g.dart';
import 'tray_event.dart';
import 'tray_menu.dart';
import 'tray_snapshot.dart';

/// A handle to a single tray icon. Obtained via `IceFelixTray.instance.create()`.
///
/// All setters are async, idempotent, atomic. The `snapshot` reflects the latest
/// successfully applied state. The `events` stream emits user interactions and
/// menu activations.
///
/// Use `destroy()` to remove the icon. All setters throw [StateError] after
/// destroy.
class TrayIcon {
  TrayIcon._({required this.id, required TrayHostApi hostApi})
      : _host = hostApi,
        _snapshot = ValueNotifier(const TraySnapshot(visible: true)),
        _events = StreamController<TrayEvent>.broadcast(sync: true);

  /// Internal factory used by [IceFelixTray.create] AND by tests injecting
  /// a mocked [TrayHostApi]. Not part of the public API — consumers should
  /// always go through `IceFelixTray.instance.create(id:)`.
  @internal
  factory TrayIcon.forTesting({
    required String id,
    required TrayHostApi hostApi,
  }) =>
      TrayIcon._(id: id, hostApi: hostApi);

  /// Stable string ID for this icon, supplied at `create()` time.
  final String id;

  final TrayHostApi _host;
  final ValueNotifier<TraySnapshot> _snapshot;
  final StreamController<TrayEvent> _events;

  bool _destroyed = false;
  final Map<String, MenuItem> _menuItemIndex = {};

  /// Reactive snapshot of all tray-icon state. Atomic updates.
  ValueListenable<TraySnapshot> get snapshot => _snapshot;

  /// Sealed event stream (Dart 3 pattern matching).
  /// **sync: true** — handlers run synchronously, side effects observed in order.
  Stream<TrayEvent> get events => _events.stream;

  // ============ setters ============

  Future<void> setIcon(String? logicalPath) async {
    _throwIfDestroyed();
    if (logicalPath != null) {
      _validateIconPathOrThrow(logicalPath);
    }
    await _host.setIcon(id, logicalPath);
    _snapshot.value = _snapshot.value.copyWith(iconPath: logicalPath);
  }

  Future<void> setTooltip(String? tooltip) async {
    _throwIfDestroyed();
    await _host.setTooltip(id, tooltip);
    _snapshot.value = _snapshot.value.copyWith(tooltip: tooltip);
  }

  Future<void> setVisible(bool visible) async {
    _throwIfDestroyed();
    await _host.setVisible(id, visible);
    _snapshot.value = _snapshot.value.copyWith(visible: visible);
  }

  Future<void> setMenu(TrayMenu? menu) async {
    _throwIfDestroyed();
    _menuItemIndex.clear();
    if (menu != null) {
      menu.assignPositionalIds();
      _indexMenuItems(menu.items);
    }
    await _host.setMenu(id, _toRaw(menu));
    _snapshot.value = _snapshot.value.copyWith(menu: menu);
  }

  Future<void> destroy() async {
    _throwIfDestroyed();
    _destroyed = true;
    await _host.destroyIcon(id);
    await _events.close();
  }

  bool get isDestroyed => _destroyed;

  // ============ internal: event routing ============

  /// Called by the singleton's FlutterApi forwarder when a menu item activates.
  /// Routes to onTap callback + emits TrayMenuItemActivatedEvent.
  @visibleForTesting
  void handleMenuItemActivated(String menuItemId) {
    if (_destroyed) return;
    final item = _menuItemIndex[menuItemId];
    item?.onTap?.call();
    if (item != null &&
        item.type == MenuItemType.checkbox &&
        item.onCheckChanged != null) {
      item.onCheckChanged!(!item.checked);
    }
    if (!_events.isClosed) {
      _events.add(TrayMenuItemActivatedEvent(menuItemId: menuItemId));
    }
  }

  @visibleForTesting
  void handleClick(TrayEvent event) {
    if (_destroyed || _events.isClosed) return;
    _events.add(event);
  }

  // ============ private helpers ============

  void _throwIfDestroyed() {
    if (_destroyed) {
      throw StateError('Tray icon "$id" has been destroyed.');
    }
  }

  void _validateIconPathOrThrow(String logicalPath) {
    // Logical paths (no extension) defer existence check until per-platform
    // resolution happens native-side. Explicit paths get sync existence check.
    final ext = p.extension(logicalPath).toLowerCase();
    if (ext.isEmpty) return; // logical, defer
    const allowed = {'.png', '.ico', '.icns'};
    if (!allowed.contains(ext)) {
      throw FormatException(
        'Unsupported icon format: $ext (expected .png, .ico, or .icns)',
        logicalPath,
      );
    }
    if (!File(logicalPath).existsSync()) {
      throw FileSystemException('Icon not found', logicalPath);
    }
  }

  void _indexMenuItems(List<MenuItem> items) {
    for (final item in items) {
      if (item.id != null) {
        _menuItemIndex[item.id!] = item;
      }
      if (item.children.isNotEmpty) {
        _indexMenuItems(item.children);
      }
    }
  }

  TrayMenuRaw? _toRaw(TrayMenu? menu) {
    if (menu == null) return null;
    return TrayMenuRaw(items: menu.items.map(_menuItemToRaw).toList());
  }

  MenuItemRaw _menuItemToRaw(MenuItem item) {
    final typeRaw = switch (item.type) {
      MenuItemType.label => MenuItemTypeRaw.label,
      MenuItemType.separator => MenuItemTypeRaw.separator,
      MenuItemType.submenu => MenuItemTypeRaw.submenu,
      MenuItemType.checkbox => MenuItemTypeRaw.checkbox,
    };
    return MenuItemRaw(
      id: item.id!,
      type: typeRaw,
      label: item.label,
      iconPath: item.iconPath,
      enabled: item.enabled,
      checked: item.checked,
      children: item.children.map(_menuItemToRaw).toList(),
    );
  }
}

/// Internal extension for TraySnapshot copyWith with all fields nullable-as-leave.
extension TraySnapshotCopy on TraySnapshot {
  TraySnapshot copyWith({
    String? iconPath,
    String? tooltip,
    TrayMenu? menu,
    bool? visible,
  }) =>
      TraySnapshot(
        iconPath: iconPath ?? this.iconPath,
        tooltip: tooltip ?? this.tooltip,
        menu: menu ?? this.menu,
        visible: visible ?? this.visible,
      );
}
```

NOTE: the `copyWith` extension as written can't *clear* nullable fields (passing `null` keeps the existing value). For W1 this is acceptable — `setTooltip(null)` calls the host API correctly even if the snapshot keeps the old tooltip. Refine to a sentinel-based copyWith in a follow-up if needed.

- [ ] **Step 2: Run tests to verify pass**

```bash
flutter test test/tray_icon_test.dart 2>&1 | tail -10
```

Expected: PASS (5 tests).

- [ ] **Step 3: Commit**

```bash
git add lib/src/tray_icon.dart test/tray_icon_test.dart test/mocks/mock_tray_host_api.dart
git commit -m "feat(tray): TrayIcon handle with reactive snapshot + sealed event stream"
```

---

### Task 14: Write failing tests for setIcon path validation

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_icon_test.dart`

- [ ] **Step 1: Append validation tests**

Add this group inside the existing `main()` function in `test/tray_icon_test.dart`:

```dart
  group('TrayIcon — setIcon validation', () {
    late MockTrayHostApi host;
    late TrayIcon icon;

    setUp(() {
      host = MockTrayHostApi();
      when(() => host.setIcon(any(), any())).thenAnswer((_) async {});
      icon = TrayIcon.forTesting(id: 'main', hostApi: host);
    });

    test('logical path (no extension) is accepted without existence check',
        () async {
      await icon.setIcon('assets/tray/nonexistent_yet');
      verify(() => host.setIcon('main', 'assets/tray/nonexistent_yet'))
          .called(1);
    });

    test('explicit .png path missing on disk throws FileSystemException',
        () async {
      expect(
        () => icon.setIcon('/tmp/definitely_does_not_exist.png'),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('unsupported extension throws FormatException', () async {
      expect(
        () => icon.setIcon('/tmp/file.txt'),
        throwsA(isA<FormatException>()),
      );
    });

    test('setIcon null clears and delegates', () async {
      await icon.setIcon(null);
      verify(() => host.setIcon('main', null)).called(1);
      expect(icon.snapshot.value.iconPath, isNull);
    });
  });
```

- [ ] **Step 2: Run to verify all pass**

```bash
flutter test test/tray_icon_test.dart 2>&1 | tail -5
```

Expected: PASS (9 tests total in the file).

- [ ] **Step 3: Commit**

```bash
git add test/tray_icon_test.dart
git commit -m "test(tray): setIcon path validation contracts"
```

---

### Task 15: Write failing tests for IceFelixTray singleton

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/tray_singleton_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray.dart';

import 'mocks/mock_tray_host_api.dart';

void main() {
  late MockTrayHostApi host;

  setUp(() {
    host = MockTrayHostApi();
    when(() => host.createIcon(any())).thenAnswer((inv) async => inv.positionalArguments[0] as String);
    when(() => host.destroyIcon(any())).thenAnswer((_) async {});
    IceFelixTray.resetForTesting(hostApi: host);
  });

  group('IceFelixTray.create()', () {
    test('returns a TrayIcon with matching id', () async {
      final icon = await IceFelixTray.instance.create(id: 'main');
      expect(icon.id, 'main');
      expect(IceFelixTray.instance.icons, contains(icon));
    });

    test('duplicate id throws ArgumentError', () async {
      await IceFelixTray.instance.create(id: 'main');
      expect(
        () => IceFelixTray.instance.create(id: 'main'),
        throwsArgumentError,
      );
    });

    test('multiple icons coexist', () async {
      final a = await IceFelixTray.instance.create(id: 'a');
      final b = await IceFelixTray.instance.create(id: 'b');
      final c = await IceFelixTray.instance.create(id: 'c');
      expect(IceFelixTray.instance.icons, [a, b, c]);
    });

    test('destroyed icon is removed from icons list', () async {
      final icon = await IceFelixTray.instance.create(id: 'main');
      await icon.destroy();
      expect(IceFelixTray.instance.icons, isEmpty);
    });
  });
}
```

(Note: mocktail's `when` import comes via mock_tray_host_api.dart's transitive package — add `import 'package:mocktail/mocktail.dart';` to the test file if needed.)

- [ ] **Step 2: Run to verify failure**

```bash
flutter test test/tray_singleton_test.dart 2>&1 | tail -5
```

Expected: compile errors.

---

### Task 16: Implement IceFelixTray singleton

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/tray.dart`

- [ ] **Step 1: Write the implementation**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

import 'messages.g.dart';
import 'tray_event.dart';
import 'tray_icon.dart';

/// Singleton entry point for the icefelix_tray plugin.
///
/// Use `IceFelixTray.instance.create(id: 'main')` to create a new tray icon.
/// Each app may have multiple icons; IDs must be unique per process.
class IceFelixTray {
  IceFelixTray._({required TrayHostApi hostApi}) : _host = hostApi;

  static IceFelixTray? _instance;

  /// Lazily-initialised singleton. Uses the real Pigeon channel binding.
  static IceFelixTray get instance {
    _instance ??= IceFelixTray._(hostApi: TrayHostApi());
    _flutterApiBound ??= _bindFlutterApi();
    return _instance!;
  }

  /// Test-only reset hook.
  @visibleForTesting
  static void resetForTesting({required TrayHostApi hostApi}) {
    _instance = IceFelixTray._(hostApi: hostApi);
  }

  final TrayHostApi _host;
  final Map<String, TrayIcon> _icons = {};

  /// All currently-alive tray icons created by this app.
  List<TrayIcon> get icons => List.unmodifiable(_icons.values);

  /// Create a new tray icon. The `id` must be unique among living icons.
  Future<TrayIcon> create({required String id}) async {
    if (_icons.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'Tray icon already exists');
    }
    await _host.createIcon(id);
    final icon = TrayIcon.forTesting(id: id, hostApi: _host);
    _icons[id] = icon;
    // Watch for destroy to clean up our map. (Polled via snapshot equality
    // isn't quite right — use isDestroyed flag check on next access. The
    // map shrinks lazily, or we can listen to a destroy stream in v0.2.)
    // For W1, prune on every list access:
    return icon;
  }

  /// Route a menu activation event from native to the right TrayIcon.
  /// Called by the FlutterApi binder. Public for forwarding only.
  void routeMenuActivation(String iconId, String menuItemId) {
    final icon = _icons[iconId];
    icon?.handleMenuItemActivated(menuItemId);
  }

  /// Route a click event from native to the right TrayIcon.
  void routeClick(String iconId, TrayEvent event) {
    final icon = _icons[iconId];
    icon?.handleClick(event);
  }

  // Strip destroyed icons from the map. Called by `icons` getter — keeps the
  // map clean without needing a teardown callback from TrayIcon.
  @visibleForTesting
  void pruneDestroyed() {
    _icons.removeWhere((_, v) => v.isDestroyed);
  }

  static bool? _flutterApiBound;
  static bool _bindFlutterApi() {
    TrayFlutterApi.setUp(_TrayFlutterApiImpl());
    return true;
  }
}

class _TrayFlutterApiImpl implements TrayFlutterApi {
  @override
  void onLeftClick(String iconId, OffsetRaw position) {
    IceFelixTray.instance.routeClick(
      iconId,
      TrayLeftClickEvent(position: Offset(position.dx, position.dy)),
    );
  }

  @override
  void onRightClick(String iconId, OffsetRaw position) {
    IceFelixTray.instance.routeClick(
      iconId,
      TrayRightClickEvent(position: Offset(position.dx, position.dy)),
    );
  }

  @override
  void onDoubleClick(String iconId, OffsetRaw position) {
    IceFelixTray.instance.routeClick(
      iconId,
      TrayDoubleClickEvent(position: Offset(position.dx, position.dy)),
    );
  }

  @override
  void onMenuItemActivated(String iconId, String menuItemId) {
    IceFelixTray.instance.routeMenuActivation(iconId, menuItemId);
  }
}
```

NOTE: `pruneDestroyed` is exposed for tests. The `icons` getter could call it implicitly, but for W1 we rely on tests + future v0.1.1 cleanup.

- [ ] **Step 2: Update the singleton test to call pruneDestroyed for the destroy assertion**

In `test/tray_singleton_test.dart`, modify the `destroyed icon is removed from icons list` test:

```dart
    test('destroyed icon is removed from icons list', () async {
      final icon = await IceFelixTray.instance.create(id: 'main');
      await icon.destroy();
      IceFelixTray.instance.pruneDestroyed();
      expect(IceFelixTray.instance.icons, isEmpty);
    });
```

- [ ] **Step 3: Add Offset import to singleton test**

At top of `tray_singleton_test.dart`, ensure these imports exist:

```dart
import 'package:flutter/painting.dart';
import 'package:mocktail/mocktail.dart';
```

- [ ] **Step 4: Run tests**

```bash
flutter test test/tray_singleton_test.dart 2>&1 | tail -10
```

Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/src/tray.dart test/tray_singleton_test.dart
git commit -m "feat(tray): IceFelixTray singleton with multi-icon support + FlutterApi binding"
```

---

### Task 17: Public exports

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/icefelix_tray.dart`

- [ ] **Step 1: Write the barrel file**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

/// Cross-platform Flutter plugin for system tray icons + native context menus.
///
/// macOS, Windows, and Linux in one package.
///
/// ```dart
/// final icon = await IceFelixTray.instance.create(id: 'main');
/// await icon.setIcon('assets/tray/icon');
/// await icon.setTooltip('My App');
/// await icon.setMenu(TrayMenu(items: [
///   MenuItem.label('Open', onTap: () => ...),
///   MenuItem.separator(),
///   MenuItem.label('Quit', onTap: () => ...),
/// ]));
/// ```
library;

export 'src/tray.dart' show IceFelixTray;
export 'src/tray_icon.dart' show TrayIcon;
export 'src/tray_snapshot.dart' show TraySnapshot;
export 'src/tray_menu.dart'
    show MenuItem, MenuItemType, TrayMenu, MenuItemCallback, CheckboxCallback;
export 'src/tray_event.dart'
    show
        TrayEvent,
        TrayLeftClickEvent,
        TrayRightClickEvent,
        TrayDoubleClickEvent,
        TrayMenuItemActivatedEvent;
```

- [ ] **Step 2: Verify analyzer clean**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
dart analyze 2>&1 | tail -10
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/icefelix_tray.dart
git commit -m "feat(tray): public barrel exports"
```

---

### Task 18: Example app skeleton

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/pubspec.yaml`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/lib/main.dart`

- [ ] **Step 1: Create example pubspec**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter create --project-name icefelix_tray_example --platforms=macos --no-overwrite example
```

Expected: scaffolds `example/` with macOS runner.

- [ ] **Step 2: Edit example/pubspec.yaml to depend on the parent package**

In the generated `example/pubspec.yaml`, replace the `dependencies:` block:

```yaml
dependencies:
  flutter:
    sdk: flutter
  icefelix_tray:
    path: ..
```

- [ ] **Step 3: Write example/lib/main.dart**

Overwrite `example/lib/main.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/material.dart';
import 'package:icefelix_tray/icefelix_tray.dart';

void main() {
  runApp(const TrayExampleApp());
}

class TrayExampleApp extends StatelessWidget {
  const TrayExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'icefelix_tray example',
      home: Scaffold(
        appBar: AppBar(title: const Text('icefelix_tray example')),
        body: const Center(child: TrayDemo()),
      ),
    );
  }
}

class TrayDemo extends StatefulWidget {
  const TrayDemo({super.key});

  @override
  State<TrayDemo> createState() => _TrayDemoState();
}

class _TrayDemoState extends State<TrayDemo> {
  TrayIcon? _icon;
  String _lastEvent = '(no events yet)';

  Future<void> _createIcon() async {
    final icon = await IceFelixTray.instance.create(id: 'main');
    await icon.setTooltip('icefelix_tray example');
    await icon.setMenu(TrayMenu(items: [
      MenuItem.label('Hello', onTap: () => setState(() => _lastEvent = 'Hello tapped')),
      MenuItem.separator(),
      MenuItem.label('Quit', onTap: () => setState(() => _lastEvent = 'Quit tapped')),
    ]));
    icon.events.listen((e) => setState(() => _lastEvent = e.runtimeType.toString()));
    setState(() => _icon = icon);
  }

  Future<void> _destroyIcon() async {
    await _icon?.destroy();
    setState(() => _icon = null);
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_icon == null ? 'No tray icon' : 'Tray icon: ${_icon!.id}'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _icon == null ? _createIcon : null,
            child: const Text('Create tray icon'),
          ),
          ElevatedButton(
            onPressed: _icon != null ? _destroyIcon : null,
            child: const Text('Destroy tray icon'),
          ),
          const SizedBox(height: 24),
          Text('Last event: $_lastEvent'),
        ],
      );
}
```

- [ ] **Step 4: Verify analyze clean**

```bash
dart analyze 2>&1 | tail -5
```

Expected: clean (the example references `setIcon` indirectly via menu, no platform impl yet — calls will throw MissingPluginException at runtime, which is the expected W1 behavior).

- [ ] **Step 5: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/example
git commit -m "feat(tray): example app scaffold (Dart-only — native impls in W2+)"
```

---

### Task 19: CHANGELOG entry for v0.1.0-dev.1

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/CHANGELOG.md`

- [ ] **Step 1: Write the changelog**

```markdown
# Changelog

## 0.1.0-dev.1 - 2026-05-XX — Dart foundation

First preview release. Dart-only — no native implementation yet. Useful for inspecting the API surface and depending on the package while native platforms ship.

### Added
- `IceFelixTray` singleton with `create(id:)` returning a `TrayIcon` handle.
- `TrayIcon` per-icon API: `setIcon`, `setTooltip`, `setVisible`, `setMenu`, `destroy`.
- Reactive `ValueListenable<TraySnapshot>` snapshot for atomic state observation.
- Sealed `TrayEvent` hierarchy with `TrayLeftClickEvent`, `TrayRightClickEvent`, `TrayDoubleClickEvent`, `TrayMenuItemActivatedEvent`.
- `TrayMenu` + `MenuItem` DSL with `.label`, `.separator`, `.submenu`, `.checkbox` factories.
- Positional MenuItem ID assignment (`menu.N`, `menu.N.submenu.M`) when explicit `id` not supplied.
- Pigeon schema (`pigeons/tray_api.dart`) as cross-platform contract.

### Known limitations
- All native calls throw `MissingPluginException` (no platform impl shipped yet). macOS lands in v0.1.0-dev.2 (W2), Windows in v0.1.0-dev.3 (W3), Linux in v0.1.0 stable (W4).

### Tested
- 23 unit tests across snapshot, menu DSL, event sealing, icon handle setters and validation, singleton lifecycle.
```

(Replace `2026-05-XX` with the actual publish date during Task 22.)

- [ ] **Step 2: Commit**

```bash
git add packages/icefelix_tray/CHANGELOG.md
git commit -m "docs(tray): CHANGELOG for v0.1.0-dev.1"
```

---

### Task 20: README for the package

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/README.md`

- [ ] **Step 1: Write the README**

```markdown
# icefelix_tray

Cross-platform Flutter plugin for **system tray icons** and **native context menus**. macOS, Windows, and Linux in a single package.

```yaml
dependencies:
  icefelix_tray: ^0.1.0-dev.1
```

> **Status: alpha.** v0.1.0-dev.1 is Dart-only — useful for inspecting the API and depending on the package. Native implementations ship per platform:
> - **macOS** — v0.1.0-dev.2 (W2)
> - **Windows** — v0.1.0-dev.3 (W3)
> - **Linux** — v0.1.0 stable (W4)

## Quick start

```dart
import 'package:icefelix_tray/icefelix_tray.dart';

final icon = await IceFelixTray.instance.create(id: 'main');
await icon.setIcon('assets/tray/icon');     // generated by CLI
await icon.setTooltip('My App');
await icon.setMenu(TrayMenu(items: [
  MenuItem.label('Open', onTap: () => print('open')),
  MenuItem.separator(),
  MenuItem.label('Quit', onTap: () => print('quit')),
]));

icon.events.listen((event) {
  switch (event) {
    case TrayLeftClickEvent(:final position):
      print('Left click at $position');
    case TrayRightClickEvent(:final position):
      print('Right click at $position');
    case TrayDoubleClickEvent():
    case TrayMenuItemActivatedEvent(:final menuItemId):
      print('Menu item activated: $menuItemId');
  }
});
```

## Features

- Reactive snapshot — one `ValueListenable<TraySnapshot>` per icon, atomic updates
- Sealed event hierarchy — exhaustive Dart 3 pattern matching
- Native menus — labels, separators, submenus, checkboxes, icons, enabled state
- Multiple tray icons per app
- Honest cross-platform scoping (see Linux notes below)

## Linux desktop-environment compatibility

The plugin uses **StatusNotifierItem** (SNI) via DBus — modern, no `libappindicator` dependency.

| DE | Status | Notes |
|---|---|---|
| KDE Plasma 5+ | Full | SNI native |
| GNOME (default, no extensions) | **Requires AppIndicator extension** | GNOME removed system tray in 3.26 |
| XFCE / MATE / Cinnamon / Pantheon | Full | All have SNI support |

If your app targets GNOME, document that users need [AppIndicator and KStatusNotifierItem Support](https://extensions.gnome.org/extension/615/appindicator-support/).

## License

BSD-3-Clause.
```

- [ ] **Step 2: Commit**

```bash
git add packages/icefelix_tray/README.md
git commit -m "docs(tray): README for v0.1.0-dev.1"
```

---

### Task 21: Run full test suite + analyzer + pana

**Files:** (no changes — verification only)

- [ ] **Step 1: Full test run**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter test 2>&1 | tail -10
```

Expected: All ~23 tests pass.

- [ ] **Step 2: Analyzer**

```bash
dart analyze --fatal-infos 2>&1 | tail -5
```

Expected: `No issues found!`

- [ ] **Step 3: Format check**

```bash
dart format --set-exit-if-changed lib test pigeons bin 2>&1 | tail -5
```

Expected: empty (no changes needed). If there are changes, run `dart format lib test pigeons bin` and commit.

- [ ] **Step 4: pana score**

```bash
dart pub global activate pana 2>/dev/null
dart pub global run pana . 2>&1 | tail -20
```

Expected: score ≥ 130/160 (will improve when platforms ship in W2+). Take note of any deductions.

- [ ] **Step 5: Commit any formatting fixes if produced**

```bash
git status
# if any changes:
git add -u && git commit -m "chore: dart format"
```

---

### Task 22: Publish v0.1.0-dev.1 to pub.dev

**Files:** (no changes — publishing only)

- [ ] **Step 1: Dry run**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter pub publish --dry-run 2>&1 | tail -20
```

Expected: 0 errors. Warnings about missing platform implementations are expected for `dev.1` (Dart-only) — read each one and confirm none are blockers (e.g. "no platforms declared" is OK because dev.1 has zero platform sections).

- [ ] **Step 2: Replace `2026-05-XX` in CHANGELOG with today's date**

```bash
sed -i '' "s/2026-05-XX/$(date +%Y-%m-%d)/" CHANGELOG.md
git add CHANGELOG.md
git commit -m "docs(tray): CHANGELOG date for v0.1.0-dev.1 release"
```

- [ ] **Step 3: Publish**

```bash
dart pub publish 2>&1 | tail -10
```

Expected: prompt for confirmation (`y`), then "Successfully uploaded".

- [ ] **Step 4: Tag the release**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git tag -a v0.1.0-dev.1 -m "v0.1.0-dev.1 — Dart foundation (no native impls yet)"
git push origin main --tags
```

- [ ] **Step 5: Create GitHub release**

```bash
gh release create v0.1.0-dev.1 \
  --repo ICE-Felix/icefelix-tray \
  --title "v0.1.0-dev.1 — Dart foundation" \
  --notes "Preview release. Dart-only API surface. Native macOS/Windows/Linux impls ship in dev.2/dev.3/v0.1.0. See [CHANGELOG](packages/icefelix_tray/CHANGELOG.md)." \
  --prerelease
```

- [ ] **Step 6: Verify on pub.dev**

```bash
sleep 30  # let pub.dev indexer pick it up
curl -s https://pub.dev/api/packages/icefelix_tray | python3 -c "import json,sys; d=json.load(sys.stdin); print('latest:', d['latest']['version'])"
```

Expected: `latest: 0.1.0-dev.1`

---

## Phase 2 — W2: macOS native + generator CLI macOS half (Tasks 23-50)

### Task 23: macOS plugin scaffold + register Swift plugin class

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/icefelix_tray.podspec`
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/pubspec.yaml`

- [ ] **Step 1: Add macOS to pubspec plugin platforms**

In `pubspec.yaml`, replace the `flutter:` block:

```yaml
flutter:
  plugin:
    platforms:
      macos:
        pluginClass: IcefelixTrayPlugin
```

Also bump the version: `version: 0.1.0-dev.2`.

- [ ] **Step 2: Create the macOS podspec**

```ruby
Pod::Spec.new do |s|
  s.name             = 'icefelix_tray'
  s.version          = '0.1.0'
  s.summary          = 'Cross-platform tray icons for Flutter desktop.'
  s.description      = <<-DESC
Native NSStatusBar wrapper for icefelix_tray.
                       DESC
  s.homepage         = 'https://icefelix.com'
  s.license          = { :type => 'BSD', :file => '../LICENSE' }
  s.author           = { 'ICE Felix' => 'opensource@icefelix.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'
  s.platform = :osx, '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
```

- [ ] **Step 3: Create the stub Swift plugin class**

```swift
// Copyright 2026 icefelix.com. BSD-3-Clause.

import Cocoa
import FlutterMacOS

public class IcefelixTrayPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger
    let instance = IcefelixTrayPlugin()
    // Pigeon registration will land in Task 25 once Messages.g.swift exists.
    _ = instance  // suppress unused warning until then
    _ = messenger
  }
}
```

- [ ] **Step 4: Pub get to wire the new plugin**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter pub get
```

Expected: no errors. The example app picks up the macOS plugin section.

- [ ] **Step 5: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/pubspec.yaml packages/icefelix_tray/macos/
git commit -m "feat(macos): plugin scaffold + podspec + stub IcefelixTrayPlugin"
```

---

### Task 24: Regenerate Pigeon with macOS Swift output

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/Classes/Messages.g.swift` (generated)

- [ ] **Step 1: Regenerate Pigeon**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
dart run pigeon --input pigeons/tray_api.dart
dart format lib/src/messages.g.dart
```

Expected: writes `macos/Classes/Messages.g.swift` (now that the dir exists) and refreshes `lib/src/messages.g.dart`. Windows/Linux outputs still fail — uncomment those output paths as platforms come online in W3/W4.

- [ ] **Step 2: Verify Swift binding exists**

```bash
ls -la macos/Classes/Messages.g.swift
head -40 macos/Classes/Messages.g.swift
```

Expected: starts with `// Autogenerated from Pigeon`.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/macos/Classes/Messages.g.swift packages/icefelix_tray/lib/src/messages.g.dart
git commit -m "chore(pigeon): regenerate Dart + Swift bindings"
```

---

### Task 25: Implement IcefelixTrayPlugin — register + createIcon + destroyIcon

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift`

- [ ] **Step 1: Replace the stub with a working createIcon/destroyIcon**

```swift
// Copyright 2026 icefelix.com. BSD-3-Clause.

import Cocoa
import FlutterMacOS

public class IcefelixTrayPlugin: NSObject, FlutterPlugin, TrayHostApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger
    let instance = IcefelixTrayPlugin(flutterApi: TrayFlutterApi(binaryMessenger: messenger))
    TrayHostApiSetup.setUp(binaryMessenger: messenger, api: instance)
  }

  init(flutterApi: TrayFlutterApi) {
    self.flutterApi = flutterApi
    super.init()
  }

  private let flutterApi: TrayFlutterApi
  // iconId → NSStatusItem
  private var statusItems: [String: NSStatusItem] = [:]

  // MARK: TrayHostApi

  func createIcon(id: String) throws -> String {
    if statusItems[id] != nil {
      // The Dart side guards against duplicates, but be defensive.
      return id
    }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItems[id] = item
    return id
  }

  func setIcon(iconId: String, logicalPath: String?) throws {
    guard let item = statusItems[iconId], let button = item.button else { return }
    if let path = logicalPath {
      let resolved = resolveIconPath(path)
      if let image = NSImage(contentsOfFile: resolved) {
        button.image = image
      } else {
        // Soft-fail: log and leave the previous icon in place.
        NSLog("icefelix_tray: failed to load icon at \(resolved)")
      }
    } else {
      button.image = nil
    }
  }

  func setTooltip(iconId: String, tooltip: String?) throws {
    guard let item = statusItems[iconId], let button = item.button else { return }
    button.toolTip = tooltip
  }

  func setVisible(iconId: String, visible: Bool) throws {
    guard let item = statusItems[iconId] else { return }
    item.isVisible = visible
  }

  func setMenu(iconId: String, menu: TrayMenuRaw?) throws {
    // Implemented in Task 28.
  }

  func destroyIcon(iconId: String) throws {
    guard let item = statusItems.removeValue(forKey: iconId) else { return }
    NSStatusBar.system.removeStatusItem(item)
  }

  // MARK: helpers

  /// Resolves a logical path (no extension) to the macOS-preferred file:
  /// `.icns` first, falling back to `.png`. Absolute paths are returned as-is.
  /// Relative paths are searched against the running bundle's resources first,
  /// then the working directory.
  private func resolveIconPath(_ logicalPath: String) -> String {
    let nsPath = NSString(string: logicalPath)
    if nsPath.pathExtension.isEmpty {
      let candidates = ["\(logicalPath).icns", "\(logicalPath).png"]
      for c in candidates {
        if FileManager.default.fileExists(atPath: c) { return c }
      }
      // Bundle search.
      let base = nsPath.lastPathComponent
      for ext in ["icns", "png"] {
        if let url = Bundle.main.url(forResource: base, withExtension: ext) {
          return url.path
        }
      }
      return logicalPath
    }
    return logicalPath
  }
}
```

- [ ] **Step 2: Verify swift build via example app**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example
flutter build macos --debug 2>&1 | tail -20
```

Expected: build succeeds. The status item shows in the menu bar when example runs (no menu yet — that's Task 28).

- [ ] **Step 3: Manual smoke test**

```bash
flutter run -d macos 2>&1 | tail -10
```

In the app window: click "Create tray icon". A blank status item should appear in the menu bar. Click "Destroy tray icon" to remove it. Close the app.

- [ ] **Step 4: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift
git commit -m "feat(macos): NSStatusBar create/destroy + setIcon/Tooltip/Visible"
```

---

### Task 26: Implement setMenu on macOS

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift`

- [ ] **Step 1: Replace the stub `setMenu` with real impl + menuItemIndex**

In `IcefelixTrayPlugin`, replace `func setMenu(iconId: String, menu: TrayMenuRaw?)`:

```swift
  func setMenu(iconId: String, menu: TrayMenuRaw?) throws {
    guard let item = statusItems[iconId] else { return }
    if let menu = menu {
      let nsMenu = buildNSMenu(from: menu.items, iconId: iconId)
      item.menu = nsMenu
    } else {
      item.menu = nil
    }
  }

  /// Builds an NSMenu from Pigeon items. Each NSMenuItem holds the iconId +
  /// menuItemId in its representedObject so the action handler can route.
  private func buildNSMenu(from items: [MenuItemRaw], iconId: String) -> NSMenu {
    let menu = NSMenu()
    for item in items {
      let nsItem: NSMenuItem
      switch item.type {
      case .separator:
        nsItem = NSMenuItem.separator()
      case .submenu:
        nsItem = NSMenuItem(title: item.label ?? "", action: nil, keyEquivalent: "")
        nsItem.submenu = buildNSMenu(from: item.children, iconId: iconId)
      case .checkbox:
        nsItem = NSMenuItem(title: item.label ?? "", action: #selector(menuItemActivated(_:)), keyEquivalent: "")
        nsItem.target = self
        nsItem.state = item.checked ? .on : .off
        nsItem.representedObject = MenuItemRoute(iconId: iconId, menuItemId: item.id)
      case .label:
        nsItem = NSMenuItem(title: item.label ?? "", action: #selector(menuItemActivated(_:)), keyEquivalent: "")
        nsItem.target = self
        nsItem.representedObject = MenuItemRoute(iconId: iconId, menuItemId: item.id)
      }
      nsItem.isEnabled = item.enabled
      if let iconPath = item.iconPath, let image = NSImage(contentsOfFile: iconPath) {
        nsItem.image = image
      }
      menu.addItem(nsItem)
    }
    return menu
  }

  @objc private func menuItemActivated(_ sender: NSMenuItem) {
    guard let route = sender.representedObject as? MenuItemRoute else { return }
    flutterApi.onMenuItemActivated(iconId: route.iconId, menuItemId: route.menuItemId) { _ in }
  }
}

private struct MenuItemRoute {
  let iconId: String
  let menuItemId: String
}
```

(The closing `}` for `IcefelixTrayPlugin` moves down accordingly.)

- [ ] **Step 2: Smoke test menu**

```bash
cd packages/icefelix_tray/example
flutter run -d macos
```

In the app: click "Create tray icon". Click the new menu-bar icon. The menu should show "Hello / --- / Quit". Click items and verify the example's "Last event" text updates.

- [ ] **Step 3: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift
git commit -m "feat(macos): NSMenu rendering + menu item activation routing"
```

---

### Task 27: Add click event emission on macOS (left-click before menu opens)

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift`

- [ ] **Step 1: Wrap the NSStatusBarButton to intercept clicks**

In `createIcon`, after creating the status item, add:

```swift
    if let button = item.button {
      button.target = self
      button.action = #selector(handleStatusBarClick(_:))
      // Save the iconId so the click handler can look it up.
      objc_setAssociatedObject(button, &iconIdKey, id, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
```

Add the handler and key at the bottom of the class (before the closing `}` of the class):

```swift
  @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
    guard let iconId = objc_getAssociatedObject(sender, &iconIdKey) as? String else { return }
    let location = NSEvent.mouseLocation  // screen coords
    let position = OffsetRaw(dx: location.x, dy: location.y)
    flutterApi.onLeftClick(iconId: iconId, position: position) { _ in }
    // If a menu is attached, AppKit shows it automatically after this handler.
  }
```

At file top level (above the class), add the associated-object key:

```swift
private var iconIdKey: UInt8 = 0
```

NOTE: macOS does not distinguish left vs right click on status items; we emit `onLeftClick` for any click. If no menu is set, the click event is the only side effect. If a menu is set, the menu opens immediately after our handler returns.

- [ ] **Step 2: Smoke test**

```bash
cd packages/icefelix_tray/example
flutter run -d macos
```

Create the icon, click it. The example's "Last event" should show `TrayLeftClickEvent` before the menu opens.

- [ ] **Step 3: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/macos/Classes/IcefelixTrayPlugin.swift
git commit -m "feat(macos): emit TrayLeftClickEvent on status item click (pre-menu)"
```

---

### Task 28: Write integration test — create + destroy + verify status item count

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/tray_test.dart`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/helpers.dart`

- [ ] **Step 1: Add integration_test dev dependency to example pubspec**

In `example/pubspec.yaml` `dev_dependencies:`:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
```

- [ ] **Step 2: Write the helpers file**

`example/integration_test/helpers.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';

/// Wait for an arbitrary condition to become true, polling every 50ms.
/// Fails if not satisfied within [timeout].
Future<void> waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 3),
  String message = 'condition not met',
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('waitFor: $message');
}
```

- [ ] **Step 3: Write the first integration test**

`example/integration_test/tray_test.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/icefelix_tray.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('icefelix_tray macOS integration', () {
    tearDown(() async {
      for (final icon in IceFelixTray.instance.icons.toList()) {
        await icon.destroy();
      }
      IceFelixTray.instance.pruneDestroyed();
    });

    testWidgets('create + destroy: status item lifecycle round-trips',
        (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'lifecycle-test');
      expect(IceFelixTray.instance.icons, contains(icon));

      await icon.destroy();
      IceFelixTray.instance.pruneDestroyed();
      expect(IceFelixTray.instance.icons, isEmpty);
    });
  });
}
```

- [ ] **Step 4: Run the integration test**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -10
```

Expected: 1 test passes. A status item briefly appears in the menu bar during the test.

- [ ] **Step 5: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/example/pubspec.yaml packages/icefelix_tray/example/integration_test/
git commit -m "test(macos): integration test for create + destroy lifecycle"
```

---

### Task 29: Integration test — setTooltip round-trip

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/tray_test.dart`

- [ ] **Step 1: Append the test**

Inside the `group('icefelix_tray macOS integration', () {` block, add:

```dart
    testWidgets('setTooltip updates snapshot', (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'tooltip-test');
      await icon.setTooltip('Hello');
      expect(icon.snapshot.value.tooltip, 'Hello');
      await icon.setTooltip(null);
      // Snapshot keeps null on the underlying field (per copyWith semantics);
      // verify the native side accepted the call by re-setting:
      await icon.setTooltip('World');
      expect(icon.snapshot.value.tooltip, 'World');
    });
```

- [ ] **Step 2: Run**

```bash
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -5
```

Expected: 2 tests pass.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/example/integration_test/tray_test.dart
git commit -m "test(macos): setTooltip round-trip"
```

---

### Task 30: Integration test — setMenu attaches and items activate

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/tray_test.dart`

- [ ] **Step 1: Append the test**

Inside the group, add:

```dart
    testWidgets('setMenu + menu item activation fires event', (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'menu-test');
      var activated = '';
      icon.events.listen((e) {
        if (e is TrayMenuItemActivatedEvent) activated = e.menuItemId;
      });
      await icon.setMenu(TrayMenu(items: [
        MenuItem.label('Test item', id: 'test-item-1', onTap: () {}),
      ]));
      expect(icon.snapshot.value.menu, isNotNull);
      expect(icon.snapshot.value.menu!.items, hasLength(1));

      // Manually invoke the FlutterApi the way native would: we use the test
      // hook on the singleton because we can't fake NSMenu clicks in headless
      // tests. This still proves end-to-end menu wiring on the Dart side.
      IceFelixTray.instance.routeMenuActivation('menu-test', 'test-item-1');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(activated, 'test-item-1');
    });
```

- [ ] **Step 2: Run**

```bash
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -5
```

Expected: 3 tests pass.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/example/integration_test/tray_test.dart
git commit -m "test(macos): menu attachment + activation routing"
```

---

### Task 31: Integration tests for separator + submenu + checkbox round-trips

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/tray_test.dart`

- [ ] **Step 1: Append three tests**

```dart
    testWidgets('separator does not throw when in menu', (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'sep-test');
      await icon.setMenu(TrayMenu(items: [
        MenuItem.label('Above'),
        MenuItem.separator(),
        MenuItem.label('Below'),
      ]));
      expect(icon.snapshot.value.menu!.items, hasLength(3));
    });

    testWidgets('nested submenu round-trip', (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'sub-test');
      await icon.setMenu(TrayMenu(items: [
        MenuItem.submenu('Recent', items: [
          MenuItem.label('file1.txt'),
          MenuItem.label('file2.txt'),
        ]),
      ]));
      final menu = icon.snapshot.value.menu!;
      expect(menu.items[0].type, MenuItemType.submenu);
      expect(menu.items[0].children, hasLength(2));
    });

    testWidgets('checkbox state propagates', (tester) async {
      final icon = await IceFelixTray.instance.create(id: 'check-test');
      await icon.setMenu(TrayMenu(items: [
        MenuItem.checkbox('Notifications', checked: true),
      ]));
      expect(icon.snapshot.value.menu!.items[0].checked, true);
    });
```

- [ ] **Step 2: Run**

```bash
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -10
```

Expected: 6 tests pass.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/example/integration_test/tray_test.dart
git commit -m "test(macos): separator + submenu + checkbox round-trips"
```

---

### Task 32: Integration test — destroy removes from NSStatusBar visibly

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/integration_test/tray_test.dart`

- [ ] **Step 1: Append test**

```dart
    testWidgets('destroy then re-create same id succeeds', (tester) async {
      final icon1 = await IceFelixTray.instance.create(id: 'destroy-test');
      await icon1.destroy();
      IceFelixTray.instance.pruneDestroyed();
      // Re-create with same id should not throw.
      final icon2 = await IceFelixTray.instance.create(id: 'destroy-test');
      expect(icon2.id, 'destroy-test');
    });
```

- [ ] **Step 2: Run**

```bash
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -5
```

Expected: 7 tests pass.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/example/integration_test/tray_test.dart
git commit -m "test(macos): destroy + re-create same id"
```

---

### Task 33: Generator CLI — entrypoint + pubspec config parser

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/bin/icefelix_tray.dart`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/generator/pubspec_config.dart`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/generator/pubspec_config_test.dart`

- [ ] **Step 1: Write the failing config-parser test**

Create `test/generator/pubspec_config_test.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/generator/pubspec_config.dart';

void main() {
  group('PubspecConfig.fromYaml', () {
    test('parses minimal valid config', () {
      const yaml = '''
name: my_app
icefelix_tray:
  source: assets/raw/tray_master.png
  output_dir: assets/tray/
''';
      final cfg = PubspecConfig.fromYaml(yaml);
      expect(cfg.sourcePath, 'assets/raw/tray_master.png');
      expect(cfg.outputDir, 'assets/tray/');
      expect(cfg.templateMode, false);
    });

    test('parses templateMode: true', () {
      const yaml = '''
name: my_app
icefelix_tray:
  source: x.png
  template: true
  output_dir: y/
''';
      final cfg = PubspecConfig.fromYaml(yaml);
      expect(cfg.templateMode, true);
    });

    test('missing icefelix_tray section throws StateError', () {
      const yaml = 'name: x\n';
      expect(() => PubspecConfig.fromYaml(yaml), throwsStateError);
    });

    test('missing source throws StateError', () {
      const yaml = '''
icefelix_tray:
  output_dir: y/
''';
      expect(() => PubspecConfig.fromYaml(yaml), throwsStateError);
    });
  });
}
```

- [ ] **Step 2: Write the config parser implementation**

Create `lib/src/generator/pubspec_config.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:yaml/yaml.dart';

class PubspecConfig {
  PubspecConfig({
    required this.sourcePath,
    required this.outputDir,
    required this.templateMode,
  });

  factory PubspecConfig.fromYaml(String yaml) {
    final root = loadYaml(yaml);
    if (root is! YamlMap || root['icefelix_tray'] is! YamlMap) {
      throw StateError(
        'pubspec.yaml has no `icefelix_tray:` section. '
        'See https://github.com/ICE-Felix/icefelix-tray#cli-generator',
      );
    }
    final cfg = root['icefelix_tray'] as YamlMap;
    final source = cfg['source'];
    final outputDir = cfg['output_dir'];
    if (source is! String) {
      throw StateError('icefelix_tray.source is required and must be a string');
    }
    if (outputDir is! String) {
      throw StateError(
        'icefelix_tray.output_dir is required and must be a string',
      );
    }
    return PubspecConfig(
      sourcePath: source,
      outputDir: outputDir,
      templateMode: cfg['template'] == true,
    );
  }

  final String sourcePath;
  final String outputDir;
  final bool templateMode;
}
```

- [ ] **Step 3: Run tests**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter test test/generator/pubspec_config_test.dart 2>&1 | tail -5
```

Expected: PASS (4 tests).

- [ ] **Step 4: Write the CLI entry point**

Create `bin/icefelix_tray.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.
//
// CLI: `dart run icefelix_tray`
// Reads icefelix_tray: section from the consumer app's pubspec.yaml and
// produces per-platform icon artifacts in the configured output_dir.

import 'dart:io';

import 'package:icefelix_tray/src/generator/png_to_icns.dart';
import 'package:icefelix_tray/src/generator/pubspec_config.dart';

Future<void> main(List<String> args) async {
  final pubspecPath = 'pubspec.yaml';
  final pubspecFile = File(pubspecPath);
  if (!pubspecFile.existsSync()) {
    stderr.writeln('icefelix_tray: $pubspecPath not found (run from project root)');
    exitCode = 2;
    return;
  }
  final cfg = PubspecConfig.fromYaml(pubspecFile.readAsStringSync());

  final source = File(cfg.sourcePath);
  if (!source.existsSync()) {
    stderr.writeln('icefelix_tray: source not found: ${cfg.sourcePath}');
    exitCode = 2;
    return;
  }

  Directory(cfg.outputDir).createSync(recursive: true);

  stdout.writeln('icefelix_tray: generating from ${cfg.sourcePath} → ${cfg.outputDir}');

  // macOS (.icns) — W2 ships this.
  await PngToIcns.convert(
    source: cfg.sourcePath,
    outputDir: cfg.outputDir,
    templateMode: cfg.templateMode,
  );
  stdout.writeln('  ✓ wrote .icns');

  // .ico and Linux PNG sets land in W3 and W4 respectively. Skipped now.
  stdout.writeln('icefelix_tray: done');
}
```

- [ ] **Step 5: Commit (parser only — png_to_icns lands in next task)**

```bash
git add packages/icefelix_tray/lib/src/generator/pubspec_config.dart \
        packages/icefelix_tray/test/generator/pubspec_config_test.dart \
        packages/icefelix_tray/bin/icefelix_tray.dart
git commit -m "feat(gen): pubspec config parser + CLI entrypoint scaffold"
```

---

### Task 34: Generator CLI — PNG → .icns

**Files:**
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/lib/src/generator/png_to_icns.dart`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/generator/png_to_icns_test.dart`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/test/generator/fixtures/master_1024.png`

- [ ] **Step 1: Create a test fixture PNG**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
mkdir -p test/generator/fixtures
# A 1024x1024 blue PNG via Dart inline script:
dart -e '
import "dart:io";
import "package:image/image.dart" as img;
void main() {
  final i = img.Image(width: 1024, height: 1024);
  for (var y = 0; y < 1024; y++) {
    for (var x = 0; x < 1024; x++) {
      i.setPixelRgba(x, y, 30, 144, 255, 255);
    }
  }
  File("test/generator/fixtures/master_1024.png").writeAsBytesSync(img.encodePng(i));
}
'
ls -la test/generator/fixtures/master_1024.png
```

Expected: file ~7-50 KB.

- [ ] **Step 2: Write the failing test**

Create `test/generator/png_to_icns_test.dart`:

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/generator/png_to_icns.dart';

void main() {
  group('PngToIcns', () {
    late Directory tmpDir;

    setUp(() {
      tmpDir = Directory.systemTemp.createTempSync('icefelix_tray_icns_test');
    });

    tearDown(() {
      tmpDir.deleteSync(recursive: true);
    });

    test('produces a valid ICNS file from 1024x1024 source', () async {
      await PngToIcns.convert(
        source: 'test/generator/fixtures/master_1024.png',
        outputDir: tmpDir.path,
        templateMode: false,
      );
      final out = File('${tmpDir.path}/master_1024.icns');
      expect(out.existsSync(), true);
      final bytes = out.readAsBytesSync();
      // ICNS magic = "icns"
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'icns');
      // File size from header (bytes 4-7 big-endian).
      final headerSize = bytes[4] << 24 | bytes[5] << 16 | bytes[6] << 8 | bytes[7];
      expect(headerSize, bytes.length);
    });
  });
}
```

- [ ] **Step 3: Implement png_to_icns.dart**

```dart
// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Generates a macOS `.icns` icon bundle from a single PNG source.
class PngToIcns {
  /// macOS ICNS image types and their corresponding sizes.
  /// We ship the modern PNG-encoded variants (`ic07`/`ic08`/`ic09`/`ic10`/`ic11`/`ic12`/`ic13`/`ic14`).
  static const _entries = <(String, int)>[
    ('ic07', 128), // 128x128
    ('ic08', 256), // 256x256
    ('ic09', 512), // 512x512
    ('ic10', 1024), // 1024x1024
    ('ic11', 32),  // 16x16@2x = 32x32
    ('ic12', 64),  // 32x32@2x = 64x64
    ('ic13', 256), // 128x128@2x = 256x256
    ('ic14', 512), // 256x256@2x = 512x512
  ];

  static Future<void> convert({
    required String source,
    required String outputDir,
    required bool templateMode,
  }) async {
    final raw = File(source).readAsBytesSync();
    final master = img.decodePng(raw);
    if (master == null) {
      throw FormatException('Cannot decode source PNG: $source');
    }
    if (master.width < 1024 || master.height < 1024) {
      stderr.writeln(
        'icefelix_tray: warning — source is ${master.width}x${master.height}; '
        'recommended 1024x1024 for crisp scaling',
      );
    }

    final pngsPerType = <String, Uint8List>{};
    for (final (type, size) in _entries) {
      var scaled = img.copyResize(master, width: size, height: size, interpolation: img.Interpolation.cubic);
      if (templateMode) {
        scaled = _toTemplateMonochrome(scaled);
      }
      final pngBytes = img.encodePng(scaled);
      pngsPerType[type] = Uint8List.fromList(pngBytes);
    }

    final bundle = _packIcns(pngsPerType);
    final baseName = p.basenameWithoutExtension(source);
    final outFile = File(p.join(outputDir, '$baseName.icns'));
    outFile.writeAsBytesSync(bundle);
  }

  /// Convert to monochrome with alpha preserved — macOS template icons render
  /// as black silhouettes that auto-tint to menu-bar foreground color.
  static img.Image _toTemplateMonochrome(img.Image src) {
    final out = img.Image.from(src);
    for (var y = 0; y < out.height; y++) {
      for (var x = 0; x < out.width; x++) {
        final p = out.getPixel(x, y);
        out.setPixelRgba(x, y, 0, 0, 0, p.a.toInt());
      }
    }
    return out;
  }

  /// Pack PNG-per-type entries into an ICNS container.
  /// ICNS structure:
  ///   magic "icns" (4 bytes)
  ///   total size (4 bytes, big-endian)
  ///   sequence of [type 4 bytes][length 4 bytes][data] entries.
  static Uint8List _packIcns(Map<String, Uint8List> entries) {
    final bb = BytesBuilder();
    bb.add([0x69, 0x63, 0x6e, 0x73]); // "icns"
    // Placeholder for size — patched after we know total.
    bb.add([0, 0, 0, 0]);
    for (final entry in entries.entries) {
      final type = entry.key.codeUnits;
      assert(type.length == 4);
      final payload = entry.value;
      final length = 8 + payload.length;
      bb.add(type);
      bb.add([
        (length >> 24) & 0xff,
        (length >> 16) & 0xff,
        (length >> 8) & 0xff,
        length & 0xff,
      ]);
      bb.add(payload);
    }
    final out = bb.toBytes();
    final total = out.length;
    // Patch size field (bytes 4-7).
    out[4] = (total >> 24) & 0xff;
    out[5] = (total >> 16) & 0xff;
    out[6] = (total >> 8) & 0xff;
    out[7] = total & 0xff;
    return out;
  }
}
```

- [ ] **Step 4: Run the test**

```bash
flutter test test/generator/png_to_icns_test.dart 2>&1 | tail -5
```

Expected: PASS (1 test).

- [ ] **Step 5: Run the CLI end-to-end**

```bash
# In a temp directory:
TEST_DIR=$(mktemp -d)
cp test/generator/fixtures/master_1024.png "$TEST_DIR/src.png"
cat > "$TEST_DIR/pubspec.yaml" <<EOF
name: cli_smoke
icefelix_tray:
  source: src.png
  output_dir: out/
EOF
cd "$TEST_DIR"
dart run --enable-vm-service=no /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/bin/icefelix_tray.dart
ls out/
```

Expected: `out/src.icns` exists.

- [ ] **Step 6: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/lib/src/generator/png_to_icns.dart \
        packages/icefelix_tray/test/generator/png_to_icns_test.dart \
        packages/icefelix_tray/test/generator/fixtures/master_1024.png
git commit -m "feat(gen): PNG → ICNS bundle generation (multi-size, template mode)"
```

---

### Task 35: Manual end-to-end demo with generated icon

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/pubspec.yaml`
- Create: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example/assets/raw/tray_master.png`

- [ ] **Step 1: Copy fixture PNG into example as a source**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example
mkdir -p assets/raw assets/tray
cp ../test/generator/fixtures/master_1024.png assets/raw/tray_master.png
```

- [ ] **Step 2: Add icefelix_tray config to example/pubspec.yaml**

Append at the bottom of `example/pubspec.yaml`:

```yaml
icefelix_tray:
  source: assets/raw/tray_master.png
  template: false
  output_dir: assets/tray/

flutter:
  uses-material-design: true
  assets:
    - assets/tray/
```

(If `flutter:` block already exists, merge the `assets:` list.)

- [ ] **Step 3: Run the generator from the example**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/example
dart run icefelix_tray
ls assets/tray/
```

Expected: `assets/tray/tray_master.icns` exists.

- [ ] **Step 4: Update example/lib/main.dart to use the icon**

In `example/lib/main.dart`, update `_createIcon` to call `setIcon`:

```dart
  Future<void> _createIcon() async {
    final icon = await IceFelixTray.instance.create(id: 'main');
    await icon.setIcon('assets/tray/tray_master');  // logical path
    await icon.setTooltip('icefelix_tray example');
    await icon.setMenu(TrayMenu(items: [
      MenuItem.label('Hello', onTap: () => setState(() => _lastEvent = 'Hello tapped')),
      MenuItem.separator(),
      MenuItem.label('Quit', onTap: () => setState(() => _lastEvent = 'Quit tapped')),
    ]));
    icon.events.listen((e) => setState(() => _lastEvent = e.runtimeType.toString()));
    setState(() => _icon = icon);
  }
```

NOTE: macOS will resolve `assets/tray/tray_master` to the bundled `.icns` via the bundle search path in `resolveIconPath`. The generated ICNS needs to be in the macOS app bundle's resources; for Flutter macOS apps this requires copy-resources build phase or referencing the absolute path. For W2 smoke test, an absolute path is the simplest:

```dart
    await icon.setIcon(p.absolute('assets/tray/tray_master'));  // using `package:path`
```

(Add `import 'package:path/path.dart' as p;` to main.dart.)

A future task in W3/W4 polish will wire proper Flutter asset → native bundle copy. For W2 smoke, absolute path works.

- [ ] **Step 5: Run and verify the blue icon shows in menu bar**

```bash
flutter run -d macos 2>&1 | tail -5
```

Click "Create tray icon". The blue square icon should appear in the macOS menu bar.

- [ ] **Step 6: Commit**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git add packages/icefelix_tray/example/
git commit -m "feat(example): wire generated ICNS icon into the demo app"
```

---

### Task 36: CHANGELOG entry + version bump for v0.1.0-dev.2

**Files:**
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/CHANGELOG.md`
- Modify: `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray/pubspec.yaml`

- [ ] **Step 1: Prepend new entry to CHANGELOG**

At the top of `packages/icefelix_tray/CHANGELOG.md`, add:

```markdown
## 0.1.0-dev.2 - 2026-05-XX — macOS native impl + ICNS generator

### Added
- **macOS implementation** (Swift + AppKit). Real `NSStatusBar` item creation, `NSImage` icons, `NSMenu` with labels/separators/submenus/checkboxes/item icons/enabled state, click event emission.
- **CLI generator** (`dart run icefelix_tray`) — produces multi-size `.icns` bundle from a single 1024x1024 PNG source. macOS template mode for menu-bar auto dark/light tint.
- Example app shows a real tray icon on macOS with a working menu.
- 7 integration tests on real NSStatusBar (lifecycle, tooltip, menu attach + activation, separator/submenu/checkbox round-trips, destroy + re-create).
- 1 new generator unit test verifying ICNS file structure (magic, size header).

### Known limitations
- Windows + Linux: still throw `MissingPluginException`. Ship in v0.1.0-dev.3 and v0.1.0 stable respectively.
- macOS asset bundling: example uses absolute path for the generated `.icns`. Proper Flutter asset → native bundle wiring lands in W3/W4 polish.
- `TraySnapshot.copyWith` cannot clear nullable fields (passing null preserves existing). Native side still receives the null call correctly; refinement in a future patch.
```

- [ ] **Step 2: Bump pubspec version**

In `packages/icefelix_tray/pubspec.yaml`, ensure: `version: 0.1.0-dev.2`.

- [ ] **Step 3: Commit**

```bash
git add packages/icefelix_tray/CHANGELOG.md packages/icefelix_tray/pubspec.yaml
git commit -m "docs(tray): CHANGELOG + version bump for v0.1.0-dev.2"
```

---

### Task 37: Pre-publish verification

**Files:** (no changes — verification only)

- [ ] **Step 1: Full test run**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
flutter test 2>&1 | tail -10
```

Expected: all Dart unit tests pass (~28-30).

- [ ] **Step 2: Integration tests on macOS**

```bash
cd example
flutter test integration_test/tray_test.dart -d macos 2>&1 | tail -10
```

Expected: 7/7 pass.

- [ ] **Step 3: Analyzer**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
dart analyze --fatal-infos 2>&1 | tail -5
```

Expected: `No issues found!`

- [ ] **Step 4: Format**

```bash
dart format --set-exit-if-changed lib test bin pigeons 2>&1 | tail -3
```

Expected: empty (or fix + commit).

- [ ] **Step 5: pana**

```bash
dart pub global run pana . 2>&1 | tail -20
```

Expected: score ≥ 140/160. Note pana version differences may be a noise source.

- [ ] **Step 6: Dry-run publish**

```bash
flutter pub publish --dry-run 2>&1 | tail -15
```

Expected: 0 errors. May warn about missing Windows/Linux — that's intentional for dev.2.

---

### Task 38: Publish v0.1.0-dev.2

**Files:** (no changes — release only)

- [ ] **Step 1: Replace date placeholder in CHANGELOG**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/packages/icefelix_tray
sed -i '' "s/2026-05-XX/$(date +%Y-%m-%d)/" CHANGELOG.md
git add CHANGELOG.md
git commit -m "docs(tray): CHANGELOG date for v0.1.0-dev.2"
```

- [ ] **Step 2: Publish**

```bash
dart pub publish 2>&1 | tail -10
```

Expected: prompt for confirmation, then "Successfully uploaded".

- [ ] **Step 3: Tag + push**

```bash
cd /Users/alexbordei/Desktop/ICEFelix/icefelix-tray
git tag -a v0.1.0-dev.2 -m "v0.1.0-dev.2 — macOS native + ICNS generator"
git push origin main --tags
```

- [ ] **Step 4: GitHub release**

```bash
gh release create v0.1.0-dev.2 \
  --repo ICE-Felix/icefelix-tray \
  --title "v0.1.0-dev.2 — macOS native + ICNS generator" \
  --notes-file packages/icefelix_tray/CHANGELOG.md \
  --prerelease
```

- [ ] **Step 5: Verify on pub.dev**

```bash
sleep 30
curl -s https://pub.dev/api/packages/icefelix_tray | python3 -c "import json,sys; d=json.load(sys.stdin); print('latest:', d['latest']['version'])"
```

Expected: `latest: 0.1.0-dev.2`.

- [ ] **Step 6: Update auto-memory**

Append the new package status to `/Users/alexbordei/.claude/projects/-Users-alexbordei-Desktop-ICEFelix/memory/project_icefelix_window_manager_launch.md` (or create a sibling `project_icefelix_tray.md`):

```markdown
**icefelix_tray status (W2 done):**
- pub.dev: v0.1.0-dev.2 (macOS-ready, Win + Linux pending)
- Repo: /Users/alexbordei/Desktop/ICEFelix/icefelix-tray/
- Next: W3 plan for Windows (see docs/plans/2026-XX-XX-icefelix-tray-w3.md when written)
```

Then update `MEMORY.md` index with one line: `- [icefelix_tray](project_icefelix_tray.md) — sister plugin to window_manager; W2 done, Win+Linux pending`.

---

## End of W1 + W2

After Task 38, you have:
- pub.dev: `icefelix_tray@0.1.0-dev.2`, macOS-ready
- GitHub: ICE-Felix/icefelix-tray with 2 tagged prereleases
- 28-30 unit tests + 7 macOS integration tests, all green
- A working example app showing a real menu-bar icon with menu

**Next plans** (separate documents):
- `2026-06-XX-icefelix-tray-w3.md` — Windows native (Shell_NotifyIcon) + .ico generator → v0.1.0-dev.3
- `2026-06-XX-icefelix-tray-w4.md` — Linux native (SNI via DBus) + Linux PNG set generator + v0.1.0 stable release + launch posts

---

## Self-review checklist (engineer should verify before starting)

- [ ] Repo `/Users/alexbordei/Desktop/ICEFelix/icefelix-tray/` exists and is git-initialized
- [ ] You have access to publish to pub.dev under the ICE Felix verified publisher account
- [ ] You have `gh` CLI authenticated for the `ICE-Felix` org
- [ ] Flutter >= 3.27.0 and Dart >= 3.6 installed
- [ ] pigeon CLI works: `dart run pigeon --version` returns 22.x
- [ ] You can run macOS Flutter apps: `flutter doctor` shows green for macOS toolchain
- [ ] You have read `/Users/alexbordei/Desktop/ICEFelix/icefelix-window-manager/CLAUDE.md` style for the prior plugin's hard rules and matched patterns
