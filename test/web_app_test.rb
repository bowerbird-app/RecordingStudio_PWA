# frozen_string_literal: true

require "test_helper"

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

  def test_head_partial_binds_web_app_name_helper
    head = File.read(File.expand_path("../app/views/recording_studio/_default_layout_head.html.erb", __dir__))

    assert_includes head, 'content="<%= RecordingStudioPwa.web_app_name %>"'
    assert_includes head, "apple-mobile-web-app-title"
    assert_includes head, "application-name"
  end

  private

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
