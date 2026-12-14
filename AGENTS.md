# AGENTS.md - Aturan kerja agen AI di proyek Luminusa

Berlaku untuk semua anggota tim yang memakai AI (Cursor, Copilot, Claude, ChatGPT, Gemini, dan sejenisnya). Baca juga `README.md` dan `docs/TASKS.md` sebelum mulai.

## 1. Lingkup kerja
- Kerjakan hanya task yang tertulis di `docs/TASKS.md` untuk slice milik sendiri.
- Ubah hanya file yang tercantum di kolom "File / Folder Utama" pada slice itu.
- File bersama (`lib/main.dart`, `pubspec.yaml`, `lib/theme/`, `lib/widgets/`, `lib/routes/`) diubah lewat Pull Request, dan tim diberi tahu lebih dulu.

## 2. Arsitektur
- Pola wajib: Screen > Provider > Repository > Supabase.
- Screen hanya menampilkan UI dan meneruskan aksi pengguna. Tidak memanggil Supabase langsung.
- Provider menyimpan state dan logika. Tidak memanggil Supabase langsung.
- Repository adalah satu-satunya lapisan yang berbicara dengan Supabase dan database lokal.
- Model data tidak bergantung pada paket Supabase.

## 3. Bahasa dan gaya
- Teks untuk pengguna (label, pesan error, snackbar) dalam Bahasa Indonesia yang sopan dan jelas.
- Nama kelas, fungsi, dan variabel dalam Bahasa Inggris, sesuai kode yang sudah ada.
- Ikuti gaya dan struktur folder yang sudah ada. Jalankan `flutter analyze` sebelum commit, dan pastikan hasilnya "No issues found".
- Komentar hanya bila perlu menjelaskan hal yang tidak jelas dari kode.

## 4. Keamanan
- Jangan pernah commit file `.env`, kunci `service_role`, password, atau token.
- Hanya `anon key` Supabase yang boleh dipakai di aplikasi, dan akses data dibatasi dengan Row Level Security.
- Jangan menulis kunci rahasia ke `docs/ai-log/`.

## 5. Alur kerja dan commit
- Satu task = satu branch, contoh: `feat/T12-filter-mapel`. Jangan push langsung ke `main`.
- Pesan commit diawali ID task, contoh: `T12: tambah filter mapel`.
- Gabungkan lewat Pull Request, dan minimal satu anggota lain meninjau sebelum merge.
- Alur per task: kerjakan, uji di HP atau emulator, pahami kodenya, baru commit.
- Kode yang belum dipahami pemilik tugas tidak boleh di-commit.

## 6. Catatan AI
- Setiap selesai task, catat di `docs/ai-log/<NIM>.md`: prompt yang dipakai, bagian yang dihasilkan AI, dan hasil verifikasi (analyze, test, uji di HP).
- Update status task di `docs/TASKS.md` (Belum, Proses, Selesai).

## 7. Jika macet
- Tulis kendala di grup tim, jangan diam sampai deadline.
- Jangan mengubah file milik anggota lain untuk "memperbaiki" masalah. Minta pemiliknya.
