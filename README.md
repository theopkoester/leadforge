# LeadForge (macOS + iPad)

Native SwiftUI client for LeadForge — a CRM-style lead inbox for local businesses with weak or missing websites.

**Product overview:** [docs/README.md](docs/README.md) — purpose, workflow, and features.

The app connects to the **LeadFinder API** for live lead data, searches, updates, and outreach history. `MockLeadStore` remains available for SwiftUI previews and offline development.

## Requirements

- **macOS** 14.0 or later
- **iPadOS** 17.0 or later (iPad only — not iPhone)
- Xcode 15 or later
- Network access to the LeadFinder API

## API configuration

| Build | Base URL |
|-------|----------|
| **Default** | `https://leadfinder.koesterventures.com/api/v1` |
| **Local override** | Set env `LEADFINDER_API_BASE_URL=http://127.0.0.1:8010/api/v1` in the Xcode scheme |

Configured in `LeadForge/Services/API/APIConfiguration.swift`. API docs: [leadfinder.koesterventures.com/docs](https://leadfinder.koesterventures.com/docs).

For local backend development, start leadfinder and set the scheme environment variable:

```bash
cd leadfinder
source .venv/bin/activate
python -m app.main
# In Xcode: Edit Scheme → Run → Arguments → Environment Variables
# LEADFINDER_API_BASE_URL = http://127.0.0.1:8010/api/v1
```

## Open in Xcode

```bash
open leadforge-mac/LeadForge.xcodeproj
```

Select the **LeadForge** scheme, then choose a destination:

- **My Mac** — desktop build
- **iPad simulator** or a connected iPad — tablet build

Press `⌘R` to run.

## Install the Mac app

Build a Release copy of LeadForge and install it to `/Applications` so you can open it like a normal Mac app (Spotlight, Launchpad, or Finder). The installed app uses the production LeadFinder API.

From the repo root:

```bash
./leadforge-mac/scripts/install-macos.sh
```

Re-run the same command after any app change to rebuild and replace `/Applications/LeadForge.app`. The script quits a running copy, installs the new build, and launches it.

To install without launching:

```bash
LAUNCH_AFTER_INSTALL=0 ./leadforge-mac/scripts/install-macos.sh
```

## Build from the command line

**macOS:**

```bash
cd leadforge-mac
xcodebuild -scheme LeadForge -destination 'platform=macOS' -configuration Debug build
```

**iPad simulator:**

```bash
cd leadforge-mac
xcodebuild -scheme LeadForge -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M4)' -configuration Debug build
```

## First test (API-backed)

1. **Launch** — the app loads leads from the LeadFinder API on startup.
2. **Refresh** (`⌘R`) — re-fetches all lead pages from the API.
3. **Search** — enter keyword/city/state, optionally enable **Use sample data**, click **Run Search** (`⌘↩`).
4. Poll until the search completes; new leads merge into the inbox and history shows `completed`.
5. **Edit** — change priority, notes, outreach pipeline, or archive a lead (persisted via `PATCH /leads/{id}`).
6. **Outreach** — log, edit, and delete outreach actions (persisted via outreach CRUD endpoints).

## Platform notes

| Feature | Mac | iPad |
|---------|-----|------|
| Three-column layout | Fixed column widths | Adaptive `NavigationSplitView` |
| Run Search / Refresh | Search menu (`⌘↩`, `⌘R`) | Toolbar buttons |
| Copy phone / open URLs | Native | Native via `PlatformServices` |
| Tooltips | Hover help on filters | — |

## Architecture

```text
leadforge-mac/
├── LeadForge.xcodeproj
└── LeadForge/
    ├── LeadForgeApp.swift
    ├── Models/
    │   └── API/                 # DTOs (LeadDTO, SearchDTO, …)
    ├── Data/
    │   ├── LeadStore.swift      # Store protocol
    │   ├── APILeadStore.swift   # Production HTTP store
    │   ├── MockLeadStore.swift  # Previews / offline
    │   └── SampleData.swift
    ├── ViewModels/
    ├── Views/
    ├── Services/
    │   └── API/                 # LeadFinderAPIClient, LeadMapper
    └── Theme/
```

## Previews

SwiftUI previews use `MockLeadStore` via `AppViewModel.preview()` so Xcode previews work without a running API.

## Out of scope (V1)

- Authentication / API keys
- Server-side filter push on every chip change
- EventKit calendar integration
