# frozen_string_literal: true

RecordingStudioPwa.configure do |config|
  # Dummy is the Recording Studio PWA host. One installable app per host.
  config.name = "Recording Studio PWA"
  config.short_name = "Recording Studio PWA"
  config.description = "Recording Studio PWA"
  config.public_page_paths = ["/users/sign_in"]

  config.current_root = lambda do |controller|
    user = controller.current_user if controller.respond_to?(:current_user)
    next if user.nil?
    next unless defined?(RecordingStudioAccessible)

    RecordingStudio::Recording.kept.where(parent_recording_id: nil, recordable_type: "Workspace").find do |recording|
      RecordingStudioAccessible.authorized?(actor: user, recording: recording, role: :view)
    end
  end
end
