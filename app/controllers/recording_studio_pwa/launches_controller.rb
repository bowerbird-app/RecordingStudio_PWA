# frozen_string_literal: true

module RecordingStudioPwa
  class LaunchesController < ApplicationController
    wrap_parameters false

    def create
      user = signed_in_user
      if user
        RecordLaunch.call(
          user: user,
          platform: params[:platform],
          root_recording: CurrentRoot.for(self)
        )
      end

      head :no_content
    end

    private

    def signed_in_user
      return unless respond_to?(:current_user)

      current_user
    end
  end
end
