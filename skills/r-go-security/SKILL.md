---
name: r-go-security
description: Security review of Go services with Postgres, Supabase or SQLite - authorization, injection, secrets, SSRF, path traversal, auth tokens, row-level security and denial of service. Use when asked for a security review or audit, before merging login, payment, upload or user-input code, or when checking Go code for vulnerabilities.
---

<!-- Modified by Devendra K Rane from getsentry/skills security-review (Apache-2.0): rewritten for Go, Postgres and SQLite. See ORIGIN.md. -->

# Go Security Review

Report only what you are confident an attacker can exploit. Review the files or diff the user gave; research the whole codebase to decide.

## Method

1. **Trace the input.** For each suspect line, find where the value comes from. Attacker-controlled: path values, query, headers, cookies, body, uploaded files and names, webhook payloads, rows other users wrote. Not attacker-controlled: config, environment variables, constants, values the server signed.
2. **Look for protection elsewhere:** middleware, validation in the handler, a database constraint or policy.
3. **Rate confidence.**
   - **High:** vulnerable pattern with confirmed attacker input. Report it.
   - **Medium:** vulnerable pattern, input source unclear. Report as "needs verification".
   - **Low:** theoretical or defense-in-depth. Do not report.

Do not flag test files, dead code, values from config, or code that is only reachable by already-trusted admins (note the requirement instead).

## What to check

**Authorization** (most real findings are here)
- Every handler that reads or changes a resource checks that the caller may access that specific row: `WHERE id = $1 AND owner_id = $2`, not `WHERE id = $1`.
- A new route is registered behind the auth middleware.
- Postgres row-level security does not protect a service connected as the table owner, `postgres` or Supabase's `service_role`. Check the query filters anyway.
- Supabase: the `service_role` key never reaches a client; tables exposed through the Data API have RLS enabled.
- Return 404, not 403, for resources the caller may not know exist.

**Injection**
- SQL: values as `$1` or `?` only. `fmt.Sprintf` or `+` into SQL with input is critical. Identifiers (sort column, table) come from an allow-list.
- Commands: `exec.Command(name, args...)` with input as separate arguments, never `sh -c` with input.
- Templates: `html/template`, never `text/template`, for HTML. `template.HTML(input)` disables escaping.

**Files and URLs**
- Paths from input: use `os.Root` (Go 1.24+) or `filepath.IsLocal` on the cleaned name; `filepath.Join` alone allows `../`.
- Uploads: `http.MaxBytesReader`, detect type from content, store under a generated name.
- SSRF: an outgoing URL from input needs a host allow-list, and a dialer `Control` that rejects private, loopback and link-local addresses after DNS resolution.
- Redirects to a URL from input only to relative paths or allowed hosts.

**Secrets and tokens**
- No secrets in code, logs, error responses or URLs. Compare tokens with `subtle.ConstantTimeCompare`.
- Random tokens from `crypto/rand` (`rand.Text()` in Go 1.24+), never `math/rand`.
- Passwords: `bcrypt` or `argon2id`, never a plain or fast hash.
- JWT: pin the algorithm, check `exp`, `iss` and `aud`, reject `none`.
- Cookies: `Secure`, `HttpOnly`, `SameSite=Lax` or `Strict`. State-changing requests with cookie auth need CSRF protection (`http.CrossOriginProtection`, Go 1.25+).

**Denial of service**
- `http.Server` sets `ReadHeaderTimeout`, `ReadTimeout`, `WriteTimeout` and `IdleTimeout`; the defaults have none.
- Request bodies limited with `http.MaxBytesReader`. List endpoints cap `limit`.
- Outgoing `http.Client` has a `Timeout`; never `http.DefaultClient` for calls to other services.

**Dependencies**
- Run `govulncheck ./...`. Report only vulnerabilities in code the service actually calls.

## Severity

| Severity | Examples |
| --- | --- |
| Critical | SQL or command injection, authentication bypass, secret in code |
| High | Missing ownership check on user data, SSRF to internal network, `service_role` key exposed |
| Medium | Path traversal with limited reach, CSRF on a state change, open redirect |
| Low | Missing timeouts, verbose errors |

## Report

```md
## Security review: <component>

Findings: N (critical, high, medium, low counts)

### [High] Missing ownership check in GET /orders/{id}
- Where: internal/order/handler.go:42
- Input: `id` path value from any logged-in user
- Impact: any user can read another user's orders
- Fix: add `AND user_id = $2` to the query in store.go:88
- Confidence: high

### Needs verification
- ...
```

If nothing is found at high confidence, say so and list what was checked.
