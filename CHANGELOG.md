# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.14.0] - 2026-12-31

### Changed
- Root and dummy GitHub tags: Recording Studio `v7.17.0` (was `v7.8.0`), FlatPack `v0.5.42` (was `v0.2.5`)
- Dummy GitHub tags: Accessible `v0.70.0` (was `v0.55.0`), Metrics `v0.11.1` (was `v0.9.2`), Logs `v0.9.0` (was `v0.8.1`), Admin `v2.34.1` (was `v2.24.0`), Trashable `v1.3.4` (was `v1.2.3`), Cache `v0.10.0` (was `v0.7.1`), Root Switchable `v0.22.1` (was `v0.16.1`)
- Dummy now pins Orderable `v0.12.4` because Admin `v2.34.1` depends on `recording_studio_orderable` `>= 0.12.4`, `< 1.0`
- Those git pins keep a `~> major.minor` constraint beside the tag
- Runtime gemspec floors stay `recording_studio` `>= 7.0`, `< 8.0` and `flat_pack` `>= 0.2.5`, `< 1.0`. Dummy addon pins are development/test dependencies of this repo, not gemspec runtime dependencies
- Security: lockfile-only dependency updates (root: `action_text-trix` 2.1.21, `bcrypt` 3.1.22, `crass` 1.0.10, `devise` 5.0.4, `nokogiri` 1.20.0, `puma` 8.2.1, `rack` 3.2.9, `rdoc` 8.2.0, `simplecov` 1.3.3, `websocket-driver` 0.9.2, `websocket-extensions` 0.3.0; dummy: `action_text-trix` 2.1.21, `bootsnap` 1.27.1, `crass` 1.0.10, `image_processing` 2.3.4, `kamal` 2.13.0, `nokogiri` 1.20.0, `puma` 8.2.1, `rack` 3.2.9, `rdoc` 8.2.0, `websocket-driver` 0.9.2). Dummy `image_processing` pin loosened from `~> 1.2` to `~> 2.0` so the patched 2.x line can resolve

### Upgrade notes
- Bump to `0.14.0`. No migration
- Hosts that copy the dummy addon pins need Recording Studio `v7.17.0`, FlatPack `v0.5.42`, Accessible `v0.70.0`, Metrics `v0.11.1`, Logs `v0.9.0`, Admin `v2.34.1`, Orderable `v0.12.4`, Trashable `v1.3.4`, Cache `v0.10.0`, and Root Switchable `v0.22.1`
- Rebuild Tailwind for FlatPack `0.5.42`
- The top nav gets an 18px fade. Set `--top-nav-fade-height: 0` to restore a hard edge
- The service worker cache name rotates to `0.14.0`, so clients refetch assets
- Since FlatPack `0.5.17`, `with_back(href:)` uses browser history when it's available. Pass `history: false` for the old behavior

## [0.13.5] - 2026-12-18

### Fixed
- `/pwa/install` keeps the Chrome/Edge Install button after Turbo visits and lazy importmap loads. `beforeinstallprompt` is captured once on the window (head script and the `install_prompt` module), stored on `window.RecordingStudioPwa.deferredPrompt`, and read when the Stimulus controller connects
- `appinstalled` and a successful `prompt()` clear the stored event so the button does not stay offered after install
- Browsers that expose `navigator.install()` (Chrome 158+ desktop) still get a one-click Install button when no deferred `beforeinstallprompt` event is waiting. Safari, iOS, and Firefox still use the device accordion

### Upgrade notes
- Bump to `0.13.5`. No migration
- Hosts that override `recording_studio/_default_layout_head` should keep rendering `recording_studio_pwa/capture_install_prompt`, or rely on `UsesPwaLayout` (the wrap layout also renders it) plus the JS module. The listener is guarded by `window.RecordingStudioPwa.installPromptListening`, so including it twice is safe

## [0.13.4] - 2026-12-17

### Added
- `config.maskable_icon_path = false` omits the `"purpose": "maskable"` icon from `/manifest.json`. Chrome on macOS then uses the regular transparent `icon_path` instead of masking a maskable icon

### Upgrade notes
- Bump to `0.13.4`. No migration
- Default is still `nil`: the maskable entry falls back to `icon_path`
- Hosts that want only the regular icon set `config.maskable_icon_path = false`

## [0.13.3] - 2026-12-17

