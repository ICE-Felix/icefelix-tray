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
