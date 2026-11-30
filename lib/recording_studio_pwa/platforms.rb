# frozen_string_literal: true

module RecordingStudioPwa
  module Platforms
    NAMES = %w[ios android desktop other].freeze
    LABELS = {
      "ios" => "Apple",
      "android" => "Android",
      "desktop" => "Computer",
      "other" => "Other"
    }.freeze

    module_function

    def normalize(value)
      name = value.to_s.strip.downcase
      NAMES.include?(name) ? name : "other"
    end

    def label(value)
      LABELS.fetch(normalize(value))
    end
  end
end
