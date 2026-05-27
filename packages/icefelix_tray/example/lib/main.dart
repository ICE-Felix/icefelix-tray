// Copyright 2026 icefelix.com. BSD-3-Clause.

import 'package:flutter/material.dart';
import 'package:icefelix_tray/icefelix_tray.dart';

void main() {
  runApp(const TrayExampleApp());
}

class TrayExampleApp extends StatelessWidget {
  const TrayExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'icefelix_tray example',
      home: Scaffold(
        appBar: AppBar(title: const Text('icefelix_tray example')),
        body: const Center(child: TrayDemo()),
      ),
    );
  }
}

class TrayDemo extends StatefulWidget {
  const TrayDemo({super.key});

  @override
  State<TrayDemo> createState() => _TrayDemoState();
}

class _TrayDemoState extends State<TrayDemo> {
  TrayIcon? _icon;
  String _lastEvent = '(no events yet)';

  Future<void> _createIcon() async {
    final icon = await IceFelixTray.instance.create(id: 'main');
    await icon.setTooltip('icefelix_tray example');
    await icon.setMenu(TrayMenu(items: [
      MenuItem.label('Hello', onTap: () => setState(() => _lastEvent = 'Hello tapped')),
      MenuItem.separator(),
      MenuItem.label('Quit', onTap: () => setState(() => _lastEvent = 'Quit tapped')),
    ]));
    icon.events.listen((e) => setState(() => _lastEvent = e.runtimeType.toString()));
    setState(() => _icon = icon);
  }

  Future<void> _destroyIcon() async {
    await _icon?.destroy();
    setState(() => _icon = null);
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(_icon == null ? 'No tray icon' : 'Tray icon: ${_icon!.id}'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _icon == null ? _createIcon : null,
            child: const Text('Create tray icon'),
          ),
          ElevatedButton(
            onPressed: _icon != null ? _destroyIcon : null,
            child: const Text('Destroy tray icon'),
          ),
          const SizedBox(height: 24),
          Text('Last event: $_lastEvent'),
        ],
      );
}
