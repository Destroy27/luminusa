# Luminusa

> Platform yang mempertemukan orang tua dengan mahasiswa pengajar di sekitar rumah untuk mendampingi belajar anak SD, dengan tarif terjangkau dan laporan perkembangan belajar setelah tiap sesi.

Proyek Ujian Akhir Semester (UAS) mata kuliah **Pengembangan Aplikasi Mobile**
Universitas Pendidikan Ganesha (Undiksha)

| | |
| --- | --- |
| **Kelompok / Kelas** | [Kelompok XX / Kelas ...] |
| **Dosen Pengampu** | Dr. Ir. I Ketut Resika Arthana, S.T., M.Kom. |
| **Teaching Assistant** | Made Yuda Sadewa, S.Pd. |
| **Download APK** | [GitHub Releases](https://github.com/Destroy27/luminusa/releases) |

---

## Daftar Isi

1. [Latar Belakang & Masalah](#latar-belakang--masalah)
2. [Pengguna & Peran](#pengguna--peran)
3. [Fitur Utama](#fitur-utama)
4. [Teknologi yang Digunakan](#teknologi-yang-digunakan)
5. [Arsitektur](#arsitektur)
6. [Struktur Folder](#struktur-folder)
7. [Anggota Tim & Pembagian Tugas](#anggota-tim--pembagian-tugas)
8. [Dokumen Perencanaan (AIDLC)](#dokumen-perencanaan-aidlc)
9. [Cara Menjalankan Proyek](#cara-menjalankan-proyek)
10. [Instalasi APK](#instalasi-apk)
11. [Alur Kolaborasi & Aturan Commit](#alur-kolaborasi--aturan-commit)
12. [Penggunaan AI](#penggunaan-ai)
13. [Keamanan](#keamanan)

---

## Latar Belakang & Masalah

Orang tua yang bekerja sering kesulitan mendampingi anak mengerjakan PR, sementara les privat harganya mahal. Di sisi lain, banyak mahasiswa membutuhkan penghasilan tambahan dan memiliki kemampuan mengajar.

**Luminusa** menjembatani keduanya: orang tua dapat menemukan mahasiswa pengajar terverifikasi di sekitar rumah, memesan sesi belajar, lalu memantau perkembangan anak lewat laporan setelah tiap sesi.

## Pengguna & Peran

| Peran | Kegunaan di Aplikasi |
| --- | --- |
| **Orang Tua** | Mencari pengajar, memesan sesi, membaca laporan perkembangan, mengerjakan latihan bersama anak, memberi ulasan |
| **Mahasiswa Pengajar** | Membuat profil & mengajukan verifikasi (KTM), menerima/menolak pesanan sesi, mengisi laporan perkembangan, menyusun latihan dan memantau skor |
| **Admin** | Memverifikasi pengajar (meninjau foto KTM dan referensi) |

## Fitur Utama

- **Profil & verifikasi pengajar** — upload foto KTM dan referensi, disetujui oleh admin.
- **Pencarian pengajar** — berdasarkan lokasi (GPS), mata pelajaran, dan jadwal.
- **Pemesanan sesi** — pilih jadwal dan pengajar dengan tarif terjangkau, lengkap dengan status sesi.
- **Laporan perkembangan belajar** — diisi pengajar setelah tiap sesi dan dibaca orang tua.
- **Bank soal & latihan singkat** — latihan umum untuk anak SD serta latihan yang dibuat pengajar, dikirim ke orang tua setelah sesi selesai, dan hasilnya dapat dipantau pengajar.
- **Ulasan orang tua** — penilaian dan komentar untuk pengajar setelah sesi selesai.

Penanganan **loading**, **data kosong**, dan **gagal koneksi** serta validasi form diterapkan di seluruh halaman.

## Teknologi yang Digunakan

| Kebutuhan | Teknologi |
| --- | --- |
| Framework | Flutter (Dart) |
| State management | Provider |
| Backend & Database | Supabase (PostgreSQL, Auth, Storage, Row Level Security) |
| Penyimpanan lokal | [SQLite / shared_preferences — sesuaikan] |
| Fitur perangkat | Kamera/Galeri & Image Upload, GPS/Lokasi, [Notifikasi lokal — jika dipakai] |
| Kolaborasi | Git & GitHub (1 repository bersama) |

> Versi paket yang dipakai tercatat di `pubspec.yaml` dan aturan penulisan kode di `AGENTS.md`.

## Arsitektur

Kode disusun dengan pola **Screen – Provider – Repository**:

```
Screen (UI)  →  Provider (state & logika)  →  Repository (akses data)  →  Supabase / Database Lokal
```

- **Screen**: hanya menampilkan UI dan meneruskan aksi pengguna.
- **Provider**: menyimpan state dan logika bisnis.
- **Repository**: satu-satunya lapisan yang berkomunikasi dengan database.

Rancangan lengkap layar, alur navigasi, dan skema tabel ada di [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Struktur Folder

```
.
├── AGENTS.md                 # Aturan kerja agen AI (seragam untuk semua anggota)
├── README.md
├── docs/
│   ├── input/ide.md          # Hasil diskusi ide awal tim
│   ├── PRD.md                # Product Requirements Document
│   ├── ARCHITECTURE.md       # Rancangan layar & skema database
│   ├── TASKS.md              # Breakdown task ber-ID + penanggung jawab
│   └── ai-log/               # Catatan prompt & kontribusi AI per anggota
│       └── <NIM>.md
├── lib/
│   ├── main.dart
│   ├── models/               # Model data
│   ├── screens/              # Halaman UI
│   ├── providers/            # State & logika
│   ├── repositories/         # Akses data (Supabase / lokal)
│   ├── services/             # Layanan perangkat (kamera, GPS, dll.)
│   └── widgets/              # Komponen UI bersama
├── test/
├── .env.example              # Contoh konfigurasi (tanpa nilai rahasia)
└── pubspec.yaml
```

> Struktur di atas adalah rancangan awal. Struktur final mengikuti `docs/ARCHITECTURE.md`.

## Anggota Tim & Pembagian Tugas

| No | NIM | Nama | GitHub | Task (`docs/TASKS.md`) | Modul / Screen |
| --- | --- | --- | --- | --- | --- |
| 1 | 2415051074 | Gede Pasek Ary Sugiantara | @Destroy27 | T01, T05-T09 | Pondasi project, Autentikasi multi-peran, profil & verifikasi pengajar, panel admin |
| 2 | 2415051054 | Kusuma | @Shizuu2006 | T02, T10-T15 | Skema database Supabase, pencarian pengajar (GPS, mapel, jadwal), detail pengajar, ulasan |
| 3 | 2415051117 | Nova | @kadeknova761-beep | T03, T16-T20, T28 | Tema & komponen UI, pemesanan sesi, status pesanan, pengingat sesi, halaman About |
| 4 | 2415051066 | Adrian | @GadingAnanta | T04, T21-T25 | Koneksi Supabase & navigasi, laporan perkembangan, bank soal & latihan, draf lokal |

**Ketua kelompok:** Gede Pasek Ary Sugiantara

Pembagian rinci beserta kriteria ujinya ada di [`docs/TASKS.md`](docs/TASKS.md).

## Dokumen Perencanaan (AIDLC)

Proyek ini dikembangkan dengan alur *vibe coding* terstruktur (Worksheet 11b):

| Tahap | Dokumen |
| --- | --- |
| 1. Ide & masalah | [`docs/input/ide.md`](docs/input/ide.md) |
| 2. Kebutuhan produk | [`docs/PRD.md`](docs/PRD.md) |
| 3. Aturan agen AI | [`AGENTS.md`](AGENTS.md) |
| 4. Arsitektur & database | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |
| 5. Pembagian task | [`docs/TASKS.md`](docs/TASKS.md) |
| 6. Riwayat penggunaan AI | [`docs/ai-log/`](docs/ai-log/) |

## Cara Menjalankan Proyek

### Prasyarat

- Flutter SDK (versi stabil terbaru) dan Dart
- Android Studio / VS Code dengan ekstensi Flutter
- Perangkat Android atau emulator
- Akun Supabase (untuk menjalankan backend sendiri)

### Langkah

```bash
# 1. Clone repository
git clone https://github.com/Destroy27/luminusa.git
cd luminusa

# 2. Pasang dependensi
flutter pub get

# 3. Salin contoh konfigurasi, lalu isi dengan nilai milikmu sendiri
cp .env.example config.env

# 4. Jalankan aplikasi
flutter run
```

### Konfigurasi `config.env`

Isi `config.env` dengan URL dan anon key proyek Supabase milikmu (jangan pernah di-commit):

```
SUPABASE_URL=isi_url_supabase_kamu
SUPABASE_ANON_KEY=isi_anon_key_kamu
```

Skema tabel dan kebijakan akses (RLS) ada di `docs/ARCHITECTURE.md`. Skrip SQL tersedia di folder `supabase/`:
- `001_profiles.sql`: tabel profil, trigger user baru, RLS dasar.
- `002_teacher_profile.sql`: kolom profil pengajar (bio, mapel, tarif, lokasi).
- `003_ktm_storage.sql`: kolom `ktm_url` + bucket Storage `verification-docs` untuk foto KTM.
- `004_core_tables.sql`: tabel inti, kebijakan RLS, dan trigger alur pesanan.
- `005_teacher_reviews.sql`: ringkasan rating dan kebijakan ulasan.
- `006_booking_update_privileges.sql`: privilege update status pesanan untuk database yang sudah dibuat.
- `007_reports_legacy_summary.sql`: penyesuaian kolom `summary` lama agar kompatibel dengan laporan baru.
- `008_questions_schema_compatibility.sql`: migrasi kolom soal lama ke skema yang digunakan aplikasi, sambil mempertahankan data.
- `009_questions_seed.sql`: soal awal kelas 4 untuk enam mapel.
- `010_admin_users_management.sql`: fungsi daftar pengguna admin, agregat booking/ulasan, dan perubahan status akun.
- `011_teacher_practice_assignments.sql`: soal milik pengajar, pengiriman latihan ke orang tua setelah sesi selesai, penyimpanan percobaan, dan penilaian di server.

Jalankan skrip secara berurutan di Supabase Dashboard > SQL Editor.

### Membuat APK

```bash
flutter build apk --release
```

Hasilnya berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Instalasi APK

1. Buka halaman [Releases](https://github.com/Destroy27/luminusa/releases) dan unduh `app-release.apk` versi terbaru.
2. Di HP Android, izinkan instalasi dari sumber tidak dikenal.
3. Buka file APK dan pasang aplikasi.
4. Halaman **About** di aplikasi memuat NIM dan nama seluruh anggota tim.

## Alur Kolaborasi & Aturan Commit

- Semua anggota bekerja di **satu repository** menggunakan **akun GitHub pribadi** masing-masing.
- Satu task = satu branch, contoh: `feat/T04-form-laporan`.
- Pesan commit **wajib** diawali ID task:

  ```
  T04: tambah form laporan perkembangan belajar
  ```

- Perubahan digabungkan lewat **Pull Request** dan ditinjau minimal satu anggota lain.
- Setiap anggota hanya mengubah file miliknya sesuai pembagian di `docs/TASKS.md`. Perubahan di file bersama dibicarakan dulu dengan tim.
- Alur per task: **kerjakan → uji di HP → pahami kodenya → commit**.

## Penggunaan AI

Seluruh anggota memakai alat bantu AI dengan alur terstruktur (bukan *one-shot prompt*):

1. Ide dan PRD disusun bersama, dipimpin ketua.
2. `AGENTS.md` dan `ARCHITECTURE.md` disepakati lebih dulu agar kode dari berbagai laptop tetap seragam.
3. Pekerjaan dipecah menjadi task kecil di `docs/TASKS.md`.
4. Tiap anggota mengerjakan task bagiannya bersama AI, memeriksa hasilnya di HP, dan memastikan paham kodenya sebelum commit.
5. Riwayat prompt dan verifikasi dicatat di `docs/ai-log/<NIM>.md`.

Alat AI yang digunakan: [Cursor / Antigravity / Copilot / Claude / ChatGPT / Gemini — isi sesuai tim].

## Keamanan

- API key, token, dan password **tidak** disimpan di repository. Gunakan `config.env` (sudah masuk `.gitignore`).
- Hanya `anon key` Supabase yang dipakai di sisi aplikasi, dan akses data dibatasi dengan Row Level Security.
- `docs/ai-log/` tidak boleh memuat kunci rahasia apa pun.

---

Dibuat sebagai proyek UAS Pengembangan Aplikasi Mobile, Undiksha, 2026.
