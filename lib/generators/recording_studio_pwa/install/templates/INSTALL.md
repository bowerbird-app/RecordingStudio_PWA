RecordingStudioPwa install complete.

Next steps:

1. Review config/initializers/recording_studio_pwa.rb and set the host app name (`config.name` / `config.short_name`), theme color, and public page paths. The gem reads the host name (or Recording Studio `app_name`) and does not ship Addon Template as a default.
2. If you use environment-specific settings, create config/recording_studio_pwa.yml.
3. Confirm the host routes include `rails/pwa#manifest` and `rails/pwa#service_worker`.
4. Use `RecordingStudioPwa::UsesPwaLayout` or `recording_studio_layout` so pages get the shared Recording Studio chrome and the PWA head tags. Do not copy the default layout into the host app.
5. PWA chrome does not need extra database tables. Only run `bin/rails generate recording_studio_pwa:migrations` if you still want the sample engine tables.
6. Apply any pending migrations with `bin/rails db:migrate`.
7. Run `bin/rails tailwindcss:build` if you use Tailwind CSS.
8. The gem owns `/pwa/install`. Enable it with `recording_studio_pwa_slices { slice :install }` on the types that should offer the page and the manifest shortcut. Delete any host copy of that page. Do not add `/pwa/install` to `public_page_paths`. Set `config.plugin_directory = true` only when `recording_studio_plugins` is loaded. The Plugins row is a viewer action. Optional manifest screenshots are `config.screenshots`. Optional `config.maskable_icon_path` is the full-bleed Android adaptive icon; blank uses `icon_path`; `false` omits the maskable manifest entry. If you override `recording_studio/_default_layout_head`, render `recording_studio_pwa/capture_install_prompt` so Chrome can still offer Install after a Turbo visit.
9. Keep strict recordable declarations enabled and add `recording_studio_recordable(...)` to every configured recordable before running `RecordingStudio.validate_recordable_declarations!`.
