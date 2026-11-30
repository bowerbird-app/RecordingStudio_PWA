# frozen_string_literal: true

module RecordingStudioPwa
  module CurrentRoot
    module_function

    def for(controller)
      from_configuration(controller) || from_switchable(controller)
    end

    def from_configuration(controller)
      reader = RecordingStudioPwa.configuration.current_root
      return if reader.nil?

      reader.respond_to?(:call) ? reader.call(controller) : reader
    end

    def from_switchable(controller)
      return unless defined?(RecordingStudio::RootSwitchable)
      return unless controller.respond_to?(:current_root_recording, true)

      controller.current_root_recording
    rescue StandardError
      nil
    end
  end
end
