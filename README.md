# Recording Studio PWA

A Recording Studio addon that gives a host app one installable Progressive Web App. This gem is `recording_studio_pwa` (`RecordingStudioPwa`) and works with Recording Studio >= 7.0, < 8.0 (dummy runs on core 7.17.0).

Hosts stay thin. This gem owns the host-level shell: manifest, service worker, icons, theme color, the install page, and a layout wrap around Recording Studio's default layout. Other gems add a slice later.

See [docs/pwa.md](docs/pwa.md) for the layout wrap, slice API, and service-worker rules.

Other gems append to the host service worker through `RecordingStudioPwa.register_service_worker_extension`. Registration is idempotent. The layout head exposes `window.RecordingStudioPwa.serviceWorkerReady` (a Promise of the `ServiceWorkerRegistration`) when service workers are supported.

## What's Included

- **One PWA per host** — web app manifest, service worker, icons, `theme-color`, `start_url`, and `scope`
- **Rails 8 PWA routes** — this gem owns the `rails/pwa#manifest` and `#service_worker` views; hosts enable the routes
- **Layout wrap** — `RecordingStudioPwa::UsesPwaLayout` wraps `recording_studio/default_layout` and does not copy PageNav, flash, Open Graph, or FlatPack CSS
- **Install page** — `GET /pwa/install` when a recordable type enables the `:install` slice, with an Install button when the browser can prompt
- **Installed app usage** — a signed-in launch report, a per-person last-seen row, and a daily log. Admin shows the counts when Recording Studio Admin is loaded
- **Slice API** — the gem registers the install slice; hosts enable it per recordable type. Installing the gem does not opt a host in
- **Recording Studio** (`>= 7.0, < 8.0` in the gemspec; dummy GitHub tag `v7.17.0`)
- **FlatPack** UI (`>= 0.2.5, < 1.0` in the gemspec; dummy GitHub tag `v0.5.42`)
- **Rails** 8.1
- **Dummy app** (`test/dummy/`) with Devise sign-in, host name **Recording Studio PWA**, charcoal host icons, the Template Demo at `/`, the gem install page at `/pwa/install` (Workspace enables `:install`), and FlatPack's rounded theme on `<html>`

Authenticated dummy pages use the PWA wrap around Recording Studio's shared default layout (`recording_studio_layout` via `RecordingStudioPwa::UsesPwaLayout`) plus FlatPack CSS and JS. Devise keeps its own sign-in layout and still receives the PWA head tags. Dummy `/docs/*` pages stay in the dummy app as a host-app sandbox; they are not the product README.

The dummy still wires optional host addons that the demo shell uses: Accessible (`v0.70.0`) on Workspace, Root Switchable (`v0.22.1`) for the workspace switcher, Cache (`v0.10.0`) and Metrics (`v0.11.1`) because Root Switchable requires them, and Trashable (`v1.3.4`), which the dummy bundles directly. Accessible 0.70 does not require Trashable. Logs (`v0.9.0`) and Admin (`v2.34.1`) are dummy pins so the installed-app counts can be shown. Admin 2.34 needs Orderable (`v0.12.4`) and FlatPack `v0.5.10` or newer. The dummy pins `v0.5.42`. Those are dummy-app dependencies, not gemspec dependencies of `recording_studio_pwa`. The dummy copies Recording Studio 6.9's events migration so `recording_studio_events.root_recording_id` is present before writes. Root recordings are created with `RecordingStudio.create_root_recording!`. `root_recording_for` only finds an existing root. Hosts on Recording Studio 7.17 must run the 7.4, 7.5, and 7.7 migrations if they have not. The dummy does not copy those core migrations. Hosts that move the dummy FlatPack pin to `v0.5.42` drop the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.

This gem does not own web push, notifications, offline-first sync, a second admin, or per-gem mobile redesigns. Installed-app counts are widgets on Recording Studio Admin when that gem is loaded. This gem does not mount its own admin.

## Installed app usage

The manifest `id` is the scope. `start_url` in the manifest is the configured path plus `?source=pwa`. In-app links, including the install page Home link, stay on the configured path. A browser visit is not an installed-app launch.

The layout sends one POST to `/pwa/launches` per signed-in session when the window is an installed app (`navigator.standalone`, or a standalone, fullscreen, minimal-ui, or window-controls-overlay display mode) or the session already saw `?source=pwa`. Signed-out visitors are not reported. The body is `{ "platform": "ios" | "android" | "desktop" | "other" }` and includes the CSRF token.

