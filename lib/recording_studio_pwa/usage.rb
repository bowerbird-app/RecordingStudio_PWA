# frozen_string_literal: true

module RecordingStudioPwa
  module Usage
    CHART_DAYS = 30

    module_function

    def people_seen
      return 0 unless InstalledPerson.table_ready?

      InstalledPerson.count
    end

    def active_people(since:)
      return 0 unless InstalledPerson.table_ready?

      InstalledPerson.where(last_seen_at: since..).count
    end

    def daily_series(ending: Time.current.utc.to_date, days: CHART_DAYS)
      start_day = ending - (days - 1)
      counts = daily_counts(start_day, ending)
      data = (start_day..ending).map { |day| { x: day, y: counts.fetch(day, 0) } }
      [{ name: "People", data: data }]
    end

    def platform_series(ending: Time.current.utc.to_date, days: CHART_DAYS)
      start_day = ending - (days - 1)
      counts = platform_counts(start_day, ending)
      data = Platforms::NAMES.map { |name| { x: Platforms.label(name), y: counts.fetch(name, 0) } }
      [{ name: "People", data: data }]
    end

    def daily_counts(start_day, end_day)
      return {} unless DailyLaunchSummary.table_ready?

      DailyLaunchSummary.where(day: start_day..end_day).group(:day).sum(:people).transform_keys do |day|
        day.respond_to?(:to_date) ? day.to_date : day
      end
    end

    def platform_counts(start_day, end_day)
      return {} unless DailyLaunchSummary.table_ready?

      DailyLaunchSummary.where(day: start_day..end_day).group(:platform).sum(:people)
    end
  end
end
