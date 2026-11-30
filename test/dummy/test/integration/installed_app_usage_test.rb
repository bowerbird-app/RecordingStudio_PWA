# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class InstalledAppUsageTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    RecordingStudioPwa::InstalledPerson.delete_all
    RecordingStudioPwa::DailyLaunchSummary.delete_all
    @user = User.create!(
      email: "pwa-usage-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    @workspace = Workspace.create!(name: "Usage #{SecureRandom.hex(4)}")
    @root = grant_workspace_access!(actor: @user, workspace: @workspace)
    @day = Time.utc(2026, 11, 29, 16, 0, 0)
  end

  test "anonymous launch is ignored" do
    assert_no_difference -> { RecordingStudioPwa::InstalledPerson.count } do
      assert_no_difference -> { RecordingStudioPwa::LaunchLog.count } do
        post pwa_launch_path, params: { platform: "ios" }, as: :json
      end
    end

    assert_response :no_content
  end

  test "signed-in launch records the person and one log row for the utc day" do
    sign_in @user

    travel_to @day do
      assert_difference -> { RecordingStudioPwa::InstalledPerson.count }, 1 do
        assert_difference -> { RecordingStudioPwa::LaunchLog.count }, 1 do
          post pwa_launch_path, params: { platform: "ios" }, as: :json
        end
      end

      assert_response :no_content
      person = RecordingStudioPwa::InstalledPerson.find_by!(user_id: @user.id)
      log = RecordingStudioPwa::LaunchLog.find_by!(user_id: @user.id)
      assert_equal "ios", person.platform
      assert_equal @day, person.first_seen_at
      assert_equal @day, person.last_seen_at
      assert_equal "ios", log.platform
      assert_equal @root.id, log.root_recording_id
      assert_equal Time.utc(2026, 11, 29), log.occurred_at
      assert_equal @user.id, log.user_id

      assert_no_difference -> { RecordingStudioPwa::LaunchLog.count } do
        post pwa_launch_path, params: { platform: "android" }, as: :json
      end

      assert_equal "ios", person.reload.platform
      assert_equal @day, person.last_seen_at
    end
  end

  test "a later utc day updates the person and writes another log row" do
    sign_in @user

    travel_to @day do
      post pwa_launch_path, params: { platform: "desktop" }, as: :json
    end

    travel_to @day + 1.day do
      post pwa_launch_path, params: { platform: "desktop" }, as: :json
    end

    person = RecordingStudioPwa::InstalledPerson.find_by!(user_id: @user.id)
    assert_equal (@day + 1.day), person.last_seen_at
    assert_equal 2, RecordingStudioPwa::LaunchLog.where(user_id: @user.id).count
  end

  test "unknown platforms are stored as other and a launch without a root skips the log" do
    stranger = User.create!(
      email: "pwa-stranger-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    sign_in stranger

    assert_difference -> { RecordingStudioPwa::InstalledPerson.count }, 1 do
      assert_no_difference -> { RecordingStudioPwa::LaunchLog.count } do
        post pwa_launch_path, params: { platform: "browser" }, as: :json
      end
    end

    person = RecordingStudioPwa::InstalledPerson.find_by!(user_id: stranger.id)
    assert_equal "other", person.platform
  end

  test "daily aggregation counts one person per root and platform" do
    sign_in @user
    other = User.create!(
      email: "pwa-other-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    Current.actor = @user
    result = RecordingStudioAccessible.grant_access(
      recording: @root,
      actor: other,
      role: :view,
      manager_actor: @user
    )
    raise result.error if result.respond_to?(:failure?) && result.failure?

    travel_to @day do
      post pwa_launch_path, params: { platform: "ios" }, as: :json
      sign_in other
      post pwa_launch_path, params: { platform: "ios" }, as: :json
    end

    day = Date.new(2026, 11, 29)
    RecordingStudioLogs.aggregate_day!(day)

    summary = RecordingStudioPwa::DailyLaunchSummary.find_by!(
      day: day,
      root_recording_id: @root.id,
      platform: "ios"
    )
    assert_equal 2, summary.people
    assert_equal 2, RecordingStudioPwa::Usage.daily_counts(day, day).fetch(day)
    assert_equal 2, RecordingStudioPwa::Usage.platform_counts(day, day).fetch("ios")
  end

  test "usage counts people seen and people active in the last week and month" do
    now = Time.utc(2026, 11, 30, 12, 0, 0)
    seen = lambda do |user, ago|
      RecordingStudioPwa::InstalledPerson.create!(
        user_id: user.id,
        platform: "desktop",
        first_seen_at: now - ago,
        last_seen_at: now - ago
      )
    end
    week_user = User.create!(
      email: "pwa-week-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    month_user = User.create!(
      email: "pwa-month-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    old_user = User.create!(
      email: "pwa-old-#{SecureRandom.hex(4)}@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    travel_to now do
      seen.call(@user, 1.hour)
      seen.call(week_user, 6.days)
      seen.call(month_user, 20.days)
      seen.call(old_user, 40.days)

      assert_equal 4, RecordingStudioPwa::Usage.people_seen
      assert_equal 2, RecordingStudioPwa::Usage.active_people(since: 7.days.ago)
      assert_equal 3, RecordingStudioPwa::Usage.active_people(since: 30.days.ago)

      labels = RecordingStudioPwa::Usage.daily_series(ending: Date.new(2026, 11, 30)).first[:data].pluck(:x)
      assert_equal ["Nov 1", "Nov 30"], [labels.first, labels.last]
      assert_equal 30, labels.size
      assert_equal "Nov 15", labels[14]
      assert labels.none?(&:empty?)

      chart_options = RecordingStudioPwa::Admin.daily_chart_options
      assert_equal 4, chart_options[:max_category_labels]
      assert_equal labels, chart_options.dig(:xaxis, :categories)
      assert_equal "dataPoints", chart_options.dig(:xaxis, :tickAmount)
      assert_equal false, chart_options.dig(:xaxis, :labels, :hideOverlappingLabels)

      devices = RecordingStudioPwa::Usage.platform_series.first[:data]
      assert_equal 4, devices.sum { |point| point[:y] }
      assert_equal 4, devices.find { |point| point[:x] == "Computer" }[:y]
    end

    RecordingStudioPwa::DailyLaunchSummary.create!(
      day: Date.new(2026, 11, 30),
      root_recording_id: @root.id,
      platform: "ios",
      people: 40
    )
    assert_equal 4, RecordingStudioPwa::Usage.platform_series.first[:data].sum { |point| point[:y] }
  end

  test "retention drops people last seen more than 13 months ago" do
    now = Time.utc(2026, 11, 30, 12, 0, 0)
    RecordingStudioPwa::InstalledPerson.create!(
      user_id: @user.id,
      platform: "ios",
      first_seen_at: now - 14.months,
      last_seen_at: now - 14.months
    )

    travel_to now do
      assert_equal 1, RecordingStudioPwa::Retention.prune!
      assert_nil RecordingStudioPwa::InstalledPerson.find_by(user_id: @user.id)
    end
  end

  test "signed-in pages send the launch report and the service worker does not cache it" do
    sign_in @user
    get root_path

    assert_response :success
    assert_includes response.body, RecordingStudioPwa::LAUNCH_PATH
    assert_includes response.body, "navigator.standalone"
    assert_includes response.body, "display-mode: "
    assert_includes response.body, "standalone"
    assert_includes response.body, "fullscreen"
    assert_includes response.body, "minimal-ui"
    assert_includes response.body, "window-controls-overlay"
    assert_includes response.body, "sessionStorage"
    assert_includes response.body, "keepalive"
    assert_includes response.body, "X-CSRF-Token"

    sign_out @user
    get pwa_install_path
    assert_response :success
    refute_includes response.body, "recording-studio-pwa-launch"

    get pwa_service_worker_path(format: :js)
    assert_response :success
    assert_includes response.body, "isLaunchReport"
    assert response.body.index("isLaunchReport(url)") < response.body.index("cacheFirst(request)")
    set_line = response.body[/const PUBLIC_PAGE_PATHS = new Set\((.*?)\);/m, 1]
    refute_includes set_line, RecordingStudioPwa::LAUNCH_PATH
    refute_includes set_line, RecordingStudioPwa::INSTALL_PATH
  end

  test "admin section shows installed app counts" do
    grant_installed_app_admin!(@user)

    RecordingStudioPwa::InstalledPerson.create!(
      user_id: @user.id,
      platform: "ios",
      first_seen_at: Time.current,
      last_seen_at: Time.current
    )

    sign_in @user
    get "/admin/sections/installed_app"

    assert_response :success
    assert_includes response.body, "Installed app"
    assert_includes response.body, "This week"
    assert_includes response.body, "This month"
    assert_includes response.body, "Each day"
    assert_includes response.body, "By device"

    get "/admin/sections/installed_app/widgets/widgets.recording_studio_pwa.people",
        params: { widget_usage_index: 0, widget_view_variant: "__default__" }

    assert_response :success
    assert_includes response.body, ">1<"

    travel_to Time.utc(2026, 11, 30, 12, 0, 0) do
      get "/admin/sections/installed_app/widgets/widgets.recording_studio_pwa.daily",
          params: { widget_usage_index: 3, widget_view_variant: "__default__" }
    end

    assert_response :success
    assert_includes response.body, "max-category-labels-value=\"4\""
    assert_match(/hideOverlappingLabels(?:\\?&quot;|\\?")?:false/, response.body)
    assert_includes response.body, "Nov 1"
    assert_includes response.body, "Nov 15"
    assert_includes response.body, "Nov 30"
    refute_includes response.body, "&quot;x&quot;:&quot;&quot;"

    get "/admin/sections/installed_app/widgets/widgets.recording_studio_pwa.devices",
        params: { widget_usage_index: 4, widget_view_variant: "__default__" }

    assert_response :success
    assert_includes response.body, "Apple"
    assert_includes response.body, "&quot;y&quot;:1"
  end

  private

  def grant_installed_app_admin!(actor)
    admin_root = AdminRoot.find_or_create_by!(name: "Admin")
    recording = RecordingStudio::Recording.kept.find_by(recordable: admin_root)
    if recording.nil?
      recording = RecordingStudio.create_root_recording!(admin_root, actor: actor)
      result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
      raise result.error if result.respond_to?(:failure?) && result.failure?

      return
    end

    return if RecordingStudioAccessible.authorized?(actor: actor, recording: recording, role: :admin)

    manager = User.find_by!(email: "admin@admin.com")
    previous_actor = Current.actor
    Current.actor = manager
    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: :admin,
      manager_actor: manager
    )
    raise result.error if result.respond_to?(:failure?) && result.failure?
  ensure
    Current.actor = previous_actor if binding.local_variable_defined?(:previous_actor)
  end
end
