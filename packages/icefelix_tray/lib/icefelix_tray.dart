// Copyright 2026 icefelix.com. BSD-3-Clause.

/// Cross-platform Flutter plugin for system tray icons + native context menus.
///
/// macOS, Windows, and Linux in one package.
///
/// ```dart
/// final icon = await IceFelixTray.instance.create(id: 'main');
/// await icon.setIcon('assets/tray/icon');
/// await icon.setTooltip('My App');
/// await icon.setMenu(TrayMenu(items: [
///   MenuItem.label('Open', onTap: () => ...),
///   MenuItem.separator(),
///   MenuItem.label('Quit', onTap: () => ...),
/// ]));
/// ```
library;

export 'src/tray.dart' show IceFelixTray;
export 'src/tray_icon.dart' show TrayIcon;
export 'src/tray_snapshot.dart' show TraySnapshot;
export 'src/tray_menu.dart'
    show MenuItem, MenuItemType, TrayMenu, MenuItemCallback, CheckboxCallback;
export 'src/tray_event.dart'
    show
        TrayEvent,
        TrayLeftClickEvent,
        TrayRightClickEvent,
        TrayDoubleClickEvent,
        TrayMenuItemActivatedEvent;
