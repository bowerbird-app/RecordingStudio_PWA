# frozen_string_literal: true

module InstalledAppSample
  # Weighted toward phones. 24 people: 9 Apple, 9 Android, 3 Computer, 3 Other.
  PLATFORMS = %w[ios ios android android desktop ios android other].freeze
  # Oldest day first. A rise, a soft dip, then a recovery. Neighboring days stay close.
  LEVELS = [
    6, 7, 7, 8, 9, 8, 9,
    10, 11, 10, 12, 11, 12, 13,
    12, 11, 10, 9, 8, 8, 9,
    10, 10, 11, 12, 11, 12, 11, 10, 11
  ].freeze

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
      total = daily_total(ago)
      remaining = total
      shares = {}
      { "ios" => 0.45, "android" => 0.35, "desktop" => 0.15 }.each do |platform, share|
        people = [ (total * share).round, remaining ].min
        shares[platform] = people
        remaining -= people
      end
      shares["other"] = remaining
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

  def daily_total(ago)
    LEVELS[LEVELS.length - 1 - ago]
  end
end
