# Changelog

## 0.1.0-dev.1 - 2026-05-XX — Dart foundation

First preview release. Dart-only — no native implementation yet. Useful for inspecting the API surface and depending on the package while native platforms ship.

### Added
- `IceFelixTray` singleton with `create(id:)` returning a `TrayIcon` handle.
- `TrayIcon` per-icon API: `setIcon`, `setTooltip`, `setVisible`, `setMenu`, `destroy`.
- Reactive `ValueListenable<TraySnapshot>` snapshot for atomic state observation.
- Sealed `TrayEvent` hierarchy with `TrayLeftClickEvent`, `TrayRightClickEvent`, `TrayDoubleClickEvent`, `TrayMenuItemActivatedEvent`.
- `TrayMenu` + `MenuItem` DSL with `.label`, `.separator`, `.submenu`, `.checkbox` factories.
- Positional MenuItem ID assignment (`menu.N`, `menu.N.submenu.M`) when explicit `id` not supplied.
- Pigeon schema (`pigeons/tray_api.dart`) as cross-platform contract, using flat menu wire encoding (allItems + rootIds + childrenIds) to avoid a pigeon generator recursion bug.

### Known limitations
- All native calls throw `MissingPluginException` (no platform impl shipped yet). macOS lands in v0.1.0-dev.2 (W2), Windows in v0.1.0-dev.3 (W3), Linux in v0.1.0 stable (W4).

### Tested
- 34 unit tests across snapshot, menu DSL, event sealing, icon handle setters and validation, singleton lifecycle.
