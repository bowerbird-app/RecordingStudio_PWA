# frozen_string_literal: true

module RecordingStudioPwa
  class LaunchLog < ApplicationRecord
    self.primary_key = %i[id occurred_at]

    validates :user_id, :root_recording_id, :occurred_at, presence: true
    validates :platform, inclusion: { in: Platforms::NAMES }
  end
end
