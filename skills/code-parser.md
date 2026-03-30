# SKILL: Code Parser

**Domain**: Python source code analysis
**Purpose**: Read `.py` files and extract a structured JSON representation of all modules, imports, functions, and classes — so the agent can generate documentation and build the knowledge graph.

---

## Overview

The code parser is the **foundation** of this plugin. It reads raw Python code and outputs a clean, structured JSON that other skills (doc-writer, graph-builder) can consume. It uses **static analysis only** — it never runs the code.

What it extracts:
1. Module-level metadata (file path, module docstring)
2. All import statements
3. All functions — name, parameters, type hints, return type, docstring
4. All classes — name, parents, methods, class docstring
5. Module-level constants

---

## Parsing Rules

### Rule 1 — File Discovery
```
Given a path input:
- If it's a .py file → parse that file only
- If it's a directory → find all .py files recursively
- Skip directories listed in plugin.json "excludeDirs": __pycache__, .venv, .git, dist, build
- Skip files starting with . (hidden files)
- Sort files alphabetically before processing
```

### Rule 2 — Module Name Derivation
```
Derive the module name from the file path:
  src/auth/login.py  →  auth.login
  utils/hash.py      →  utils.hash
  app.py             →  app

Replace path separators ( / or \ ) with dots.
Remove the .py extension.
```

### Rule 3 — Import Extraction
```
Detect ALL import patterns:

Pattern A — Standard import:
  import os
  import os, sys
  → { "type": "import", "module": "os" }

Pattern B — From import:
  from os import path
  from os.path import join, exists
  → { "type": "from_import", "module": "os.path", "names": ["join", "exists"] }

Pattern C — Aliased import:
  import numpy as np
  from datetime import datetime as dt
  → { "type": "import", "module": "numpy", "alias": "np" }

Classify each import as:
  "stdlib"    → Python standard library (os, sys, json, hashlib, etc.)
  "internal"  → Relative import or same-project module (starts with . or matches project src)
  "external"  → Third-party library (anything else)
```

### Rule 4 — Function Extraction
```
Detect all function definitions:
  def login(username: str, password: str) -> User:

Extract:
  name:        "login"
  parameters:  [{ "name": "username", "type": "str" }, { "name": "password", "type": "str" }]
  return_type: "User"
  docstring:   First string literal after the def line (if present)
  decorators:  List of decorators (e.g. @staticmethod, @property, @app.route("/login"))
  is_async:    true if defined with "async def"
  line_number: Line where def appears
  scope:       "module" (top-level) or "class" (inside a class)

If no docstring exists → set docstring to null (the doc-writer will auto-generate)
```

### Rule 5 — Class Extraction
```
Detect all class definitions:
  class User(BaseModel):
  class AdminUser(User, Serializable):

Extract:
  name:         "User"
  parents:      ["BaseModel"]
  docstring:    First string literal after the class line (if present)
  methods:      List of functions inside this class (use Rule 4)
  class_vars:   Any variable assigned at class level (not inside methods)
  line_number:  Line where class appears
  decorators:   e.g. @dataclass
```

### Rule 6 — Constant Extraction
```
Detect module-level UPPERCASE variables:
  MAX_RETRIES = 3
  DEFAULT_TIMEOUT = 30
  API_BASE_URL = "https://api.example.com"

Extract:
  name:  "MAX_RETRIES"
  value: "3"
  type:  "int" (inferred from value)
```

---

## Output JSON Structure

```json
{
  "filePath": "src/auth/login.py",
  "moduleName": "auth.login",
  "docstring": "Handles user authentication and session management.",
  "imports": [
    { "type": "stdlib",   "module": "hashlib",         "names": [], "alias": null },
    { "type": "internal", "module": "db.query",        "names": ["get_user"], "alias": null },
    { "type": "internal", "module": "utils.hash",      "names": ["verify_password"], "alias": null },
    { "type": "external", "module": "pydantic",        "names": ["BaseModel"], "alias": null }
  ],
  "functions": [
    {
      "name": "login",
      "isAsync": false,
      "parameters": [
        { "name": "username", "type": "str", "default": null },
        { "name": "password", "type": "str", "default": null }
      ],
      "returnType": "User",
      "docstring": "Authenticate a user with the given credentials.",
      "decorators": [],
      "lineNumber": 12,
      "scope": "module"
    },
    {
      "name": "logout",
      "isAsync": false,
      "parameters": [
        { "name": "session_id", "type": "str", "default": null }
      ],
      "returnType": "bool",
      "docstring": null,
      "decorators": [],
      "lineNumber": 28,
      "scope": "module"
    }
  ],
  "classes": [
    {
      "name": "AuthError",
      "parents": ["Exception"],
      "docstring": "Raised when authentication fails.",
      "decorators": [],
      "lineNumber": 6,
      "methods": [
        {
          "name": "__init__",
          "parameters": [{ "name": "message", "type": "str", "default": null }],
          "returnType": "None",
          "docstring": null,
          "scope": "class"
        }
      ],
      "classVars": []
    }
  ],
  "constants": [
    { "name": "MAX_LOGIN_ATTEMPTS", "value": "5", "type": "int" }
  ]
}
```

---

## Edge Cases

| Situation | How to Handle |
|---|---|
| Empty `.py` file | Return empty JSON with just `filePath` and `moduleName` |
| File with syntax error | Log a warning, skip the file, continue with others |
| Function with no type hints | Set all types to `null` — do not guess |
| Nested functions (def inside def) | Extract only top-level functions; mark nested ones as part of the parent function body |
| `*args` and `**kwargs` | Include as parameters with `type: "*args"` and `type: "**kwargs"` |
| Multi-line imports | Join all lines and parse as one import statement |
| `__all__` defined | Include it as a module-level constant |

---

## Implementation Checklist

- [ ] Find all `.py` files in given path (respecting excludeDirs)
- [ ] For each file: derive module name from file path
- [ ] Extract module-level docstring
- [ ] Extract all import statements (standard, from, aliased)
- [ ] Classify each import as stdlib / internal / external
- [ ] Extract all top-level function definitions
- [ ] Extract all class definitions with their methods
- [ ] Extract module-level constants (UPPERCASE vars)
- [ ] Handle edge cases (syntax errors, empty files, nesting)
- [ ] Return structured JSON array (one object per file)

---

## See Also
- [Doc Writer Skill](./doc-writer.md)
- [Graph Builder Skill](./graph-builder.md)
- [Doc Generator Agent](../agents/doc-generator-agent.md)

---

**Last Updated**: 2026-03-27
**Maintainer**: Auto-Doc KG Plugin Team
