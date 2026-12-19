# TASKS — Luminusa

Pembagian tugas tim 4 orang. Pembagian dibuat **per fitur (vertical slice)**: setiap anggota memegang satu alur fitur utuh dari UI → Provider → Repository → Supabase/database lokal.

> **Status:** draf awal. Nama anggota 2–4, ketua, dan kepemilikan akhir perlu disepakati tim sebelum mulai coding. Task bisa digeser, tetapi aturan "tiap anggota punya fitur fungsional utuh" tidak boleh berubah.

## 1. Form 5 — Pembagian Tugas

| No | NIM & Nama | Username GitHub | ID Task | Modul / Screen | File / Folder Utama |
| --- | --- | --- | --- | --- | --- |
| 1 | 2415051074 - Gede Pasek Ary Sugiantara | @Destroy27 | T01, T05-T09 | **Slice A:** Pondasi project, Login & Register multi-peran, profil pengajar, upload KTM, panel verifikasi admin | `lib/screens/auth/`, `lib/screens/profile/`, `lib/screens/admin/`, `auth_provider.dart`, `auth_repository.dart`, `profile_repository.dart` |
| 2 | 2415051054 - Kusuma | @Shizuu2006 | T02, T10-T15 | **Slice B:** Skema database, pencarian pengajar (GPS, mapel, jadwal), detail pengajar, ulasan | `supabase/`, `lib/screens/search/`, `lib/screens/teacher_detail/`, `lib/services/location_service.dart`, `teacher_repository.dart`, `review_repository.dart` |
| 3 | 2415051117 - Nova | @kadeknova761-beep | T03, T16-T20, T28 | **Slice C:** Tema & komponen UI, pemesanan sesi, daftar pesanan orang tua & pengajar, pengingat sesi, halaman About | `lib/theme/`, `lib/widgets/`, `lib/screens/booking/`, `lib/screens/about/`, `booking_provider.dart`, `booking_repository.dart` |
| 4 | 2415051066 - Adrian | @GadingAnanta | T04, T21-T25 | **Slice D:** Koneksi Supabase & navigasi, laporan perkembangan, bank soal & latihan, draf lokal | `lib/services/supabase_service.dart`, `lib/routes/`, `lib/screens/report/`, `lib/screens/practice/`, `lib/models/report.dart`, `lib/models/question.dart`, `lib/models/practice_assignment.dart`, `lib/models/assigned_practice.dart`, `lib/repositories/report_repository.dart`, `lib/repositories/question_repository.dart`, `lib/repositories/practice_assignment_repository.dart`, `lib/providers/report_provider.dart`, `lib/providers/practice_provider.dart`, `lib/providers/teacher_practice_provider.dart`, `lib/providers/parent_practice_provider.dart` |

**Ketua kelompok:** Gede Pasek Ary Sugiantara (2415051074)

> Perluasan T24–T25 untuk penugasan latihan memakai migrasi `supabase/011_teacher_practice_assignments.sql` dengan persetujuan Slice B. Perubahan menu dan rute aplikasi tetap mengikuti alur PR untuk file bersama.

## 2. Aturan Kepemilikan File

- Anggota hanya mengubah file miliknya (lihat kolom "File / Folder Utama").
- File bersama (`main.dart`, `pubspec.yaml`, `lib/theme/`, `lib/widgets/`, `lib/routes/`) diubah lewat Pull Request dan diberi tahu ke tim lebih dulu.
- Satu task = satu branch = satu atau beberapa commit dengan ID task, misalnya `T12: tambah filter mapel di pencarian`.
- Kode AI yang belum dipahami **tidak boleh** di-commit. Setiap selesai task, catat ke `docs/ai-log/<NIM>.md`.

## 3. Daftar Task

Status awal semua task: **Belum**. Perbarui kolom status saat mengerjakan (Belum → Proses → Selesai).

### Tahap 1 — Pondasi (dikerjakan dan di-merge lebih dulu)

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T01 | Buat project Flutter, susun folder `lib/` sesuai arsitektur, pasang dependensi, siapkan `.gitignore` dan `.env.example`, push ke GitHub | Anggota 1 | `flutter run` menampilkan halaman awal tanpa error; `.env` tidak ikut ter-commit | — | Belum |
| T02 | Buat proyek Supabase, tabel inti (profil, pengajar, pesanan, laporan, ulasan, soal), RLS dasar per peran, simpan SQL di `supabase/` | Anggota 2 | Tabel muncul di dashboard Supabase; data uji bisa dimasukkan dan dibatasi sesuai peran | T01 (opsional) | Proses |
| T03 | Tema aplikasi dan komponen UI bersama: tombol, kartu, indikator loading, tampilan data kosong, tampilan error | Anggota 3 | Komponen bisa dipanggil dari halaman uji dan tampil konsisten | T01 | Belum |
| T04 | `SupabaseService` (baca konfigurasi dari `.env`), navigasi dasar, dan bottom navigation per peran | Anggota 4 | Aplikasi terhubung ke Supabase; menu berbeda tampil sesuai peran | T01, T02 | Selesai |

