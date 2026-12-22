# LeadForge

LeadForge is a native macOS and iPad app for finding, qualifying, and managing sales leads among local businesses with weak or missing websites. It is the client front end for the **LeadFinder API**, which discovers businesses by location and keyword, analyzes their online presence, and stores the results for ongoing outreach.

If you sell web design, development, or digital marketing services to local businesses, LeadForge gives you a focused inbox instead of juggling spreadsheets, browser tabs, and ad hoc notes.

## The problem it solves

Finding good local business leads is tedious. You might know that "plumbers in Austin" or "restaurants in Denver" include businesses that need a better website, but turning that into an actionable list means:

- Searching maps and directories manually
- Checking each business for a real website vs. a Facebook page or broken link
- Keeping track of who you contacted, what you said, and when to follow up
- Losing context when the same business shows up in multiple searches

LeadForge automates discovery and website analysis, then keeps everything in one place so you can work leads systematically.

## Who it's for

LeadForge is built for freelancers, agencies, and sales teams who prospect local businesses for website and digital services. The app assumes you want to prioritize businesses with the weakest web presence first and track outreach until a deal closes or the lead is archived.

## How it works

LeadForge organizes work around three areas:

```text
┌─────────────┬──────────────────┬─────────────────────────────┐
│  LeadFinder │   Lead Inbox     │   Lead Workspace            │
│  (search)   │   (triage)       │   (detail + outreach)       │
├─────────────┼──────────────────┼─────────────────────────────┤
│ Run keyword │ Filter & sort    │ Business profile            │
│ + location  │ leads by priority│ Website audit summary       │
│ searches    │ website quality  │ Notes                       │
│             │ contact status   │ Outreach log & pipeline     │
└─────────────┴──────────────────┴─────────────────────────────┘
```

### 1. Discover leads

Use **LeadFinder** to run a search with:

- **Business type** — e.g. "plumber", "dentist", "auto repair"
- **City and state**
- **Google results** — a Google search returns every result Google provides

The LeadFinder API finds matching businesses, visits their listed websites, and scores each one. New leads merge into your inbox when the search completes. Past searches are kept in **Search History** so you can re-run or reference them.

### 2. Triage in the inbox

The inbox shows every lead with at-a-glance signals:

| Signal | What it tells you |
|--------|-------------------|
| **Priority** | High, Medium, Low, or Unscored — how strong a prospect this business is |
| **Website type** | No website, Facebook only, broken site, missing SSL, or live business site |
| **Website score** | 0–100 quality rating from automated analysis |
| **Contact status** | Whether you've reached out yet |

Filter and sort to focus on what matters right now — for example, high-priority leads with no website that you haven't contacted yet. Quick views like **New Leads**, **Hot Leads**, and **Follow Up** apply common filter combinations.

### 3. Work a lead in the workspace

Select a lead to open its workspace. From here you can:

- **Review contact info** — phone, address, website, Google Maps link
- **Read the website audit** — what was found (or not found) during automated analysis
- **Set priority and notes** — override scoring and capture context for future calls
- **Track outreach** — log calls, emails, texts, voicemails, and meetings; set pipeline status and next actions; schedule follow-ups
- **Archive** — remove a lead from the active inbox when you're done (archived leads stay hidden if the same business appears in a future search)

Changes sync back to the LeadFinder API so your data persists across sessions and devices.

## Website analysis

Each lead includes an automated website assessment. LeadForge surfaces these categories:

| Website type | Typical opportunity |
|--------------|---------------------|
| **No Website** | No web presence at all |
| **Facebook Only** | Social page instead of a real site |
| **Social Only** | Other social platforms, no owned website |
| **Broken Site** | Link exists but doesn't load properly |
| **No SSL** | Site loads but lacks HTTPS |
| **Website Live** | Functional business website (lower priority for web services) |

Analysis also captures details like mobile-friendliness, contact forms, HTTP status, and page title — useful talking points when you reach out.

## Outreach pipeline

LeadForge tracks where each lead sits in your sales process:

- **Pipeline status** — New → Qualified → Contacted → Follow-Up Scheduled → Closed Won / Closed Lost
- **Next action** — e.g. call decision maker, send website audit, email intro, prepare proposal
- **Follow-up date** — when to check back in
- **Outreach history** — a timestamped log of every touchpoint with notes

Logging a contact action (call, email, text, etc.) automatically marks the lead as contacted.

## Platforms

| | macOS | iPad |
|---|-------|------|
| **Layout** | Three-column sidebar + inbox + workspace | Two-column inbox + workspace; LeadFinder as overlay |
| **Keyboard shortcuts** | ⌘↩ Run Search, ⌘R Refresh | Toolbar buttons |
| **Native actions** | Copy phone, open URLs | Same via platform services |

LeadForge runs on **macOS 14+** and **iPadOS 17+** (iPad only — not iPhone).

## Relationship to LeadFinder

LeadForge is the **client**. The **LeadFinder API** is the **backend** that:

- Executes business discovery searches
- Performs website analysis and scoring
- Stores leads, notes, priorities, and outreach history
- Serves paginated lead data to the app

In production the app connects to `https://leadfinder.koesterventures.com/api/v1`. For development you can point it at a local LeadFinder instance. See the [developer README](../README.md) for setup and build instructions.

## What's planned

The current release (V1) focuses on search, inbox triage, and outreach tracking. Upcoming areas visible in the app:

- **AI Recommendations** — pitch angles, objection handling, audit talking points
- **Sales CRM Pipeline** — owner assignment, stage movement, close probability, contract value
- **Authentication** — API keys and user accounts

## Summary

LeadForge turns "find local businesses that need a website" from a manual research project into a repeatable workflow: search, score, filter, contact, and follow up — all from a native Mac or iPad app backed by the LeadFinder API.
