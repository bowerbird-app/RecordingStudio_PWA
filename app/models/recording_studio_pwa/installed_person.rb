# frozen_string_literal: true

module RecordingStudioPwa
  class InstalledPerson < ApplicationRecord
    validates :user_id, :first_seen_at, :last_seen_at, presence: true
    validates :platform, inclusion: { in: Platforms::NAMES }
  end
end
