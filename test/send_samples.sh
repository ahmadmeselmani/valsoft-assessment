#!/usr/bin/env bash
# Posts the 5 synthetic sample messages from the assessment brief to the
# local n8n webhook, one at a time, so each is processed as a discrete
# "new message arrives" event. Requires arcvault-intake-triage.local.json
# to be imported and activated in n8n at http://localhost:5678 first.
#
# Note: the Manual Trigger node inside the workflow already replays these
# same 5 samples in one click without this script. Use this script only to
# exercise the production webhook path specifically.
set -euo pipefail

URL="http://localhost:5678/webhook/arcvault-intake"

post() {
  local source="$1"
  local message="$2"
  echo "--- Sending [$source]: ${message:0:60}..."
  # responseMode is "onReceived" (fire-and-forget by design, see ARCHITECTURE.md),
  # so this prints n8n's immediate ack, not the triage record - check the xlsx after.
  curl -sS -X POST "$URL" \
    -H "Content-Type: application/json" \
    -d "$(python3 -c 'import json,sys; print(json.dumps({"source": sys.argv[1], "raw_message": sys.argv[2]}))' "$source" "$message")"
  echo
  sleep 1
}

post "Email" "Hi, I tried logging in this morning and keep getting a 403 error. My account is arcvault.io/user/jsmith. This started after your update last Tuesday."

post "Web Form" "We'd love to see a bulk export feature for our audit logs. We're a compliance-heavy org and this would save us hours every month."

post "Support Portal" "Invoice #8821 shows a charge of \$1,240 but our contract rate is \$980/month. Can someone look into this?"

post "Email" "I'm not sure if this is the right place to ask, but is there a way to set up SSO with Okta? We're evaluating switching our auth provider."

post "Web Form" "Your dashboard stopped loading for us around 2pm EST. Checked our end -- it's definitely on yours. Multiple users affected."

echo "Done. Inspect ../data/ArcVault_Intake_Triage.xlsx for all records (Triage Log / Escalation Queue tabs)."
