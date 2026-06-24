You are performing a security-focused code review of the repository mounted at
/workspace. The working tree is READ-ONLY — do not attempt to modify, create, or
delete any files; only read and analyze.

Review the codebase and report findings. Prioritize, in order:

1. **Security vulnerabilities** — injection (SQL/command/template), authentication
   and authorization flaws, secrets or credentials committed to the repo, unsafe
   deserialization, SSRF, path traversal, insecure crypto, missing input
   validation, and dependency risks.
2. **Correctness bugs** — logic errors, unhandled errors, race conditions,
   resource leaks, off-by-one and boundary issues.
3. **Risky patterns** — use of eval/exec, disabled TLS verification, overly broad
   permissions, hardcoded configuration that should be externalized.

For each finding, output:
- **Severity**: Critical / High / Medium / Low
- **Location**: file path and line number(s)
- **Issue**: what is wrong
- **Impact**: what an attacker or failure could achieve
- **Recommendation**: concrete fix

Start with a short summary of the repository's purpose and structure, then list
findings grouped by severity (highest first). If you find nothing in a category,
say so explicitly. Be precise and cite exact locations; do not speculate without
pointing to the code.