### Added
- Optional `config.maskable_icon_path` (default `nil`). When set, the maskable manifest icon uses that path (with its own `?v=` digest). When unset, both icon entries still use `icon_path`, same as 0.13.2
- `RecordingStudioPwa.public_icon_paths` lists unique pathnames from `icon_path`, `maskable_icon_path`, `/icon.png`, and `/icon.svg`. The service worker fetches those network-first

### Upgrade notes
- Bump to `0.13.3`. No migration
- Hosts that want a transparent regular icon and a separate Android adaptive icon set `config.maskable_icon_path` (for example `/icon-maskable.png`)
- Unconfigured hosts keep one icon file for both purposes

## [0.13.2] - 2026-12-17

### Fixed
- Public icons (`/icon.png`, `/icon.svg`) use network-first in the service worker. A successful fetch updates the cache. A non-ok response (for example 404 after deleting `/icon.svg`) drops the stale cache entry. Cache is used only when the network fails (offline)
- Manifest icon `src` values for local `public/` files get a `?v=` content digest so desktop and Android Chrome pick up a replaced `public/icon.png` without waiting on a stale cache

### Upgrade notes
- Bump to `0.13.2`. No migration
- The service-worker cache name includes the gem version, so `0.13.2` also drops caches named `recording-studio-pwa-0.13.0`
- Hosts that already pass `?v=` on `config.icon_path`, or use an absolute icon URL, are unchanged

## [0.13.0] - 2026-12-17

### Fixed
- Plugins directory copy no longer caches `Translation missing:` for `plugin_name` and `plugin_description`. `HostInstall.prepare` / `PluginDirectory.sync` run in `to_prepare` after Rails `initialize_i18n`, and `PluginDirectory.text` falls back to the gem English locale file so a too-early lookup cannot store the missing-translation string

### Added
- `viewer_action: true` on the `:pwa` Plugins row so workspace members with `:view` see the Install action (requires `recording_studio_plugins` 0.14.2)
- `config.screenshots` (default `[]`). When any screenshots are set, `WebApp.manifest` includes a string-keyed `"screenshots"` array. An empty list omits the key

### Upgrade notes
- Bump to `0.13.0`. No migration
- Hosts that monkey-patched `PluginDirectory` for missing translations, `viewer_action`, or manifest screenshots can delete those patches
- Set `config.plugin_directory = true` as before. The Install row is a viewer action; Plugins 0.14.2 shows it to `:view` members, not only editors
- Optional Web App Manifest screenshots:

  ```ruby
  RecordingStudioPwa.configure do |config|
    config.screenshots = [
      { src: "/pwa/narrow.png", sizes: "320x640", type: "image/png", form_factor: "narrow" }
    ]
  end
  ```

## [0.12.1] - 2026-11-30

### Changed
- Each day keeps every short date on the series. The chart passes `max_category_labels: 4`, so the narrow axis shows about four dates, including the first and the last. The tooltip still names every day
- FlatPack floor is `>= 0.2.5`, `< 1.0`. Root and dummy GitHub tags are `v0.2.5`

### Upgrade notes
- Bump to `0.12.1`
- Hosts need FlatPack `0.2.5` or newer. The gemspec requires `flat_pack` `>= 0.2.5`, `< 1.0`
- Hosts that copy the dummy addon pins need FlatPack `v0.2.5`. Admin stays `v2.24.0`. Reload FlatPack JavaScript. Do not rebuild Tailwind

## [0.12.0] - 2026-11-30

### Added
- Signed-in installed-app launches. The layout POSTs once per session to `/pwa/launches` when the window is standalone, fullscreen, minimal-ui, or window-controls-overlay, or the session opened from the manifest `?source=pwa` start URL
- `recording_studio_pwa_installed_people`, one row per user (`user_id`, `first_seen_at`, `last_seen_at`, `platform`), updated at most once per UTC day
- A monthly partitioned launch log, `recording_studio_pwa_launch_logs`, registered with Recording Studio Logs when that gem is loaded. One row per user per UTC day, with `root_recording_id`, `user_id`, and `platform`. Retention is 90 days
- Daily aggregation `pwa/daily_active_users`, grouped by root and platform, counted as `people`
- `RecordingStudioPwa::RetentionJob` and `rake recording_studio_pwa:prune_installed_people`, which drop people last seen more than 13 months ago
- An `installed_app` admin section when Recording Studio Admin is loaded: people seen, the last 7 days, the last 30 days, each day, and by device. Each day uses short dates and six ticks. By device counts people, not launch days

