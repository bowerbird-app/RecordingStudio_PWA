# frozen_string_literal: true

module RecordingStudioPwa
  # Admin stores chart options as JSON. FlatPack reads max_category_labels as a
  # component argument, then blanks extra category labels in the browser.
  module FlatpackChartLabels
    def self.install!
      component = FlatPack::Chart::Component
      return if component < self

      component.prepend(self)
    end

    def initialize(*, **keywords)
      super(*, **FlatpackChartLabels.lift_category_labels(keywords))
    end

    def self.lift_category_labels(keywords)
      options = keywords[:options]
      return keywords unless keywords[:max_category_labels].nil? && options.is_a?(Hash)

      count = options[:max_category_labels] || options["max_category_labels"]
      return keywords unless count

      keywords.merge(
        options: options.except(:max_category_labels, "max_category_labels"),
        max_category_labels: count
      )
    end
  end
end
