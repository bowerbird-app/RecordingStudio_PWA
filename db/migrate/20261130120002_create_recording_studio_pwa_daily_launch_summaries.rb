# frozen_string_literal: true

class CreateRecordingStudioPwaDailyLaunchSummaries < ActiveRecord::Migration[8.1]
  def up
    require_logs!

    create_table :recording_studio_pwa_daily_launch_summaries, id: :uuid do |table|
      table.date :day, null: false
      table.uuid :root_recording_id, null: false
      table.string :platform, null: false
      table.integer :people, null: false, default: 0
      table.timestamps
    end

    RecordingStudioLogs::Schema.summary_index(
      :recording_studio_pwa_daily_launch_summaries,
      %i[day root_recording_id platform],
      name: "index_rs_pwa_daily_launches_on_day_root_platform"
    )
  end

  def down
    drop_table :recording_studio_pwa_daily_launch_summaries, if_exists: true
  end

  private

  def require_logs!
    return if defined?(RecordingStudioLogs::Schema)

    raise "Install recording_studio_logs before migrating PWA launch summaries"
  end
end