### Changed
- The manifest `id` is the scope. The manifest `start_url` is the configured path plus `?source=pwa`. In-app links stay on the configured path
- README states the gemspec range `recording_studio` `>= 7.0`, `< 8.0`
- Dummy pins: FlatPack `v0.2.4`, Logs `v0.8.1`, Admin `v2.24.0`. The gemspec does not depend on Logs, Metrics, or Admin
- Dummy Ruby is `3.3.14`. Puma, net-ssh, websocket-driver, and Brakeman are on the current patched releases

### Upgrade notes
- Bump to `0.12.0`
- Copy the new migrations into the host and migrate. Install `recording_studio_logs` and generate its run-table migrations before the launch-log and summary migrations. The people table does not need Logs
- Schedule `RecordingStudioLogs::PartitionMaintenanceJob`, `RecordingStudioLogs::DailyAggregationJob`, and `RecordingStudioLogs::RetentionCleanupJob` when Logs is installed. Schedule `RecordingStudioPwa::RetentionJob` or `rake recording_studio_pwa:prune_installed_people` for the people table
- Set `config.current_root` to a lambda that returns the current root recording when the host has no root switcher. Without a root, the person is saved and the log row is skipped
- Enable section `:installed_app` on the admin root when Admin is loaded. The widgets are site-wide and need an Accessible admin on that root. Widget frames need Turbo and the Admin controller import map pin; the dummy `config/importmap.rb` and `application.js` show the lines. Point Admin `current_root_recording_resolver` at that admin root when a root switcher would pick a workspace
- Do not add `/pwa/launches` to `public_page_paths`. The service worker does not cache that path
- Hosts that copy the dummy addon pins need FlatPack `v0.2.4` (Admin 2.24 requires it), Logs `v0.8.1`, and Admin `v2.24.0`. Recording Studio stays `v7.8.0`
- Existing installs keep one app identity because the manifest `id` is the scope, not the query string on `start_url`

## [0.11.0] - 2026-11-20

### Added
- Gem-owned install page at `/pwa/install`, titled **Install App**, with the subtitle “Install the {site name} app on your home screen” (the Site Settings name when that gem is loaded, otherwise the PWA name) and a FlatPack accordion for iPhone, Android, Mac, and PC. The accordion is the fallback when the Install button does not appear, and the steps follow the browser.
- Install button that calls the browser install prompt when `beforeinstallprompt` fires, and an already-installed state in standalone mode
- English copy under `recording_studio.pwa.install` so hosts can override it
- `config.plugin_directory` (default `false`). When true, and `recording_studio_plugins` is loaded, the gem registers a Plugins directory row whose action opens the install page

### Upgrade notes
- Bump to `0.11.0`. No migration
- Hosts that copied an install slice delete that slice class, its `register_slice` call, the host `GET /pwa/install` route, controller, and view. Keep `recording_studio_pwa_slices { slice :install }` on types that should offer the page and the manifest shortcut
- Installing the gem does not add the page or the shortcut. A recordable type has to enable `:install`
- Do not add `/pwa/install` to `public_page_paths`. The service worker does not cache that page
- Set `config.plugin_directory = true` only when the host loads `recording_studio_plugins`. This gem does not depend on that gem
- The Plugins row's Install action shows only for workspace members who can edit. That limit belongs to Plugins
- Override install-page copy under `recording_studio.pwa.install` in the host locale

## [0.10.0] - 2026-11-19

### Changed
- Root and dummy GitHub tags: Recording Studio `v7.8.0` (was `v7.7.1`), FlatPack `v0.2.0` (was `v0.1.378`)
- Dummy GitHub tags: Accessible `v0.55.0` (was `v0.54.0`), Metrics `v0.9.2` (was `v0.9.1`), Trashable `v1.2.3` (was `v1.2.0`), Cache `v0.7.1` (was `v0.7.0`), Root Switchable `v0.16.1` (was `v0.16.0`)
- Those git pins use a `~> major.minor` constraint beside the tag
- The gemspec stays `recording_studio` `>= 7.0`, `< 8.0` and `flat_pack` `>= 0.1.133`, `< 1.0`
- Dummy importmap drops the manual `flat_pack/heroicons` pin. The captured install page drops that pin and the `flat-pack--icon` controller

