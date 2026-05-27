// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/messages.g.dart';
import 'package:icefelix_tray/src/tray_event.dart';
import 'package:icefelix_tray/src/tray_icon.dart';
import 'package:icefelix_tray/src/tray_menu.dart';
import 'package:icefelix_tray/src/tray_snapshot.dart';
import 'package:mocktail/mocktail.dart';

import 'mocks/mock_tray_host_api.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(TrayMenuRaw(allItems: [], rootIds: []));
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

  group('TrayIcon — menu activation routing', () {
    late MockTrayHostApi host;
    late TrayIcon icon;

    setUp(() {
      host = MockTrayHostApi();
      when(() => host.setMenu(any(), any())).thenAnswer((_) async {});
      icon = TrayIcon.forTesting(id: 'main', hostApi: host);
    });

    test('activation calls onTap and emits event exactly once each', () async {
      var onTapCount = 0;
      final events = <TrayMenuItemActivatedEvent>[];
      icon.events.listen((e) {
        if (e is TrayMenuItemActivatedEvent) events.add(e);
      });
      await icon.setMenu(TrayMenu(items: [
        MenuItem.label('Open', id: 'open-cmd', onTap: () => onTapCount++),
      ]));
      icon.handleMenuItemActivated('open-cmd');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(onTapCount, 1);
      expect(events, hasLength(1));
      expect(events.first.menuItemId, 'open-cmd');
    });

    test('flattens nested submenus into allItems + rootIds for wire', () async {
      await icon.setMenu(TrayMenu(items: [
        MenuItem.label('Open', id: 'open-cmd'),
        MenuItem.submenu('Recent', id: 'recent', items: [
          MenuItem.label('file1', id: 'f1'),
          MenuItem.label('file2', id: 'f2'),
        ]),
      ]));
      final captured = verify(() => host.setMenu('main', captureAny()))
          .captured
          .last as TrayMenuRaw;
      expect(captured.rootIds, ['open-cmd', 'recent']);
      expect(captured.allItems.map((i) => i.id).toList(),
          containsAll(['open-cmd', 'recent', 'f1', 'f2']));
      final recent = captured.allItems.firstWhere((i) => i.id == 'recent');
      expect(recent.childrenIds, ['f1', 'f2']);
    });
  });
}
