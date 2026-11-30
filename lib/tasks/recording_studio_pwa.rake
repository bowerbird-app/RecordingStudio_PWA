# frozen_string_literal: true

namespace :recording_studio_pwa do
  desc "Drop installed-app people last seen more than 13 months ago"
  task prune_installed_people: :environment do
    removed = RecordingStudioPwa::Retention.prune!
    puts "Removed #{removed} installed-app #{'person'.pluralize(removed)}"
  end
end
