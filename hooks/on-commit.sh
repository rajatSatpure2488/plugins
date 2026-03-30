#!/bin/bash

# Auto-Doc & Knowledge Graph Plugin — Git Post-Commit Hook
#
# Triggered automatically after every git commit.
# Detects which .py files changed and re-generates their documentation
# and updates the knowledge graph.
#
# Setup Instructions:
#   cp hooks/on-commit.sh .git/hooks/post-commit
#   chmod +x .git/hooks/post-commit
#
# Or use a hook manager like husky / lefthook.

set -e

# ─────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────
CLAUDE_TASK_EXECUTABLE="${CLAUDE_TASK_EXECUTABLE:-npx claude-task}"
LOG_DIR="${LOG_DIR:-.logs/auto-doc}"
DOCS_DIR="${DOCS_DIR:-docs}"
PROJECT_ROOT="$(git rev-parse --show-toplevel)"
MAX_RETRIES=3
RETRY_DELAY=3

# ─────────────────────────────────────────
# Setup
# ─────────────────────────────────────────
mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/commit_$(date +%Y%m%d_%H%M%S).log"

{
  echo "=== Auto-Doc & Knowledge Graph Plugin ==="
  echo "Trigger:   post-commit hook"
  echo "Timestamp: $(date)"
  echo "Commit:    $(git rev-parse --short HEAD)"
  echo "Message:   $(git log -1 --pretty=%s)"
  echo ""
} | tee "$LOG_FILE"

# ─────────────────────────────────────────
# Detect changed Python files
# ─────────────────────────────────────────
CHANGED_PY_FILES=$(git diff-tree --no-commit-id -r --name-only HEAD \
  | grep '\.py$' \
  | grep -v '__pycache__' \
  | grep -v '\.venv' \
  | grep -v 'build/' \
  | grep -v 'dist/' \
  || true)

DELETED_PY_FILES=$(git diff-tree --no-commit-id -r --name-only --diff-filter=D HEAD \
  | grep '\.py$' || true)

if [[ -z "$CHANGED_PY_FILES" && -z "$DELETED_PY_FILES" ]]; then
  echo "✅ No Python files changed in this commit. Skipping auto-doc." | tee -a "$LOG_FILE"
  exit 0
fi

echo "📄 Changed Python files:" | tee -a "$LOG_FILE"
echo "$CHANGED_PY_FILES" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

# ─────────────────────────────────────────
# Helper: Run a claude-task command with retries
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
# Step 1: Generate docs for each changed file
# ─────────────────────────────────────────
echo "📝 Step 1: Generating documentation for changed files..." | tee -a "$LOG_FILE"

DOC_FAILURES=0
while IFS= read -r py_file; do
  [[ -z "$py_file" ]] && continue

  FILE_PATH="$PROJECT_ROOT/$py_file"

  if [[ ! -f "$FILE_PATH" ]]; then
    echo "  ⏭️  Skipping deleted file: $py_file" | tee -a "$LOG_FILE"
    continue
  fi

  CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
    --path '$FILE_PATH' \
    --mode docs \
    --output '$PROJECT_ROOT/$DOCS_DIR'"

  if ! run_with_retry "$CMD" "Documenting $py_file"; then
    DOC_FAILURES=$((DOC_FAILURES + 1))
  fi

done <<< "$CHANGED_PY_FILES"

# ─────────────────────────────────────────
# Step 2: Rebuild knowledge graph (incremental)
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "🔗 Step 2: Updating knowledge graph..." | tee -a "$LOG_FILE"

GRAPH_CMD="$CLAUDE_TASK_EXECUTABLE agents/doc-generator-agent.md \
  --path '$PROJECT_ROOT' \
  --mode graph \
  --update-only \
  --output '$PROJECT_ROOT/$DOCS_DIR'"

if run_with_retry "$GRAPH_CMD" "Updating knowledge graph"; then
  GRAPH_STATUS="✅ Updated"
else
  GRAPH_STATUS="❌ Failed"
fi

# ─────────────────────────────────────────
# Step 3: Summary
# ─────────────────────────────────────────
echo "" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"
echo "📊 Auto-Doc Run Summary" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"

TOTAL_FILES=$(echo "$CHANGED_PY_FILES" | grep -c '\.py' || echo 0)
echo "  Files processed: $TOTAL_FILES" | tee -a "$LOG_FILE"
echo "  Doc failures:    $DOC_FAILURES" | tee -a "$LOG_FILE"
echo "  Graph update:    $GRAPH_STATUS" | tee -a "$LOG_FILE"
echo "  Docs output:     $PROJECT_ROOT/$DOCS_DIR/" | tee -a "$LOG_FILE"
echo "  Log file:        $LOG_FILE" | tee -a "$LOG_FILE"
echo "─────────────────────────────────────────" | tee -a "$LOG_FILE"

if [[ $DOC_FAILURES -gt 0 ]]; then
  echo "⚠️  Some documentation failed. Check $LOG_FILE for details."
  exit 0  # Don't block the commit — just warn
fi

echo "✅ Auto-documentation complete." | tee -a "$LOG_FILE"

# ─────────────────────────────────────────
# Step 4: Cleanup old logs (keep last 30 days)
# ─────────────────────────────────────────
find "$LOG_DIR" -name "commit_*.log" -mtime +30 -delete 2>/dev/null || true

exit 0
