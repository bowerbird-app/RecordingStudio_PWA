# frozen_string_literal: true

module RecordingStudioPwa
  module WebApp
    module PublicIconPaths
      ALWAYS_INCLUDED = ["/icon.png", "/icon.svg"].freeze

      module_function

      def call(*paths)
        (paths + ALWAYS_INCLUDED).compact.filter_map { |path| pathname_without_query(path) }.uniq
      end

      def pathname_without_query(path)
        stripped = path.to_s.strip
        return if stripped.empty?

        uri = URI.parse(stripped)
        uri.path.presence || stripped.split("?", 2).first
      rescue URI::InvalidURIError
        stripped.split("?", 2).first.presence
      end
    end
  end
end