### Tahap 2A — Slice A: Autentikasi & Verifikasi Pengajar (Anggota 1)

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T05 | Model pengguna dan `AuthRepository` (daftar, login, logout, simpan peran) | Anggota 1 | Akun baru muncul di Supabase Auth dan tabel profil | T02, T04 | Selesai |
| T06 | `AuthProvider` dan screen Login & Register dengan validasi form, pilih peran (Orang Tua / Pengajar) | Anggota 1 | Input salah ditolak dengan pesan jelas; login berhasil masuk ke beranda sesuai peran | T05 | Selesai |
| T07 | Form profil pengajar (bio, mapel, tarif, lokasi) dan `ProfileRepository` | Anggota 1 | Data profil tersimpan dan tampil kembali setelah aplikasi dibuka ulang | T06 | Selesai |
| T08 | Upload foto KTM (kamera/galeri) ke Supabase Storage, tampilkan status verifikasi | Anggota 1 | Foto terunggah, status "Menunggu verifikasi" tampil | T07 | Selesai |
| T09 | Screen admin: daftar pengajar menunggu verifikasi, setujui atau tolak | Anggota 1 | Setelah disetujui, status pengajar berubah dan tampil di sisi pengajar | T08 | Selesai |

### Tahap 2B — Slice B: Pencarian & Ulasan (Anggota 2)

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T10 | Model `Teacher` dan `TeacherRepository` (ambil daftar, cari berdasarkan mapel dan jadwal) | Anggota 2 | Data pengajar dari Supabase tampil di log atau halaman uji | T02, T04 | Proses |
| T11 | `LocationService`: minta izin lokasi, ambil posisi, hitung jarak ke pengajar | Anggota 2 | Izin lokasi muncul; jarak ke pengajar uji dihitung benar | T01 | Proses |
| T12 | Screen Cari Pengajar: daftar, filter mapel, penanganan loading/kosong/error | Anggota 2 | Filter mengubah hasil; kondisi kosong dan offline tampil jelas | T10, T03 | Proses |
| T13 | Filter jadwal dan urutan berdasarkan jarak terdekat | Anggota 2 | Pengajar terdekat muncul paling atas | T11, T12 | Proses |
| T14 | Screen Detail Pengajar (profil, tarif, rating, daftar ulasan) dan tombol menuju pemesanan | Anggota 2 | Data lengkap pengajar tampil; tombol pesan membuka form pemesanan | T12 | Proses |
| T15 | `ReviewRepository` dan form ulasan (hanya setelah sesi selesai), hitung rata-rata rating | Anggota 2 | Ulasan tersimpan dan rating pengajar ikut berubah | T14, T19 | Proses |

### Tahap 2C — Slice C: Pemesanan Sesi (Anggota 3)

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T16 | Model `Booking` dan `BookingRepository` (buat, ambil, ubah status) | Anggota 3 | Pesanan baru tercatat di tabel dengan status "menunggu" | T02, T04 | Belum |
| T17 | Screen Pesan Sesi: pilih tanggal, jam, mapel, catatan untuk anak; validasi form | Anggota 3 | Jadwal bentrok atau data kosong ditolak; pesanan valid tersimpan | T16, T03 | Selesai |
| T18 | Screen Daftar Pesanan Orang Tua dengan status (menunggu, diterima, selesai, batal) | Anggota 3 | Status pesanan tampil sesuai data dan bisa dibatalkan | T17 | Selesai |
| T19 | Screen Pesanan Masuk Pengajar: terima, tolak, tandai sesi selesai | Anggota 3 | Perubahan status di sisi pengajar langsung terlihat di sisi orang tua | T16 | Selesai |
| T20 | Notifikasi lokal pengingat sesi (opsional, boleh diganti pengingat di dalam aplikasi jika waktu mepet) | Anggota 3 | Pengingat muncul sebelum jadwal sesi | T18 | Selesai |
| T28 | Halaman About: nama aplikasi, NIM dan nama seluruh anggota | Anggota 3 | Halaman tampil lengkap dari menu | T03 | Belum |

