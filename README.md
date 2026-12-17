# walldown

[English](#english) | [Bahasa Indonesia](#bahasa-indonesia)

**walldown** is a terminal-first wallpaper search and download tool for [Wallhaven](https://wallhaven.cc). It is a clean rewrite of [waldl](https://github.com/pystardust/waldl), built as a single POSIX `sh` script.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)



https://github.com/user-attachments/assets/51a167ae-2ead-426b-b6f7-0e6315a2e67d



---

## English

### Overview

Search, preview, and download wallpapers without leaving the terminal:

- Terminal-native picker powered by `fzf`
- Thumbnail previews powered by `chafa`
- Native Kitty/Ghostty image protocol support
- Multi-selection and parallel downloads
- Config file, environment variables, and CLI options
- Automatic skip for existing files
- Safe `.part` downloads with automatic cleanup
- Works on Wayland, X11, SSH sessions, and TTYs

### Requirements

#### Required

| Tool | Purpose |
| --- | --- |
| `curl` | Wallhaven API and file downloads |
| `jq` | JSON response parsing |
| `fzf` | Interactive result picker |

#### Optional

| Tool | Purpose |
| --- | --- |
| `chafa` | Thumbnail preview pane |
| `notify-send` | Desktop notifications |

### Installation

Install globally:

```sh
make install
```

This installs `walldown` to `/usr/local/bin/walldown`.

Install for the current user:

```sh
make install PREFIX="$HOME/.local"
```

Install with a package staging directory:

```sh
make install PREFIX=/usr DESTDIR="$pkgdir"
```

Remove the installed executable:

```sh
make uninstall
```

### Quick Start

Search from the command line:

```sh
walldown nature
```

Or run without a query to open the terminal prompt:

```sh
walldown
```

Other examples:

```sh
# Select four result pages and sort by views
walldown -n 4 -s views "cyberpunk city"

# Use sketchy results with a Wallhaven API key
walldown --purity 110 -k "$WALLHAVEN_API_KEY" "sci-fi"

# Filter by a specific resolution and aspect ratio
walldown --atleast 2560x1440 --ratios 16x9 "mountains"
```

In the picker:

| Key | Action |
| --- | --- |
| Type | Filter results |
| Arrow keys | Move the highlight and update the preview |
| `Tab` | Select or deselect an item |
| `Enter` | Download selected wallpapers |
| `Esc` | Cancel |

Previews are shown only in the picker. Full-resolution images are downloaded after pressing `Enter`.

### Download Location

Wallpapers are saved to:

```text
$XDG_DATA_HOME/walldown
```

If `XDG_DATA_HOME` is not set, the default is:

```text
~/.local/share/walldown
```

Use `--dir` or `WALLDOWN_DIR` to choose another location.

### Command-Line Options

```text
-n, --pages N          Number of result pages (default: 2, max: 20)
-d, --dir DIR          Download directory
-k, --api-key KEY      Wallhaven API key
-s, --sorting S        relevance|random|date_added|views|favorites|toplist
-o, --order O          desc|asc
-p, --purity BITS      Purity bitmask: sfw/sketchy/nsfw
-c, --categories BITS  Category bitmask: general/anime/people
    --atleast RES      Minimum resolution, for example 1920x1080
    --resolutions LIST Exact resolutions, comma-separated
    --ratios LIST      Aspect ratios, comma-separated
    --colors HEX       Wallhaven color filters, comma-separated
    --thumb-quality Q  large|original|small
    --config FILE      Configuration file
-h, --help             Show help
-V, --version          Show version
```

The category and purity values are three-character bitmasks in Wallhaven order:

| Setting | Order |
| --- | --- |
| Categories | `general, anime, people` |
| Purity | `sfw, sketchy, nsfw` |

For example, `--categories 101` enables general and people but disables anime. `--purity 110` enables SFW and sketchy content. NSFW or sketchy content may require a valid API key.

### Configuration

The default configuration file is:

```text
$XDG_CONFIG_HOME/walldownrc
```

If `XDG_CONFIG_HOME` is not set, the default is `~/.config/walldownrc`.

Set `WALLDOWN_CONFIG` to use a different file:

```sh
export WALLDOWN_CONFIG="$HOME/.config/walldown/walldownrc"
```

Example configuration:

```sh
# ~/.config/walldownrc

WALLDOWN_DIR="$HOME/Pictures/wallhaven"
WALLDOWN_PAGES=3
WALLDOWN_SORTING=toplist
WALLDOWN_ORDER=desc
WALLDOWN_ATLEAST=1920x1080
WALLDOWN_RESOLUTIONS=""           # 1920x1080,2560x1440
WALLDOWN_RATIOS="16x9"
WALLDOWN_COLORS=""
WALLDOWN_CATEGORIES="111"
WALLDOWN_PURITY="100"
WALLDOWN_API_KEY=""
WALLDOWN_THUMB_QUALITY="large"
WALLDOWN_CACHE_DIR="$HOME/.cache/walldown"
```

Configuration precedence, from lowest to highest:

1. Built-in defaults
2. Configuration file
3. Environment variables
4. Command-line flags

For example:

```sh
export WALLDOWN_SORTING=views
walldown -s toplist nature
```

The final sorting value is `toplist`.

### API Key Security

For API use, prefer `WALLDOWN_API_KEY` or the configuration file:

```sh
export WALLDOWN_API_KEY="your-api-key"
walldown "nature"
```

The key is sent to `curl` through stdin. It is not added to the `curl` argument list or shown in `ps`.

Using `-k/--api-key` is supported, but the key may appear in shell history and process arguments.

### Exit Codes

| Code | Meaning |
| --- | --- |
| `0` | Success, cancellation, empty search, or no results |
| `1` | Invalid options, missing dependencies, network/API error, or download failure |

Partial download failures exit with code `1`, but successfully downloaded files are still preserved.

### Testing

Run the offline test suite:

```sh
make test
```

The suite uses stub `curl`, `fzf`, `chafa`, and `notify-send` tools with local JSON fixtures.

### License

This project is licensed under the [MIT License](LICENSE).

---

## Bahasa Indonesia

### Gambaran Umum

Cari, pratinjau, dan unduh wallpaper tanpa meninggalkan terminal:

- Pemilih interaktif berbasis `fzf`
- Pratinjau thumbnail berbasis `chafa`
- Dukungan protokol gambar native Kitty/Ghostty
- Pemilihan banyak hasil dan unduhan paralel
- Konfigurasi lewat file, variabel lingkungan, atau opsi CLI
- Otomatis melewati file yang sudah ada
- Unduhan aman melalui file `.part` dengan pembersihan otomatis
- Mendukung Wayland, X11, sesi SSH, dan TTY

### Kebutuhan

#### Wajib

| Alat | Fungsi |
| --- | --- |
| `curl` | API Wallhaven dan unduhan file |
| `jq` | Mengolah respons JSON |
| `fzf` | Pemilih hasil interaktif |

#### Opsional

| Alat | Fungsi |
| --- | --- |
| `chafa` | Menampilkan pratinjau thumbnail |
| `notify-send` | Menampilkan notifikasi desktop |

### Pemasangan

Pasang secara global:

```sh
make install
```

Perintah tersebut memasang `walldown` ke `/usr/local/bin/walldown`.

Pasang untuk pengguna saat ini:

```sh
make install PREFIX="$HOME/.local"
```

Pasang ke direktori staging untuk paket:

```sh
make install PREFIX=/usr DESTDIR="$pkgdir"
```

Hapus executable yang sudah dipasang:

```sh
make uninstall
```

### Mulai Cepat

Cari wallpaper dari baris perintah:

```sh
walldown nature
```

Atau jalankan tanpa kata kunci untuk membuka prompt terminal:

```sh
walldown
```

Contoh lainnya:

```sh
# Ambil empat halaman hasil dan urutkan berdasarkan jumlah views
walldown -n 4 -s views "cyberpunk city"

# Gunakan konten sketchy dengan API key Wallhaven
walldown --purity 110 -k "$WALLHAVEN_API_KEY" "sci-fi"

# Saring berdasarkan resolusi dan rasio aspek tertentu
walldown --atleast 2560x1440 --ratios 16x9 "mountains"
```

Di pemilih:

| Tombol | Aksi |
| --- | --- |
| Ketik | Memfilter hasil |
| Tombol panah | Memindahkan hasil yang dipilih dan memperbarui pratinjau |
| `Tab` | Memilih atau membatalkan pilihan |
| `Enter` | Mengunduh wallpaper yang dipilih |
| `Esc` | Membatalkan |

Pratinjau hanya ditampilkan saat memilih. Gambar resolusi penuh baru diunduh setelah menekan `Enter`.

### Lokasi Unduhan

Wallpaper disimpan ke:

```text
$XDG_DATA_HOME/walldown
```

Jika `XDG_DATA_HOME` tidak disetel, lokasi bawaan adalah:

```text
~/.local/share/walldown
```

Gunakan `--dir` atau `WALLDOWN_DIR` untuk memakai lokasi lain.

### Opsi Baris Perintah

```text
-n, --pages N          Jumlah halaman hasil (bawaan: 2, maksimum: 20)
-d, --dir DIR          Direktori unduhan
-k, --api-key KEY      API key Wallhaven
-s, --sorting S        relevance|random|date_added|views|favorites|toplist
-o, --order O          desc|asc
-p, --purity BITS      Bitmask purity: sfw/sketchy/nsfw
-c, --categories BITS  Bitmask kategori: general/anime/people
    --atleast RES      Resolusi minimum, contoh 1920x1080
    --resolutions LIST Resolusi tepat, dipisahkan koma
    --ratios LIST      Rasio aspek, dipisahkan koma
    --colors HEX       Filter warna Wallhaven, dipisahkan koma
    --thumb-quality Q  large|original|small
    --config FILE      File konfigurasi
-h, --help             Menampilkan bantuan
-V, --version          Menampilkan versi
```

Nilai kategori dan purity adalah bitmask tiga karakter sesuai urutan Wallhaven:

| Pengaturan | Urutan |
| --- | --- |
| Categories | `general, anime, people` |
| Purity | `sfw, sketchy, nsfw` |

Contoh: `--categories 101` mengaktifkan general dan people tetapi menonaktifkan anime. `--purity 110` mengaktifkan konten SFW dan sketchy. Konten NSFW atau sketchy mungkin memerlukan API key yang valid.

### Konfigurasi

File konfigurasi bawaan adalah:

```text
$XDG_CONFIG_HOME/walldownrc
```

Jika `XDG_CONFIG_HOME` tidak disetel, lokasi bawaan adalah `~/.config/walldownrc`.

Setel `WALLDOWN_CONFIG` untuk memakai file lain:

```sh
export WALLDOWN_CONFIG="$HOME/.config/walldown/walldownrc"
```

Contoh konfigurasi:

```sh
# ~/.config/walldownrc

WALLDOWN_DIR="$HOME/Pictures/wallhaven"
WALLDOWN_PAGES=3
WALLDOWN_SORTING=toplist
WALLDOWN_ORDER=desc
WALLDOWN_ATLEAST=1920x1080
WALLDOWN_RESOLUTIONS=""           # 1920x1080,2560x1440
WALLDOWN_RATIOS="16x9"
WALLDOWN_COLORS=""
WALLDOWN_CATEGORIES="111"
WALLDOWN_PURITY="100"
WALLDOWN_API_KEY=""
WALLDOWN_THUMB_QUALITY="large"
WALLDOWN_CACHE_DIR="$HOME/.cache/walldown"
```

Urutan prioritas konfigurasi, dari terendah ke tertinggi:

1. Nilai bawaan
2. File konfigurasi
3. Variabel lingkungan
4. Opsi baris perintah

Contoh:

```sh
export WALLDOWN_SORTING=views
walldown -s toplist nature
```

Nilai sorting akhir adalah `toplist`.

### Keamanan API Key

Untuk penggunaan API, lebih baik memakai `WALLDOWN_API_KEY` atau file konfigurasi:

```sh
export WALLDOWN_API_KEY="your-api-key"
walldown "nature"
```

API key dikirim ke `curl` melalui stdin. API key tidak ditambahkan ke argumen `curl` atau ditampilkan lewat `ps`.

Opsi `-k/--api-key` tetap tersedia, tetapi API key dapat terlihat di riwayat shell atau argumen proses.

### Kode Keluar

| Kode | Arti |
| --- | --- |
| `0` | Berhasil, dibatalkan, pencarian kosong, atau tidak ada hasil |
| `1` | Opsi tidak valid, dependensi hilang, error jaringan/API, atau unduhan gagal |

Jika ada kegagalan sebagian saat mengunduh, kode keluar menjadi `1`, tetapi file yang berhasil tetap disimpan.

### Pengujian

Jalankan rangkaian pengujian offline:

```sh
make test
```

Pengujian memakai stub `curl`, `fzf`, `chafa`, dan `notify-send` bersama fixture JSON lokal.

### Lisensi

Proyek ini dilisensikan di bawah [Lisensi MIT](LICENSE).
