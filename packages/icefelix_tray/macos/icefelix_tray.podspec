Pod::Spec.new do |s|
  s.name             = 'icefelix_tray'
  s.version          = '0.1.0'
  s.summary          = 'Cross-platform system tray icons and native context menus for Flutter desktop.'
  s.description      = <<-DESC
Single Flutter plugin (macOS + Windows + Linux native) for system tray
icons and native context menus. Wraps NSStatusBar / NSMenu on macOS via
Pigeon-typed channels.
                       DESC
  s.homepage         = 'https://github.com/ICE-Felix/icefelix-tray'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'icefelix.com' => 'alex.bordei@icefelix.com' }

  s.source           = { :path => '.' }
  s.source_files     = 'icefelix_tray/Sources/icefelix_tray/**/*.swift'
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
