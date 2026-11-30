# frozen_string_literal: true

module RecordingStudioPwa
  module Usage
    CHART_DAYS = 30
    LABEL_EVERY = 6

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
      days_in_range = ((ending - (days - 1))..ending).to_a
      counts = daily_counts(days_in_range.first, ending)
      data = days_in_range.each_with_index.map do |day, index|
        { x: day_label(day, index: index, total: days_in_range.length), y: counts.fetch(day, 0) }
      end
      [{ name: "People", data: data }]
    end

    def platform_series
      counts = people_by_platform
      data = Platforms::NAMES.map { |name| { x: Platforms.label(name), y: counts.fetch(name, 0) } }
      [{ name: "People", data: data }]
    end

    def day_label(day, index:, total:)
      return "" unless index.zero? || index == total - 1 || (index % LABEL_EVERY).zero?

      day.strftime("%b %-d")
    end

    def people_by_platform
      return {} unless InstalledPerson.table_ready?

      InstalledPerson.group(:platform).count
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
