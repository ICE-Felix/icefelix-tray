// Copyright 2026 icefelix.com. BSD-3-Clause.

import Cocoa
import FlutterMacOS

/// Plugin registration entry point. Wires `TrayHostApi` to a real
/// `NSStatusBar` + `NSMenu` implementation, and constructs a `TrayFlutterApi`
/// caller so the native layer can push click / menu-activation events back
/// into Dart. Mirrors the `IcefelixWindowManagerPlugin` wiring shape.
public class IcefelixTrayPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger
    let api = TrayHostApiImpl()
    TrayHostApiSetup.setUp(binaryMessenger: messenger, api: api)

    // FlutterApi caller for native → Dart event emission. The Dart side
    // installs the corresponding handler via TrayFlutterApi.setUp().
    let flutterApi = TrayFlutterApi(binaryMessenger: messenger)
    api.setFlutterApi(flutterApi)
  }
}

/// Real `TrayHostApi` implementation backed by `NSStatusBar` + `NSMenu`.
///
/// One `NSStatusItem` per icon ID lives in `statusItems`. Menus are rebuilt
/// from scratch on every `setMenu` from the flat `TrayMenuRaw` wire format
/// (rootIds → walk childrenIds). Each actionable `NSMenuItem` carries a
/// `MenuItemTarget` (retained in `menuTargets`) whose `activate(_:)` selector
/// fires `onMenuItemActivated(iconId, menuItemId)`.
class TrayHostApiImpl: NSObject, TrayHostApi, NSMenuDelegate {
  /// Active status items keyed by the Dart-supplied icon ID.
  private var statusItems: [String: NSStatusItem] = [:]

  /// Per-icon click handlers retained for the lifetime of the status item.
  /// The handler target's selector fires `onLeftClick`.
  private var clickHandlers: [String: ClickHandler] = [:]

  /// Per-icon menu-item targets, retained so their selectors stay live while
  /// the menu is mounted. Rebuilt on every `setMenu`.
  private var menuTargets: [String: [MenuItemTarget]] = [:]

  /// Maps a mounted `NSMenu` back to the icon ID that owns it, so the shared
  /// `NSMenuDelegate` can emit `onLeftClick` in `menuWillOpen(_:)`.
  private let menuToIconId = NSMapTable<NSMenu, NSString>.weakToStrongObjects()

  /// FlutterApi caller for native → Dart event emission. Injected from
  /// `IcefelixTrayPlugin.register` after `TrayHostApiSetup.setUp`.
  private var flutterApi: TrayFlutterApi?

  /// Injection point for the Pigeon-generated FlutterApi caller.
  func setFlutterApi(_ api: TrayFlutterApi) {
    self.flutterApi = api
  }

  deinit {
    for (_, item) in statusItems {
      NSStatusBar.system.removeStatusItem(item)
    }
  }

  // ============ HOST API ============

  /// Creates a variable-length status-bar item and echoes the icon ID back to
  /// Dart. Idempotent: re-creating an existing ID returns it unchanged (the
  /// Dart layer already guards against duplicate IDs with an ArgumentError).
  func createIcon(id: String) throws -> String {
    if statusItems[id] != nil { return id }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItems[id] = item

    // Default left-click handler (active only while no menu is attached —
    // an attached NSMenu takes over the button's click handling entirely).
    if let button = item.button {
      let handler = ClickHandler(iconId: id) { [weak self] iconId in
        self?.emitLeftClick(iconId: iconId)
      }
      clickHandlers[id] = handler
      button.target = handler
      button.action = #selector(ClickHandler.handle(_:))
    }
    return id
  }

  /// Loads an `NSImage` per the spec's macOS suffix rule (§3.6) and assigns it
  /// to the status-item button as a template image (auto-adapts to dark/light
  /// menu bar). A nil `logicalPath` removes the icon image.
  func setIcon(iconId: String, logicalPath: String?) throws {
    guard let item = statusItems[iconId] else { return }
    guard let button = item.button else { return }

    guard let path = logicalPath else {
      button.image = nil
      return
    }

    let resolved = try resolveMacIconPath(path)
    guard let image = NSImage(contentsOfFile: resolved) else {
      throw PigeonError(
        code: "invalid_icon_path",
        message: "Could not load NSImage from \(resolved)",
        details: nil
      )
    }
    // Menu-bar icons render best at ~18pt and as template images so AppKit
    // tints them for the active appearance (light/dark). Matches the generator
    // template-mode contract in §3.6.
    image.size = NSSize(width: 18, height: 18)
    image.isTemplate = true
    button.image = image
  }

