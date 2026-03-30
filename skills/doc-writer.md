# SKILL: Doc Writer

**Domain**: Technical documentation generation
**Purpose**: Take the structured JSON output from the `code-parser` skill and produce clean, consistent, developer-friendly Markdown documentation files — one per Python module.

---

## Overview

The doc writer transforms raw parsed code data into readable documentation. It:
1. Reads the parsed JSON from `code-parser`
2. Selects the correct template from `docs/doc-templates.md`
3. Fills in the template with real data
4. Auto-generates descriptions for undocumented functions/classes
5. Writes the output to `docs/<module-name>.md`

---

## Documentation Rules

### Rule 1 — Output File Naming
```
Input module name:   auth.login
Output file:         docs/auth_login.md

Input module name:   utils.hash
Output file:         docs/utils_hash.md

Input module name:   app
Output file:         docs/app.md

Conversion: replace dots with underscores, lowercase, append .md
Output directory:    Always write to the configured outputDir (default: docs/)
```

### Rule 2 — Use Docstring If Available
```
If a function/class has a docstring → use it as the primary description.
If no docstring exists → auto-generate a one-sentence description based on:
  - The function name (login → "Authenticates a user")
  - The parameters (username: str, password: str → "...using provided username and password")
  - The return type (→ User → "...and returns a User object")
  - Any decorators (@app.route → "HTTP route handler")

Always mark auto-generated descriptions with a small note:
  > 📝 *Auto-generated description — add a docstring to improve this.*
```

### Rule 3 — Parameter Table Format
```
For each function, write parameters as a markdown table:

| Parameter | Type | Default | Description |
|---|---|---|---|
| `username` | `str` | required | *(from docstring or auto-generated)* |
| `password` | `str` | required | *(from docstring or auto-generated)* |
| `remember_me` | `bool` | `False` | *(from docstring or auto-generated)* |

- If type is null → show as `Any`
- If default is null → show as `required`
- If default is a value → show the value in backticks
```

### Rule 4 — "Called By" Section
```
The agent cross-references the knowledge graph to determine what calls each function.
If the graph is available → add a "Called by" row under each function.
If graph is not yet built → omit "Called by" (it will be added after build-graph runs).

Format:
**Called by**:
- `handle_request()` in `app.py` (line 42)
- `test_login()` in `tests/test_auth.py` (line 15)
```

### Rule 5 — Dependency Section
```
At the bottom of every doc file, include a Dependencies table:

## Dependencies

| Module | Import | Type |
|---|---|---|
| `hashlib` | `import hashlib` | stdlib |
| `db.query` | `from db.query import get_user` | internal |
| `pydantic` | `from pydantic import BaseModel` | external |

- stdlib: part of Python standard library
- internal: from this same project
- external: third-party package (needs pip install)
```

### Rule 6 — Usage Example
```
Add a ## Usage Examples section with a code block.
If the module docstring contains an example → use it.
If no example → generate a minimal one showing the most important function:

```python
from auth.login import login, AuthError

try:
    user = login(username="alice@example.com", password="secret")
    print(f"Logged in as {user.name}")
except AuthError as e:
    print(f"Login failed: {e}")
```
```

### Rule 7 — Update Behaviour
```
If docs/<module>.md already exists:
  - Overwrite it completely with the freshly generated version
  - Add a line at the top: "Last Updated: <datetime>"
  - Do NOT preserve manual edits (full auto-regeneration strategy)

Rationale: Manual edits to auto-generated files quickly go stale. 
Developers should add docstrings to the source code instead.
```

---

## Full Document Template

```markdown
# {module_name}

**File**: `{file_path}`
**Last Updated**: {datetime}
**Module Docstring**: {module_docstring | "No module docstring found."}

---

## Overview

{module_docstring or auto-generated overview}

---

## Functions

{for each function:}
### `{name}({parameters}) -> {return_type}`

{docstring or auto-generated description}

> 📝 *Auto-generated description — add a docstring to improve this.* (only if auto-generated)

**Parameters**:

| Parameter | Type | Default | Description |
|---|---|---|---|
{parameter rows}

**Returns**: `{return_type}` — {return description}

**Raises**: {exception list if detectable}

**Called by**:
{list of callers from graph, or "(Build graph to see callers)"}

---

{end for}

## Classes

{for each class:}
### `{class_name}({parent_classes})`

{class docstring or auto-generated}

#### Methods

{for each method — use same format as functions above}

---

{end for}

## Constants

| Name | Value | Type |
|---|---|---|
{constant rows}

---

## Dependencies

| Module | Import | Type |
|---|---|---|
{dependency rows}

---

## Usage Examples

```python
{usage example}
```

---

*Generated by [auto-doc-kg-plugin](https://github.com/your-org/auto-doc-kg-plugin) v1.0.0*
```

---

## Writing Rules Summary

| Rule | Directive |
|---|---|
| No docstring | Auto-generate + add 📝 note |
| No type hint | Show as `Any` |
| No return type | Show as `None` |
| No default | Show as `required` |
| Existing doc file | Overwrite completely |
| Empty module | Write minimal doc with just Overview and Dependencies |
| Private functions (starts with `_`) | Include but mark as ⚠️ *Internal / Private* |
| Dunder methods (`__init__`, `__str__`) | Include only `__init__` and `__repr__` by default |

---

## Implementation Checklist

- [ ] Read code-parser JSON output for the target file
- [ ] Derive output filename from module name
- [ ] Write module header (name, file path, date)
- [ ] Write Overview section (use docstring or auto-generate)
- [ ] For each function: write signature, params table, returns, called-by
- [ ] For each class: write class header, parent classes, methods
- [ ] Write Constants table (if any)
- [ ] Write Dependencies table (from imports)
- [ ] Write Usage Examples section
- [ ] Save file to docs/ directory via filesystem MCP

---

## See Also
- [Code Parser Skill](./code-parser.md)
- [Graph Builder Skill](./graph-builder.md)
- [Doc Templates Reference](../docs/doc-templates.md)
- [Doc Generator Agent](../agents/doc-generator-agent.md)

---

**Last Updated**: 2026-03-27
**Maintainer**: Auto-Doc KG Plugin Team
