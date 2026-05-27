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
    // swiftOut + cppOut + gobjectOut paths will be uncommented in W2/W3/W4
    // once their respective directories exist.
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