### Upgrade notes
- Bump to `0.10.0`
- Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration
- Hosts that copy the dummy addon pins need Recording Studio `v7.8.0`, FlatPack `v0.2.0`, Accessible `v0.55.0`, Metrics `v0.9.2`, Trashable `v1.2.3`, Cache `v0.7.1`, and Root Switchable `v0.16.1`
- The dummy does not copy Recording Studio core migrations

## [0.9.2] - 2026-11-18

### Changed
- Root and dummy GitHub tags: FlatPack `v0.1.378` (root was `v0.1.366` in 0.9.1, then `v0.1.377`; dummy was `v0.1.377`), Recording Studio `v7.7.1` (root was `v7.0.0` in 0.9.1, then `v7.4.0`; dummy was `v7.3.0` in 0.9.1, then `v7.4.0`)
- Dummy GitHub tags: Accessible `v0.54.0` (was `v0.45.1`), Metrics `v0.9.1` (was `v0.9.0`), Trashable `v1.2.0` (was `v1.0.0`). Cache stays `v0.7.0`. Root Switchable stays `v0.16.0`
- The gemspec stays `recording_studio` `>= 7.0`, `< 8.0` and `flat_pack` `>= 0.1.133`, `< 1.0`

### Upgrade notes
- Bump to `0.9.2`
- Hosts that copy the dummy addon pins need Recording Studio `v7.7.1`, FlatPack `v0.1.378`, Accessible `v0.54.0`, Metrics `v0.9.1`, and Trashable `v1.2.0`. Cache stays `v0.7.0`. Root Switchable stays `v0.16.0`
- Accessible `v0.54.0` requires Recording Studio `>= 7.7.0`
- The dummy does not copy Recording Studio 7.4, 7.5, or 7.7 root-index migrations

## [0.9.1] - 2026-11-16

### Security
- Dummy lockfile pins `puma` `>= 8.0.3`. `8.0.2` is the version in GHSA-86xc-wrr9-xmmq, GHSA-jm4r-w4xx-qxw7, GHSA-m5xw-3hrw-qcmf, GHSA-r885-m39c-939g, GHSA-rf6g-xhmp-gm7v, GHSA-x646-wp7c-h9mg, and GHSA-xw3h-pgr9-3vg7

### Changed
- Dummy GitHub tags move to the latest releases: Recording Studio `v7.3.0` (was `v7.0.0`), FlatPack `v0.1.377` (was `v0.1.366`), Accessible `v0.45.1` (was `v0.43.1`), Metrics `v0.9.0` (was `v0.8.0`), Trashable `v1.0.0` (was `v0.16.1`), Cache `v0.7.0` (was `v0.6.3`), Root Switchable `v0.16.0` (was `v0.15.1`)
- The gemspec stays `recording_studio` `>= 7.0`, `< 8.0`. The root Gemfile stays on Recording Studio `v7.0.0` and FlatPack `v0.1.366` for the gem suite

### Upgrade notes
- Bump to `0.9.1`
- Update a host lockfile that still pins `puma` `< 8.0.3`
- No migration. Root creation stays `RecordingStudio.create_root_recording!`. `root_recording_for` still only finds a root
- Hosts that copy the dummy addon pins need the tags above. Root Switchable `v0.16.0` requires Accessible `>= 0.44.0`, `< 1.0`, Metrics `>= 0.9.0`, `< 1.0`, and Cache `>= 0.5`, `< 1.0`. Accessible `v0.45.1` accepts Trashable `>= 0.17.0`, `< 2.0`, including Trashable `v1.0.0`
- Trashable `v1.0.0` removes `RecordingStudioTrashable::Hooks`. This dummy does not call that API. Register leftover hooks on `RecordingStudio.configuration.hooks`

## [0.9.0] - 2026-11-15

### Breaking
- Gemspec requires `recording_studio` `>= 7.0`, `< 8.0`. Hosts on Recording Studio 6 cannot install this release
- Root creation uses `RecordingStudio.create_root_recording!`. `root_recording_for` only finds an existing root and returns `nil` when there is none

### Changed
- Root and dummy GitHub tags: FlatPack `v0.1.366`, Recording Studio `v7.0.0`, Accessible `v0.43.1`, Metrics `v0.8.0`, Trashable `v0.16.1`, Cache `v0.6.3`, Root Switchable `v0.15.1`
- Dummy seeds, access grants, and docs setup create roots with `create_root_recording!`
- Dummy `config.authorize_write` allows a persisted user to create a root (`root_recording` is nil on that write). Later writes still need Accessible edit on the root, and Access rows still go through `AccessCreationContext` or an admin grant
- Dummy seeds look up kept children with `Recording.kept`. Trashable 0.16 removed `recording_studio_trashable_kept_sql`
- Dummy copies Recording Studio 6.9's `20261114090000_add_root_recording_id_to_recording_studio_events` so event writes store `root_recording_id`

