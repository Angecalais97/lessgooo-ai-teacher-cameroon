#!/usr/bin/env bash
set -euo pipefail

REPO_NAME="lessgooo-ai-teacher-cameroon"
DESCRIPTION="LessGooo AI learning app for Cameroon teachers"

if [ -z "${GITHUB_TOKEN:-}" ]; then
  echo "ERROR: GITHUB_TOKEN is not set."
  echo "Create a GitHub token with repo + workflow scopes, then run:"
  echo "export GITHUB_TOKEN='YOUR_TOKEN_HERE'"
  echo "bash deploy_to_github.sh"
  exit 1
fi

API="https://api.github.com"
AUTH_HEADER="Authorization: token ${GITHUB_TOKEN}"
USER_JSON=$(curl -fsS -H "$AUTH_HEADER" "$API/user")
GH_USER=$(python3 - <<'PY' "$USER_JSON"
import json, sys
print(json.loads(sys.argv[1])['login'])
PY
)

echo "GitHub user: $GH_USER"

STATUS=$(curl -s -o /tmp/gh_repo_check.json -w "%{http_code}" -H "$AUTH_HEADER" "$API/repos/$GH_USER/$REPO_NAME")
if [ "$STATUS" = "404" ]; then
  echo "Creating repository $GH_USER/$REPO_NAME..."
  curl -fsS -X POST -H "$AUTH_HEADER" -H "Accept: application/vnd.github+json" "$API/user/repos" \
    -d "{\"name\":\"$REPO_NAME\",\"description\":\"$DESCRIPTION\",\"private\":false,\"has_issues\":true,\"has_wiki\":false}" >/tmp/gh_repo_create.json
else
  echo "Repository already exists: $GH_USER/$REPO_NAME"
fi

git remote remove origin 2>/dev/null || true
git remote add origin "https://${GH_USER}:${GITHUB_TOKEN}@github.com/${GH_USER}/${REPO_NAME}.git"
git push -u origin main

echo "Enabling GitHub Pages from main branch / root..."
PAGES_STATUS=$(curl -s -o /tmp/gh_pages_check.json -w "%{http_code}" -H "$AUTH_HEADER" "$API/repos/$GH_USER/$REPO_NAME/pages")
if [ "$PAGES_STATUS" = "404" ]; then
  curl -fsS -X POST -H "$AUTH_HEADER" -H "Accept: application/vnd.github+json" "$API/repos/$GH_USER/$REPO_NAME/pages" \
    -d '{"source":{"branch":"main","path":"/"}}' >/tmp/gh_pages_create.json || true
else
  curl -fsS -X PUT -H "$AUTH_HEADER" -H "Accept: application/vnd.github+json" "$API/repos/$GH_USER/$REPO_NAME/pages" \
    -d '{"source":{"branch":"main","path":"/"}}' >/tmp/gh_pages_update.json || true
fi

PAGES_JSON=$(curl -fsS -H "$AUTH_HEADER" "$API/repos/$GH_USER/$REPO_NAME/pages" || true)
PAGE_URL=$(python3 - <<'PY' "$PAGES_JSON"
import json, sys
try:
    print(json.loads(sys.argv[1]).get('html_url',''))
except Exception:
    print('')
PY
)

echo "Repository: https://github.com/$GH_USER/$REPO_NAME"
if [ -n "$PAGE_URL" ]; then
  echo "GitHub Pages: $PAGE_URL"
else
  echo "GitHub Pages should appear at: https://$GH_USER.github.io/$REPO_NAME/"
fi
