# PWA foundation

`recording_studio_pwa` gives a host app one installable Progressive Web App. Hosts stay thin. Other gems add a slice later.

This gem owns host-level chrome only:

- Web app manifest, service worker, icons, and theme color
- A layout wrap around Recording Studio's default layout
- The install page at `/pwa/install`, gated by the `:install` slice
- A slice registry other gems can register into

It does not own web push, offline-first sync, a second admin, or per-gem mobile redesigns.

## One PWA per host

The installable app is host-wide. `start_url` and `scope` default to `/` and must be same-origin relative paths (they start with `/`). Absolute URLs (including same-origin ones), protocol-relative URLs, relative values such as `app`, and other non-path values fall back to `/`. Workspaces, folders, and pages are not separate apps.

Rails 8 already ships `rails/pwa#manifest` and `rails/pwa#service_worker`. This gem owns those views, including `pwa/manifest.html.erb` so a browser `Accept: text/html` still gets the JSON manifest instead of a 500. The host enables the routes:

```ruby
get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
```

The install generator adds those routes. Installing the gem does not enable slices on any recordable type.

## Layout wrap

Do not copy `recording_studio/default_layout`, PageNav, flash, Open Graph tags, or FlatPack CSS into this gem or the host.

Use one of these:

```ruby
include RecordingStudioPwa::UsesPwaLayout
```

`UsesPwaLayout` calls `recording_studio_layout { RecordingStudioPwa.configuration.layout }`. That setting defaults to `"recording_studio_pwa"`. That layout only adds head content, then renders Recording Studio's default layout.

The installable name comes from the host. Set `RecordingStudioPwa.configuration.name` (and optionally `short_name`) on the host. If those are blank, the gem reads `RecordingStudio.configuration.app_name`, then the English I18n key `recording_studio.pwa.web_app.default_name` (`"App"`). It does not ship Addon Template or gem_template as a default name.

### Interface text

Static copy owned by this gem ships as English Rails I18n under `recording_studio.pwa` in `config/locales/en.yml`. Rails engines load that path by default — there is no explicit `I18n.load_path` initializer in `lib/`. Hosts override keys by defining the same nested keys in their own `config/locales`, without depending on `recording_studio_internationalization`.

The gem's own views (layout wrap, default-layout head, manifest JSON, service worker, install page) have no hard-coded interface strings: names, theme colors, and paths come from host configuration. The last-resort web app name is `recording_studio.pwa.web_app.default_name` (`"App"`). Install-page copy lives under `recording_studio.pwa.install` (title, button, device steps, shortcut labels). Hosts override those keys in their own locale files.

```erb
<% content_for :head do %>
<% end %>
<%= render template: "layouts/recording_studio/default_layout" %>
```

Core still themes `<body>`. This gem puts FlatPack's `rounded` theme on `<html>` through `app/views/recording_studio/_default_layout_head.html.erb`, which core renders automatically when the partial exists. The same partial links `rel=manifest`, sets `theme-color` to rounded charcoal (`#333333`), and registers the service worker.

## Slice API

Slices follow the same shape as Recording Studio Admin sections, without depending on `recording_studio_admin`.

The gem registers `RecordingStudioPwa::InstallSlice` (`:install`) when the app prepares. That registration does not turn the page on. Enable it per recordable type. The dummy Workspace opts in; Folder and Page do not:

```ruby
class Workspace < ApplicationRecord
  recording_studio_pwa_slices { slice :install }
end
```

A registered slice can contribute:

- Manifest shortcuts
- A `share_target`
- Extra public service-worker routes
- An offline fallback path

Other gems still register their own slices in `to_prepare` with `RecordingStudioPwa.register_slice`. Do not register a second class under the key `install`.

While some recordable type enables `:install`, the gem draws `GET /pwa/install` on the host (not under the engine mount) and adds one manifest shortcut to that path. Turning the slice off removes the route and the shortcut. Home stays available. Installing the gem alone does neither.

## Install page

`/pwa/install` is a public static page. It does not require a signed-in session. The title is **Install App**. The subtitle is “Install the {site name} app on your home screen. It opens like an app, no app store needed.” The name comes from `RecordingStudioSiteSettings.name_for` and `site_root_for` when that gem is loaded and the name is present. Otherwise it uses the PWA name. This gem does not depend on Site Settings. Page navigation is back only (`<` to `start_url`). The page does not render a close (`×`) control, including when the URL has `?return_to=/`. A FlatPack accordion (iPhone, Android, Mac, PC) is the fallback when the Install button does not appear. The steps follow the browser. The page uses `UsesPwaLayout`.

A Stimulus controller (`recording-studio-pwa--install`) shows a primary **Install** button when a native install API is available. `beforeinstallprompt` is captured once on `window` (the default-layout head, the PWA wrap layout, and the `recording_studio_pwa/install_prompt` module share `window.RecordingStudioPwa.installPromptListening`). The deferred event is stored on `window.RecordingStudioPwa.deferredPrompt`, so a Turbo visit or a late importmap load still finds it on `connect()`. The button calls `prompt()` on that event, or `navigator.install()` when the browser exposes it and no deferred event is waiting. `prompt()` and `appinstalled` clear the stored event. If the app is already running `display-mode: standalone`, the page says the app is already on this device. Browsers with neither API (iPhone Safari, Mac Safari, Firefox) leave the button hidden and open the accordion for that device. Without JavaScript the accordion is closed and the steps are still in the page.

