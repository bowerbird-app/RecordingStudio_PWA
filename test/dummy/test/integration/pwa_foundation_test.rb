# frozen_string_literal: true

require "test_helper"
require "digest"
require "devise/test/integration_helpers"

class PwaFoundationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.find_or_create_by!(email: "pwa-foundation@example.com") do |user|
      user.password = "Password123!"
      user.password_confirmation = "Password123!"
    end

    sign_in @user
  end

  test "home still renders the template demo on the recording studio layout" do
    get root_path

    assert_response :success
    assert_select "h1", text: "Template Demo"
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "nav[aria-label='Page navigation']", count: 1
    assert_select "link[rel='manifest']", count: 1
    assert_select "meta[name='application-name'][content='Recording Studio PWA']", count: 1
    assert_select "meta[name='apple-mobile-web-app-title'][content='Recording Studio PWA']", count: 1
    assert_includes response.body, "Recording Studio PWA"
    assert_includes response.body, 'document.documentElement.setAttribute("data-theme", "rounded")'
    assert_install_prompt_capture
    refute_includes response.body, "Addon Template"
  end

  test "install slice page is successful on the same layout" do
    get pwa_install_path

    assert_response :success
    assert_select "h1", text: "Install App"
    assert_select "title", text: "Install App"
    assert_select "p", text: "Install the Recording Studio PWA app on your home screen. It opens like an app, no app store needed.", count: 1
    refute_includes response.body, "Open it in its own window"
    assert_select "body[data-recording-studio-default-layout='true']", count: 1
    assert_select "nav[aria-label='Page navigation']", count: 1
    assert_install_page_back_without_close
    assert_select "link[rel='manifest']", count: 1
    assert_select "meta[name='apple-mobile-web-app-title'][content='Recording Studio PWA']", count: 1
    assert_select "meta[name='application-name'][content='Recording Studio PWA']", count: 1
    assert_select "#iphone-content", count: 1
    assert_select "#android-content", count: 1
    assert_select "#mac-content", count: 1
    assert_select "#pc-content", count: 1
    # Full accordion titles (stricter than substring Mac/PC/iPhone).
    assert_select "[aria-controls='iphone-content'] span.font-medium", text: "iPhone", count: 1
    assert_select "[aria-controls='android-content'] span.font-medium", text: "Android", count: 1
    assert_select "[aria-controls='mac-content'] span.font-medium", text: "Mac", count: 1
    assert_select "[aria-controls='pc-content'] span.font-medium", text: "PC", count: 1
    assert_select "svg.w-5.h-5[data-flat-pack--accordion-target='icon']", count: 4
    assert_includes response.body, "Open this page in Safari."
    assert_includes response.body, "Tap the Share button (the square with an up arrow)."
    assert_includes response.body, "Scroll down and tap Add to Home Screen."
    assert_includes response.body, "Tap Add. The app appears on your home screen."
    refute_includes response.body, "Open Share in Safari."
    assert_includes response.body, "Open this page in Chrome."
    assert_includes response.body, "Tap Install above. If you don&#39;t see it, open the Chrome menu and tap Add to Home Screen."
    assert_includes response.body, "Choose File, then Add to Dock."
    assert_includes response.body, "Click Add. The app opens from your Dock."
    assert_includes response.body, "In Chrome or Edge, click Install above."
    assert_includes response.body, "Open this page in Chrome or Edge."
    assert_includes response.body, "Tap Install above. If you don&#39;t see it, use the install icon in the address bar."
    refute_includes response.body, "Open the Chrome menu."
    refute_includes response.body, "Choose Install app or Add to Home Screen."
    refute_includes response.body, "Look for the install icon in the toolbar."
    refute_includes response.body, "Choose Install."
    refute_includes response.body, "The app opens in its own window the next time you launch it."
    refute_includes response.body, "On a phone"
    refute_includes response.body, "On a computer"
    refute_includes response.body, "Addon Template"
    refute_includes response.body, "GemTemplate"
    assert_includes response.body, 'document.documentElement.setAttribute("data-theme", "rounded")'
    assert_includes response.body, "Add to Home Screen"
    assert_select "h1", count: 1
    assert_select "[data-controller='recording-studio-pwa--install']", count: 1
    assert_includes response.body, "recording_studio_pwa/install_controller"
    assert_includes response.body, "recording_studio_pwa/install_prompt"
    assert_install_prompt_capture
    assert_select "[data-recording-studio-pwa--install-target='install'][hidden]", count: 1
    assert_select "[data-recording-studio-pwa--install-target='installed'][hidden]", count: 1
    assert_select "[data-recording-studio-pwa--install-target='install'] button", text: "Install", count: 1
    assert_includes response.body, "This app is already on this device."
  end

  test "install page is public" do
    sign_out @user

    get pwa_install_path

    assert_response :success
    assert_select "h1", text: "Install App"
  end

  test "install page with return_to keeps back and omits close" do
    get "/pwa/install?return_to=%2F"

    assert_response :success
    assert_select "h1", text: "Install App"
    assert_install_page_back_without_close
  end

  test "gem default web app name is literal english App when host name is blank" do
    # Isolate from the always-loaded dummy host override so this test still
    # asserts gem English "App" (never rewrite it to expect HOST strings).
    previous_load_path = I18n.load_path.dup
    previous_translations = i18n_backend_translations_snapshot
    previous_name = RecordingStudioPwa.configuration.name
    previous_short = RecordingStudioPwa.configuration.short_name
    previous_description = RecordingStudioPwa.configuration.description
    previous_app_name = RecordingStudio.configuration.app_name

    host_locale = Rails.root.join("config/locales/recording_studio_pwa_host.en.yml").to_s
    I18n.load_path.reject! { |path| File.expand_path(path) == File.expand_path(host_locale) }
    I18n.backend.load_translations

    RecordingStudioPwa.configuration.name = nil
    RecordingStudioPwa.configuration.short_name = nil
    RecordingStudioPwa.configuration.description = nil
    RecordingStudio.configuration.app_name = nil if RecordingStudio.configuration.respond_to?(:app_name=)

    get root_path

    assert_response :success
    assert_select "meta[name='application-name'][content='App']", count: 1
    assert_select "meta[name='apple-mobile-web-app-title'][content='App']", count: 1
    assert_includes response.body, 'content="App"'
    assert_equal "App", RecordingStudioPwa.web_app_name
  ensure
    RecordingStudioPwa.configuration.name = previous_name
    RecordingStudioPwa.configuration.short_name = previous_short
    RecordingStudioPwa.configuration.description = previous_description
    RecordingStudio.configuration.app_name = previous_app_name if RecordingStudio.configuration.respond_to?(:app_name=)
    I18n.load_path.replace(previous_load_path)
    restore_i18n_backend_translations(previous_translations) if previous_translations
  end

  test "install slice is enabled on workspace only" do
    assert RecordingStudioPwa.slice_enabled?(:install, recordable_class: Workspace)
    refute RecordingStudioPwa.slice_enabled?(:install, recordable_class: Folder)
    refute RecordingStudioPwa.slice_enabled?(:install, recordable_class: Page)
    assert_equal ["install"], Workspace.recording_studio_pwa_slice_keys
    assert_nil Folder.recording_studio_pwa_slice_keys
    assert_nil Page.recording_studio_pwa_slice_keys
  end

  test "disabling the install slice removes the extra path and keeps home" do
    Workspace.recording_studio_pwa_slices { }

    get "/pwa/install"
    assert_response :not_found

    sign_in @user
    get pwa_manifest_path(format: :json)
    manifest = JSON.parse(response.body)
    shortcuts = Array(manifest["shortcuts"])
    refute(shortcuts.any? { |shortcut| shortcut["url"] == "/pwa/install" })

    get root_path
    assert_response :success
    assert_select "h1", text: "Template Demo"
  ensure
    Workspace.recording_studio_pwa_slices { slice :install }
  end

  test "manifest is a host-level standalone app with the install shortcut" do
    get pwa_manifest_path(format: :json)

    assert_response :success
    manifest = JSON.parse(response.body)

    assert_equal "/?source=pwa", manifest.fetch("start_url")
    assert_equal "/", manifest.fetch("id")
    assert_equal "/", manifest.fetch("scope")
    assert_equal "standalone", manifest.fetch("display")
    assert_equal "#333333", manifest.fetch("theme_color")
    assert_equal "Recording Studio PWA", manifest.fetch("name")
    assert_equal "Recording Studio PWA", manifest.fetch("short_name")
    icon_file = Rails.root.join("public/icon.png")
    expected_icon = "/icon.png?v=#{Digest::SHA256.file(icon_file).hexdigest.first(12)}"
    assert(manifest.fetch("icons").all? { |icon| icon.fetch("src") == expected_icon })
    assert(manifest.fetch("shortcuts").any? { |shortcut| shortcut.fetch("url") == "/pwa/install" })
    refute_equal "Addon Template", manifest.fetch("name")
  end

  test "manifest returns json for a browser html accept" do
    get "/manifest", headers: { "Accept" => "text/html" }

    assert_response :success
    assert_equal "application/json", response.media_type
    manifest = JSON.parse(response.body)
    assert_equal "Recording Studio PWA", manifest.fetch("name")
    assert_equal "/?source=pwa", manifest.fetch("start_url")
    assert_equal "/", manifest.fetch("id")
  end

  test "service worker does not register web push and skips authenticated html" do
    get pwa_service_worker_path(format: :js)

    assert_response :success
    refute_includes response.body, 'addEventListener("push"'
    refute_includes response.body, "showNotification"
    assert_includes response.body, "recording-studio-pwa-0.13.5"
    assert_includes response.body, "flat_pack"
    assert_includes response.body, "Do not cache authenticated HTML as a static app"
    assert_includes response.body, "/users/sign_in"
    refute_includes response.body, '"/pwa/install"'
    refute_includes response.body, "recording-studio-pwa-test-extension"
    assert_includes response.body, "event.respondWith(cacheFirst(request))"
    assert_includes response.body, "event.respondWith(networkFirstIcon(request))"
    refute_includes response.body, "isFlatpackAsset(url) || isPublicIcon(url)"
    assert_includes response.body, "const PUBLIC_ICON_PATHS = new Set("
    assert_includes response.body, '"/icon.png"'
    assert_includes response.body, '"/icon.svg"'
    refute_includes response.body, 'url.pathname === "/icon.png"'
  end

  test "manifest omits maskable icon when maskable_icon_path is false" do
    original = RecordingStudioPwa.configuration.maskable_icon_path
    RecordingStudioPwa.configuration.maskable_icon_path = false

    get pwa_manifest_path(format: :json)

    assert_response :success
    icons = JSON.parse(response.body).fetch("icons")
    assert_equal 1, icons.size
    refute icons.first.key?("purpose")
    assert_nil RecordingStudioPwa.maskable_icon_path
    assert_equal %w[/icon.png /icon.svg], RecordingStudioPwa.public_icon_paths

    get pwa_service_worker_path(format: :js)

    assert_response :success
    assert_includes response.body, "recording-studio-pwa-0.13.5"
    assert_includes response.body, '"/icon.png"'
    assert_includes response.body, '"/icon.svg"'
    refute_includes response.body, '"/icon-maskable.png"'
  ensure
    RecordingStudioPwa.configuration.maskable_icon_path = original
  end

  test "service worker includes a configured maskable icon path" do
    original = RecordingStudioPwa.configuration.maskable_icon_path
    RecordingStudioPwa.configuration.maskable_icon_path = "/icon-maskable.png"

    get pwa_service_worker_path(format: :js)

    assert_response :success
    assert_includes response.body, '"/icon-maskable.png"'
    assert_includes response.body, "PUBLIC_ICON_PATHS.has(url.pathname)"
    assert_includes response.body, "event.respondWith(networkFirstIcon(request))"
  ensure
    RecordingStudioPwa.configuration.maskable_icon_path = original
  end

  test "service worker template body is unchanged" do
    template = RecordingStudioPwa::Engine.root.join("app/views/pwa/service-worker.js.erb")
    digest = Digest::SHA256.file(template).hexdigest

    assert_equal "90e02d2b7f9342c162f5892ec9f5e414ba93cb0720c7da0c1262e60f3dda1ac8", digest
    assert_empty RecordingStudioPwa::InstallSlice.service_worker_routes
    refute_includes RecordingStudioPwa::Configuration::DEFAULTS.fetch(:public_page_paths), RecordingStudioPwa::INSTALL_PATH
    refute_includes RecordingStudioPwa::Configuration::DEFAULTS.fetch(:public_page_paths), RecordingStudioPwa::LAUNCH_PATH
  end

  test "service worker output is unchanged when no extensions are registered" do
    original = RecordingStudioPwa.instance_variable_get(:@service_worker_extensions)
    RecordingStudioPwa.instance_variable_set(:@service_worker_extensions, [])

    get pwa_service_worker_path(format: :js)

    assert_response :success
    assert_includes response.body, "Do not cache authenticated HTML as a static app"
    assert_includes response.body, "networkFirstPublicPage"
    refute_includes response.body, "recording-studio-pwa-test-extension"
    assert_match(/event\.respondWith\(networkFirstPublicPage\(request\)\);\s*\}\s*\}\);\s*\z/m, response.body)
  ensure
    RecordingStudioPwa.instance_variable_set(:@service_worker_extensions, original)
  end

  test "service worker renders a registered extension partial" do
    original = RecordingStudioPwa.instance_variable_get(:@service_worker_extensions)
    RecordingStudioPwa.instance_variable_set(:@service_worker_extensions, [])
    RecordingStudioPwa.register_service_worker_extension("pwa/service_worker_extension_test")

    get pwa_service_worker_path(format: :js)

    assert_response :success
    marker = "recording-studio-pwa-test-extension"
    fetch_handler = "event.respondWith(networkFirstPublicPage(request));"
    assert_includes response.body, marker
    assert_operator response.body.index(fetch_handler), :<, response.body.index(marker)
  ensure
    RecordingStudioPwa.instance_variable_set(:@service_worker_extensions, original)
  end

  test "layout head exposes serviceWorkerReady from the registration promise" do
    get root_path

    assert_response :success
    assert_includes response.body, "window.RecordingStudioPwa = window.RecordingStudioPwa || {}"
    assert_includes response.body, "window.RecordingStudioPwa.serviceWorkerReady"
    assert_includes response.body, "navigator.serviceWorker.ready"
    assert_includes response.body, 'if ("serviceWorker" in navigator)'
    assert_install_prompt_capture
  end

  private

  def assert_install_prompt_capture
    assert_includes response.body, "beforeinstallprompt"
    assert_includes response.body, "installPromptListening"
    assert_includes response.body, "deferredPrompt"
    assert_includes response.body, "recording-studio-pwa:install-available"
  end

  def assert_install_page_back_without_close
    assert_select "nav[aria-label='Page navigation'] a", count: 1
    assert_select "nav[aria-label='Page navigation'] a[href='#{RecordingStudioPwa.start_url}'][aria-label='Home']",
                  count: 1
    assert_select "nav[aria-label='Page navigation'] a[aria-label='Close']", count: 0
    nav_html = css_select("nav[aria-label='Page navigation']").to_html
    refute_includes nav_html, "x-mark"
    refute_includes nav_html, "×"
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
