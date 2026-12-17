# frozen_string_literal: true

require "recording_studio"
require "recording_studio_pwa/version"
require "recording_studio_pwa/engine"
require "recording_studio_pwa/configuration"
require "recording_studio_pwa/registry"
require "recording_studio_pwa/slice"
require "recording_studio_pwa/allows_pwa_slices"
require "recording_studio_pwa/uses_pwa_layout"
require "recording_studio_pwa/web_app"
require "recording_studio_pwa/install_slice"
require "recording_studio_pwa/install_copy"
require "recording_studio_pwa/plugin_directory"
require "recording_studio_pwa/host_install"
require "recording_studio_pwa/platforms"
require "recording_studio_pwa/current_root"
require "recording_studio_pwa/record_launch"
require "recording_studio_pwa/flatpack_chart_labels"
require "recording_studio_pwa/usage"
require "recording_studio_pwa/retention"
require "recording_studio_pwa/logs_registration"

module RecordingStudioPwa
  INSTALL_PATH = "/pwa/install"
  LAUNCH_PATH = "/pwa/launches"
  LAUNCH_AGGREGATION = "pwa/daily_active_users"
  LOG_OWNER = "recording_studio_pwa"

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
    end

    def registry
      @registry ||= Registry.new
    end

    def register_slice(klass)
      registry.register(klass)
    end

    def prepare
      register_slice(InstallSlice)
      PluginDirectory.sync
      LogsRegistration.sync
      register_admin
    end

    def register_admin
      return unless defined?(::RecordingStudioAdmin)

      require "recording_studio_pwa/admin"
      Admin.register!
    end

    def register_service_worker_extension(partial_path)
      path = partial_path.to_s
      extensions = (@service_worker_extensions ||= [])
      extensions << path unless extensions.include?(path)
      path
    end

    def service_worker_extensions
      Array(@service_worker_extensions).dup
    end

    def slice_for(key)
      registry.slice_for(key)
    end

    def slices
      registry.slices.dup
    end

    def normalize_slice_keys(keys)
      Array(keys).compact.map(&:to_s).uniq
    end

    def enabled_slice_keys_for(recordable_class)
      return [] unless recordable_class.respond_to?(:recording_studio_pwa_slice_keys)

      normalize_slice_keys(recordable_class.recording_studio_pwa_slice_keys)
    end

    def slice_enabled?(key, recordable_class: nil)
      return false unless slice_for(key)
      return enabled_slice_keys_for(recordable_class).include?(key.to_s) if recordable_class

      recordable_classes_with_slices.any? do |klass|
        enabled_slice_keys_for(klass).include?(key.to_s)
      end
    end

    def enabled_slices
      slices.values.select { |klass| slice_enabled?(klass.key) }
    end

    def web_app_name = WebApp.name
    def web_app_short_name = WebApp.short_name
    def web_app_description = WebApp.description
    def theme_color = WebApp.theme_color
    def background_color = WebApp.background_color
    def start_url = WebApp.start_url
    def scope = WebApp.scope
    def display = WebApp.display
    def icon_path = WebApp.icon_path
    def maskable_icon_path = WebApp.maskable_icon_path
    def public_icon_paths = WebApp.public_icon_paths
    def public_page_paths = WebApp.public_page_paths
    def manifest_shortcuts = WebApp.shortcuts
    def manifest_share_target = WebApp.share_target
    def service_worker_extra_routes = WebApp.service_worker_extra_routes
    def offline_fallback_path = WebApp.offline_fallback_path
    def web_app_manifest = WebApp.manifest

    private

    def recordable_classes_with_slices
      return [] unless defined?(ActiveRecord::Base)

      ActiveRecord::Base.descendants.select do |klass|
        klass.respond_to?(:recording_studio_pwa_slice_keys)
      end
    end
  end
end
