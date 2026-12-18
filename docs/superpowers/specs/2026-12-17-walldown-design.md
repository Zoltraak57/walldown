# walldown — design

Date: 2026-12-17
Status: awaiting approval

## Intent and why

The user wants a cleaner, self-owned rewrite of
[waldl](https://github.com/pystardust/waldl): search wallhaven.cc from the
terminal, preview thumbnails, pick several results, download the full images.
The original is a single `sh` script that shells out to `sxiv` (X11), `dmenu`,
`jq`, and `curl`, with defaults edited in the script body. The user's machine
is Wayland (though XWayland exists) and already has both `sxiv` and a modern
terminal stack (`fzf`, `chafa`, `kitty`, `foot`).

Constraints the user set: **100% shell (no Python or other runtime)**, name
the app **walldown**, cleaner rewrite. The user picked the terminal picker
(`fzf` + `chafa`) over `sxiv`.

## Goals

- One search-and-download workflow entirely inside the terminal, working on
  Wayland, X11, SSH, or a plain TTY.
- POSIX `sh` implementation, single executable script, readable structure.
- CLI flags and a config file (`~/.config/walldownrc`) so defaults are not
  edited in the script.
- Useful wallhaven search filters (sorting, resolution, ratio, colors,
  categories, purity, pages, API key).
- Multi-select via `fzf`, live image preview via `chafa`, parallel thumbnail
  fetch and parallel downloads, skip already-downloaded files, clean temp
  cleanup on exit/interrupt.
- Clear, actionable errors: missing dependencies, invalid options, API
  failures (including NSFW-without-API-key hint), no results.
- Automated tests that do not hit the network, plus one live smoke test.

## Non-goals

- No Python, Node, Go, compiled binary, or TUI library (no curses).
- No GUI window; no sxiv picker in v1 (could be added later).
- No wallhaven login flow, favorites/collections, uploads, or setting the
  desktop wallpaper.
- No Windows support effort (POSIX target: Linux, ideally BSD/macOS shells).
- No persistent metadata database or download history.

## Anti-goals (failure even if it works)

- A script that is just waldl with renamed variables — the structure must be
  cleanly decomposed, and options/config must be real.
- Hanging on error or leaving temp files behind.
- Leaking the API key in output, process listings, or error messages.

## Approaches considered

1. **POSIX sh + sxiv** (waldl's model, cleaned up). Closest to original,
   already-installed deps. Rejected by the user: needs X/XWayland and a
   separate window.
2. **POSIX sh + fzf/chafa terminal picker** — chosen. All in the terminal;
   `fzf` already provides multi-select, fuzzy filtering, key bindings and a
   preview pane, so the shell script stays small. Preview needs `chafa`
   (optional; degrades gracefully).
3. **bash + fzf, richer features** (arrays, more complex TUI). Rejected:
   bash-only reduces portability; arrays are not needed for this design.

## Design

### Files

- `walldown` — POSIX sh executable (the whole tool).
- `Makefile` — `install` (default `PREFIX=/usr/local`, `BINDIR=$(PREFIX)/bin`),
  `uninstall`, `test`.
- `README.md` — usage, options, config, examples, dependencies, differences
  from waldl.
- `tests/run.sh` (plus fixtures/stubs) — offline test suite.
- `LICENSE` — GNU General Public License v3.0 (user chose after initial MIT).

### Configuration and precedence

Lowest to highest: built-in defaults → `$WALLDOWN_CONFIG` or
`${XDG_CONFIG_HOME:-$HOME/.config}/walldownrc` (sourced as shell) →
environment variables → CLI flags.

Config variables (and matching env names):

| Variable | Default | Meaning |
|---|---|---|
| `WALLDOWN_DIR` | `${XDG_DATA_HOME:-$HOME/.local/share}/walldown` | download dir |
| `WALLDOWN_PAGES` | `2` | pages to fetch, 24 results each |
| `WALLDOWN_SORTING` | `relevance` | `relevance`, `random`, `date_added`, `views`, `favorites`, `toplist` |
| `WALLDOWN_ORDER` | `desc` | `desc` or `asc` |
| `WALLDOWN_ATLEAST` | `1920x1080` | minimum resolution |
| `WALLDOWN_RESOLUTIONS` | empty | exact resolutions, e.g. `1920x1080,2560x1440` |
| `WALLDOWN_RATIOS` | empty | e.g. `16x9,16x10` |
| `WALLDOWN_COLORS` | empty | wallhaven color filter, e.g. `660000` |
| `WALLDOWN_CATEGORIES` | `111` | general/anime/people bits |
| `WALLDOWN_PURITY` | `100` | sfw/sketchy/nsfw bits |
| `WALLDOWN_API_KEY` | empty | wallhaven API key, sent as `apikey` query param |
| `WALLDOWN_THUMB_QUALITY` | `large` | `large`, `original`, or `small` |
| `WALLDOWN_CACHE_DIR` | `${XDG_CACHE_HOME:-$HOME/.cache}/walldown` | parent root for per-run temp dirs (ephemeral, cleaned on exit) |

CLI (manual parser, supports `--opt value` and `--opt=value` and short flags):

```
walldown [options] [query words...]
  -n, --pages N        -d, --dir DIR        -k, --api-key KEY
  -s, --sorting S      -o, --order O        -p, --purity BITS
  -c, --categories BITS
      --atleast RES    --resolutions LIST   --ratios LIST
      --colors HEX     --thumb-quality Q
      --config FILE    -h, --help           -V, --version
```

Query is remaining positional args joined by spaces. If empty, prompt with
`fzf --print-query` (empty input, prompt `search wallhaven: `); if that
yields nothing, exit 0. Fallback to `read` from `/dev/tty` if fzf prompt
somehow unavailable (builder's call on exact mechanism).

Validation before any network call: integer pages ≥ 1 and reasonable cap
(builder's call, e.g. ≤ 20), allowed sorting/order/thumb-quality, categories
and purity are 3 characters of `0`/`1`, atleast matches `WxH` digits, numeric
colour/length checks for lists. Invalid → message to stderr, exit 1.

### Search and parsing

For each page (sequential, to respect wallhaven rate limits), call:

```
curl -fsS -G https://wallhaven.cc/api/v1/search \
  -d q=... -d page=N -d categories=... -d purity=... \
  -d sorting=... -d order=... -d atleast=... [filters] [apikey=...]
```

`q` and `atleast` are passed with `--data-urlencode`. Empty optional filters
are omitted. The API key is **never put in curl's argv**: it is fed to curl on
stdin through `curl -K -` (config line `data-urlencode = "apikey=..."`, with
quotes/backslashes escaped), so it does not appear in `ps`/`/proc`. The
`-k/--api-key` CLI flag still exists for convenience but help/README warn
that it is visible in shell history and process args; config file or
environment are recommended. Never echo or log the key. On curl failure
(4xx/5xx) or JSON containing `.error`, print the API error and exit 1; a 403
or auth-related error includes a hint about NSFW purity needing an API key.

Parse each page with one `jq` invocation into TSV rows. If a page returns no
results or current page ≥ last_page, stop fetching further pages.

Run data kept in the run's temp cache dir: `results.tsv` with fields
`id`, `resolution`, `category`, `purity`, `human_size`, `thumb_basename`,
`path`. (Exact field order is builder's call; must be tab-separated and safe
for fzf preview placeholders.)

### Thumbnails and preview

- Download selected thumbnail size from `.thumbs[$quality]` into
  `<cachedir>/<id>.<ext>` in parallel (e.g. `curl -Z` or `xargs -P`), best
  effort: a missing thumbnail must not abort the session; preview shows a
  short "no preview" text instead.
- Thumbnails are **ephemeral**: the run's cache dir is created with
  `mktemp -d "$WALLDOWN_CACHE_DIR/run.XXXXXX"` (owner-only perms) and removed
  by the `trap` on EXIT/INT/TERM. `WALLDOWN_CACHE_DIR` is only the parent
  root for run dirs; nothing is reused across runs, so there are no
  staleness rules. Each run cleans only its own dir.
- `fzf` invocation: `--multi`, tab delimiter, display columns with
  `--with-nth` (id, resolution, size, category/purity), header line with
  result count and key hints, `--preview` running `chafa` on the cached
  thumb sized to `$FZF_PREVIEW_COLUMNS`×`$FZF_PREVIEW_LINES`, preview window
  on the right (~55–60%, border-left). No preview window if `chafa` absent.
  Default fzf keys: Tab/Shift-Tab toggle selection, Enter accept, Esc cancel
  (exit 0, nothing downloaded).

### Download

- Selected rows → ids; map ids to `path` via `results.tsv` (never construct
  URLs from ids).
- Filename = basename of `path`. Target dir created with `mkdir -p`.
- Parallel downloads (bounded, e.g. 4 at a time). Each file downloads to
  `<name>.part` then `mv`s to final name on success, so an interrupted
  download never leaves a truncated final file and a re-run resumes/retries
  cleanly. Existing non-empty target file → skip with a message.
- Report per-file outcome and final summary (downloaded / skipped / failed
  counts, target dir) to stderr; `notify-send` also used if available (best
  effort, silent failure). Non-zero exit only if every requested download
  failed or argument/dependency error; partial failures exit 0 with summary?
  (Builder's call; document the chosen contract in README.)

### Errors, deps, exit codes

- Dependency check at startup: `curl`, `jq`, `fzf` required; `chafa`
  optional. Missing required → message naming the package/command, exit 1.
- `-h/--help` prints usage to stdout, exit 0; `-V/--version` prints
  `walldown <version>`, exit 0.
- Usage / validation / network errors → stderr, exit 1. User cancel (Esc,
  empty query, fzf no selection) → exit 0 without downloads.
- `trap` cleanup is idempotent and safe under `set -u`; no `set -e` surprises
  in subshells (builder's call on strictness flags; POSIX `sh` compatible).

### Testing

- `make test` runs `tests/run.sh` with a stub `PATH` (fake `curl` returning
  fixtures, fake `fzf`/`chafa`/`notify-send`), no network needed. Cover:
  HTTP query-string construction for each flag/config/env precedence,
  validation failures, TSV parsing, empty results, API error handling,
  cancel path, skipping existing files, download `.part`→final rename,
  cleanup of run cache dir.
- Live smoke test (manual or opt-in `WALLDOWN_LIVE=1`) runs a real search
  and downloads one thumbnail/small selection verification.
- `shellcheck` clean if installed; verify script runs under `sh` (dash) and
  `bash --posix`.

## Left to the builder

- Short flag letters, internal function names, exact TSV column order, fzf
  preview colors/flags, notification wording, LICENSE choice.
- Exact exit-code split for partial download failures (must be documented).
- Whether to read config before/after flag parsing (precedence above is
  fixed; mechanism is builder's call).
