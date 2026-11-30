# frozen_string_literal: true

module RecordingStudioPwa
  class ApplicationRecord < ActiveRecord::Base
    self.abstract_class = true

    def self.table_ready?
      table_exists?
    rescue ActiveRecord::ActiveRecordError
      false
    end
  end
end
