#!/usr/bin/env bash
# Standalone sanity check for a Gemini API key + model name, independent of n8n.
# Usage: GEMINI_API_KEY=xxxx ./test_gemini_key.sh
set -euo pipefail

: "${GEMINI_API_KEY:?Set GEMINI_API_KEY first, e.g. GEMINI_API_KEY=xxxx ./test_gemini_key.sh}"
MODEL="${GEMINI_MODEL:-gemini-3.6-flash}"

curl -sS -X POST \
  "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${GEMINI_API_KEY}" \
  -H "Content-Type: application/json" \
  -d '{
    "contents": [{"role":"user","parts":[{"text":"Reply with the single word OK."}]}]
  }' | python3 -m json.tool
