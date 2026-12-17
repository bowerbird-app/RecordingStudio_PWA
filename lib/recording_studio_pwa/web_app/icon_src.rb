# frozen_string_literal: true

require "digest"

module RecordingStudioPwa
  module WebApp
    module IconSrc
      module_function

      def call(path)
        uri = URI.parse(path)
        return path unless local?(path, uri)
        return path if versioned?(uri)

        append_digest(uri) || path
      rescue URI::InvalidURIError
        path
      end

      def local?(path, uri)
        uri.host.nil? && path.start_with?("/")
      end

      def versioned?(uri)
        URI.decode_www_form(uri.query.to_s).any? { |key, _value| key == "v" }
      end

      def append_digest(uri)
        file_path = public_file(uri.path)
        return unless file_path

        pairs = URI.decode_www_form(uri.query.to_s)
        pairs << ["v", Digest::SHA256.file(file_path).hexdigest.first(12)]
        uri.query = URI.encode_www_form(pairs)
        uri.to_s
      end

      def public_file(path)
        return unless defined?(Rails) && Rails.respond_to?(:root) && Rails.root

        file_path = Rails.root.join("public", path.delete_prefix("/"))
        file_path if File.file?(file_path)
      end
    end
  end
end
