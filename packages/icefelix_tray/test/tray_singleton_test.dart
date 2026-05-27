// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter_test/flutter_test.dart';
import 'package:icefelix_tray/src/tray.dart';
import 'package:mocktail/mocktail.dart';

import 'mocks/mock_tray_host_api.dart';

void main() {
  late MockTrayHostApi host;

  setUp(() {
    host = MockTrayHostApi();
    when(() => host.createIcon(any())).thenAnswer(
      (inv) async => inv.positionalArguments[0] as String,
    );
    when(() => host.destroyIcon(any())).thenAnswer((_) async {});
    IceFelixTray.resetForTesting(hostApi: host);
  });

  group('IceFelixTray.create()', () {
    test('returns a TrayIcon with matching id', () async {
      final icon = await IceFelixTray.instance.create(id: 'main');
      expect(icon.id, 'main');
      expect(IceFelixTray.instance.icons, contains(icon));
    });

    test('duplicate id throws ArgumentError', () async {
      await IceFelixTray.instance.create(id: 'main');
      expect(
        () => IceFelixTray.instance.create(id: 'main'),
        throwsArgumentError,
      );
    });

    test('multiple icons coexist', () async {
      final a = await IceFelixTray.instance.create(id: 'a');
      final b = await IceFelixTray.instance.create(id: 'b');
      final c = await IceFelixTray.instance.create(id: 'c');
      expect(IceFelixTray.instance.icons, [a, b, c]);
    });

    test('destroyed icon is removed from icons list', () async {
      final icon = await IceFelixTray.instance.create(id: 'main');
      await icon.destroy();
      IceFelixTray.instance.pruneDestroyed();
      expect(IceFelixTray.instance.icons, isEmpty);
    });
  });
}
