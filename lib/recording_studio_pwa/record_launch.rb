# frozen_string_literal: true

module RecordingStudioPwa
  module RecordLaunch
    module_function

    def call(user:, platform:, root_recording: nil, now: Time.current)
      user_id = user_id_for(user)
      return if user_id.blank?

      now = now.utc
      platform = Platforms.normalize(platform)
      remember_person(user_id, platform, now)
      remember_launch(user_id, platform, root_recording, now.beginning_of_day)
    end

    def user_id_for(user)
      return if user.nil?
      return user.id if user.respond_to?(:id)

      user
    end

    def remember_person(user_id, platform, now)
      person = InstalledPerson.find_by(user_id: user_id)
      return create_person(user_id, platform, now) if person.nil?
      return person if person.last_seen_at.utc.to_date >= now.to_date

      person.update!(platform: platform, last_seen_at: now)
      person
    end

    def create_person(user_id, platform, now)
      InstalledPerson.create!(
        user_id: user_id,
        platform: platform,
        first_seen_at: now,
        last_seen_at: now
      )
    rescue ActiveRecord::RecordNotUnique
      InstalledPerson.find_by!(user_id: user_id)
    end

    def remember_launch(user_id, platform, root_recording, day)
      return unless defined?(::RecordingStudioLogs)
      return unless LaunchLog.table_ready?

      root_id = root_recording.respond_to?(:id) ? root_recording.id : nil
      return if root_id.blank?

      prepare_launch_log
      insert_launch(user_id, platform, root_id, day)
    end

    def insert_launch(user_id, platform, root_id, day)
      LaunchLog.create!(
        user_id: user_id,
        platform: platform,
        root_recording_id: root_id,
        occurred_at: day
      )
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    def prepare_launch_log
      return unless defined?(RecordingStudioLogs::EnsuresPartition)
      return if LaunchLog.include?(RecordingStudioLogs::EnsuresPartition)

      LaunchLog.include(RecordingStudioLogs::EnsuresPartition)
    end
  end
end