The endpoint answers 204. Anonymous requests do nothing. A signed-in request upserts `recording_studio_pwa_installed_people` (one row per user: `user_id`, `first_seen_at`, `last_seen_at`, `platform`) and updates that row at most once per UTC day. When Recording Studio Logs is loaded and the current root is known, it also writes one `recording_studio_pwa_launch_logs` row per user per UTC day (`occurred_at` is that UTC midnight) with `root_recording_id`, `user_id`, and `platform`. The current root comes from `config.current_root` or, when present, the root switcher. No root still saves the person and skips the log. The log keeps rows for 90 days. The aggregation `pwa/daily_active_users` counts people per root and platform into `recording_studio_pwa_daily_launch_summaries`. Logs publishes that summary to Metrics because it groups by the root and the measurement is a count. Metrics rejects `group_by` on that published series. The each-day chart reads the summary. By device counts people on the last-seen table, one person per row, by the device they used last.

`RecordingStudioPwa::Retention.prune!` deletes people last seen more than 13 months ago. Hosts schedule `RecordingStudioPwa::RetentionJob` or `rake recording_studio_pwa:prune_installed_people`. Logs expiration is separate: schedule Logs partition maintenance, daily aggregation, then retention cleanup. Copy the migrations with `bin/rails generate recording_studio_pwa:migrations`. For the log, install `recording_studio_logs` and run `bin/rails generate recording_studio_logs:migrations` first.

Admin, when loaded, registers the `installed_app` section. Enable it on the admin root. The section is site-wide: people seen, people in the last 7 days, people in the last 30 days, each day, and by device. The service worker does not cache `/pwa/launches` or signed-in pages. Do not add that path to `public_page_paths`.

## Quick Start

### GitHub Codespaces (Recommended)

1. Click **Code** → **Codespaces** → **Create codespace**
2. Wait for setup to complete
3. Run:
   ```bash
   cd test/dummy
   bin/rails db:setup
   bin/dev
   ```
4. Open port 3000 — you'll land on the dummy app home page and can sign in at `/users/sign_in`

The dummy app is the host-app validation surface for authentication, FlatPack rendering, Tailwind source scanning, PWA chrome, and Recording Studio route wiring.

Dummy credentials (`test/dummy/config/credentials.yml.enc`) are encrypted with the shared RecordingStudio_* development master key. Set `RAILS_MASTER_KEY` or put that key in `test/dummy/config/master.key` (gitignored). Keep the encrypted file; do not generate a per-repo dummy key.

### Login Credentials

| Field    | Value             |
|----------|-------------------|
| Email    | admin@admin.com   |
| Password | Password          |

The login form is prefilled with these credentials for fast access.

### Useful Routes

- `/` — Template Demo on the shared Recording Studio layout
- `/pwa/install` — gem install page titled **Install App**, with FlatPack accordion steps for iPhone, Android, Mac, and PC. Public. The Install button appears when the browser offers `beforeinstallprompt` or `navigator.install()`
- `/manifest` — host web app manifest (JSON for any `Accept`, including `text/html`)
- `/service-worker` — host service worker
- `/users/sign_in` — Devise sign-in page
- `/recording_studio` — redirect to `/` while the mounted Recording Studio engine remains data/API-focused
- `/docs/install`, `/docs/config`, `/docs/recordable_types`, `/docs/recordings_tree`, `/docs/gem_views`, `/docs/methods` — dummy-only starter pages. The recordings tree includes Workspace, Folder, Page, and Accessible grant rows.

The home page in `test/dummy/app/views/home/index.html.erb` stays a minimal Template Demo. Keep deeper explanations on the dummy docs pages and in [docs/pwa.md](docs/pwa.md), not in a wall of home-page copy.

### Viewport screenshots

Phone-width review shots live in `docs/dummy-shots/`. Crop PageNav so Sign out / Root Switchable is not in the slot.

1. **Install (product)** — `pwa-install-slice.png` is `GET /pwa/install` with the accordion closed
2. **Install steps** — `pwa-install-iphone.png` is the iPhone panel open
3. **Install button** — `pwa-install-android.png` is the same page after the browser offers an install prompt
4. **Install dialog (extra)** — `pwa-beforeinstallprompt.png` only when Chrome shows **Recording Studio PWA** and the charcoal icon

Do not treat the Template Demo home page as a product screen.

```bash
cd test/dummy
bin/rails db:setup
bin/dev
```

Sign in with `admin@admin.com` / `Password`. Confirm `/` still shows Template Demo and `/pwa/install` uses the same page navigation and rounded theme.