### Tahap 2D — Slice D: Laporan & Bank Soal (Anggota 4)

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T21 | Model `Report` dan `ReportRepository` | Anggota 4 | Laporan uji tersimpan dan terbaca dari Supabase | T02, T04 | Proses |
| T22 | Screen Isi Laporan (materi, tingkat pemahaman, catatan) dengan **draf lokal** agar isian tidak hilang saat keluar | Anggota 4 | Draf tetap ada setelah aplikasi ditutup; laporan terkirim saat disimpan | T21, T19 | Proses |
| T23 | Screen Daftar dan Detail Laporan untuk orang tua | Anggota 4 | Laporan dari pengajar tampil berurutan per tanggal | T21 | Belum |
| T24 | Model `Question`, `QuestionRepository`, isi awal soal, dan CRUD soal milik pengajar | Anggota 4 | Soal umum tampil per mapel; pengajar dapat membuat, mengubah, dan menghapus soal yang belum ditugaskan | T02, T04 | Proses |
| T25 | Screen bank soal umum dan latihan dari pengajar; penugasan ke orang tua setelah sesi selesai dan penyimpanan skor | Anggota 4 | Orang tua dapat mengerjakan latihan umum/tugas; skor tugas tersimpan dan terlihat oleh pengajar terkait | T24, T03 | Proses |

### Tahap 3 — Integrasi & Penyelesaian

| ID | Deskripsi | PJ | Kriteria uji di HP | Dependensi | Status |
| --- | --- | --- | --- | --- | --- |
| T26 | Uji alur utama end-to-end: daftar/login → cari pengajar → pesan sesi → isi laporan → baca laporan → beri ulasan; perbaiki bug lintas-fitur | Semua (dikoordinasi ketua) | Seluruh alur berjalan di HP tanpa crash | T09, T15, T18–T19, T23 | Belum |
| T27 | Rapikan penanganan loading/kosong/gagal koneksi di semua screen | Semua (per screen miliknya) | Mode pesawat tidak membuat aplikasi crash | T26 | Belum |
| T29 | Build APK release dan unggah ke GitHub Releases | Anggota 1 | APK terpasang dan berjalan di HP yang berbeda | T26, T27 | Belum |
| T30 | Rekam video demo (5–6 menit), lengkapi `README.md` dan `docs/ai-log/`, susun PDF worksheet akhir | Semua (dikoordinasi ketua) | Semua tautan dan berkas siap dikumpulkan | T29 | Belum |

## 4. Jadwal Kerja (12–19 Desember 2026)

| Tanggal | Fokus | Penanggung jawab |
| --- | --- | --- |
| 12 Des (Sab) | Sesi planning bersama: sepakati ide, `PRD.md`, `AGENTS.md`, `ARCHITECTURE.md`, `TASKS.md`; kerjakan T01 | Semua; T01 Anggota 1 |
| 13 Des (Min) | Pondasi: T02, T03, T04 | Anggota 2, 3, 4 |
| 14–16 Des | Pengerjaan fitur paralel: Slice A, B, C, D (setiap anggota menuntaskan minimal 1 alur utuh per hari) | Semua |
| 17 Des | Integrasi alur utama (T26), rapikan loading/kosong/error (T27) | Semua |
| 18 Des | Build APK (T29), rilis, video demo, PDF worksheet (T30). **Hari cadangan** | Semua |
| 19 Des | Kumpulkan ke platform dosen | Ketua |

**Catatan ketergantungan:** selama Slice A (login) belum jadi, anggota lain memakai akun uji yang dibuat langsung di dashboard Supabase supaya pekerjaan tidak tertahan.

## 5. Persiapan Presentasi (tanpa AI)

Tiap anggota harus bisa menjelaskan **satu fungsi andalan** miliknya dari UI sampai database, lalu mengubah kode sedikit secara langsung. Latihan yang disarankan:

| Anggota | Fungsi andalan | Contoh perubahan kecil yang mungkin diminta |
| --- | --- | --- |
| 1 | Login: `AuthProvider` → `AuthRepository` → Supabase Auth | Tambah aturan validasi password minimal 8 karakter |
| 2 | Pencarian pengajar: filter mapel → `TeacherRepository` | Tambah filter tarif maksimal |
| 3 | Pesan sesi: form → `BookingProvider` → `BookingRepository` | Tambah kolom catatan atau batas jam pemesanan |
| 4 | Isi laporan: form → `ReportRepository` dan draf lokal | Tambah kolom "kehadiran anak" di laporan |
