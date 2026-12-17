# frozen_string_literal: true

module RecordingStudioPwa
  module WebApp
    module Icons
      module_function

      def call(icon_path, maskable_icon_path)
        entries = [
          { "src" => IconSrc.call(icon_path), "type" => "image/png", "sizes" => "512x512" }
        ]
        return entries unless maskable_icon_path.present?

        entries << {
          "src" => IconSrc.call(maskable_icon_path),
          "type" => "image/png",
          "sizes" => "512x512",
          "purpose" => "maskable"
        }
      end
    end
  end
end
