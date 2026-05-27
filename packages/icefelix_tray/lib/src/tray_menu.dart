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
class TrayMenu {
  TrayMenu({required List<MenuItem> items}) : items = List.unmodifiable(items);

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