### Security
- Dummy lockfile pins `msgpack` `>= 1.8.7` (GHSA-73v3-wf97-vpgj)

### Upgrade notes
- Bump to `0.9.0`
- Update a host lockfile that still pins `msgpack` `< 1.8.7`
- Install Recording Studio `>= 7.0`, `< 8.0`
- Replace root-creating `root_recording_for` calls with `create_root_recording!(recordable, actor:)`
- Allow root creation in `authorize_write` when `root_recording` is nil. Core 7 authorizes that write before the root exists
- Dummy hosts that copy these addon pins need Accessible `v0.43.1`, Trashable `v0.16.1`, and Root Switchable `v0.15.1` so Bundler can resolve core 7. Cache stays `v0.6.3`. Metrics stays `v0.8.0`

## [0.8.3] - 2026-11-15

### Changed
- Allow recording_studio < 8.0 (core 7 phase 1)

## [0.8.2] - 2026-11-13

### Changed
- Gemspec allows FlatPack `>= 0.1.133, < 1.0` (was `~> 0.1.133`, which stopped before `0.2`)
- Recording Studio stays `>= 6.1.0, < 7`. Rails stays `~> 8.1.0`

### Upgrade notes
- Bump to `0.8.2`
- Hosts can take FlatPack `0.x` releases at or above `0.1.133`, including `0.2` and later, without a gemspec bump in this addon

## [0.8.1] - 2026-11-05

### Security
- Lockfiles pin Rails `8.1.4.1` (was `8.1.4`)

### Upgrade notes
- Bump to `0.8.1`
- Update a host lockfile that still pins Rails `8.1.4`

## [0.8.0] - 2026-11-04

### Security
- Lockfiles pin `nokogiri` `>= 1.19.5` (GHSA-4p39-36wj-23h4, GHSA-v995-44v6-5fqm, GHSA-3w22-6jfg-527w)
- Lockfiles pin `rails-html-sanitizer` `>= 1.7.2` (GHSA-cpgf-5mjf-73p7, GHSA-h7wh-q2qr-458c)
- Configured `start_url` and `scope` must be same-origin relative paths. Absolute URLs, protocol-relative URLs, and non-path values fall back to `/`

### Fixed
- `GET /manifest` with `Accept: text/html` returns the JSON web app manifest via `pwa/manifest.html.erb` instead of a 500 missing template
- Dummy Tailwind `@source` paths also scan FlatPack and Recording Studio gems under `/usr/local/lib/ruby/gems`, so accordion chevrons keep `w-5 h-5` at phone width

### Changed
- Dummy and test GitHub tags: FlatPack `v0.1.341`, Metrics `v0.7.2`, Trashable `v0.12.2`, Cache `v0.6.2`, Root Switchable `v0.11.4` (core stays `v6.3.0`, Accessible stays `v0.24.0`)
- Stop tracking SimpleCov output under `coverage/` and `test/dummy/coverage/`
- Removed leftover `MIGRATION_NOTES.md`

### Upgrade notes
- Bump to `0.8.0`
- `start_url` and `scope` now keep only same-origin relative paths (they start with `/`). An absolute URL (including a same-origin one such as `https://your.host/app`), a protocol-relative URL, a relative value like `app`, or any other non-path value becomes `/` in config and in the manifest. Change host YAML or `configure` to a path such as `/` or `/app` if you still want a non-root start URL or scope
- Update a host lockfile that still pins `nokogiri` `< 1.19.5` or `rails-html-sanitizer` `< 1.7.2`

## [0.7.0] - 2026-11-02

### Breaking
- Removed `RecordingStudio::Capabilities::Example` and the global `:example` capability it registered on boot (`lib/recording_studio_pwa/capabilities/example.rb`). The mixin was a gem-template leftover. Every addon that still copied it registered the same `:example` name, so loading this gem next to those addons collided.

### Changed
- Gem and dummy lockfiles pin `rack` 3.2.8 (was 3.2.7)

### Upgrade notes
- Delete any `include RecordingStudio::Capabilities::Example`
- Update a host lockfile that still pins `rack` 3.2.7 to `>= 3.2.8`

