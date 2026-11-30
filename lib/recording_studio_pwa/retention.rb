# frozen_string_literal: true

module RecordingStudioPwa
  module Retention
    WINDOW = 13.months

    module_function

    def prune!(now: Time.current)
      return 0 unless InstalledPerson.table_ready?

      InstalledPerson.where(last_seen_at: ...(now - WINDOW)).delete_all
    end
  end
end
