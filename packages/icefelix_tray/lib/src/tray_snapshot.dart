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
