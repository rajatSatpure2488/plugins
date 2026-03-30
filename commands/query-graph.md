---
name: auto-doc-query-graph
description: Ask a natural language question about your codebase using the knowledge graph. The agent reads docs/knowledge-graph.md and the parsed code structure to answer questions like "what calls login()?" or "what does auth.py import?".
usage: /auto-doc query-graph "<question>"
examples:
  - /auto-doc query-graph "what calls login()?"
  - /auto-doc query-graph "what does auth.py import?"
  - /auto-doc query-graph "which classes inherit from BaseModel?"
  - /auto-doc query-graph "show the full call chain of process_payment()"
  - /auto-doc query-graph "what is the blast radius if I delete db/query.py?"
allowed-tools: "*"
---

# Command: query-graph

Ask a natural language question about your Python codebase. The agent reads the `docs/knowledge-graph.md` and underlying parsed code data to answer questions about relationships, dependencies, and structure.

## Usage

```bash
/auto-doc query-graph "<question>"
```

> **Tip**: Run `/auto-doc build-graph` first to ensure the graph is up to date before querying.

## Parameters

### Required
- `"<question>"`: A natural language question about the codebase, in quotes.

### Optional
- `--format <type>`: `text` | `mermaid` | `json` (default: `text`)
- `--depth <n>`: For chain/path queries, maximum depth to traverse (default: `5`)
- `--include-tests`: Include test files in the search (default: excluded)

## Supported Question Types

### 1. Caller Queries — "Who calls X?"
```bash
/auto-doc query-graph "what calls login()?"
/auto-doc query-graph "what functions call db_query()?"
/auto-doc query-graph "who calls validate_user?"
```

### 2. Dependency Queries — "What does X import/use?"
```bash
/auto-doc query-graph "what does auth.py import?"
/auto-doc query-graph "what external libraries does the project use?"
/auto-doc query-graph "what does the db module depend on?"
```

### 3. Inheritance Queries — "Who inherits from X?"
```bash
/auto-doc query-graph "which classes inherit from BaseModel?"
/auto-doc query-graph "what is the class hierarchy for User?"
```

### 4. Impact Queries — "What breaks if I change X?"
```bash
/auto-doc query-graph "what is the blast radius if I delete db/query.py?"
/auto-doc query-graph "what would be affected if I rename login()?"
/auto-doc query-graph "which files depend on utils/hash.py?"
```

### 5. Path Queries — "How does X connect to Y?"
```bash
/auto-doc query-graph "show the full call chain of process_payment()"
/auto-doc query-graph "how does app.py connect to the database?"
/auto-doc query-graph "is there a path from api/routes.py to db/query.py?"
```

## Example Outputs

### Caller Query
```
Q: "what calls login()?"

A: The function `login()` in `auth/login.py` is called by:

  Direct callers (depth 1):
  ├── handle_request()     → app.py (line 42)
  └── test_valid_login()   → tests/test_auth.py (line 15)

  Indirect callers (depth 2):
  └── main()               → app.py (line 10) → handle_request() → login()
```

### Impact Query
```
Q: "what is the blast radius if I delete db/query.py?"

A: ⚠️ Deleting `db/query.py` would affect 5 files:

  Direct dependents (import db.query):
  ├── auth/login.py
  ├── auth/token.py
  └── api/users.py

  Indirect dependents:
  ├── app.py (via auth/login.py)
  └── middleware/auth_check.py (via auth/token.py)

  Recommendation: Before deleting, update all 5 files listed above.
```

### Mermaid Format Output
```bash
/auto-doc query-graph "what does auth.py import?" --format mermaid
```
```mermaid
graph LR
    auth["auth/login.py"]
    db["db/query.py"]
    utils_hash["utils/hash.py"]
    hashlib["hashlib (stdlib)"]

    auth -->|imports| db
    auth -->|imports| utils_hash
    auth -->|imports| hashlib
```

### JSON Format Output
```bash
/auto-doc query-graph "what calls login()?" --format json
```
```json
{
  "question": "what calls login()?",
  "target": "login",
  "targetFile": "auth/login.py",
  "directCallers": [
    { "function": "handle_request", "file": "app.py", "line": 42 },
    { "function": "test_valid_login", "file": "tests/test_auth.py", "line": 15 }
  ],
  "indirectCallers": [
    { "chain": ["main()", "handle_request()", "login()"], "file": "app.py" }
  ]
}
```

## Related Resources

- [Doc Generator Agent](../agents/doc-generator-agent.md)
- [Graph Builder Skill](../skills/graph-builder.md)
- [Build Graph Command](./build-graph.md)
- [Graph Schema](../docs/graph-schema.md)

## Troubleshooting

### "Graph not found" error
- Run `/auto-doc build-graph` first to generate `docs/knowledge-graph.md`

### "No results found"
- Check the spelling of the function/file name
- Use `--include-tests` if the caller is a test file
- The function may not be tracked — re-run `/auto-doc build-graph . --rebuild`

### "Answer seems incomplete"
- Try increasing depth: `--depth 10`
- Re-run `build-graph` to ensure graph is up to date with latest code

---

**Version**: 1.0.0
**Command Type**: Query / Read-only
**Last Updated**: 2026-03-27
