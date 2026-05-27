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
