# frozen_string_literal: true

require "test_helper"
require "open3"

class InstallPromptJsTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  PROMPT_JS = File.join(ROOT, "app/javascript/recording_studio_pwa/install_prompt.js")
  CONTROLLER_JS = File.join(ROOT, "app/javascript/recording_studio_pwa/install_controller.js")
  CAPTURE_PARTIAL = File.join(ROOT, "app/views/recording_studio_pwa/_capture_install_prompt.html.erb")
  HEAD_PARTIAL = File.join(ROOT, "app/views/recording_studio/_default_layout_head.html.erb")
  WRAP_LAYOUT = File.join(ROOT, "app/views/layouts/recording_studio_pwa.html.erb")
  IMPORTMAP = File.join(ROOT, "config/importmap.rb")
  NODE_TEST = File.join(ROOT, "test/javascript/install_prompt_test.mjs")

  def test_install_prompt_module_captures_once_at_load
    source = File.read(PROMPT_JS)

    assert_includes source, "listenForInstallPrompt()"
    assert_includes source, "if (store.installPromptListening) return"
    assert_includes source, 'window.addEventListener("beforeinstallprompt", captureInstallPrompt)'
    assert_includes source, 'window.addEventListener("appinstalled", clearInstallPrompt)'
    assert_includes source, "recordingStudioPwa().deferredPrompt = event"
    assert_includes source, "recordingStudioPwa().deferredPrompt = null"
    assert_includes source, "typeof nav?.install === \"function\""
  end

  def test_install_controller_reads_the_store_and_does_not_unbind_the_window_listener
    source = File.read(CONTROLLER_JS)

    assert_includes source, 'from "recording_studio_pwa/install_prompt"'
    assert_includes source, "listenForInstallPrompt()"
    assert_includes source, "deferredInstallPrompt"
    assert_includes source, "consumeDeferredInstallPrompt"
    assert_includes source, "nativeInstallAvailable"
    assert_includes source, "navigator.install()"
    assert_includes source, "window.addEventListener(AVAILABLE_EVENT, this.revealIfAvailable)"
    assert_includes source, "window.removeEventListener(AVAILABLE_EVENT, this.revealIfAvailable)"
    refute_includes source, "removeEventListener(\"beforeinstallprompt\""
    refute_includes source, "addEventListener(\"beforeinstallprompt\""
  end

  def test_head_and_wrap_share_the_capture_partial
    capture = File.read(CAPTURE_PARTIAL)
    head = File.read(HEAD_PARTIAL)
    wrap = File.read(WRAP_LAYOUT)
    importmap = File.read(IMPORTMAP)

    assert_includes capture, "installPromptListening"
    assert_includes capture, "beforeinstallprompt"
    assert_includes capture, "deferredPrompt"
    assert_includes capture, "recording-studio-pwa:install-available"
    assert_includes capture, "appinstalled"
    assert_includes head, 'render "recording_studio_pwa/capture_install_prompt"'
    assert_includes wrap, 'render "recording_studio_pwa/capture_install_prompt"'
    assert_includes importmap, 'pin "recording_studio_pwa/install_prompt"'
  end

  def test_node_store_keeps_one_listener_and_clears_after_prompt
    skip "node is required for install prompt behavior" unless node?

    stdout, stderr, status = Open3.capture3("node", NODE_TEST)

    assert_predicate status, :success?, "#{stderr}#{stdout}"
    assert_includes stdout, "ok"
  end

  private

  def node?
    system("node", "-v", out: File::NULL, err: File::NULL)
  end
end
