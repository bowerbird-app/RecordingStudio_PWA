# frozen_string_literal: true

module RecordingStudioPwa
  module LogsRegistration
    AGGREGATABLE = {
      root_recording_id: { filter: [:eq], group: true },
      platform: { filter: [:eq], group: true }
    }.freeze

    module_function

    def sync
      return unless defined?(::RecordingStudioLogs)

      RecordLaunch.prepare_launch_log
      register_log
      register_summary
      RecordingStudioLogs.finalize!
    end

    def register_log
      RecordingStudioLogs.register(
        model: "RecordingStudioPwa::LaunchLog",
        timestamp_column: :occurred_at,
        retention: 90.days,
        root_column: :root_recording_id,
        partition_interval: :monthly,
        owner: LOG_OWNER,
        aggregatable: AGGREGATABLE
      )
    end

    def register_summary
      RecordingStudioLogs.aggregate(
        source: "RecordingStudioPwa::LaunchLog",
        name: LAUNCH_AGGREGATION,
        summary_model: "RecordingStudioPwa::DailyLaunchSummary",
        group_by: %i[root_recording_id platform],
        measurements: { people: :count },
        interval: :daily,
        owner: LOG_OWNER
      )
    end
  end
end