  func setTooltip(iconId: String, tooltip: String?) throws {
    guard let item = statusItems[iconId] else { return }
    item.button?.toolTip = tooltip
  }

  func setVisible(iconId: String, visible: Bool) throws {
    guard let item = statusItems[iconId] else { return }
    item.isVisible = visible
  }

  /// Rebuilds the icon's `NSMenu` from the flat wire format. A nil menu
  /// detaches the menu entirely (clicks then fall back to `onLeftClick`).
  func setMenu(iconId: String, menu: TrayMenuRaw?) throws {
    guard let item = statusItems[iconId] else { return }

    // Drop any previously mounted menu's id mapping + retained targets.
    if let old = item.menu {
      menuToIconId.removeObject(forKey: old)
    }
    menuTargets[iconId] = nil

    guard let menuRaw = menu else {
      item.menu = nil
      return
    }

    var targets: [MenuItemTarget] = []
    let byId = Dictionary(uniqueKeysWithValues: menuRaw.allItems.map { ($0.id, $0) })
    let nsMenu = buildMenu(
      iconId: iconId,
      itemIds: menuRaw.rootIds,
      byId: byId,
      targets: &targets
    )
    nsMenu.delegate = self
    menuTargets[iconId] = targets
    menuToIconId.setObject(iconId as NSString, forKey: nsMenu)
    item.menu = nsMenu
  }

  func destroyIcon(iconId: String) throws {
    guard let item = statusItems[iconId] else { return }
    if let menu = item.menu {
      menuToIconId.removeObject(forKey: menu)
    }
    NSStatusBar.system.removeStatusItem(item)
    statusItems[iconId] = nil
    clickHandlers[iconId] = nil
    menuTargets[iconId] = nil
  }

  // ============ MENU BUILDING ============

  /// Recursively builds an `NSMenu` from `itemIds`, resolving each child via
  /// `byId` and walking `childrenIds` for submenus. Actionable items get a
  /// retained `MenuItemTarget` appended to `targets` and wired as the item's
  /// target/action.
  private func buildMenu(
    iconId: String,
    itemIds: [String],
    byId: [String: MenuItemRaw],
    targets: inout [MenuItemTarget]
  ) -> NSMenu {
    let menu = NSMenu()
    menu.autoenablesItems = false
    for id in itemIds {
      guard let raw = byId[id] else { continue }
      switch raw.type {
      case .separator:
        menu.addItem(NSMenuItem.separator())

      case .submenu:
        let parent = NSMenuItem(title: raw.label ?? "", action: nil, keyEquivalent: "")
        parent.isEnabled = raw.enabled
        applyIcon(raw.iconPath, to: parent)
        let submenu = buildMenu(
          iconId: iconId,
          itemIds: raw.childrenIds,
          byId: byId,
          targets: &targets
        )
        parent.submenu = submenu
        menu.addItem(parent)

      case .label, .checkbox:
        let target = MenuItemTarget(iconId: iconId, menuItemId: raw.id) { [weak self] icon, mid in
          self?.flutterApi?.onMenuItemActivated(iconId: icon, menuItemId: mid) { _ in }
        }
        targets.append(target)
        let menuItem = NSMenuItem(
          title: raw.label ?? "",
          action: #selector(MenuItemTarget.activate(_:)),
          keyEquivalent: ""
        )
        menuItem.target = target
        menuItem.isEnabled = raw.enabled
        if raw.type == .checkbox {
          menuItem.state = raw.checked ? .on : .off
        }
        applyIcon(raw.iconPath, to: menuItem)
        menu.addItem(menuItem)
      }
    }
    return menu
  }

  /// Loads a menu-item icon from a logical path (best-effort: failures are
  /// silently ignored so a missing item glyph never breaks the whole menu).
  private func applyIcon(_ logicalPath: String?, to item: NSMenuItem) {
    guard let path = logicalPath,
      let resolved = try? resolveMacIconPath(path),
      let image = NSImage(contentsOfFile: resolved)
    else { return }
    image.size = NSSize(width: 16, height: 16)
    item.image = image
  }

