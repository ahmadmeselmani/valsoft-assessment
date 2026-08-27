# ArcVault Intake & Triage — Start Here

The deliverable is one file: an n8n workflow you import. Everything else in this
note is either optional context or the handful of things n8n can't know for you
(an API key, a spreadsheet ID) that you fill in after importing.

## What you're getting

- **The workflow** — an n8n JSON export. Two functionally-identical copies exist,
  differing only in where triage results land:
  - **Google Sheets version** (`arcvault_intake_triage.json`, attached separately) —
    the one to import. Writes two tabs, `Triage Log` and `Escalation Queue`.
  - **Local-file version** (`workflow/arcvault-intake-triage.local.json`, in this
    repo) — what I used for my own local dev loop. Writes the same two tables to
    a local `.xlsx` instead of Google Sheets, so I could iterate without touching
    OAuth each time. Only relevant if you want to self-host and poke at it without
    setting up Google Sheets — skip it otherwise.
- **`ArcVault Triage.xlsx`** (in this repo) — an empty two-tab template
  (`Triage Log` / `Escalation Queue`, correct 16-column headers, no data). Upload
  this to Google Sheets to get a spreadsheet the workflow can write into. See
  step 3 below.

## Option A — Import into your own n8n Cloud (recommended for review)

1. **n8n Cloud → Workflows → Import from File** → the Google Sheets version of
   the workflow JSON.
2. **Gemini credential.** Open the `Google Gemini Chat Model` node → create a
   credential of type *Google Gemini(PaLM) Api* → paste an API key. Get a free
   one in under a minute at **aistudio.google.com/apikey** — no card required,
   this is the only step in the whole exercise that needs a personal action, and
   it's yours, not one shared with anyone else. (I'd rather you use your own than
   mine — happy to explain why if useful, but the short version is that a shared
   key means my personal Google account keeps eating usage indefinitely with no
   easy way for me to tell it's still your review traffic vs. something else.)
3. **Google Sheet.** Upload `ArcVault Triage.xlsx` to Google Drive (Drive → New →
   File upload), then open it — Drive converts it to a native Sheet automatically
   (or right-click → Open with → Google Sheets if it doesn't). Copy the
   spreadsheet ID out of the URL:
   `docs.google.com/spreadsheets/d/`**`THIS_PART`**`/edit`.
4. Open both `Sheets - Triage Log` and `Sheets - Escalation Queue` nodes:
   - Click into the **Credential** field → connect your Google account (OAuth,
     one popup).
   - Paste the spreadsheet ID from step 3 into **Document ID** (replaces the
     `REPLACE_WITH_SPREADSHEET_ID` placeholder), on both nodes.
5. Click **Manual Trigger - Run Test Batch** → **Test workflow**. All 5 sample
   requests from the brief run in one execution (~25s, rate-limited to stay
   inside Gemini's free tier). Check the Sheet — 3 rows in Triage Log, 2 in
   Escalation Queue.
6. To try the production path instead of the canned samples: activate the
   workflow, then `POST` to the webhook shown on the `Webhook - Inbound Request`
   node with a body like `{"source": "Email", "raw_message": "..."}`.

## Option B — Self-host locally (how I built and tested this)

Requires Podman or Docker. From this directory:

```bash
podman compose up -d
```

n8n comes up at `http://localhost:5678` (first visit: create a one-time local
admin account, standard n8n first-run screen). Import
`workflow/arcvault-intake-triage.local.json` instead of the Google Sheets
version — same classify/route/escalate logic, but the two output nodes write
straight to `data/ArcVault_Intake_Triage.xlsx` on disk (bind-mounted, so it's a
normal file on your machine the moment n8n writes it — open it directly, no
extra export step). Only needs the Gemini credential from step 2 above; no
Google Sheets OAuth at all.

`test/send_samples.sh` posts the 5 sample requests to the webhook path if you
want to exercise that instead of the in-workflow Manual Trigger.

## Files in this repo

```
docker-compose.yml                        podman/docker compose for local self-hosting
workflow/arcvault-intake-triage.local.json  local-file variant (Option B)
ArcVault Triage.xlsx                        empty 2-tab template for Option A step 3
test/send_samples.sh                        posts the 5 samples to the webhook
test/test_gemini_key.sh                     standalone sanity check for a Gemini key + model name
```

`data/` and `n8n-data/` are gitignored — the first is run output, the second is
the local n8n instance's own runtime state (including its credential encryption
key), neither belongs in version control.

## Troubleshooting

- **Sheets node errors "Missing value for required parameter"** — the
  spreadsheet ID placeholder wasn't replaced on one of the two Sheets nodes.
- **Escalation Queue gets all 5 rows, or none** — check the `Route & Escalate`
  node's output; `escalation_flag` should be a boolean, not the string `"true"`.
- **429 from Gemini** — free-tier rate limit. Raise `delayBetweenBatches` on the
  `Classify & Enrich` node above 4500ms.
- **(Option B) `EACCES` on `n8n-data/` or `data/`** — shouldn't happen. The
  compose file runs the container as root (`user: "0:0"`) specifically so
  rootless Podman/Docker never fights you over bind-mount ownership, on any
  machine. If you still hit this, `podman compose down`, delete `n8n-data/`
  and `data/` with a normal `rm -rf` (no `sudo`/`podman unshare` needed — files
  are owned by your regular user), and `podman compose up -d` again.