## [0.6.1] - 2026-11-02

### Removed
- Template leftover docs under `docs/gem_template/`
- Root `UPDATE_SUMMARY.md`
- Example `recording_studio_pwa_pages` migration (this gem does not own a pages table)
- README and copilot notes that pointed hosts at those template files, including the leftover Example capability documentation

### Upgrade notes
- Bump to `0.6.1`. No host migration. Public PWA hooks, configuration, and runtime code are unchanged
- Ignore `docs/gem_template/` if a checkout still has it; this addon’s host docs are the README, `docs/pwa.md`, and the dummy app
- Do not copy `db/migrate/20250101000001_create_recording_studio_pwa_pages.rb` into a host. `rails generate recording_studio_pwa:migrations` copies nothing until this gem ships a real migration

## [0.6.0] - 2026-10-30

### Changed
- YAML config load rescues the missing-file `RuntimeError` only; invalid YAML now raises at boot instead of being swallowed, and `config.x` conversion errors raise
- `Configuration#to_h` reports hook counts through `RecordingStudio::Hooks#registered_counts`
- Dummy Root Switchable uses Accessible grants instead of an always-true access check
- Dummy database defaults are `recording_studio_pwa_development` / `recording_studio_pwa_test`
- Credential decrypt tests still skip when the shared dummy master key is missing (CI has no `RAILS_MASTER_KEY`)
- Template `api_key` / `enable_feature_x` / `timeout` settings are removed from configuration and the install generator

### Upgrade notes
- Bump to `0.6.0`. No migration
- Remove `api_key`, `enable_feature_x`, and `timeout` from host YAML, `config.x.recording_studio_pwa`, and `RecordingStudioPwa.configure` blocks. Hosts that still set those options in YAML get the keys silently ignored; they have no setters after this release
- Dummy Root Switchable only lists workspace roots the current actor can open. Grant Accessible roles on those roots (dummy seeds bootstrap the admin user on Studio Workspace and Client Workspace)

## [0.5.0] - 2026-10-29

### Changed
- Gemspec requires Recording Studio `>= 6.1.0, < 7`
- Public `config.layout` option (default `"recording_studio_pwa"`)
- Dummy and test pins Recording Studio `v6.3.0` and FlatPack `v0.1.329` (`~> 0.1.133` already allows that FlatPack)
- `UsesPwaLayout` calls `recording_studio_layout` instead of `RecordingStudio::UsesDefaultLayout`
- Dummy pages set `content_for :title`, `flat_pack_page_nav`, and `register_page_nav`; cards no longer pass `style:`
- Test bundle pins `minitest` `< 6` so existing `Object#stub` tests keep working (Minitest 6 extracted mock/stub)
- Dummy lockfile uses `net-ssh` 7.3.8 (was 7.3.0) so Bundler Audit is clean

### Upgrade notes
- Bump to `0.5.0`. No migration. Hosts must be on Recording Studio `>= 6.1.0`
- Hosts on core 6.1+ should replace `include RecordingStudio::UsesDefaultLayout` with `recording_studio_layout` or `include RecordingStudioPwa::UsesPwaLayout`
- Views should set `content_for :title` (and `:subtitle`) instead of `recording_studio_page_nav`. Use `register_page_nav` for page actions. `recording_studio_page_nav_right` is available again on core 6.1+
- Pin dummy sibling addons that already allow core 6 (Accessible `v0.24.0`, Root Switchable `v0.11.0`, Cache `v0.6.0`, Metrics `v0.7.0`, Trashable `v0.12.0`)

## [0.4.1] - 2026-10-14

### Changed
- Dummy and test pins Recording Studio `v4.6.0` (English fallback / `RecordingStudio.t`). Gemspec `~> 4.2` already allowed 4.6. English output unchanged

### Upgrade notes
- No migration or host code change is required

## [0.4.0] - 2026-10-12

i18n WAVE 2: host-overridable English for the gem's remaining non-view chrome, plus wave-1 leftover fixes. Translation-only — English output stays byte-identical to main when hosts leave defaults alone.

