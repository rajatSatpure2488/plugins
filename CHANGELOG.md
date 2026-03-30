# Changelog

All notable changes to the **Auto Documentation & Knowledge Graph Plugin** are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Version numbers follow [Semantic Versioning](https://semver.org/).

---

## [1.0.0] — 2026-03-27

### Added
- **Plugin Identity** (`.claude-plugin/plugin.json`)
  - Plugin registration with Claude Code
  - Activates on: `git:post-commit`, `github:pull_request.opened`, `github:pull_request.synchronize`, `/auto-doc` commands
  - MCP servers: `filesystem-server`, `github-server` (optional)

- **Doc Generator Agent** (`agents/doc-generator-agent.md`)
  - Main AI agent for reading Python code and producing documentation
  - Orchestrates: code-parser → doc-writer → graph-builder workflow
  - Supports `--mode docs`, `--mode graph`, `--mode both`
  - Incremental update support via `--update-only`

- **Commands** (`commands/`)
  - `/auto-doc generate-docs <path>` — Document Python files into `/docs`
  - `/auto-doc build-graph [path]` — Build Mermaid knowledge graph
  - `/auto-doc query-graph "<question>"` — Natural language graph queries

- **Skills** (`skills/`)
  - `code-parser` — Extracts functions, classes, imports from `.py` files (static analysis only)
  - `doc-writer` — Converts parsed JSON into structured Markdown documentation
  - `graph-builder` — Builds and incrementally updates Mermaid knowledge graphs

- **MCP Servers** (`mcp/`)
  - `filesystem-server.json` — Read `.py` files, write to `/docs`
  - `github-server.json` — Optional: push docs as GitHub PR

- **Git Hook** (`hooks/on-commit.sh`)
  - `post-commit` hook that auto-detects changed `.py` files
  - Runs `generate-docs` for changed files
  - Runs `build-graph` incrementally
  - Retry logic (3 attempts per operation)
  - Log rotation (30 day retention)

- **Reference Documentation** (`docs/`)
  - `doc-templates.md` — Templates and writing style guide for generated docs
  - `graph-schema.md` — Mermaid node/edge rules, state file format
  - `setup-guide.md` — Step-by-step installation guide

### Scope (v1.0)
- **Language**: Python 3.8+ only
- **Graph Format**: Mermaid `graph LR` diagrams in Markdown
- **Output**: `/docs` folder inside the project repo
- **Trigger**: Git post-commit hook + manual `/auto-doc` commands
- **Integrations**: Filesystem (local) + GitHub (optional)

---

## [Unreleased] — Upcoming

### Planned for v1.1
- [ ] JavaScript / TypeScript language support
- [ ] Confluence / Notion push integration
- [ ] Interactive HTML graph viewer (D3.js or Vis.js)
- [ ] Docstring quality scoring (grades A–F)
- [ ] Slack notification on large doc updates

### Planned for v1.2
- [ ] Java / Go / C# support
- [ ] Custom documentation templates (user-defined)
- [ ] Multi-repo graph (combine graphs from multiple repos)
- [ ] Semantic search over documentation

---

**Maintainer**: AI Engineering Team
**License**: MIT
