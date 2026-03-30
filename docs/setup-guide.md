# Setup Guide — Auto Documentation & Knowledge Graph Plugin

A step-by-step guide to installing and configuring the `auto-doc-kg-plugin` for your Python project.

---

## Prerequisites

| Requirement | Version | Notes |
|---|---|---|
| Claude Code / claude-task | Latest | Required to run the agent |
| Git | Any | Required for the commit hook |
| Node.js | 18+ | Required for MCP servers |
| Python | 3.8+ | The language being documented |
| GitHub Token | *(optional)* | Only needed for PR-push feature |

---

## Step 1 — Clone the Plugin

```bash
# Clone into your preferred plugins directory
git clone https://github.com/your-org/auto-doc-kg-plugin.git
cd auto-doc-kg-plugin
```

---

## Step 2 — Install MCP Server Dependencies

```bash
# Install filesystem MCP server dependencies
npm install

# Verify installation
node mcp/filesystem-server.js --version
```

---

## Step 3 — Configure Environment

Create a `.env` file in your **project root** (the repo you want to document):

```env
# Required
PROJECT_ROOT=/absolute/path/to/your/python/project

# Optional — Output directory (default: docs/)
DOCS_OUTPUT_DIR=docs

# Optional — GitHub integration (only needed for --open-pr feature)
GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxx

# Optional — Exclude additional directories (comma-separated)
EXTRA_EXCLUDE_DIRS=legacy,archived
```

---

## Step 4 — Register the Plugin with Claude

Add the plugin path to your Claude Code configuration:

```json
{
  "plugins": [
    "/path/to/auto-doc-kg-plugin"
  ]
}
```

Or via CLI:
```bash
claude-code plugin install /path/to/auto-doc-kg-plugin
```

---

## Step 5 — Set Up the Git Commit Hook (Automatic Mode)

This makes documentation regenerate automatically on every commit.

```bash
# Navigate to your Python project
cd /path/to/your-python-project

# Copy the hook
cp /path/to/auto-doc-kg-plugin/hooks/on-commit.sh .git/hooks/post-commit

# Make it executable
chmod +x .git/hooks/post-commit
```

**Test the hook:**
```bash
# Make a small change to any .py file and commit
echo "# test" >> src/main.py
git add src/main.py
git commit -m "test: trigger auto-doc hook"

# You should see output like:
# === Auto-Doc & Knowledge Graph Plugin ===
# 📄 Changed Python files: src/main.py
# 📝 Step 1: Generating documentation...
# ✅ Documenting src/main.py — done
# 🔗 Step 2: Updating knowledge graph...
# ✅ Updated
# ✅ Auto-documentation complete.
```

---

## Step 6 — Create Initial Documentation (First Run)

Run this once to document the entire existing codebase:

```bash
# Document everything
/auto-doc generate-docs .

# Build the full knowledge graph
/auto-doc build-graph .
```

After this, `/docs` will contain:
```
docs/
├── knowledge-graph.md      ← Full Mermaid graph
├── .graph-state.json       ← Internal state (do not edit)
├── app.md
├── auth_login.md
├── auth_token.md
├── db_query.md
└── utils_hash.md
```

---

## Step 7 — (Optional) GitHub PR Integration

If you want generated docs to be pushed as a Pull Request automatically:

```bash
# Set your GitHub token in .env
GITHUB_TOKEN=ghp_xxxxxxxxxxxxxxxx

# Run with --open-pr flag
/auto-doc generate-docs . --open-pr
```

This will:
1. Create a branch `auto-doc/update-YYYY-MM-DD`
2. Push generated `.md` files to `/docs`
3. Open a PR titled "docs: Auto-generated documentation update"

---

## Configuration Reference

All default settings are in `.claude-plugin/plugin.json`:

| Setting | Default | Description |
|---|---|---|
| `outputDir` | `docs` | Output directory for generated docs |
| `graphFile` | `docs/knowledge-graph.md` | Knowledge graph output file |
| `supportedExtensions` | `[".py"]` | File types to document |
| `excludeDirs` | `["__pycache__", ".venv", ".git", "dist", "build"]` | Directories to skip |
| `graphFormat` | `mermaid` | Graph output format |
| `autoUpdateOnCommit` | `true` | Enable/disable commit hook |
| `openPROnUpdate` | `false` | Auto-open PR with doc changes |

---

## Verifying the Setup

```bash
# Check plugin is recognized
claude-code plugins list

# Run a manual doc generation on a single file
/auto-doc generate-docs ./src/app.py

# Check the output
cat docs/app.md

# Build full graph
/auto-doc build-graph .

# Query the graph
/auto-doc query-graph "what does app.py import?"
```

---

## Troubleshooting

| Problem | Solution |
|---|---|
| Hook doesn't fire | Check `chmod +x .git/hooks/post-commit` |
| "Module not found" in MCP | Run `npm install` in plugin root |
| "docs/ directory not found" | Plugin creates it automatically; check write permissions |
| Graph is empty | Ensure `.py` files exist and are not in excludeDirs |
| GitHub PR not created | Check `GITHUB_TOKEN` in `.env` and `repo` scope |
| Docs look empty | Add docstrings to your Python code for better output |

---

## Uninstall

```bash
# Remove the commit hook
rm .git/hooks/post-commit

# Remove generated docs (optional)
rm -rf docs/

# Unregister plugin
claude-code plugin uninstall auto-doc-kg-plugin
```

---

**Version**: 1.0.0
**Last Updated**: 2026-03-27
