#!/bin/bash

# Auto-Doc & Knowledge Graph Plugin — GitHub PR Webhook Handler
#
# Triggered on: pull_request.opened, pull_request.synchronize
#
# When a PR is opened or updated, this hook:
#   1. Detects which .py files changed in the PR diff
#   2. Re-generates documentation for those files
#   3. Rebuilds the knowledge graph (incremental)
#   4. Posts a summary comment on the PR
#   5. Optionally pushes updated docs back as a commit on the PR branch
#
# Setup: Configure in GitHub repo settings → Webhooks
#   Payload URL:  https://your-domain/webhooks/pr-open
#   Events:       Pull requests (opened, synchronize)
#   Content type: application/json

set -e

# ─────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────
CLAUDE_TASK_EXECUTABLE="${CLAUDE_TASK_EXECUTABLE:-npx claude-task}"
LOG_DIR="${LOG_DIR:-.logs/auto-doc}"
DOCS_DIR="${DOCS_DIR:-docs}"
MAX_RETRIES=3
RETRY_DELAY=5

# ─────────────────────────────────────────
# Setup
# ─────────────────────────────────────────
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/pr_$(date +%Y%m%d_%H%M%S).log"

# ─────────────────────────────────────────
# Parse webhook payload
# ─────────────────────────────────────────
WEBHOOK_PAYLOAD=$(cat)
ACTION=$(echo "$WEBHOOK_PAYLOAD"       | jq -r '.action // empty')
PR_NUMBER=$(echo "$WEBHOOK_PAYLOAD"    | jq -r '.pull_request.number // empty')
PR_BRANCH=$(echo "$WEBHOOK_PAYLOAD"    | jq -r '.pull_request.head.ref // empty')
PR_SHA=$(echo "$WEBHOOK_PAYLOAD"       | jq -r '.pull_request.head.sha // empty')
REPO_NAME=$(echo "$WEBHOOK_PAYLOAD"    | jq -r '.pull_request.base.repo.full_name // empty')
PR_TITLE=$(echo "$WEBHOOK_PAYLOAD"     | jq -r '.pull_request.title // "Untitled PR"')

{
  echo "=== Auto-Doc & Knowledge Graph Plugin ==="
  echo "Trigger:    GitHub PR Webhook"
  echo "Timestamp:  $(date)"
  echo "Action:     $ACTION"
  echo "Repository: $REPO_NAME"
  echo "PR Number:  #$PR_NUMBER"
  echo "PR Branch:  $PR_BRANCH"
  echo "PR Title:   $PR_TITLE"
  echo ""
} | tee "$LOG_FILE"

# ─────────────────────────────────────────
# Validate
# ─────────────────────────────────────────
if [[ -z "$PR_NUMBER" || -z "$REPO_NAME" || -z "$PR_SHA" ]]; then
  echo "❌ Invalid webhook payload. Missing PR number, repo name, or commit SHA." | tee -a "$LOG_FILE"
  exit 1
fi

# Only process opened and synchronize events
if [[ "$ACTION" != "opened" && "$ACTION" != "synchronize" ]]; then
  echo "⏭️  Skipping action: $ACTION (only processing opened/synchronize)" | tee -a "$LOG_FILE"
  exit 0
fi

echo "🚀 Starting auto-doc run for PR #$PR_NUMBER..." | tee -a "$LOG_FILE"

# ─────────────────────────────────────────
# Helper: Run with retries
# ─────────────────────────────────────────
run_with_retry() {
  local cmd="$1"
  local description="$2"
  local retry_count=0

  while [ $retry_count -lt $MAX_RETRIES ]; do
    echo "  ⏳ $description (attempt $((retry_count + 1))/$MAX_RETRIES)..."
    if eval "$cmd" >> "$LOG_FILE" 2>&1; then
      echo "  ✅ $description — done"
      return 0
    else
      retry_count=$((retry_count + 1))
      if [ $retry_count -lt $MAX_RETRIES ]; then
        echo "  ⚠️  Failed. Retrying in ${RETRY_DELAY}s..."
        sleep $RETRY_DELAY
      fi
    fi
  done

  echo "  ❌ $description — failed after $MAX_RETRIES attempts"
  return 1
}

# ─────────────────────────────────────────
# Step 1: Fetch changed .py files from GitHub PR diff
# ─────────────────────────────────────────
echo "📋 Step 1: Fetching changed Python files in PR #$PR_NUMBER..." | tee -a "$LOG_FILE"

FETCH_CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
  --task fetch-pr-files \
  --repo '$REPO_NAME' \
  --pr '$PR_NUMBER' \
  --filter '.py' \
  --format json"