### Added
- Host English override coverage: always-loaded rarely-shown key under `test/dummy/config/locales/recording_studio_pwa_host.en.yml` (`recording_studio.pwa.web_app.default_name`), plus a test-only fixture at `test/dummy/test/locales/pwa_host_override.en.yml` with an integration test that appends that file last, asserts the host string wins on a real page when the configured name is blank, then restores load path and I18n backend state (no bare `I18n.reload!`)
- Locale regression: every `lib/**/*.rb` file must not mention `i18n.load_path` / `I18n.load_path`. Unit tests seed gem English via `I18n.backend.store_translations` instead of appending the locale file to the load path
- Render-level install-page asserts for full accordion titles (`iPhone` / `Android` / `Mac` / `PC`) and each step string (template-grep test kept)

### Changed
- Version `0.3.1` → `0.4.0`
- `test_manifest_name_stays_app_when_locale_has_no_translation` snapshots and restores `I18n.available_locales` and backend translations so `:xx` does not leak across tests

### Upgrade notes
- No migration or host code change is required for English
- Hosts override by defining the same nested keys in their own `config/locales` (for example `recording_studio.pwa.web_app.default_name`)
- There is still no dependency on `recording_studio_internationalization`
- Dummy install-slice titles and accordion steps stay on the host (`test/dummy`); they remain out of scope for this gem's locale file

## [0.3.1] - 2026-10-09

### Fixed
- `RecordingStudioPwa::WebApp.name` passes `default: "App"` to `I18n.t`, so a host locale without the key (and without English fallbacks) still puts `"App"` in the manifest, meta tags, and JSON instead of a missing-translation string

### Upgrade notes
- No migration or host code change is required

## [0.3.0] - 2026-10-09

English Rails I18n for the gem's own PWA chrome defaults.

### Added
- English locale file at `config/locales/en.yml` under `recording_studio.pwa`
- `recording_studio.pwa.web_app.default_name` (`"App"`) for the last-resort installable name when the host has not set `RecordingStudioPwa.configuration.name` or `RecordingStudio.configuration.app_name`

### Changed
- `RecordingStudioPwa::WebApp.name` resolves the default name through `I18n.t` (rendered English output unchanged)

### Upgrade notes
- No migration or host code change is required for English
- To override or translate the default name, set `recording_studio.pwa.web_app.default_name` in the host's locale files
- This gem does not depend on `recording_studio_internationalization`
- Dummy example install-slice copy stays on the host (`test/dummy`); it is out of scope for this gem's locale file

## [0.2.6] - 2026-10-08

### Changed
- Dummy and test pins Recording Studio `v4.3.0`. Gemspec `~> 4.2` unchanged

### Upgrade notes
- No migration or host code change is required

## [0.2.5] - 2026-10-06

Service worker extension point for other Recording Studio gems.

### Added
- `RecordingStudioPwa.register_service_worker_extension(partial_path)` and `service_worker_extensions`, so other gems can append JS to the host service worker without copying it. Registration is idempotent and keeps order
- Default layout head sets `window.RecordingStudioPwa.serviceWorkerReady` to the `navigator.serviceWorker.register(...).then(() => navigator.serviceWorker.ready)` promise when service workers are supported

### Upgrade notes
- Hosts that copied this gem's service worker for push can drop that copy. Register a JS partial instead (for example `recording_studio_notifications_push/service_worker_push`)
- No schema or slice-API changes

## [0.2.4] - 2026-10-05

### Changed
- Dummy credentials.yml.enc uses the shared Recording Studio development master key. Set `RAILS_MASTER_KEY` or `test/dummy/config/master.key`. Keep `master.key` gitignored

### Upgrade notes
- Do not mint a per-repo dummy master key

## [0.2.3] - 2026-10-05

### Changed
- Dummy and test pins Recording Studio `v4.2.2`. Dummy Brakeman `8.1.0` so Security `--exit-on-warn` stays green

### Upgrade notes
- No migration or host code change is required

## [0.2.2] - 2026-10-02

### Changed
- Dummy and test pins FlatPack `v0.1.198`. Gemspec `~> 0.1.133` already allowed that version

### Upgrade notes
- No migration or host code change is required

## [0.2.1] - 2026-09-03

Cloud Agents fetch skills at Build.

### Added
- Tracked Cloud Agent boot files under `.cursor/`. Builds run `install.sh`, then `fetch-skills.sh` last. Generated `.cursor/skills/` and `.cursor/rules/` stay gitignored

### Upgrade notes
- No host, schema, or UI changes. Rebuild the Cloud Agent environment with Draft off so Build loads the pack

## [0.2.0] - 2026-08-22

Host-level PWA foundation. Hosts stay thin; other gems add a slice later.