Hosts that replace `recording_studio/_default_layout_head` should still render `recording_studio_pwa/capture_install_prompt` (or keep `UsesPwaLayout`, which renders it from the wrap layout). Rendering it twice is safe.

The install page is not a public service-worker path. Do not add `/pwa/install` to `public_page_paths`. The worker must not cache it.

Hosts that already shipped their own install slice delete that slice class, its `register_slice` call, the host route, controller, and view. Keep `recording_studio_pwa_slices { slice :install }` on the types that should offer the page and the shortcut. Leave `/manifest` and `/service-worker` as the Rails PWA routes.

## Plugins directory

`recording_studio_plugins` is optional and is not a gemspec dependency. When a host sets the flag and the Plugins gem is loaded, this gem lists itself in the directory:

```ruby
RecordingStudioPwa.configure do |config|
  config.plugin_directory = true
end
```

The default is `false`. The row key is `:pwa`, the name is **Install app**, the owner is `recording_studio_pwa`, and the action is **Install** pointing at `/pwa/install`. The row is a `viewer_action`, so Plugins 0.14.2 shows it to workspace members with `:view`. Registration runs in `to_prepare` after Rails has loaded I18n locales, and replaces the same row on reload. Turning the flag off removes that row.

## Service worker

The worker caches FlatPack assets cache-first, public icons network-first, and host-configured public pages network-first. `RecordingStudioPwa.public_icon_paths` is the unique list of pathnames from `icon_path`, `maskable_icon_path`, `/icon.png`, and `/icon.svg` (query strings stripped). A non-ok icon response (for example 404 after a host deletes `/icon.svg`) is not served from cache; the stale entry is deleted. Cache is used for icons only when the network fails. It does not implement web push. It does not cache signed-in HTML as a static app. It does not sync data offline.

Manifest icon `src` values for a local `public/` file append `?v=` plus the first twelve characters of the file SHA-256. The regular (`any`) icon uses `icon_path`. The `purpose: "maskable"` icon uses `maskable_icon_path` when that is a path, otherwise the same `icon_path`. Set `config.maskable_icon_path = false` to omit that maskable entry. External URLs, missing files, and paths that already have `v` are left as configured.

Other gems append to the worker by calling `RecordingStudioPwa.register_service_worker_extension(partial_path)` (idempotent). The layout head sets `window.RecordingStudioPwa.serviceWorkerReady` when service workers are supported.

Add public paths in configuration. Do not list pages that require a signed-in session, and do not list `/pwa/launches`. The worker returns before any cache when the path is `/pwa/launches`, including a GET. POST requests are already ignored because the worker only handles GET.

```ruby
RecordingStudioPwa.configure do |config|
  config.name = "My App"
  config.start_url = "/"
  config.layout = "recording_studio_pwa"
  config.public_page_paths = ["/users/sign_in"]
  # Optional. Transparent or padded icon for desktop and favicons.
  # config.icon_path = "/icon.png"
  # Optional. Full-bleed square for Android adaptive icons. Blank uses icon_path.
  # config.maskable_icon_path = "/icon-maskable.png"
  # Omit the maskable manifest entry (Chrome on macOS uses icon_path).
  # config.maskable_icon_path = false
  # Optional. Web App Manifest screenshots. Empty omits the key.
  # config.screenshots = [{ src: "/pwa/narrow.png", sizes: "320x640", type: "image/png", form_factor: "narrow" }]
  # Optional. Return the root recording for this request, or nil.
  # config.current_root = ->(controller) { controller.current_root_recording }
end
```

Configuration is host PWA chrome plus `plugin_directory` (default `false`), `screenshots` (default `[]`), and `current_root`. The chrome keys are `name`, `short_name`, `description`, theme colors, `start_url`, `scope`, `display`, `icon_path`, `maskable_icon_path` (default `nil`, falls back to `icon_path`; `false` omits the maskable manifest entry), `public_page_paths`, `layout`, and `screenshots`. There is no `api_key`, `timeout`, or `enable_feature_x`. `start_url` stays a same-origin path. The manifest adds `?source=pwa` itself. Manifest `screenshots` are omitted when the list is empty.

## Installed app usage

A signed-in installed app reports itself once per session. The report is `POST /pwa/launches` with a platform of `ios`, `android`, `desktop`, or `other`. The endpoint is drawn on the host next to the install route and is not gated by the `:install` slice. Anonymous requests get 204 and write nothing.

Detection is `navigator.standalone`, a display mode of `standalone`, `fullscreen`, `minimal-ui`, or `window-controls-overlay`, or `?source=pwa` stored in `sessionStorage` for the rest of that window. The manifest `start_url` carries `?source=pwa`. The manifest `id` is the scope, so that query does not create a second installed app. `RecordingStudioPwa.start_url` stays the configured path for in-app links.

