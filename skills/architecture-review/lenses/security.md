# Lens: security (OWASP MASVS and ASVS)

Finds where the **structure** lets a security failure happen: untrusted input reaching the core unchecked, one security decision spread over many call sites, sensitive data with no owner. It is an architecture lens, not an audit: it does not run CVE scanners or pen tests (name the project's own when it has them), and a line-level bug it meets is a side finding, not a candidate.

## Secrets are never copied

Probes print `file:line`, never the matched text. Never copy a secret's value into the scratchpad, the report, the map, a prompt or the reply: record its location and its kind ("API key", "private key"). A secret that reached git history stays exposed after deletion: its fix is **rotate first, then remove**, and the finding says so.

## Signals

Each signal names the standard group it comes from: [MASVS v2](https://mas.owasp.org/MASVS/) for mobile apps, [ASVS 5.0](https://owasp.org/www-project-application-security-verification-standard/) chapters for the rest. Cite them by name, never by number alone.

| Signal | MASVS | ASVS 5.0 |
|---|---|---|
| **Trust boundary crossed unchecked**: input from outside the app's control (deep link, URL scheme, intent extra, IPC, WebView bridge, push payload, request body, file import, scraped page) reaches rules or storage without passing one validating adapter | PLATFORM, CODE | Encoding and Sanitization; Validation and Business Logic; File Handling |
| **Security policy spread**: the same authentication, authorization or session check encoded at N call sites; one missed site is the bypass (knowledge duplication, see [change.md](change.md)) | AUTH | Authentication; Session Management; Authorization |
| **Secret in the tree**: keys, tokens, passwords or key material in source, config or committed files | STORAGE, CRYPTO | Configuration; Cryptography |
| **Sensitive data without an owner**: tokens or personal data written to plain preferences, logs, backups or caches by several modules, with no single store that decides how | STORAGE, PRIVACY | Data Protection; Security Logging and Error Handling |
| **Transport without one policy**: cleartext endpoints, per-call TLS exceptions, network clients built in several places so no policy (pinning, timeouts, headers) can hold | NETWORK | Secure Communication |
| **Crypto outside a module that owns it**: broken primitives (MD5, SHA-1, DES, ECB), hand-rolled schemes, or crypto API calls spread over features | CRYPTO | Cryptography |
| **Unpinned supply chain**: a dependency manifest without its lockfile, dependencies taken from branches or unversioned URLs | CODE | Secure Coding and Architecture |

The profile's *Lens hooks* name the stack's entry points, stores and flags.

## Probes

```bash
# Secret-shaped literals and key material: file:line only, never the value
grep -rniE '(api[_-]?key|secret|token|passw(or)?d|private[_-]?key)([_-][A-Za-z0-9]+)*["'\'']?[[:space:]]*[:=][[:space:]]*["'\''][^"'\'' ]{12,}' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | cut -d: -f1-2
git ls-files | grep -vE "$SKIP" | grep -iE '(^|/)(\.env(\.[a-z]+)?|[^/]*\.(pem|p12|p8|jks|keystore))$' | grep -viE '\.env\.(example|sample|template)$'
git grep -lE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----' | grep -vE "$SKIP"
# Cleartext endpoints (local hosts and XML namespaces dropped)
grep -rnE 'http://[A-Za-z0-9]' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE 'http://(localhost|127\.0\.0\.1|10\.0\.2\.2|0\.0\.0\.0|schemas\.|www\.w3\.org|ns\.adobe\.com)' | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
# Sensitive values near a log call
grep -rniE '(print|println|NSLog|os_log|logger\.|Log\.[dviwe]|console\.log|log\.(debug|info|warn|error))\(.*(token|password|secret|authorization|cookie)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
# Spread of auth checks: files per check (one owner is the goal)
grep -rloiE '\b(isAuthenticated|isLoggedIn|isSignedIn|hasPermission|requireAuth|authorize|canAccess)\b' "${INC[@]}" . | grep -vE "$SKIP" | wc -l
# Weak primitives and query strings built by concatenation
grep -rnE '\bMD5\b|SHA-?1\b|\bDES\b|/ECB/|Insecure\.(MD5|SHA1)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rniE '"(select|insert|update|delete) [^"]*"[[:space:]]*\+|(rawQuery|execSQL|executeQuery)\([^)]*\+' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
# Lockfiles present (compare with the manifests the detect step found)
git ls-files | grep -E '(^|/)(Package\.resolved|Podfile\.lock|gradle\.lockfile|libs\.versions\.toml|package-lock\.json|yarn\.lock|pnpm-lock\.yaml|poetry\.lock|uv\.lock|Cargo\.lock|go\.sum|Gemfile\.lock|pubspec\.lock)$' | grep -vE "$SKIP"
```

Hits are leads: read every one before it becomes a finding. A test fixture, a placeholder, a public client id or a storage key's name (`"cost.promptTokens"`) is not a secret; say why it was dropped. The other probes drop comment lines; the secret probe does not, because a secret in a comment is still a secret.

## Severity

A finding is `high` when it exposes a secret, sends credentials or personal data in cleartext, lets untrusted input reach storage, a query or a WebView bridge unchecked, or lets a caller skip an authorization check. Everything else is `friction`. A `high` finding with no structural cause (a committed key, one cleartext flag) is a **side finding** for the report's `urgent` section; it never waits for a refactor.

## Scale caveat

No threat-model ceremony for a small app. Raise a candidate only where sensitive data or untrusted input actually crosses a boundary in this app, and size the fix to the tier: one validating adapter at the entry point, not a security layer. An offline app with no accounts and no secrets may yield no candidate; the report says the lens ran and why it found nothing.

## Candidate shape

"Put every crossing of boundary B behind one validating adapter; the core receives only validated types." "Concentrate policy P (authorization, secret access, crypto, the network client) in one module; the N call sites ask it." Name the fitness function: a **symbol confinement** rule (the keychain, keystore, crypto or HTTP client API only under the owning module) or a **ratchet** over today's call sites (see [FITNESS.md](../FITNESS.md)).
