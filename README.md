# walldown

Search, preview, and download wallpapers from [wallhaven.cc](https://wallhaven.cc)
entirely inside your terminal.

walldown is a cleaner rewrite of [waldl](https://github.com/pystardust/waldl)
in a single POSIX `sh` script:

- Terminal picker (`fzf`) with live image preview (`chafa`) — no `sxiv`, no X11
  window, works on Wayland, over SSH, or from a TTY.
- Real CLI flags and a config file instead of editing defaults in the script.
- Search filters for sorting, order, minimum/exact resolution, ratio, color,
  categories, purity, and API key.
- Parallel thumbnail prefetch and parallel downloads with safe `.part` writes,
  skip of already-downloaded files, and automatic temp cleanup.
- The API key is passed to `curl` over stdin so it never shows up in `ps`.

## Dependencies

Required: `curl`, `jq`, `fzf`.

Optional: `chafa` (thumbnail preview pane; without it the picker still works),
`notify-send` (desktop notifications, best effort).

## Install

```sh
make install            # installs to /usr/local/bin/walldown
make uninstall
```

Use `PREFIX` and `DESTDIR` for other locations:

```sh
make install PREFIX="$HOME/.local"
make install PREFIX=/usr DESTDIR="$pkgdir"
```

## Usage

```sh
walldown nature
walldown -n 4 -s views --ratios 16x9 "cyberpunk city"
walldown --purity 110 -k "$WALLHAVEN_API_KEY" "sci-fi"
walldown                 # prompts "search wallhaven:" in the terminal
```

In the picker: type to filter, arrow keys move the highlight and update the
preview, `Tab` to select multiple results, `Enter` to download the selected
wallpapers, `Esc` to cancel. When `chafa` is installed, a preview pane on the
right renders the highlighted thumbnail. In kitty and Ghostty the image is
drawn with the terminal's native graphics protocol (sharp, full-color); in
other terminals it falls back to chafa's truecolor symbol rendering. Without
`chafa` the picker still works, just without the preview pane.

Previews are only shown while picking; the full-size images are downloaded
after you press `Enter`.

Wallpapers are saved to `$XDG_DATA_HOME/walldown` (usually
`~/.local/share/walldown`) by default.

### Options

```
-n, --pages N          number of result pages to fetch (default: 2, max: 20)
-d, --dir DIR          download directory (default: $XDG_DATA_HOME/walldown)
-k, --api-key KEY      wallhaven API key (prefer config or env; visible in process args)
-s, --sorting S        relevance|random|date_added|views|favorites|toplist
-o, --order O          desc|asc
-p, --purity BITS      purity bitmask, 3 chars of 0/1 (default: 100)
-c, --categories BITS  category bitmask, 3 chars of 0/1 (default: 111)
    --atleast RES      minimum resolution, WxH (default: 1920x1080)
    --resolutions LIST comma-separated exact resolutions (WxH,WxH,...)
    --ratios LIST      comma-separated aspect ratios (16x9,16x10,...)
    --colors HEX       wallhaven color filter (e.g. 660000)
    --thumb-quality Q  large|original|small (default: large)
    --config FILE      config file (default: ~/.config/walldownrc)
-h, --help             show help
-V, --version          show version
```

Purity/category bits follow wallhaven's order — categories: general, anime,
people; purity: sfw, sketchy, nsfw (e.g. `110` allows sketchy results, which
may require an API key).

## Configuration

walldown sources `$WALLDOWN_CONFIG` if set, otherwise
`${XDG_CONFIG_HOME:-$HOME/.config}/walldownrc`. Precedence from lowest to
highest: built-in defaults, config file, environment variables, CLI flags.

```sh
# ~/.config/walldownrc
WALLDOWN_DIR="$HOME/Pictures/wallhaven"
WALLDOWN_PAGES=3
WALLDOWN_SORTING=toplist
WALLDOWN_ORDER=desc
WALLDOWN_ATLEAST=1920x1080
WALLDOWN_RESOLUTIONS=""          # e.g. "1920x1080,2560x1440"
WALLDOWN_RATIOS="16x9"
WALLDOWN_COLORS=""
WALLDOWN_CATEGORIES="111"
WALLDOWN_PURITY="100"
WALLDOWN_API_KEY=""
WALLDOWN_THUMB_QUALITY="large"   # large | original | small
WALLDOWN_CACHE_DIR="$HOME/.cache/walldown"
```

Every variable can also be set in the environment or overridden by flags.
Prefer the config file or `WALLDOWN_API_KEY` for the API key: passing
`-k/--api-key` exposes it in shell history and process arguments.

## Exit codes

- `0` — success, user cancel (`Esc` or empty query), or no results.
- `1` — usage/validation/dependency/network error, or at least one selected
  download failed (partial failures still save the successful files).

## Tests

```sh
make test
```

The suite is offline: it runs walldown against stub `curl`, `fzf`, `chafa`,
and `notify-send` tools with JSON fixtures.
