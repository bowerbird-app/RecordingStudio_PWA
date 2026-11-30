# frozen_string_literal: true

admin_recording = lambda do
  admin_root = AdminRoot.find_by(name: "Admin")
  next unless admin_root

  RecordingStudio::Recording.kept.find_by(recordable: admin_root)
end

RecordingStudioAdmin.configure do |config|
  config.default_mount_path = "/admin"
  config.authentication_method = :authenticate_user!
  config.current_actor_method = :current_user
  config.access_recording_resolver = ->(_context) { admin_recording.call }
  config.current_root_recording_resolver = ->(_context) { admin_recording.call }
end
