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
