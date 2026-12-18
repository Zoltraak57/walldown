# walldown

[English](#english) | [Bahasa Indonesia](#bahasa-indonesia)

**walldown** is a terminal-first wallpaper search and download tool for
[Wallhaven](https://wallhaven.cc). It is a clean rewrite of
[waldl](https://github.com/pystardust/waldl), built as a single POSIX `sh`
script.

<p align="center">
<a href="https://github.com/Zoltraak57"><img src="https://img.shields.io/badge/Maintainer-Zoltraak57-blue.svg" alt="Maintainer"></a>
<a href="https://github.com/Zoltraak57/walldown"><img src="https://img.shields.io/badge/Code-POSIX%20sh-blue.svg" alt="Code"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License GPLv3"></a>
</p>

<https://github.com/user-attachments/assets/51a167ae-2ead-426b-b6f7-0e6315a2e67d>

---

## English

Search, preview, and download wallpapers without leaving the terminal.

### Features

- Terminal picker powered by `fzf`.
- Thumbnail previews powered by `chafa`.
- Sharp, full-color previews in kitty and Ghostty; truecolor symbols elsewhere.
- Multi-select and parallel downloads with safe `.part` writes.
- Existing files are skipped automatically.
- Config file, environment variables, and CLI options.
- The API key is sent to `curl` over stdin, so it never appears in `ps`.

### Requirements

| Tool | Needed for |
| --- | --- |
| `curl` | Wallhaven API and image downloads |
| `jq` | Parsing JSON responses |
| `fzf` | Interactive result picker |
| `chafa` | Thumbnail preview pane (optional) |
| `notify-send` | Desktop notifications (optional) |

### Installation

One-line install (no sudo, installs to `~/.local/bin/walldown`):

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | sh
```

Install to another directory or prefix:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | WALLDOWN_INSTALL_DIR="$HOME/bin" sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | PREFIX="$HOME/.local" sh
```

`install.sh` also supports `BINDIR` and `DESTDIR`, and prints a `PATH` hint if
the install directory is not on your `PATH` yet.

Or clone the repository and use `make`:

```sh
git clone https://github.com/Zoltraak57/walldown.git
cd walldown
make install                    # /usr/local/bin/walldown
```

Install for the current user or into a package staging directory:

```sh
make install PREFIX="$HOME/.local"
make install PREFIX=/usr DESTDIR="$pkgdir"
```

Remove the installed executable:

```sh
make uninstall
```

### Quick start

```sh
walldown nature
walldown -n 4 -s views "cyberpunk city"
walldown --atleast 2560x1440 --ratios 16x9 mountains
walldown --purity 110 "sci-fi"       # SFW + sketchy
walldown                              # prompts "Search Wallhaven:"
```

NSFW results require an API key; see [API key](#api-key).

In the picker:

| Key | Action |
| --- | --- |
| Type | Filter results |
| `Up` / `Down` | Move the highlight and update the preview |
| `Tab` | Select or deselect an item |
| `Enter` | Download the selected wallpapers |
| `Esc` | Cancel |

Previews are shown only in the picker. Full-resolution images are downloaded
after you press `Enter`.

### Download location

Wallpapers are saved to `$XDG_DATA_HOME/walldown`:

```text
$XDG_DATA_HOME/walldown
```

If `XDG_DATA_HOME` is not set, the default is:

```text
~/.local/share/walldown
```

Use `--dir` or `WALLDOWN_DIR` to choose another location. Files are named
`wallhaven-<id>.<ext>`.

### Command-line options

```text
-n, --pages N          result pages to fetch (default: 2, max: 20)
-d, --dir DIR          download directory
-k, --api-key KEY      Wallhaven API key (prefer config or env)
-s, --sorting S        relevance|random|date_added|views|favorites|toplist
-o, --order O          desc|asc (default: desc)
-p, --purity BITS      purity bitmask: sfw/sketchy/nsfw (default: 100)
-c, --categories BITS  category bitmask: general/anime/people (default: 111)
    --atleast RES      minimum resolution (default: 1920x1080)
    --resolutions LIST exact resolutions, comma-separated
    --ratios LIST      aspect ratios, comma-separated
    --colors HEX       color filters, comma-separated (e.g. 660000)
    --thumb-quality Q  large|original|small (default: large)
    --config FILE      config file (default: ~/.config/walldownrc)
-h, --help             show help
-V, --version          show version
```

Category and purity values are three-character bitmasks in Wallhaven order:

| Setting | Order |
| --- | --- |
| Categories | `general, anime, people` |
| Purity | `sfw, sketchy, nsfw` |

For example, `--categories 101` enables general and people but disables anime,
and `--purity 110` enables SFW and sketchy content. NSFW content requires a
valid API key.

Queries are ordinary arguments. Use `--` if a query starts with `-`:

```sh
walldown -- "-wallpaper"
```

### Configuration

walldown reads `$WALLDOWN_CONFIG` if set, otherwise
`${XDG_CONFIG_HOME:-$HOME/.config}/walldownrc`.

Configuration precedence, lowest to highest:

1. Built-in defaults
2. Config file
3. Environment variables
4. Command-line flags

Example `~/.config/walldownrc`:

```sh
WALLDOWN_DIR="$HOME/Pictures/wallhaven"
WALLDOWN_PAGES=3
WALLDOWN_SORTING=toplist
WALLDOWN_ORDER=desc
WALLDOWN_ATLEAST=1920x1080
WALLDOWN_RESOLUTIONS=""           # e.g. 1920x1080,2560x1440
WALLDOWN_RATIOS="16x9"
WALLDOWN_COLORS=""
WALLDOWN_CATEGORIES="111"
WALLDOWN_PURITY="100"
WALLDOWN_API_KEY=""
WALLDOWN_THUMB_QUALITY="large"    # large | original | small
WALLDOWN_CACHE_DIR="$HOME/.cache/walldown"
```

For example, environment values override the config file, and CLI flags
override both:

```sh
export WALLDOWN_SORTING=views
walldown -s toplist nature        # final sorting: toplist
```

The config file is sourced as shell, so it can use variable expansions. Keep it
writable only by you.

### API key

For API use, prefer `WALLDOWN_API_KEY` or the config file:

```sh
export WALLDOWN_API_KEY="your-api-key"
walldown "nature"
```

The key is sent to `curl` through stdin. It is not added to the `curl` argument
list and does not appear in `ps`.

`-k/--api-key` is supported, but the key may then appear in shell history and
process arguments.

### Downloads

- Thumbnails are prefetched into a temporary run directory and removed on exit.
- Selected wallpapers download in parallel, four at a time.
- Each file is written to `<name>.part` and renamed only after a successful,
  non-empty download.
- Existing non-empty files are skipped; zero-byte files are downloaded again.
- A failed download removes its `.part` file and makes walldown exit `1`.
- Successful files from the same run are kept even if another file fails.

### Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Success, cancelled picker, empty search, or no results |
| `1` | Invalid options, missing dependencies, network/API error, or download failure |

Partial download failures exit with code `1`, but successfully downloaded files
are still preserved.

### Testing

```sh
make test
```

The suite is offline. It uses stub `curl`, `fzf`, `chafa`, and `notify-send`
tools with local JSON fixtures, so no network or Wallhaven key is needed.

### License

This project is licensed under the [GNU General Public License v3.0](LICENSE).

---

## Bahasa Indonesia

Cari, pratinjau, dan unduh wallpaper tanpa meninggalkan terminal.

### Fitur

- Pemilih hasil interaktif berbasis `fzf`.
- Pratinjau thumbnail berbasis `chafa`.
- Pratinjau tajam dan full-color di kitty dan Ghostty; mode simbol truecolor di
  terminal lain.
- Pemilihan banyak hasil dan unduhan paralel dengan penulisan `.part` yang aman.
- File yang sudah ada dilewati otomatis.
- Konfigurasi lewat file, variabel lingkungan, dan opsi CLI.
- API key dikirim ke `curl` lewat stdin, jadi tidak muncul di `ps`.

### Kebutuhan

| Alat | Fungsi |
| --- | --- |
| `curl` | API Wallhaven dan unduhan gambar |
| `jq` | Mengolah respons JSON |
| `fzf` | Pemilih hasil interaktif |
| `chafa` | Panel pratinjau thumbnail (opsional) |
| `notify-send` | Notifikasi desktop (opsional) |

### Pemasangan

Pemasangan sekali jalan (tanpa sudo, dipasang ke `~/.local/bin/walldown`):

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | sh
```

Pasang ke direktori atau prefix lain:

```sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | WALLDOWN_INSTALL_DIR="$HOME/bin" sh
curl -fsSL https://raw.githubusercontent.com/Zoltraak57/walldown/main/install.sh | PREFIX="$HOME/.local" sh
```

`install.sh` juga mendukung `BINDIR` dan `DESTDIR`, dan menampilkan petunjuk
`PATH` jika direktori pemasangan belum ada di `PATH`.

Atau clone repositori lalu gunakan `make`:

```sh
git clone https://github.com/Zoltraak57/walldown.git
cd walldown
make install                    # /usr/local/bin/walldown
```

Pasang untuk pengguna saat ini atau ke direktori staging untuk paket:

```sh
make install PREFIX="$HOME/.local"
make install PREFIX=/usr DESTDIR="$pkgdir"
```

Hapus executable yang sudah dipasang:

```sh
make uninstall
```

### Mulai cepat

```sh
walldown nature
walldown -n 4 -s views "cyberpunk city"
walldown --atleast 2560x1440 --ratios 16x9 mountains
walldown --purity 110 "sci-fi"       # SFW + sketchy
walldown                              # menampilkan "Search Wallhaven:"
```

Konten NSFW memerlukan API key; lihat [API key](#api-key-1).

Di pemilih:

| Tombol | Aksi |
| --- | --- |
| Ketik | Memfilter hasil |
| `Up` / `Down` | Memindahkan sorotan dan memperbarui pratinjau |
| `Tab` | Memilih atau membatalkan pilihan |
| `Enter` | Mengunduh wallpaper yang dipilih |
| `Esc` | Membatalkan |

Pratinjau hanya ditampilkan saat memilih. Gambar resolusi penuh baru diunduh
setelah menekan `Enter`.

### Lokasi unduhan

Wallpaper disimpan ke `$XDG_DATA_HOME/walldown`:

```text
$XDG_DATA_HOME/walldown
```

Jika `XDG_DATA_HOME` tidak disetel, lokasi bawaannya adalah:

```text
~/.local/share/walldown
```

Gunakan `--dir` atau `WALLDOWN_DIR` untuk memilih lokasi lain. Nama file
mengikuti pola `wallhaven-<id>.<ext>`.

### Opsi baris perintah

```text
-n, --pages N          jumlah halaman hasil (bawaan: 2, maksimum: 20)
-d, --dir DIR          direktori unduhan
-k, --api-key KEY      API key Wallhaven (utamakan config atau env)
-s, --sorting S        relevance|random|date_added|views|favorites|toplist
-o, --order O          desc|asc (bawaan: desc)
-p, --purity BITS      bitmask purity: sfw/sketchy/nsfw (bawaan: 100)
-c, --categories BITS  bitmask kategori: general/anime/people (bawaan: 111)
    --atleast RES      resolusi minimum (bawaan: 1920x1080)
    --resolutions LIST resolusi tepat, dipisahkan koma
    --ratios LIST      rasio aspek, dipisahkan koma
    --colors HEX       filter warna, dipisahkan koma (contoh: 660000)
    --thumb-quality Q  large|original|small (bawaan: large)
    --config FILE      file konfigurasi (bawaan: ~/.config/walldownrc)
-h, --help             menampilkan bantuan
-V, --version          menampilkan versi
```

Nilai kategori dan purity adalah bitmask tiga karakter sesuai urutan Wallhaven:

| Pengaturan | Urutan |
| --- | --- |
| Categories | `general, anime, people` |
| Purity | `sfw, sketchy, nsfw` |

Contoh: `--categories 101` mengaktifkan general dan people tetapi menonaktifkan
anime, sedangkan `--purity 110` mengaktifkan konten SFW dan sketchy. Konten
NSFW memerlukan API key yang valid.

Query adalah argumen biasa. Gunakan `--` jika query diawali tanda `-`:

```sh
walldown -- "-wallpaper"
```

### Konfigurasi

walldown membaca `$WALLDOWN_CONFIG` jika disetel, atau
`${XDG_CONFIG_HOME:-$HOME/.config}/walldownrc`.

Urutan prioritas konfigurasi, dari terendah ke tertinggi:

1. Nilai bawaan
2. File konfigurasi
3. Variabel lingkungan
4. Opsi baris perintah

Contoh `~/.config/walldownrc`:

```sh
WALLDOWN_DIR="$HOME/Pictures/wallhaven"
WALLDOWN_PAGES=3
WALLDOWN_SORTING=toplist
WALLDOWN_ORDER=desc
WALLDOWN_ATLEAST=1920x1080
WALLDOWN_RESOLUTIONS=""           # contoh: 1920x1080,2560x1440
WALLDOWN_RATIOS="16x9"
WALLDOWN_COLORS=""
WALLDOWN_CATEGORIES="111"
WALLDOWN_PURITY="100"
WALLDOWN_API_KEY=""
WALLDOWN_THUMB_QUALITY="large"    # large | original | small
WALLDOWN_CACHE_DIR="$HOME/.cache/walldown"
```

Contoh: nilai dari environment menimpa file konfigurasi, dan opsi CLI menimpa
keduanya:

```sh
export WALLDOWN_SORTING=views
walldown -s toplist nature        # sorting akhir: toplist
```

File konfigurasi dijalankan sebagai shell, jadi bisa memakai ekspansi variabel.
Pastikan hanya kamu yang bisa menulis file tersebut.

### API key

Untuk penggunaan API, utamakan `WALLDOWN_API_KEY` atau file konfigurasi:

```sh
export WALLDOWN_API_KEY="api-key-kamu"
walldown "nature"
```

API key dikirim ke `curl` lewat stdin. API key tidak ditambahkan ke argumen
`curl` dan tidak muncul di `ps`.

Opsi `-k/--api-key` tetap didukung, tetapi API key bisa terlihat di riwayat
shell dan argumen proses.

### Unduhan

- Thumbnail diambil lebih dulu ke direktori sementara dan dihapus saat keluar.
- Wallpaper yang dipilih diunduh paralel, empat sekaligus.
- Setiap file ditulis ke `<nama>.part` dan baru diganti nama setelah unduhan
  berhasil dan tidak kosong.
- File yang sudah ada dan tidak kosong dilewati; file berukuran nol diunduh
  ulang.
- Unduhan gagal menghapus file `.part` dan membuat walldown keluar dengan kode
  `1`.
- File yang berhasil dari proses yang sama tetap disimpan meskipun file lain
  gagal.

### Kode keluar

| Kode | Arti |
| --- | --- |
| `0` | Berhasil, pemilih dibatalkan, pencarian kosong, atau tidak ada hasil |
| `1` | Opsi tidak valid, dependensi hilang, error jaringan/API, atau unduhan gagal |

Jika hanya sebagian unduhan yang gagal, kode keluar tetap `1`, tetapi file yang
berhasil tetap disimpan.

### Pengujian

```sh
make test
```

Rangkaian pengujian berjalan offline. Pengujian memakai stub `curl`, `fzf`,
`chafa`, dan `notify-send` dengan fixture JSON lokal, jadi tidak perlu jaringan
atau API key Wallhaven.

### Lisensi

Proyek ini dilisensikan di bawah [GNU General Public License v3.0](LICENSE).
