# frozen_string_literal: true

require "recording_studio_pwa/web_app/icon_src"
require "recording_studio_pwa/web_app/public_icon_paths"

module RecordingStudioPwa
  module WebApp
    module_function

    def name
      # Host-owned. Never default to gem_template / Addon Template chrome.
      RecordingStudioPwa.configuration.name.presence || recording_studio_app_name ||
        I18n.t("recording_studio.pwa.web_app.default_name", default: "App")
    end

    def short_name
      RecordingStudioPwa.configuration.short_name.presence || name
    end

    def description
      RecordingStudioPwa.configuration.description.presence || name
    end

    def theme_color
      RecordingStudioPwa.configuration.theme_color.presence || Configuration::ROUNDED_THEME_COLOR
    end

    def background_color
      RecordingStudioPwa.configuration.background_color.presence || Configuration::ROUNDED_BACKGROUND_COLOR
    end

    def start_url
      RecordingStudioPwa.configuration.start_url
    end

    # The manifest id stays the scope. The query on start_url must not fork a second installed app.
    def manifest_start_url
      append_launch_source(start_url)
    end

    def scope
      RecordingStudioPwa.configuration.scope
    end

    def display
      RecordingStudioPwa.configuration.display.presence || "standalone"
    end

    def icon_path = RecordingStudioPwa.configuration.icon_path.presence || "/icon.png"
    def maskable_icon_path = RecordingStudioPwa.configuration.maskable_icon_path.presence || icon_path
    def public_icon_paths = PublicIconPaths.call(icon_path, maskable_icon_path)

    def public_page_paths
      Array(RecordingStudioPwa.configuration.public_page_paths).compact.map(&:to_s).uniq
    end

    def shortcuts
      RecordingStudioPwa.enabled_slices.flat_map { |klass| Array(klass.shortcuts) }.map { |item| stringify_keys(item) }
    end

    def screenshots
      Array(RecordingStudioPwa.configuration.screenshots).compact.map { |item| stringify_keys(item) }
    end

    def share_target
      target = RecordingStudioPwa.enabled_slices.map(&:share_target).compact.first
      stringify_keys(target) if target
    end

    def service_worker_extra_routes
      (public_page_paths + RecordingStudioPwa.enabled_slices.flat_map { |klass| Array(klass.service_worker_routes) })
        .compact
        .map(&:to_s)
        .uniq
    end

    def offline_fallback_path
      RecordingStudioPwa.enabled_slices.map(&:offline_fallback).compact.first
    end

    def manifest
      payload = base_manifest
      payload["shortcuts"] = shortcuts if shortcuts.any?
      payload["share_target"] = share_target if share_target.present?
      payload["screenshots"] = screenshots if screenshots.any?
      payload
    end

    def base_manifest
      {
        "name" => name, "short_name" => short_name, "icons" => icons,
        "id" => scope, "start_url" => manifest_start_url, "display" => display, "scope" => scope,
        "description" => description, "theme_color" => theme_color,
        "background_color" => background_color
      }
    end

    def icons
      regular_src = IconSrc.call(icon_path)
      maskable_src = IconSrc.call(maskable_icon_path)
      [
        { "src" => regular_src, "type" => "image/png", "sizes" => "512x512" },
        { "src" => maskable_src, "type" => "image/png", "sizes" => "512x512", "purpose" => "maskable" }
      ]
    end

    def recording_studio_app_name
      return unless defined?(RecordingStudio) && RecordingStudio.respond_to?(:configuration)

      config = RecordingStudio.configuration
      return unless config.respond_to?(:app_name)

      config.app_name
    end

    def append_launch_source(path)
      uri = URI.parse(path)
      pairs = URI.decode_www_form(uri.query.to_s)
      return path if pairs.any? { |key, value| key == "source" && value == "pwa" }

      pairs << %w[source pwa]
      uri.query = URI.encode_www_form(pairs)
      uri.to_s
    rescue URI::InvalidURIError
      "/?source=pwa"
    end

    def stringify_keys(value)
      case value
      when Hash then value.to_h { |key, nested| [key.to_s, stringify_keys(nested)] }
      when Array then value.map { |item| stringify_keys(item) }
      else value
      end
    end
  end
end