  // ============ EVENTS ============

  private func emitLeftClick(iconId: String) {
    flutterApi?.onLeftClick(
      iconId: iconId,
      position: cursorPositionRaw()
    ) { _ in }
  }

  /// Cursor location in screen coordinates (top-left origin, Y-down) to match
  /// the Dart-side `OffsetRaw` expectation used across the icefelix plugins.
  private func cursorPositionRaw() -> OffsetRaw {
    let loc = NSEvent.mouseLocation
    let primaryHeight = NSScreen.screens.first?.frame.height ?? loc.y
    return OffsetRaw(dx: Double(loc.x), dy: Double(primaryHeight - loc.y))
  }

  // ============ NSMenuDelegate ============

  /// macOS opens an attached status-item menu directly on any click. Per
  /// spec §4.1, when a menu is present we still emit `onLeftClick`
  /// synchronously just before the menu opens, so consumers can pre-compute
  /// menu state. We never synthesize `onRightClick` / `onDoubleClick` on macOS
  /// (no native equivalent for status items).
  func menuWillOpen(_ menu: NSMenu) {
    guard let iconId = menuToIconId.object(forKey: menu) as String? else { return }
    emitLeftClick(iconId: iconId)
  }

  // ============ PATH RESOLUTION (spec §3.6) ============

  /// Resolves a logical icon path to a concrete macOS file path:
  /// - no extension → `<path>.icns` if present, else `<path>.png`
  /// - explicit `.png` / `.icns` → used as-is
  /// - explicit `.ico` → rejected (Windows-only format)
  /// Throws `PigeonError` if the resolved file does not exist or the format
  /// is unsupported on macOS.
  private func resolveMacIconPath(_ logicalPath: String) throws -> String {
    let ext = (logicalPath as NSString).pathExtension.lowercased()
    let fm = FileManager.default

    if ext.isEmpty {
      let icns = logicalPath + ".icns"
      if fm.fileExists(atPath: icns) { return icns }
      let png = logicalPath + ".png"
      if fm.fileExists(atPath: png) { return png }
      throw PigeonError(
        code: "icon_not_found",
        message: "No .icns or .png found for logical path \(logicalPath)",
        details: nil
      )
    }

    if ext == "ico" {
      throw PigeonError(
        code: "unsupported_format",
        message: ".ico is not supported on macOS (use .icns or .png)",
        details: nil
      )
    }

    if ext != "png" && ext != "icns" {
      throw PigeonError(
        code: "unsupported_format",
        message: "Unsupported icon format .\(ext) on macOS (expected .png or .icns)",
        details: nil
      )
    }

    guard fm.fileExists(atPath: logicalPath) else {
      throw PigeonError(
        code: "icon_not_found",
        message: "Icon not found at \(logicalPath)",
        details: nil
      )
    }
    return logicalPath
  }
}

// MARK: - ClickHandler

/// Retained Objective-C target for a status-item button's left-click action.
/// Active only while the item has no attached `NSMenu` (an attached menu takes
/// over the button's click handling, in which case `menuWillOpen` drives the
/// `onLeftClick` emit instead).
final class ClickHandler: NSObject {
  private let iconId: String
  private let onClick: (String) -> Void

  init(iconId: String, onClick: @escaping (String) -> Void) {
    self.iconId = iconId
    self.onClick = onClick
    super.init()
  }

  @objc func handle(_ sender: Any?) {
    onClick(iconId)
  }
}

// MARK: - MenuItemTarget

/// Retained Objective-C target for an actionable `NSMenuItem`. Carries the
/// owning icon ID + the menu-item ID so activation can be routed back to the
/// correct Dart `TrayIcon` via `onMenuItemActivated`.
final class MenuItemTarget: NSObject {
  private let iconId: String
  private let menuItemId: String
  private let onActivate: (String, String) -> Void

  init(iconId: String, menuItemId: String, onActivate: @escaping (String, String) -> Void) {
    self.iconId = iconId
    self.menuItemId = menuItemId
    self.onActivate = onActivate
    super.init()
  }

  @objc func activate(_ sender: Any?) {
    onActivate(iconId, menuItemId)
  }
}
