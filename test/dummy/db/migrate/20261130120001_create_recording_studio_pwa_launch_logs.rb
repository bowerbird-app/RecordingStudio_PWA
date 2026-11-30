# frozen_string_literal: true

class CreateRecordingStudioPwaLaunchLogs < ActiveRecord::Migration[8.1]
  def up
    require_logs!

    RecordingStudioLogs::Schema.partitioned_log(
      :recording_studio_pwa_launch_logs,
      timestamp_column: :occurred_at
    ) do |table|
      table.uuid :root_recording_id, null: false
      table.uuid :user_id, null: false
      table.string :platform, null: false
    end

    RecordingStudioLogs::Schema.root_and_time_index(
      :recording_studio_pwa_launch_logs,
      root_column: :root_recording_id,
      timestamp_column: :occurred_at,
      name: "index_rs_pwa_launch_logs_on_root_and_occurred_at"
    )
    add_index :recording_studio_pwa_launch_logs, %i[user_id occurred_at],
              unique: true,
              name: "index_rs_pwa_launch_logs_on_user_and_occurred_at"
  end

  def down
    drop_table :recording_studio_pwa_launch_logs, if_exists: true
  end

  private

  def require_logs!
    return if defined?(RecordingStudioLogs::Schema)

    raise "Install recording_studio_logs before migrating PWA launch logs"
  end
end