## Host install

1. Add the gem and run `bundle install`.
2. Run `rails generate recording_studio_pwa:install` to mount the engine, add configuration, and enable `/manifest` plus `/service-worker`.
3. Include `RecordingStudioPwa::UsesPwaLayout` (or call `recording_studio_layout`) on host controllers. Do not copy the default layout.
4. Enable slices only on the types that should offer them:

   ```ruby
   class Workspace < ApplicationRecord
     recording_studio_pwa_slices { slice :install }
   end
   ```

Installing the gem does not enable slices. PWA chrome does not need extra tables in v1.

### Interface text

English defaults live under `recording_studio.pwa` in this gem's `config/locales/en.yml`. Rails engines load that path automatically; hosts override the same nested keys in their own `config/locales`. The last-resort installable name is `recording_studio.pwa.web_app.default_name` (`"App"`). Install-page copy is `recording_studio.pwa.install`. See [docs/pwa.md](docs/pwa.md).

To list this gem in the Recording Studio Plugins directory, set `config.plugin_directory = true` after `recording_studio_plugins` is loaded. The default is off. The Install row is a viewer action, so Plugins 0.14.2 shows it to workspace members with `:view`. Optional Web App Manifest screenshots go on `config.screenshots`; an empty list omits the manifest key. Optional `config.maskable_icon_path` is a full-bleed square for Android adaptive icons; when it is blank, the maskable entry uses `icon_path`. Set `config.maskable_icon_path = false` to omit the maskable manifest entry so Chrome on macOS uses the regular transparent `icon_path`.

### Service worker extensions

This gem owns `/service-worker`. Other gems (and the host) can append JavaScript by registering a JS partial. The push gem already calls this hook:

```ruby
Rails.application.config.to_prepare do
  RecordingStudioPwa.register_service_worker_extension(
    "recording_studio_notifications_push/service_worker_push"
  )
end
```

`RecordingStudioPwa.service_worker_extensions` returns the registered partial paths in registration order, without duplicates. Re-running `to_prepare` does not insert the same partial twice.

The worker template renders each extension with `formats: [:js]` after the built-in cache/fetch handlers. With no extensions registered, the worker body is unchanged.

The default layout head registers the worker and, when `"serviceWorker" in navigator`, sets:

```js
window.RecordingStudioPwa = window.RecordingStudioPwa || {};
window.RecordingStudioPwa.serviceWorkerReady = navigator.serviceWorker
  .register("/service-worker.js")
  .then(() => navigator.serviceWorker.ready);
```

If service workers are not supported, `serviceWorkerReady` is left unset so callers can fall back to `navigator.serviceWorker.getRegistration()`.

## Architecture

### Root Recording Pattern

This addon follows Recording Studio's root recording pattern:

- **Workspace** is the top-level recordable
- **Folder** and **Page** demonstrate nested recordables under the workspace root
- Each configured recordable declares `recording_studio_recordable(...)`; strict declaration validation stays enabled
- A root `RecordingStudio::Recording` wraps the Workspace
- `Current.actor` is set from `current_user` (Devise) in `ApplicationController`
- Dummy `config.authorize_write` allows a persisted user to write when Accessible grants edit on the root. Access rows are allowed while Accessible is bootstrapping a grant, or when the actor is an admin

### Extending Recording Studio

To add new recordable types:

1. Create your model (e.g., `Page`, `Comment`)
2. Register it in `config/initializers/recording_studio.rb`:
   ```ruby
   RecordingStudio.configure do |config|
     config.recordable_types = ["Workspace", "YourNewType"]
   end
   ```
3. Declare whether the model can be a root and which parents may contain it:
   ```ruby
   class YourNewType < ApplicationRecord
     recording_studio_recordable label: "Your new type",
                                 root: false,
                                 allowed_parent_types: ["Workspace", "Folder"]
   end
   ```
4. Validate declarations and create recordings under the root:
   ```ruby
   RecordingStudio.validate_recordable_declarations!
   root_recording = RecordingStudio.create_root_recording!(workspace, actor: Current.actor)
   root_recording.record(YourNewType) do |record|
     record.title = "Example"
   end
   ```

### Recordable Declarations

Every configured ActiveRecord recordable type must declare its hierarchy rules. Declarations are required; they are not version-specific.

- `Workspace` declares `root: true`
- `Folder` and `Page` declare `root: false, allowed_parent_types: ["Workspace", "Folder"]`
- `config.require_recordable_declarations = true` remains enabled in the dummy app initializer

