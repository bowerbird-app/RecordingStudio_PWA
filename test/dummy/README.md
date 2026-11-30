# Dummy App

This Rails app exists to validate the Recording Studio PWA addon in a real host application.

## What It Covers

- Devise authentication with a seeded admin user
- `Current.actor` wiring for Recording Studio events
- Root workspace plus seeded folder and page recordables
- Recording Studio default layout wrapped by the PWA layout, FlatPack assets, and Tailwind source scanning
- Host-level `/manifest` and `/service-worker` routes named **Recording Studio PWA**, with charcoal `/icon.png` / `/icon.svg`, and the gem install page at `/pwa/install` because Workspace enables `:install`
- Mounted `RecordingStudio::Engine` route behavior inside a host app
- Dummy-only `/docs/*` pages for gem-specific onboarding

## Quick Start

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Run the commands above from the dummy app directory, not the repository root.

Then open the app and sign in with:

- Email: `admin@admin.com`
- Password: `Password`

## Useful Routes

- `/` - Template Demo on the shared Recording Studio layout
- `/pwa/install` - gem install page titled **Install App**, with FlatPack accordion steps for iPhone, Android, Mac, and PC. Public, including when signed out
- `/manifest` - host web app manifest (`name` / `short_name` are Recording Studio PWA). JSON for any Accept, including `text/html`
- `/service-worker` - host service worker
- `/recording_studio` - redirects to `/` while the mounted Recording Studio engine stays available under that prefix for non-root routes
- `/users/sign_in` - Devise sign-in page
- `/admin/sections/installed_app` - installed-app counts, after signing in as the seeded admin
- `/docs/install`, `/docs/config`, `/docs/recordable_types`, `/docs/recordings_tree`, `/docs/gem_views`, `/docs/methods` - dummy-only starter pages. `/docs/recordings_tree` includes Workspace, Folder, Page, and Accessible grant rows.
- `/up` - Rails health check

## Why This App Exists

Use this app to verify the addon in a host application before copying patterns into another app. If a layout, route, asset source, or Recording Studio initializer change breaks here, the gem likely needs adjustment before reuse.

Authenticated pages use the PWA wrap around Recording Studio's shared default layout. Devise sign-in keeps `layouts/application` and still links the manifest. Replace dummy docs page content so it matches the gem's actual concepts.

The home page in `app/views/home/index.html.erb` should stay a minimal demo surface for the gem's core feature. Do not turn it into a wall of documentation; the dummy docs pages exist so deeper explanations can live in focused sections.
