#!/usr/bin/env ruby
# frozen_string_literal: true
#
# Registers app-level iOS resources into the committed Runner Xcode project so
# they are bundled at build time. Idempotent — safe to run on every CI build.
# Requires the `xcodeproj` gem (gem install xcodeproj).
#
# Registers:
#   1. ios/Runner/PrivacyInfo.xcprivacy        — zero data collection / required-reason APIs
#   2. ios/Runner/<lang>.lproj/InfoPlist.strings — localized home-screen app name.
#      The App Store lists the app's languages by these folders, so every language
#      of the interface needs one (CFBundleLocalizations alone is not enough).
#   3. ios/ZmanimWidget — the home-screen widget, only when ENABLE_IOS_WIDGET=true.
#      It needs an App Group and a second bundle id in the Apple Developer portal
#      (see docs/IOS_APP_STORE.md); without them signing would fail.
#
# These files are committed in the repo; this script only wires them into the
# Xcode project (.pbxproj), which is what makes Xcode copy them into the bundle.

require 'xcodeproj'

PROJECT = 'ios/Runner.xcodeproj'

project = Xcodeproj::Project.open(PROJECT)
target  = project.targets.find { |t| t.name == 'Runner' } or abort('Runner target not found')
group   = project.main_group['Runner'] or abort('Runner group not found')
resources = target.resources_build_phase

def already_in_resources?(phase, display_name)
  phase.files.any? { |bf| bf.display_name == display_name }
end

# 1) Privacy manifest ----------------------------------------------------------
if group.files.any? { |f| f.display_name == 'PrivacyInfo.xcprivacy' }
  puts 'PrivacyInfo.xcprivacy already referenced.'
else
  ref = group.new_reference('PrivacyInfo.xcprivacy') # path resolves to Runner/PrivacyInfo.xcprivacy
  resources.add_file_reference(ref) unless already_in_resources?(resources, 'PrivacyInfo.xcprivacy')
  puts 'Registered PrivacyInfo.xcprivacy.'
end

# 2) Localized app name (InfoPlist.strings) -------------------------------------
LANGUAGES = %w[en he ru fr es].freeze
project.root_object.known_regions = (project.root_object.known_regions + LANGUAGES + %w[Base]).uniq

if group.children.any? { |c| c.display_name == 'InfoPlist.strings' }
  puts 'InfoPlist.strings variant group already present.'
else
  variant = project.new(Xcodeproj::Project::Object::PBXVariantGroup)
  variant.name = 'InfoPlist.strings'
  variant.source_tree = '<group>'
  group << variant

  LANGUAGES.each do |lang|
    ref = project.new(Xcodeproj::Project::Object::PBXFileReference)
    ref.name = lang
    ref.path = "#{lang}.lproj/InfoPlist.strings"
    ref.source_tree = '<group>'
    ref.last_known_file_type = 'text.plist.strings'
    variant << ref
  end

  resources.add_file_reference(variant) unless already_in_resources?(resources, 'InfoPlist.strings')
  puts "Registered localized InfoPlist.strings (#{LANGUAGES.join(', ')})."
end

# 3) Home-screen widget --------------------------------------------------------
WIDGET = 'ZmanimWidget'

if ENV['ENABLE_IOS_WIDGET'] != 'true'
  puts 'Widget skipped (ENABLE_IOS_WIDGET is not true).'
elsif project.targets.any? { |t| t.name == WIDGET }
  puts 'Widget target already present.'
else
  widget = project.new_target(:app_extension, WIDGET, :ios, '15.0')
  files  = project.main_group.new_group(WIDGET, WIDGET)
  sources = Dir[File.join(__dir__, '..', 'ios', WIDGET, '*.swift')].map { |f| File.basename(f) }.sort
  widget.add_file_references(sources.map { |name| files.new_reference(name) })
  files.new_reference('Info.plist')
  files.new_reference('AppGroup.entitlements')
  widget.add_system_framework(%w[SwiftUI WidgetKit])

  # Carries the version and the build number. Not Release.xcconfig: CocoaPods
  # adds the app's plugins to it, and a widget linked to a framework that it does
  # not contain crashes on launch, so iOS never lists it.
  flutter_config = project.files.find { |f| f.path.to_s.end_with?('Generated.xcconfig') }
  raise 'Generated.xcconfig is missing from the project' if flutter_config.nil?
  app_id = target.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER']

  widget.build_configurations.each do |config|
    config.base_configuration_reference = flutter_config
    config.build_settings.merge!(
      'PRODUCT_NAME'                => '$(TARGET_NAME)',
      'PRODUCT_BUNDLE_IDENTIFIER'   => "#{app_id}.#{WIDGET}",
      'INFOPLIST_FILE'              => "#{WIDGET}/Info.plist",
      'GENERATE_INFOPLIST_FILE'     => 'NO',
      'CODE_SIGN_ENTITLEMENTS'      => "#{WIDGET}/AppGroup.entitlements",
      'SWIFT_VERSION'               => '5.0',
      'TARGETED_DEVICE_FAMILY'      => '1,2',
      'APPLICATION_EXTENSION_API_ONLY' => 'YES',
      'SKIP_INSTALL'                => 'YES'
    )
  end
  target.build_configurations.each do |config|
    config.build_settings['CODE_SIGN_ENTITLEMENTS'] = "#{WIDGET}/AppGroup.entitlements"
  end

  target.add_dependency(widget)
  embed = target.new_copy_files_build_phase('Embed Foundation Extensions')
  embed.symbol_dst_subfolder_spec = :plug_ins
  embed.add_file_reference(widget.product_reference)
      .settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  # Before Flutter's "Thin Binary" script; after it Xcode reports a cycle.
  thin = target.build_phases.index { |p| p.display_name == 'Thin Binary' }
  target.build_phases.move(embed, thin) if thin
  puts 'Registered the ZmanimWidget extension.'
end

project.save
puts 'iOS project configured.'
