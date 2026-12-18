===============================================================================

RecordingStudioPwa has been installed successfully!

The engine has been mounted at /recording_studio_pwa in your application.
Rails PWA routes for /manifest and /service-worker have been added.

If you use Tailwind CSS:
1. Run 'bin/rails tailwindcss:build' to rebuild your CSS with RecordingStudioPwa styles

To use the engine:
1. Include RecordingStudioPwa::UsesPwaLayout (or call recording_studio_layout)
   so host pages get the shared Recording Studio chrome plus the PWA head tags.
2. Start your Rails server
3. Visit http://localhost:3000/recording_studio_pwa

The gem owns `/pwa/install`. Installing the gem does not enable it. Add this on the types that should offer the page and the shortcut:

    recording_studio_pwa_slices { slice :install }

Delete a host copy of that page, route, and slice class. Do not add `/pwa/install` to `public_page_paths`. Set `config.plugin_directory = true` only when `recording_studio_plugins` is loaded. The Plugins row is a viewer action (Install shows for `:view` members on Plugins 0.14.2). Optional manifest screenshots are `config.screenshots`. Optional `config.maskable_icon_path` is the full-bleed Android adaptive icon; blank uses `icon_path`; `false` omits the maskable manifest entry. If you override `recording_studio/_default_layout_head`, render `recording_studio_pwa/capture_install_prompt` so Chrome can still offer Install after a Turbo visit.

===============================================================================
