# frozen_string_literal: true

require "test_helper"

class InstalledAppLaunchTest < Minitest::Test
  def test_platforms_stay_on_the_allowlist
    assert_equal "ios", RecordingStudioPwa::Platforms.normalize("ios")
    assert_equal "android", RecordingStudioPwa::Platforms.normalize(" Android ")
    assert_equal "desktop", RecordingStudioPwa::Platforms.normalize("DESKTOP")
    assert_equal "other", RecordingStudioPwa::Platforms.normalize("browser")
    assert_equal "other", RecordingStudioPwa::Platforms.normalize(nil)
    assert_equal "Apple", RecordingStudioPwa::Platforms.label("ios")
  end

  def test_logs_registration_is_a_no_op_without_logs
    refute defined?(RecordingStudioLogs)
    assert_nil RecordingStudioPwa::LogsRegistration.sync
  end

  def test_admin_registration_is_a_no_op_without_admin
    refute defined?(RecordingStudioAdmin)
    assert_nil RecordingStudioPwa.register_admin
  end

  def test_launch_path_is_not_a_public_page
    refute_includes RecordingStudioPwa.public_page_paths, RecordingStudioPwa::LAUNCH_PATH
    refute_includes RecordingStudioPwa.service_worker_extra_routes, RecordingStudioPwa::LAUNCH_PATH
  end
end
