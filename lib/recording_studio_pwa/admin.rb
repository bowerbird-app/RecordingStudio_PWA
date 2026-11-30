# frozen_string_literal: true

module RecordingStudioPwa
  module Admin
    module Widgets
      PEOPLE = RecordingStudioAdmin::Widget.new("widgets.recording_studio_pwa.people", blast_radius: :site) do
        type :number
        title { I18n.t("recording_studio.pwa.admin.people.title") }
        info { I18n.t("recording_studio.pwa.admin.people.info") }
        value { Usage.people_seen }
        hide_change
        hide_period
      end

      WEEK = RecordingStudioAdmin::Widget.new("widgets.recording_studio_pwa.week", blast_radius: :site) do
        type :number
        title { I18n.t("recording_studio.pwa.admin.week.title") }
        info { I18n.t("recording_studio.pwa.admin.week.info") }
        value { Usage.active_people(since: 7.days.ago) }
        hide_change
        hide_period
      end

      MONTH = RecordingStudioAdmin::Widget.new("widgets.recording_studio_pwa.month", blast_radius: :site) do
        type :number
        title { I18n.t("recording_studio.pwa.admin.month.title") }
        info { I18n.t("recording_studio.pwa.admin.month.info") }
        value { Usage.active_people(since: 30.days.ago) }
        hide_change
        hide_period
      end

      DAILY = RecordingStudioAdmin::Widget.new("widgets.recording_studio_pwa.daily", blast_radius: :site) do
        type :chart
        title { I18n.t("recording_studio.pwa.admin.daily.title") }
        info { I18n.t("recording_studio.pwa.admin.daily.info") }
        chart_type :area
        hide_change
        series { Usage.daily_series }
        chart_options { Admin.daily_chart_options }
      end

      DEVICES = RecordingStudioAdmin::Widget.new("widgets.recording_studio_pwa.devices", blast_radius: :site) do
        type :chart
        title { I18n.t("recording_studio.pwa.admin.devices.title") }
        info { I18n.t("recording_studio.pwa.admin.devices.info") }
        chart_type :bar
        hide_change
        series { Usage.platform_series }
        chart_options { { height: 220 } }
      end
    end

    class InstalledAppSection < RecordingStudioAdmin::Section
      key "installed_app"
      icon :chart_bar
      title { I18n.t("recording_studio.pwa.admin.section.title") }
      subtitle { I18n.t("recording_studio.pwa.admin.section.subtitle") }
      blast_radius :site

      widget "widgets.recording_studio_pwa.people"
      widget "widgets.recording_studio_pwa.week"
      widget "widgets.recording_studio_pwa.month"
      widget "widgets.recording_studio_pwa.daily"
      widget "widgets.recording_studio_pwa.devices"
    end

    module_function

    def daily_chart_options
      labels = Usage.daily_series.first.fetch(:data).map { |point| point.fetch(:x) }
      axis_labels = { rotate: 0, hideOverlappingLabels: false }
      {
        height: 220,
        max_category_labels: 6,
        xaxis: { type: "category", tickAmount: "dataPoints", categories: labels, labels: axis_labels },
        grid: { padding: { left: 12, right: 20 } }
      }
    end

    def register!
      return unless defined?(::RecordingStudioAdmin)

      RecordingStudioAdmin.register_widget(Widgets::PEOPLE)
      RecordingStudioAdmin.register_widget(Widgets::WEEK)
      RecordingStudioAdmin.register_widget(Widgets::MONTH)
      RecordingStudioAdmin.register_widget(Widgets::DAILY)
      RecordingStudioAdmin.register_widget(Widgets::DEVICES)
      RecordingStudioAdmin.register_section(InstalledAppSection)
    end
  end
end