Useful console checks:

```ruby
RecordingStudio.validate_recordable_declarations!
RecordingStudio.root_recordable_types
RecordingStudio.allowed_parent_types_for("Page")
```

### Capabilities

Capability mixins are opt-in. Installing this gem does not enable mixins on host types.

The dummy Workspace enables Accessible because that host addon is bundled in the dummy app:

```ruby
RecordingStudio.enable_capability(:accessible, on: Workspace)
```

Capability mixins stay opt-in on each recordable type.

Use core `RecordingStudio::Hooks` and `RecordingStudio::Services::BaseService`. Do not copy those classes into this addon.

### FlatPack UI Components

All views use FlatPack ViewComponents. Available components include:

- `FlatPack::Button::Component` — Buttons (`:primary`, `:secondary`, `:ghost`)
- `FlatPack::Card::Component` — Cards (`:default`, `:elevated`, `:outlined`)
- `FlatPack::Alert::Component` — Alerts (`:success`, `:error`, `:warning`, `:info`)
- `FlatPack::Badge::Component` — Status badges
- `FlatPack::Table::Component` — Data tables
- `FlatPack::TextInput::Component`, `EmailInput`, `PasswordInput` — Form inputs
- `FlatPack::PageNav::Component` — Default-layout page navigation
- `FlatPack::PageTitle::Component` — Page titles

Use the live FlatPack demo app at [flatpack.bowerbird.io](https://flatpack.bowerbird.io/) as the approved UI reference for current shared patterns. Its component table is the fastest way to discover available FlatPack components before introducing new custom UI.

See the [FlatPack README](https://github.com/bowerbird-app/flatpack) for full documentation.

Recording Studio's default layout still puts `data-theme` on `<body>`. This gem copies FlatPack's `rounded` theme onto `<html>` through `app/views/recording_studio/_default_layout_head.html.erb`. The rounded dummy is monochrome charcoal via that named theme, not a CSS fork. Devise sign-in already sets `data-theme="rounded"` on the `<html>` element and also renders the same head partial so the manifest is linked there too.

## Tech Stack

| Component       | Version |
|-----------------|---------|
| Ruby            | 3.3+    |
| Rails           | 8.1+ (`~> 8.1.0` in the gemspec) |
| PostgreSQL      | 16      |
| TailwindCSS     | 4 (dummy host only) |
| RecordingStudio | `>= 7.0, < 8.0` in the gemspec; dummy GitHub tag `v7.17.0` |
| FlatPack        | `>= 0.2.5, < 1.0` in the gemspec; dummy GitHub tag `v0.5.42` |
| Accessible      | dummy GitHub tag `v0.70.0` (host demo only) |
| Root Switchable | dummy GitHub tag `v0.22.1` (host demo only) |
| Cache | dummy GitHub tag `v0.10.0` (required by Root Switchable) |
| Metrics | dummy GitHub tag `v0.11.1` (required by Root Switchable) |
| Logs | dummy GitHub tag `v0.9.0` (installed-app daily counts; not a gemspec dependency) |
| Admin | dummy GitHub tag `v2.34.1` (installed-app section; not a gemspec dependency) |
| Orderable | dummy GitHub tag `v0.12.4` (required by Admin 2.34; not a gemspec dependency) |
| Trashable | dummy GitHub tag `v1.3.4` (the dummy bundles it directly; Accessible 0.70 does not require it) |
| Devise          | latest  |

The dummy Gemfile keeps `github:` sources so Bundler can fetch those gems. The gemspec declares `recording_studio` and `flat_pack` so host apps get those runtime dependencies even when GitHub is the fetch source. The gemspec does not depend on `recording_studio_admin`, `recording_studio_logs`, or `recording_studio_metrics`.

## Cloud Agent boot

Cloud Agent Builds run `.cursor/install.sh`, then `.cursor/fetch-skills.sh`.
The install hook provisions a cold image. On a warm snapshot it skips apt,
ruby-build, db:prepare, and tailwind when Ruby, bundle, and Postgres are
already usable. Fetch-skills always runs last. `.cursor/start.sh` starts
PostgreSQL on each boot. Rebuild with Draft off to load a new pack. See
[Cursor skills in Cloud Agents](docs/cursor-skills.md).

## Documentation

Host setup lives in this README, [docs/pwa.md](docs/pwa.md), and the dummy app. Cloud Agent boot is in [docs/cursor-skills.md](docs/cursor-skills.md).
