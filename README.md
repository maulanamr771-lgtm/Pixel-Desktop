# PixelDesktop

Wallpaper desktop interaktif untuk Windows yang dibuat dengan [Lively Wallpaper](https://github.com/rocksdanister/lively). Wallpaper ini menampilkan lukisan bergaya *Starry Night* dengan latar kastil, dan bisa menampilkan data dari laptop serta kalender.

## Fitur

- Wallpaper berbasis web (`index.html`) yang dijalankan lewat Lively Wallpaper
- Menampilkan informasi laptop (`info-laptop.ps1`)
- Mengambil data kalender (`ambil-kalender.ps1`)
- Sinkronisasi data otomatis dengan `pasang-sinkron.ps1` dan `simpan-data.ps1`
- Lukisan ditampilkan dengan data dari `lukisan-data.js`

## Struktur Folder

```
PixelDesktop/
├── PASANG.bat            # Klik dua kali untuk memasang wallpaper
├── pasang.ps1            # Script instalasi utama (dipanggil oleh PASANG.bat)
├── data.json             # Data konfigurasi
└── wallpaper/
    ├── index.html        # Halaman utama wallpaper
    ├── LivelyInfo.json   # Metadata untuk Lively Wallpaper
    ├── lukisan.jpg       # Gambar lukisan
    ├── lukisan-data.js   # Data untuk menampilkan lukisan
    ├── info-laptop.ps1
    ├── ambil-kalender.ps1
    ├── simpan-data.ps1
    └── pasang-sinkron.ps1
```

## Persyaratan

- Windows 10 atau 11
- [Lively Wallpaper](https://github.com/rocksdanister/lively) terpasang
- PowerShell (sudah ada di Windows)

## Cara Pasang

1. Clone atau download repo ini.
2. Pastikan Lively Wallpaper sudah terpasang.
3. Klik dua kali `PASANG.bat`.
4. Pilih wallpaper PixelDesktop di Lively bila belum otomatis aktif.

> Catatan: jika Windows memblokir script PowerShell, jalankan dulu:
> `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

## Kredit

Lukisan `lukisan.jpg` dibuat oleh **[NAMA TEMAN KAMU]**. Lihat [CREDITS.md](CREDITS.md) untuk detail.

## Lisensi

Proyek ini dilisensikan di bawah MIT License. Lihat [LICENSE](LICENSE).
Lukisan `lukisan.jpg` adalah karya [NAMA TEMAN KAMU] dan **tidak** termasuk dalam lisensi MIT. Jangan digunakan ulang tanpa izin.
