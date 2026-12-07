# Secret scanning

`scripts/scan-secrets.sh` checks files for API keys, tokens, private keys, and database URLs. It is a local script. Nothing under `.github/workflows/` calls it. `.gitleaks.toml` is an allowlist stub and does not define token rules. A green CI run does not mean this scan ran.

## Usage

From the repository root:

```bash
# Scan the files you name. This is the reliable local invocation.
scripts/scan-secrets.sh path/to/file

# Scan every tracked file (git ls-files), after the exclude list below.
scripts/scan-secrets.sh --all
```

With no arguments the script is meant to scan staged changes (`git diff --cached`, added, copied, and modified). On a clean index it exits 1 and prints nothing. `set -euo pipefail` is on, and `grep -Ev` exits 1 when the staged list is empty, so the script aborts inside file collection. That happens before the "no files to scan" message. A silent exit 1 has no `COMMIT BLOCKED` line. A finished scan prints either `Clean: no secrets detected.` or `COMMIT BLOCKED`.

The header comment suggests this pre-commit symlink:

```bash
ln -s ../../carina/scripts/scan-secrets.sh .git/hooks/pre-commit
```

From `.git/hooks/`, the script is `../../scripts/scan-secrets.sh`. The repository does not install the hook.

## How to read the result

Exit 0 and the Clean line mean the files that were actually scanned had no match.

`COMMIT BLOCKED: N potential secret(s) found across M pattern group(s).` uses M as the process exit code. M counts pattern groups, not files. One `.npmrc` line can count as two groups.

`--all` on the current tree exits non-zero. Hits are in tests, red-team fixtures, and docs or compose files that contain database URL examples. Read the path before treating a hit as a newly committed credential. The npm patterns below are not in that current `--all` result.

## npm publish tokens

These two patterns were added after a tracked `.npmrc.publish` file was committed with a registry token.

| Label | Matches | Boundary |
| --- | --- | --- |
| npm access token | `npm_` plus ASCII letters or digits | 30 characters after the prefix. 29 characters, or a hyphen in the body, does not match this label. |
| .npmrc-style auth token assignment | `_authToken=` plus letters, digits, `_`, or `-` | 20 characters after `=`. 19 characters, a value that starts with `"`, or `${NPM_TOKEN}` does not match. |

A registry line whose value starts with `npm_` and is long enough trips both labels, so the exit code is 2.

`scripts/publish-carina-agent.sh` writes the registry line only when `NPM_TOKEN` is set. The file it writes is `internal/servers/core.carinaai.uk/.npmrc.publish`. That directory is not in this repository. The kernel checkout is `02-backends/core.carinaai.uk`. The redirect fails when `internal/servers/core.carinaai.uk` is missing. The script source interpolates `NPM_TOKEN`. Scanning the script itself is clean.

`.gitignore` ignores `**/.npmrc.publish` anywhere in the tree, and `/.npmrc` at the repository root. Nested `.npmrc` files are outside that root rule. `02-backends/core.carinaai.uk/.npmrc` is tracked and only sets pnpm `onlyBuiltDependencies`. Keep registry tokens out of nested `.npmrc` files.

## What staged mode and `--all` skip

Both modes drop paths under `node_modules`, `dist`, `build`, `coverage`, `.git`, `.next`, `.turbo`, `vendor`, and `.pnpm`. They also drop `pnpm-lock.yaml`, `package-lock.json`, `composer.lock`, `yarn.lock`, `*.min.js`, `*.map`, `*.lock`, and `.env.example`, `.env.sample`, `.env.template`.

Those excludes apply to the generated file list. A path you pass on the command line is scanned even when it would have been excluded.

`--all` uses `git ls-files`, so ignored and untracked files are skipped. A gitignored `.env` stays invisible unless you pass its path. Real `.env` files are not in the exclude regex. A force-added `.env` is scanned in staged mode.

Default mode does not look at unstaged or untracked files.

## Other patterns

The `PATTERNS` array in `scripts/scan-secrets.sh` is the source of truth for minimum lengths. It also flags:

- OpenAI-style `sk-` keys of 32 or more letters or digits, Anthropic `sk-ant-` keys, OpenAI project keys, and xAI keys
- Stripe live, test, and restricted keys, and Stripe webhook signing secrets
- Google API keys and Google OAuth access tokens
- GitHub tokens (`ghp_`, `github_pat_`, `gho_`), Slack tokens, and AWS access key IDs
- Postgres, MongoDB, and Redis URLs that include a user and a password
- PEM private key blocks and Resend keys

The database URL rules match the usual user-password-host form, including placeholders in compose files and getting-started docs. That is why `--all` reports those groups on this tree.
