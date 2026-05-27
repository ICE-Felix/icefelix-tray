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
