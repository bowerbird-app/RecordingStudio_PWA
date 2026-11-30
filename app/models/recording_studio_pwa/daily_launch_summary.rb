# frozen_string_literal: true

module RecordingStudioPwa
  class DailyLaunchSummary < ApplicationRecord
    validates :day, :root_recording_id, presence: true
    validates :platform, inclusion: { in: Platforms::NAMES }
    validates :people, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  end
end
