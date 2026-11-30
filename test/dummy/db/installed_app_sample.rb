# frozen_string_literal: true

module InstalledAppSample
  PLATFORMS = %w[ios android desktop other].freeze

  module_function

  def seed!(root_recording)
    return if root_recording.nil?
    return unless RecordingStudioPwa::InstalledPerson.table_ready?
    return unless RecordingStudioPwa::DailyLaunchSummary.table_ready?

    now = Time.current.utc
    seed_people(now)
    seed_days(root_recording, now.to_date)
  end

  def seed_people(now)
    24.times do |index|
      user = User.find_or_create_by!(email: "installed-app-#{index}@example.com") do |record|
        record.password = "Password"
        record.password_confirmation = "Password"
      end
      last_seen = last_seen_at(index, now)
      person = RecordingStudioPwa::InstalledPerson.find_or_initialize_by(user_id: user.id)
      person.update!(
        platform: PLATFORMS[index % PLATFORMS.length],
        first_seen_at: last_seen - 10.days,
        last_seen_at: last_seen
      )
    end
  end

  def last_seen_at(index, now)
    if index < 14
      now - index.hours
    elsif index < 20
      now - (8 + index).days
    else
      now - (40 + index).days
    end
  end

  def seed_days(root_recording, today)
    RecordingStudioPwa::DailyLaunchSummary.where(root_recording_id: root_recording.id).delete_all

    30.times do |ago|
      day = today - ago
      total = 6 + ((ago * 3) % 9)
      shares = {
        "ios" => (total * 0.4).round,
        "android" => (total * 0.3).round,
        "desktop" => (total * 0.2).round
      }
      shares["other"] = total - shares.values.sum
      shares.each do |platform, people|
        next unless people.positive?

        RecordingStudioPwa::DailyLaunchSummary.create!(
          day: day,
          root_recording_id: root_recording.id,
          platform: platform,
          people: people
        )
      end
    end
  end
end
