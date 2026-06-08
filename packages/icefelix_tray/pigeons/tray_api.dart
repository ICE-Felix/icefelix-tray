// Copyright 2026 icefelix.com. BSD-3-Clause.
//
// Pigeon schema for icefelix_tray. Generated bindings (each week adds its own):
// - W1: lib/src/messages.g.dart       (Dart bindings)
// - W2: macos/icefelix_tray/Sources/icefelix_tray/Messages.g.swift (Swift bindings — added W2)
// - W3: windows/messages.g.{h,cpp}    (added W3)
// - W4: linux/messages.g.{h,cc}       (added W4)
//
// Naming: wire-level types use `Raw` suffix to distinguish from public Dart
// domain types (TraySnapshot, TrayMenu, MenuItem).
//
// Note: MenuItem tree is wire-encoded as a FLAT list with childrenIds string
// references instead of nested MenuItemRaw fields. This is to avoid a
// pigeon code-generator bug with self-referential types. The Dart and native
// sides both reconstruct the tree using `id` lookups.

import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartOptions: DartOptions(),
    swiftOut: 'macos/icefelix_tray/Sources/icefelix_tray/Messages.g.swift',
    swiftOptions: SwiftOptions(),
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

/// A single menu item on the wire. Children of a submenu are referenced
/// by string IDs into the same `allItems` list (avoids self-recursive types).
class MenuItemRaw {
  MenuItemRaw({
    required this.id,
    required this.type,
    this.label,
    this.iconPath,
    required this.enabled,
    required this.checked,
    required this.childrenIds,
  });
  String id;
  MenuItemTypeRaw type;
  // Null for separators.
  String? label;
  // Null = no icon.
  String? iconPath;
  bool enabled;
  // Only meaningful when type == checkbox.
  bool checked;
  // IDs of children (only non-empty when type == submenu).
  List<String> childrenIds;
}

class TrayMenuRaw {
  TrayMenuRaw({required this.allItems, required this.rootIds});

  /// Flat list of every item in the menu tree (including nested ones).
  List<MenuItemRaw> allItems;

  /// Ordered top-level item IDs (root of the menu tree).
  List<String> rootIds;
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
  /// Returns assigned platform-side icon ID (echoes the Dart `id`).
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
  void onLeftClick(String iconId, OffsetRaw position);
  void onRightClick(String iconId, OffsetRaw position);
  void onDoubleClick(String iconId, OffsetRaw position);
  void onMenuItemActivated(String iconId, String menuItemId);
}
