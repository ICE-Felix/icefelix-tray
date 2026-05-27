// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'messages.g.dart';
import 'tray_event.dart';
import 'tray_menu.dart';
import 'tray_snapshot.dart';

/// A handle to a single tray icon. Obtained via `IceFelixTray.instance.create()`.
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
    _snapshot.value = _snapshot.value.copyWithExplicit(
      iconPath: logicalPath,
      clearIcon: logicalPath == null,
    );
  }

  Future<void> setTooltip(String? tooltip) async {
    _throwIfDestroyed();
    await _host.setTooltip(id, tooltip);
    _snapshot.value = _snapshot.value.copyWithExplicit(
      tooltip: tooltip,
      clearTooltip: tooltip == null,
    );
  }

  Future<void> setVisible(bool visible) async {
    _throwIfDestroyed();
    await _host.setVisible(id, visible);
    _snapshot.value = _snapshot.value.copyWithExplicit(visible: visible);
  }

  Future<void> setMenu(TrayMenu? menu) async {
    _throwIfDestroyed();
    _menuItemIndex.clear();
    if (menu != null) {
      menu.assignPositionalIds();
      _indexMenuItems(menu.items);
    }
    await _host.setMenu(id, _toRaw(menu));
    _snapshot.value = _snapshot.value.copyWithExplicit(
      menu: menu,
      clearMenu: menu == null,
    );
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
  @internal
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

  @internal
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
    final ext = p.extension(logicalPath).toLowerCase();
    if (ext.isEmpty) return; // logical path — defer existence check to native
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

  // ============ tree → flat wire format conversion ============

  TrayMenuRaw? _toRaw(TrayMenu? menu) {
    if (menu == null) return null;
    final allItems = <MenuItemRaw>[];
    final rootIds = <String>[];
    for (final item in menu.items) {
      rootIds.add(item.id!);
      _flattenInto(item, allItems);
    }
    return TrayMenuRaw(allItems: allItems, rootIds: rootIds);
  }

  void _flattenInto(MenuItem item, List<MenuItemRaw> out) {
    final typeRaw = switch (item.type) {
      MenuItemType.label => MenuItemTypeRaw.label,
      MenuItemType.separator => MenuItemTypeRaw.separator,
      MenuItemType.submenu => MenuItemTypeRaw.submenu,
      MenuItemType.checkbox => MenuItemTypeRaw.checkbox,
    };
    final childrenIds = item.children.map((c) => c.id!).toList();
    out.add(MenuItemRaw(
      id: item.id!,
      type: typeRaw,
      label: item.label,
      iconPath: item.iconPath,
      enabled: item.enabled,
      checked: item.checked,
      childrenIds: childrenIds,
    ));
    for (final child in item.children) {
      _flattenInto(child, out);
    }
  }
}

/// Internal extension supporting explicit-null clearing of nullable fields
/// (regular copyWith semantics can't distinguish "leave alone" from "set null").
extension TraySnapshotCopyExplicit on TraySnapshot {
  TraySnapshot copyWithExplicit({
    String? iconPath,
    String? tooltip,
    TrayMenu? menu,
    bool? visible,
    bool clearIcon = false,
    bool clearTooltip = false,
    bool clearMenu = false,
  }) =>
      TraySnapshot(
        iconPath: clearIcon ? null : (iconPath ?? this.iconPath),
        tooltip: clearTooltip ? null : (tooltip ?? this.tooltip),
        menu: clearMenu ? null : (menu ?? this.menu),
        visible: visible ?? this.visible,
      );
}
