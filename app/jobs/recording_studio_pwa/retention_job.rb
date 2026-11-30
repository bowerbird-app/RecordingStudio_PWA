# frozen_string_literal: true

module RecordingStudioPwa
  class RetentionJob < ActiveJob::Base
    queue_as :default

    def perform
      Retention.prune!
    end
  end
end
