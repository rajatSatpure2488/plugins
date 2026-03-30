---
name: auto-doc-generate-docs
description: Scan a Python file or folder and automatically generate Markdown documentation for every module, function, and class. Output is written to the /docs folder.
usage: /auto-doc generate-docs <path> [options]
examples:
  - /auto-doc generate-docs ./src
  - /auto-doc generate-docs ./src/auth/login.py
  - /auto-doc generate-docs . --update-only
  - /auto-doc generate-docs ./src --output ./wiki
  - /auto-doc generate-docs . --format markdown
allowed-tools: "*"
---

# Command: generate-docs

Scan a Python file or folder and automatically generate Markdown documentation. Outputs one `.md` file per Python module into the `/docs` directory.

## Usage

```bash
/auto-doc generate-docs <path> [options]
```

## Parameters

### Required
- `path`: File path (e.g. `./src/auth/login.py`) or folder path (e.g. `./src`). Use `.` for the entire project root.

### Optional
- `--update-only`: Only process `.py` files that changed since the last documentation run. Faster for large codebases.
- `--output <dir>`: Override the default output directory (default: `docs/`)
- `--exclude <dirs>`: Comma-separated list of directories to skip, in addition to defaults (`__pycache__`, `.venv`, `.git`, etc.)
- `--no-graph`: Skip knowledge graph update after generating docs (docs only)
- `--open-pr`: After writing docs, open a GitHub Pull Request with the changes (requires GitHub MCP server)

## Examples

### Document Entire Project
```bash
/auto-doc generate-docs .
```

### Document a Single File
```bash
/auto-doc generate-docs ./src/auth/login.py
```

### Incremental Update (Only Changed Files)
```bash
/auto-doc generate-docs . --update-only
```

### Custom Output Directory
```bash
/auto-doc generate-docs ./src --output ./wiki/api-docs
```

### Document and Open PR Automatically
```bash
/auto-doc generate-docs . --open-pr
```

## What Gets Generated

For each `.py` file found, one Markdown file is created in `/docs`:

```
Input:  src/auth/login.py
Output: docs/auth_login.md

Input:  src/utils/hash.py
Output: docs/utils_hash.md
```

### Example Output File (`docs/auth_login.md`)
```markdown
# auth.login

**File**: `src/auth/login.py`
**Last Updated**: 2026-03-27

## Overview
Handles user authentication. Validates credentials against the database
and returns an authenticated User object or raises AuthError.

## Functions

### `login(username: str, password: str) -> User`
Authenticates a user with the given credentials.

| Parameter | Type | Description |
|---|---|---|
| `username` | `str` | The user's email or username |
| `password` | `str` | Plain-text password (hashed internally) |

**Returns**: `User` — Authenticated user object

**Raises**: `AuthError` — If credentials are invalid

**Called by**:
- `app.py` → `handle_request()`
- `tests/test_auth.py` → `test_valid_login()`

---

### `logout(session_id: str) -> bool`
...

## Classes

### `AuthError(Exception)`
...

## Dependencies
| Module | Import |
|---|---|
| `hashlib` | `import hashlib` |
| `db.query` | `from db.query import get_user` |
| `utils.hash` | `from utils.hash import verify_password` |
```

## Output Summary

After the command runs, a summary is printed:

```
✅ auto-doc generate-docs complete

📁 Path scanned:    ./src (recursive)
📄 Files found:     24 Python files
✅ Docs written:    24 → /docs/
⏭️  Skipped:        0
🔗 Graph updated:   docs/knowledge-graph.md

Files documented:
  ✓ docs/auth_login.md
  ✓ docs/auth_token.md
  ✓ docs/db_query.md
  ... (21 more)
```

## Exit Codes

- `0`: Success — All docs generated
- `1`: Error — Check path or file permissions
- `2`: No Python files found in the given path
- `3`: Partial success — Some files failed (see output for details)

## Configuration

Defaults come from `.claude-plugin/plugin.json`:
- Output directory: `docs/`
- Excluded dirs: `__pycache__`, `.venv`, `.git`, `dist`, `build`
- Graph update: enabled

Override via command options.

## Related Resources

- [Doc Generator Agent](../agents/doc-generator-agent.md)
- [Code Parser Skill](../skills/code-parser.md)
- [Doc Writer Skill](../skills/doc-writer.md)
- [Graph Builder Skill](../skills/graph-builder.md)
- [Doc Templates](../docs/doc-templates.md)
- [Build Graph Command](./build-graph.md)

## Troubleshooting

### "No Python files found"
- Check that the path is correct
- Ensure `.py` files exist and are not inside excluded directories

### "Permission denied writing to /docs"
- Make sure the `docs/` folder exists or is creatable
- Check write permissions on the project directory

### "Docs look empty / missing sections"
- The source file may lack docstrings — the agent will auto-generate best-effort descriptions, but docstrings always improve output quality

---

**Version**: 1.0.0
**Command Type**: Analysis + Write
**Last Updated**: 2026-03-27