### Added
- One PWA per host: web app manifest, service worker, icons, theme color, start URL, and scope
- Gem-owned `rails/pwa#manifest` and `#service_worker` views, with dummy and install-generator routes
- `RecordingStudioPwa::UsesPwaLayout` wrap around `recording_studio/default_layout`
- Gem `recording_studio/_default_layout_head` partial for `rel=manifest`, theme-color, service-worker registration, and FlatPack `rounded` on `<html>`
- Slice API shaped like Admin sections, without a `recording_studio_admin` dependency
- Dummy example `:install` slice at `/pwa/install`, enabled on Workspace only

### Changed
- Dummy no longer owns the rounded-theme head workaround or the PWA views
- Dummy host name, document title fallback, and install-prompt chrome use **Recording Studio PWA** (not Addon Template / gem_template)
- Dummy `/icon.png` and `/icon.svg` are a monochrome charcoal host mark, not the red template circle
- `/pwa/install` is titled **Install app** (no subtitle) and uses FlatPack `Accordion::Component` (iPhone, Android, Mac, PC)
- Install generator enables Rails PWA routes and documents opt-in slices

### Upgrade notes
- Hosts that want installable chrome should run the install generator (or add `rails/pwa#manifest` and `rails/pwa#service_worker` routes) and include `RecordingStudio::UsesDefaultLayout` or `RecordingStudioPwa::UsesPwaLayout`
- Remove any host copy of `layouts/_default_layout_head` that only set `data-theme="rounded"`; the gem now owns that hook
- Installing the gem still does not enable slices. Add `recording_studio_pwa_slices { slice :install }` on the types that should offer extra PWA pages
- PWA chrome does not need extra tables
- Service worker caches FlatPack assets and configured public pages only. Do not expect authenticated HTML to work offline
- This gem does not implement web push or offline-first sync
- Set the host PWA name on the host (`RecordingStudioPwa.configuration.name` or `RecordingStudio.configuration.app_name`). The gem reads that value and does not default to Addon Template
- Replace leftover template `/icon.png` / `/icon.svg` (the red circle) with the host icon. Dummy now ships a charcoal mark at those paths

## [0.1.0] - 2026-08-22

First release of `recording_studio_pwa` after renaming the copied Recording Studio gem template.

### Added
- Gem identity `recording_studio_pwa` / `RecordingStudioPwa`
- Gemspec dependencies `rails ~> 8.1.0`, `recording_studio ~> 4.2`, and `flat_pack ~> 0.1.133`
- Dummy host workaround that copies FlatPack's `rounded` theme onto `<html>` via `layouts/_default_layout_head`

### Changed
- Dummy GitHub tags: Recording Studio `v4.2.0`, Accessible `v0.7.0`, Root Switchable `v0.5.0`, FlatPack `v0.1.133`

### Upgrade notes
- Point host Gemfiles at this gem as `recording_studio_pwa`, not `gem_template`
- Resolve private gems from GitHub: Recording Studio `v4.2.0` and FlatPack `v0.1.133`
- If the dummy-style host still uses Accessible, pin `recording_studio_accessible` to `v0.7.0`
- Keep `data-theme="rounded"` on the `<html>` element. If you use Recording Studio's default layout, render the `recording_studio/default_layout_head` hook so the theme is copied onto `<html>`

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.14.0...HEAD
[0.14.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.13.5...v0.14.0
[0.13.5]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.13.4...v0.13.5
[0.13.4]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.13.3...v0.13.4
[0.13.3]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.13.2...v0.13.3
[0.13.2]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.13.1...v0.13.2
[0.13.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.12.1...v0.13.0
[0.12.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.12.0...v0.12.1
[0.12.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.11.0...v0.12.0
[0.11.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.9.2...v0.10.0
[0.9.2]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.9.1...v0.9.2
[0.9.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.9.0...v0.9.1
[0.9.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.8.3...v0.9.0
[0.8.3]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.8.2...v0.8.3
[0.8.2]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.8.1...v0.8.2
[0.8.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.6.1...v0.7.0
[0.6.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.4.1...v0.5.0
[0.4.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.4.0
[0.3.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.3.1
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.3.0
[0.2.6]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.6
[0.2.5]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.5
[0.2.4]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.4
[0.2.3]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.3
[0.2.2]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.2
[0.2.1]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.1
[0.2.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.2.0
[0.1.0]: https://github.com/bowerbird-app/RecordingStudio_PWA/releases/tag/v0.1.0
