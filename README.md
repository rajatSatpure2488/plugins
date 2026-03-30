# 🧠 Auto Documentation & Knowledge Graph Plugin

A Claude plugin that **automatically reads your Python codebase**, writes developer-friendly Markdown documentation, and builds a **visual Mermaid knowledge graph** showing how everything connects.

> Stop writing docs manually. Stop wondering "what calls this function?". Let the plugin handle it.

---

## 🌟 What It Does

| Feature | Description |
|---|---|
| 📝 **Auto Documentation** | One Markdown doc per Python module — functions, classes, parameters, examples |
| 🔗 **Knowledge Graph** | Mermaid diagram showing imports, inheritance, and dependencies |
| 🔍 **Graph Queries** | Ask in plain English: "What calls `login()`?" "What does `auth.py` import?" |
| ⚡ **Auto-Triggers** | Runs automatically on every git commit — docs always stay up to date |
| 🔄 **Incremental Updates** | Only re-documents files that actually changed |

---

## 🚀 Quick Start

```bash
# 1. Install
git clone https://github.com/your-org/auto-doc-kg-plugin.git
cd auto-doc-kg-plugin && npm install

# 2. Register with Claude Code
claude-code plugin install /path/to/auto-doc-kg-plugin

# 3. Document your entire project (first run)
/auto-doc generate-docs .

# 4. Build the knowledge graph
/auto-doc build-graph .

# 5. Ask questions about your code
/auto-doc query-graph "what calls login()?"
```

→ See [Setup Guide](docs/setup-guide.md) for full installation steps.

---

## 📁 Repository Structure

```
auto-doc-kg-plugin/
├── .claude-plugin/
│   └── plugin.json              # Plugin identity & capabilities
├── agents/
│   └── doc-generator-agent.md  # Main AI agent — parses code, writes docs, builds graph
├── commands/
│   ├── generate-docs.md        # /auto-doc generate-docs <path>
│   ├── build-graph.md          # /auto-doc build-graph <path>
│   └── query-graph.md          # /auto-doc query-graph "<question>"
├── skills/
│   ├── code-parser.md          # Extracts functions, classes, imports from .py files
│   ├── doc-writer.md           # Converts parsed data into Markdown docs
│   └── graph-builder.md        # Builds Mermaid knowledge graphs
├── mcp/
│   ├── filesystem-server.json  # MCP: read .py files, write /docs
│   └── github-server.json      # MCP: push docs as GitHub PR (optional)
├── hooks/
│   ├── on-commit.sh            # Auto-runs on git commit (post-commit hook)
│   └── on-pr-open.sh           # Auto-runs on PR opened / updated (GitHub webhook)
├── docs/
│   ├── doc-templates.md        # Templates for generated documentation
│   ├── graph-schema.md         # Knowledge graph structure & Mermaid rules
│   └── setup-guide.md          # Full installation instructions
├── CHANGELOG.md
└── README.md
```

---

## 💬 Commands

### `/auto-doc generate-docs <path>`
Scan Python files and generate documentation.

```bash
/auto-doc generate-docs .                  # Entire project
/auto-doc generate-docs ./src/auth/        # Just one folder
/auto-doc generate-docs ./src/login.py     # Just one file
/auto-doc generate-docs . --update-only   # Only changed files
```

### `/auto-doc build-graph [path]`
Build or update the Mermaid knowledge graph.

```bash
/auto-doc build-graph                       # Full project graph
/auto-doc build-graph . --focus auth.py     # Focus on one module
/auto-doc build-graph . --rebuild           # Full rebuild from scratch
```

### `/auto-doc query-graph "<question>"`
Ask natural language questions about your codebase.

```bash
/auto-doc query-graph "what calls login()?"
/auto-doc query-graph "what does auth.py import?"
/auto-doc query-graph "which classes inherit from BaseModel?"
/auto-doc query-graph "what breaks if I delete db/query.py?"
```

---

## 📊 Example Output

### Generated Documentation (`docs/auth_login.md`)
```markdown
# auth.login

**File**: `src/auth/login.py`
**Last Updated**: 2026-03-27

## Overview
Handles user authentication. Validates credentials and returns an authenticated User object.

## Functions

### `login(username: str, password: str) -> User`
Authenticates a user using the provided username and password.

| Parameter | Type | Default | Description |
|---|---|---|---|
| `username` | `str` | required | User email or username |
| `password` | `str` | required | Plain-text password |

**Called by**: `handle_request()` in `app.py` · `test_login()` in `tests/test_auth.py`
```

### Knowledge Graph (`docs/knowledge-graph.md`)
```mermaid
graph LR
    app["📄 app.py"]
    auth_login["🔐 auth/login.py"]
    db_query["🗄️ db/query.py"]
    utils_hash["🔧 utils/hash.py"]
    pkg_pydantic["📦 pydantic"]

    app -->|imports| auth_login
    auth_login -->|imports| db_query
    auth_login -->|imports| utils_hash
    auth_login -->|uses pkg| pkg_pydantic
```

---

## 🔄 How It Works

```
Developer commits Python code
        ↓
[on-commit.sh fires automatically]
        ↓
[doc-generator-agent reads changed .py files]
        ↓
  [code-parser skill]        [graph-builder skill]
  Extracts functions,        Adds/updates nodes &
  classes, imports           edges in the graph
        ↓                           ↓
  [doc-writer skill]         [docs/knowledge-graph.md]
  Writes docs/<module>.md          updated
        ↓
All docs in /docs are now up to date ✅
```

---

## ⚙️ Configuration

Edit `.claude-plugin/plugin.json` to customize:

```json
{
  "settings": {
    "outputDir": "docs",
    "excludeDirs": ["__pycache__", ".venv", ".git"],
    "autoUpdateOnCommit": true,
    "openPROnUpdate": false
  }
}
```

---

## 🔐 Security & Privacy

- **No code execution** — Pure static analysis. Your code is never run.
- **Local only by default** — No data sent anywhere. GitHub integration is opt-in.
- **Read-only on source** — The agent can only write to the `/docs` folder, never to `.py` files.

---

## 📚 Documentation

- [Setup Guide](docs/setup-guide.md) — Installation & configuration
- [Doc Templates](docs/doc-templates.md) — How documentation is structured
- [Graph Schema](docs/graph-schema.md) — Knowledge graph node & edge rules

---

## 🛣️ Roadmap

### v1.0 (Current)
- [x] Python documentation generation
- [x] Mermaid knowledge graphs
- [x] Git commit hook
- [x] Natural language graph queries

### v1.1 (Planned)
- [ ] JavaScript / TypeScript support
- [ ] Confluence / Notion push
- [ ] Interactive HTML graph viewer
- [ ] Docstring quality scoring

---

## 🤝 Contributing

1. Fork and create a feature branch
2. Follow the skill/command/agent patterns in the existing files
3. Update docs and test with a sample Python project
4. Submit PR

---

## 📄 License

MIT License

---

**Built with ❤️ to keep Python docs always up to date.**