if ! PR_FILES_JSON=$(eval "$FETCH_CMD" 2>>"$LOG_FILE"); then
  echo "❌ Failed to fetch PR file list from GitHub." | tee -a "$LOG_FILE"
  exit 1
fi

CHANGED_PY_FILES=$(echo "$PR_FILES_JSON" | jq -r '.[] | select(.status != "removed") | .filename' | grep '\.py$' || true)
DELETED_PY_FILES=$(echo "$PR_FILES_JSON" | jq -r '.[] | select(.status == "removed") | .filename' | grep '\.py$' || true)

if [[ -z "$CHANGED_PY_FILES" && -z "$DELETED_PY_FILES" ]]; then
  echo "✅ No Python files changed in PR #$PR_NUMBER. Skipping auto-doc." | tee -a "$LOG_FILE"
  exit 0
fi

echo "📄 Changed Python files:" | tee -a "$LOG_FILE"
echo "$CHANGED_PY_FILES" | tee -a "$LOG_FILE"

# ─────────────────────────────────────────
# Step 2: Generate docs for each changed file
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "📝 Step 2: Generating documentation..." | tee -a "$LOG_FILE"

DOC_FAILURES=0
DOC_SUCCESS=0

while IFS= read -r py_file; do
  [[ -z "$py_file" ]] && continue

  CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
    --path '$py_file' \
    --repo '$REPO_NAME' \
    --ref '$PR_SHA' \
    --mode docs \
    --output '$DOCS_DIR'"

  if run_with_retry "$CMD" "Documenting $py_file"; then
    DOC_SUCCESS=$((DOC_SUCCESS + 1))
  else
    DOC_FAILURES=$((DOC_FAILURES + 1))
  fi

done <<< "$CHANGED_PY_FILES"

# ─────────────────────────────────────────
# Step 3: Update knowledge graph
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "🔗 Step 3: Updating knowledge graph..." | tee -a "$LOG_FILE"

GRAPH_CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
  --repo '$REPO_NAME' \
  --ref '$PR_SHA' \
  --mode graph \
  --update-only \
  --output '$DOCS_DIR'"

if run_with_retry "$GRAPH_CMD" "Updating knowledge graph"; then
  GRAPH_STATUS="✅ Updated"
else
  GRAPH_STATUS="❌ Failed"
fi

# ─────────────────────────────────────────
# Step 4: Post summary comment on the PR
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "💬 Step 4: Posting summary comment on PR #$PR_NUMBER..." | tee -a "$LOG_FILE"

TOTAL_FILES=$(echo "$CHANGED_PY_FILES" | grep -c '\.py' || echo 0)

COMMENT="## 🧠 Auto-Doc & Knowledge Graph Update

**Triggered by**: PR #${PR_NUMBER} — ${ACTION}

| Metric | Value |
|---|---|
| 🐍 Python files scanned | ${TOTAL_FILES} |
| 📄 Docs generated | ${DOC_SUCCESS} |
| ❌ Failures | ${DOC_FAILURES} |
| 🔗 Knowledge graph | ${GRAPH_STATUS} |

### Changed Files Documented
$(echo "$CHANGED_PY_FILES" | while read -r f; do echo "- \`$f\` → \`docs/$(echo "$f" | tr '/' '_' | sed 's/\.py$/.md/')\`"; done)

> 📊 View the full knowledge graph: [\`docs/knowledge-graph.md\`](docs/knowledge-graph.md)
>
> *Generated by [auto-doc-kg-plugin](https://github.com/your-org/auto-doc-kg-plugin) v1.0.0*"

POST_COMMENT_CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
  --task post-pr-comment \
  --repo '$REPO_NAME' \
  --pr '$PR_NUMBER' \
  --body '$COMMENT'"

run_with_retry "$POST_COMMENT_CMD" "Posting PR comment" || echo "⚠️  Could not post PR comment — continuing."

# ─────────────────────────────────────────
# Step 5: Summary
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"
echo "📊 Auto-Doc PR Run Summary" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"
echo "  PR:              #$PR_NUMBER ($ACTION)" | tee -a "$LOG_FILE"
echo "  Files processed: $TOTAL_FILES" | tee -a "$LOG_FILE"
echo "  Docs generated:  $DOC_SUCCESS" | tee -a "$LOG_FILE"
echo "  Doc failures:    $DOC_FAILURES" | tee -a "$LOG_FILE"
echo "  Graph update:    $GRAPH_STATUS" | tee -a "$LOG_FILE"
echo "  Log file:        $LOG_FILE" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"
echo "✅ Auto-doc PR hook complete." | tee -a "$LOG_FILE"

# ─────────────────────────────────────────
# Cleanup old logs (keep last 30 days)
# ─────────────────────────────────────────
find "$LOG_DIR" -name "pr_*.log" -mtime +30 -delete 2>/dev/null || true

exit 0