Two tables:

| Table | What it stores |
| --- | --- |
| `recording_studio_pwa_installed_people` | One row per user. `user_id`, `first_seen_at`, `last_seen_at`, `platform`. Updated at most once per UTC day. Rows last seen more than 13 months ago are deleted by `RecordingStudioPwa::Retention.prune!`. |
| `recording_studio_pwa_launch_logs` | One row per user per UTC day when Logs is loaded and a current root exists. `occurred_at` is that UTC midnight. `root_recording_id`, `user_id`, `platform`. Retention is 90 days. Partitioned by month. |

Set the current root with `config.current_root`, a lambda that receives the controller and returns a root recording. When that is unset, the gem asks the root switcher if the controller has `current_root_recording`. A missing root still saves the person.

Logs registration runs only when `RecordingStudioLogs` is defined. The aggregation name is `pwa/daily_active_users`. It groups by `root_recording_id` and `platform` and counts `people`. The summary table is `recording_studio_pwa_daily_launch_summaries`. One raw row per person per day makes that count the daily active users. Logs has no distinct count. When Metrics is loaded, Logs publishes the summary as a timeseries scoped by root. The device chart reads the summary directly, because a Logs-published series rejects `group_by`.

Schedule, after Logs is installed:

- `RecordingStudioLogs::PartitionMaintenanceJob`
- `RecordingStudioLogs::DailyAggregationJob` (yesterday UTC)
- `RecordingStudioLogs::RetentionCleanupJob` after aggregation
- `RecordingStudioPwa::RetentionJob` or `rake recording_studio_pwa:prune_installed_people`

Ship the gem migrations into the host. The launch-log migration and the summary migration call `RecordingStudioLogs::Schema`, so install Logs and generate its run-table migrations before those two. The people table does not need Logs. The gem still boots when Logs, Metrics, and Admin are absent.

Admin registration runs only when `RecordingStudioAdmin` is defined. The section key is `installed_app`. Enable it on the admin root:

```ruby
recording_studio_admin_sections do
  section :root
  section :installed_app
end
```

The widgets use site blast radius, so they show only for an Accessible admin on the admin root. People, this week, this month, and by device come from the people table. By device is one person per row, using the device they used last. Each day comes from the daily summary. Dates read `Nov 4`, and every day stays on the series so the tooltip can name it. The chart passes `max_category_labels: 4`. The category axis uses `tickAmount: "dataPoints"` and turns `hideOverlappingLabels` off, so Admin's six-tick default does not drop the dates FlatPack keeps. FlatPack keeps about four axis labels, including the first and the last. Admin merges chart options into the chart JSON, so this gem lifts `max_category_labels` onto `FlatPack::Chart` before render. Copy is under `recording_studio.pwa.admin`.

Widget frames load through Turbo. Pin `@hotwired/turbo-rails`, import it from the host `application.js`, and pin the Admin controllers:

```ruby
pin_all_from RecordingStudioAdmin::Engine.root.join("app/javascript/recording_studio_admin/controllers"), under: "controllers/recording_studio_admin", to: "recording_studio_admin/controllers", preload: false
```

If Root Switchable would pick a workspace, set Admin `current_root_recording_resolver` to the same admin-root recording as `access_recording_resolver`. A different current root is rejected.

The stored fields are user id, timestamps, platform, and root id. There is no name, email, user agent, or IP address.

## Dummy app

`test/dummy` proves the foundation:

- The dummy host name is **Recording Studio PWA**. That value is what `/manifest`, `apple-mobile-web-app-title`, and the browser install prompt should show.
- Dummy icons are `/icon.png` and `/icon.svg` — a charcoal rounded-theme mark, not the red template circle.
- `/` is still the Template Demo on Recording Studio's default layout. That page is dummy chrome, not a product screen.
- `/pwa/install` is the gem install page on the same layout. The page title is **Install App**. Device steps live in a FlatPack accordion (iPhone, Android, Mac, PC). Signed-out visitors can open it. The **Install** button stays hidden until a deferred `beforeinstallprompt` is waiting or `navigator.install()` is available.
- `/manifest` and `/service-worker` are the Rails PWA endpoints. `/manifest` returns JSON, including when the request `Accept` is `text/html` (via the gem's `pwa/manifest.html.erb`)
- Workspace enables `:install`; Folder and Page do not. Admin root enables the `installed_app` admin section. The dummy import map pins Turbo and the Admin controllers so the widget frames load. Sign in as `admin@admin.com` and open `/admin/sections/installed_app`. Development seeds include sample people and daily counts
- The service worker does not cache `/pwa/launches`

Review shots live in `docs/dummy-shots/`. The closed product shot is `pwa-install-slice.png`. The iPhone steps are `pwa-install-iphone.png`. The Chrome Install button is `pwa-install-android.png`. Mac and PC open-panel shots are `pwa-install-mac.png` and `pwa-install-pc.png` (phone-width `/pwa/install`, PageNav cropped). `pwa-beforeinstallprompt.png` is extra browser chrome only when the dialog shows Recording Studio PWA and the charcoal icon.
