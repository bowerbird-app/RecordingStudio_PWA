# frozen_string_literal: true

require "test_helper"
require "digest"
require "fileutils"
require "pathname"
require "tmpdir"

class WebAppTest < Minitest::Test
  def setup
    @original_configuration = RecordingStudioPwa.instance_variable_get(:@configuration)
    RecordingStudioPwa.instance_variable_set(:@configuration, RecordingStudioPwa::Configuration.new)
    @original_app_name = RecordingStudio.configuration.app_name
  end

  def teardown
    RecordingStudio.configuration.app_name = @original_app_name
    RecordingStudioPwa.instance_variable_set(:@configuration, @original_configuration)
  end

  def test_configured_name_wins_over_i18n_default
    RecordingStudioPwa.configuration.name = "Host App"

    assert_equal "Host App", RecordingStudioPwa::WebApp.name
    assert_equal "Host App", RecordingStudioPwa.web_app_name
  end

  def test_recording_studio_app_name_wins_over_i18n_default
    RecordingStudioPwa.configuration.name = nil
    RecordingStudio.configuration.app_name = "Studio Host"

    assert_equal "Studio Host", RecordingStudioPwa::WebApp.name
  end

  def test_default_name_is_literal_english_app_via_i18n
    RecordingStudioPwa.configuration.name = nil
    RecordingStudioPwa.configuration.short_name = nil
    RecordingStudioPwa.configuration.description = nil
    RecordingStudio.configuration.app_name = nil

    I18n.with_locale(:en) do
      assert_equal "App", RecordingStudioPwa::WebApp.name
      assert_equal "App", RecordingStudioPwa.web_app_name
      assert_equal "App", RecordingStudioPwa.web_app_short_name
      assert_equal "App", RecordingStudioPwa.web_app_description
      assert_equal "App", RecordingStudioPwa.web_app_manifest.fetch("name")
      assert_equal "App", I18n.t("recording_studio.pwa.web_app.default_name")
    end
  end

  def test_manifest_name_stays_app_when_locale_has_no_translation
    RecordingStudioPwa.configuration.name = nil
    RecordingStudioPwa.configuration.short_name = nil
    RecordingStudioPwa.configuration.description = nil
    RecordingStudio.configuration.app_name = nil

    previous_available_locales = Array(I18n.available_locales).dup
    previous_fallbacks = I18n.respond_to?(:fallbacks) ? I18n.fallbacks : nil
    previous_translations = i18n_backend_translations_snapshot

    I18n.available_locales = previous_available_locales | %i[xx]

    I18n.with_locale(:xx) do
      I18n.fallbacks = I18n::Locale::Fallbacks.new({}) if I18n.respond_to?(:fallbacks=)

      assert_equal "App", RecordingStudioPwa::WebApp.name
      assert_equal "App", RecordingStudioPwa.web_app_manifest.fetch("name")
      assert_equal "App", RecordingStudioPwa.web_app_manifest.fetch("short_name")
      assert_equal "App", RecordingStudioPwa.web_app_manifest.fetch("description")
      refute_match(/translation missing/i, RecordingStudioPwa.web_app_manifest.fetch("name"))
    end
  ensure
    I18n.available_locales = previous_available_locales if previous_available_locales
    I18n.fallbacks = previous_fallbacks if !previous_fallbacks.nil? && I18n.respond_to?(:fallbacks=)
    restore_i18n_backend_translations(previous_translations) if previous_translations
  end

  def test_start_url_and_scope_reject_absolute_and_non_path_values
    RecordingStudioPwa.configuration.start_url = "https://evil.example/app"
    RecordingStudioPwa.configuration.scope = "//evil.example/app"

    assert_equal "/", RecordingStudioPwa.configuration.start_url
    assert_equal "/", RecordingStudioPwa.configuration.scope
    assert_equal "/", RecordingStudioPwa::WebApp.start_url
    assert_equal "/", RecordingStudioPwa::WebApp.scope
    assert_equal "/?source=pwa", RecordingStudioPwa.web_app_manifest.fetch("start_url")
    assert_equal "/", RecordingStudioPwa.web_app_manifest.fetch("id")
    assert_equal "/", RecordingStudioPwa.web_app_manifest.fetch("scope")

    RecordingStudioPwa.configuration.start_url = "/app"
    RecordingStudioPwa.configuration.scope = "/app/"

    assert_equal "/app", RecordingStudioPwa::WebApp.start_url
    assert_equal "/app/", RecordingStudioPwa::WebApp.scope
    assert_equal "/app?source=pwa", RecordingStudioPwa.web_app_manifest.fetch("start_url")
    assert_equal "/app/", RecordingStudioPwa.web_app_manifest.fetch("id")

    RecordingStudioPwa.configuration.start_url = "app"
    RecordingStudioPwa.configuration.scope = "javascript:alert(1)"

    assert_equal "/", RecordingStudioPwa::WebApp.start_url
    assert_equal "/", RecordingStudioPwa::WebApp.scope

    RecordingStudioPwa.configuration.start_url = "/\\evil.com"
    assert_equal "/", RecordingStudioPwa.configuration.start_url

    RecordingStudioPwa.configuration.scope = "/\t\nevil.com"
    assert_equal "/", RecordingStudioPwa.configuration.scope
  end

  def test_manifest_omits_screenshots_when_empty
    RecordingStudioPwa.configuration.screenshots = []

    refute RecordingStudioPwa.web_app_manifest.key?("screenshots")
    assert_equal [], RecordingStudioPwa::WebApp.screenshots
  end

  def test_manifest_includes_stringified_screenshots
    RecordingStudioPwa.configuration.screenshots = [
      { src: "/pwa/narrow.png", sizes: "320x640", type: "image/png", form_factor: :narrow },
      { "src" => "/pwa/wide.png", "sizes" => "1280x720", "form_factor" => "wide" }
    ]

    screenshots = RecordingStudioPwa.web_app_manifest.fetch("screenshots")
    assert_equal [
      { "src" => "/pwa/narrow.png", "sizes" => "320x640", "type" => "image/png", "form_factor" => :narrow },
      { "src" => "/pwa/wide.png", "sizes" => "1280x720", "form_factor" => "wide" }
    ], screenshots
    assert_equal screenshots, RecordingStudioPwa::WebApp.screenshots
  end

  def test_icons_use_icon_path_for_both_entries_when_maskable_icon_path_is_unset
    RecordingStudioPwa.configuration.icon_path = "/icon.png"
    RecordingStudioPwa.configuration.maskable_icon_path = nil

    icons = RecordingStudioPwa::WebApp.icons
    src = RecordingStudioPwa::WebApp::IconSrc.call("/icon.png")

    assert_equal [
      { "src" => src, "type" => "image/png", "sizes" => "512x512" },
      { "src" => src, "type" => "image/png", "sizes" => "512x512", "purpose" => "maskable" }
    ], icons
    assert_equal "/icon.png", RecordingStudioPwa.maskable_icon_path
    assert_equal src, RecordingStudioPwa.web_app_manifest.fetch("icons").first.fetch("src")
    assert_equal src, RecordingStudioPwa.web_app_manifest.fetch("icons").last.fetch("src")
  end

  def test_icons_use_separate_maskable_icon_path_when_configured
    with_rails_public_files("icon.png" => "regular", "icon-maskable.png" => "maskable") do
      RecordingStudioPwa.configuration.icon_path = "/icon.png"
      RecordingStudioPwa.configuration.maskable_icon_path = "/icon-maskable.png"

      regular_digest = Digest::SHA256.hexdigest("regular").first(12)
      maskable_digest = Digest::SHA256.hexdigest("maskable").first(12)
      icons = RecordingStudioPwa::WebApp.icons

      assert_equal "/icon-maskable.png", RecordingStudioPwa.maskable_icon_path
      assert_equal [
        { "src" => "/icon.png?v=#{regular_digest}", "type" => "image/png", "sizes" => "512x512" },
        { "src" => "/icon-maskable.png?v=#{maskable_digest}", "type" => "image/png", "sizes" => "512x512",
          "purpose" => "maskable" }
      ], icons
      refute_equal icons.first.fetch("src"), icons.last.fetch("src")
    end
  end

  def test_false_maskable_icon_path_omits_maskable_manifest_entry
    RecordingStudioPwa.configuration.icon_path = "/icon.png"
    RecordingStudioPwa.configuration.maskable_icon_path = false

    src = RecordingStudioPwa::WebApp::IconSrc.call("/icon.png")
    icons = RecordingStudioPwa::WebApp.icons

    assert_nil RecordingStudioPwa.maskable_icon_path
    assert_equal [{ "src" => src, "type" => "image/png", "sizes" => "512x512" }], icons
    refute(icons.any? { |icon| icon["purpose"] == "maskable" })
    assert_equal 1, RecordingStudioPwa.web_app_manifest.fetch("icons").size
    refute RecordingStudioPwa.web_app_manifest.fetch("icons").first.key?("purpose")
    assert_equal %w[/icon.png /icon.svg], RecordingStudioPwa.public_icon_paths
    assert_equal %w[/icon.png /icon.svg], RecordingStudioPwa::WebApp::PublicIconPaths.call("/icon.png", nil)
  end

  def test_blank_maskable_icon_path_falls_back_to_icon_path
    RecordingStudioPwa.configuration.icon_path = "/custom-icon.png"
    RecordingStudioPwa.configuration.maskable_icon_path = "  "

    assert_equal "/custom-icon.png", RecordingStudioPwa.maskable_icon_path
    assert_equal RecordingStudioPwa.icon_path, RecordingStudioPwa.maskable_icon_path
  end

  def test_public_icon_paths_lists_unique_pathnames_without_query_strings
    RecordingStudioPwa.configuration.icon_path = "/icon.png?v=keep"
    RecordingStudioPwa.configuration.maskable_icon_path = nil

    assert_equal %w[/icon.png /icon.svg], RecordingStudioPwa.public_icon_paths

    RecordingStudioPwa.configuration.icon_path = "/brand.png"
    RecordingStudioPwa.configuration.maskable_icon_path = "/icon-maskable.png?v=abc"

    assert_equal %w[/brand.png /icon-maskable.png /icon.png /icon.svg], RecordingStudioPwa.public_icon_paths
  end

  def test_icons_append_content_digest_when_public_file_exists
    with_rails_public_file("pwa-icon-cachebust.png", "one") do
      RecordingStudioPwa.configuration.icon_path = "/pwa-icon-cachebust.png"

      digest = Digest::SHA256.hexdigest("one").first(12)
      srcs = RecordingStudioPwa::WebApp.icons.map { |icon| icon.fetch("src") }

      assert_equal ["/pwa-icon-cachebust.png?v=#{digest}", "/pwa-icon-cachebust.png?v=#{digest}"], srcs
      assert_match(/\Av=[0-9a-f]{12}\z/, srcs.first.split("?", 2).last)
    end
  end

  def test_icons_digest_changes_when_public_file_bytes_change
    with_rails_public_file("pwa-icon-cachebust.png", "one") do |file_path|
      RecordingStudioPwa.configuration.icon_path = "/pwa-icon-cachebust.png"
      first = RecordingStudioPwa::WebApp.icons.first.fetch("src")

      File.binwrite(file_path, "two")
      second = RecordingStudioPwa::WebApp.icons.first.fetch("src")

      refute_equal first, second
      assert_equal "/pwa-icon-cachebust.png?v=#{Digest::SHA256.hexdigest('one').first(12)}", first
      assert_equal "/pwa-icon-cachebust.png?v=#{Digest::SHA256.hexdigest('two').first(12)}", second
    end
  end

  def test_icons_leave_missing_external_and_versioned_paths_unchanged
    RecordingStudioPwa.configuration.icon_path = "/no-such-icon.png"
    assert_equal "/no-such-icon.png", RecordingStudioPwa::WebApp.icons.first.fetch("src")

    RecordingStudioPwa.configuration.icon_path = "https://cdn.example/icon.png"
    assert_equal "https://cdn.example/icon.png", RecordingStudioPwa::WebApp.icons.first.fetch("src")

    RecordingStudioPwa.configuration.icon_path = "/icon.png?v=keep"
    assert_equal "/icon.png?v=keep", RecordingStudioPwa::WebApp.icons.first.fetch("src")
  end

  def test_head_partial_binds_web_app_name_helper
    head = File.read(File.expand_path("../app/views/recording_studio/_default_layout_head.html.erb", __dir__))

    assert_includes head, 'content="<%= RecordingStudioPwa.web_app_name %>"'
    assert_includes head, "apple-mobile-web-app-title"
    assert_includes head, "application-name"
  end

  private

  def with_rails_public_file(filename, contents)
    with_rails_public_files(filename => contents) { |root| yield root.join("public", filename) }
  end

  def with_rails_public_files(files)
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      files.each do |filename, contents|
        file_path = root.join("public", filename)
        FileUtils.mkdir_p(file_path.dirname)
        File.binwrite(file_path, contents)
      end
      with_rails_root(root) { yield root }
    end
  end

  def with_rails_root(root)
    klass = Rails.singleton_class
    original = klass.instance_method(:root)
    verbose = $VERBOSE
    $VERBOSE = nil
    klass.define_method(:root) { root }
    yield
  ensure
    $VERBOSE = nil
    klass.define_method(:root, original) if original
    $VERBOSE = verbose
  end

  def i18n_backend_translations_snapshot
    backend = I18n.backend
    return unless backend.respond_to?(:translations)

    translations = backend.translations(do_init: true)
    return unless translations

    deep_plain_copy(translations)
  end

  def restore_i18n_backend_translations(snapshot)
    backend = I18n.backend
    backend.instance_variable_set(:@translations, snapshot)
    backend.instance_variable_set(:@initialized, true) if backend.instance_variable_defined?(:@initialized)
  end

  def deep_plain_copy(value)
    case value
    when Hash
      value.transform_values { |nested| deep_plain_copy(nested) }
    when Array
      value.map { |nested| deep_plain_copy(nested) }
    else
      value
    end
  end
end
