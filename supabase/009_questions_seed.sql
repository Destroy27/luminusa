-- Soal orisinal kelas 4 untuk enam mapel awal; jalankan setelah 008_questions_schema_compatibility.sql.
-- Aman dijalankan ulang.
with seed (subject, grade_level, prompt, options, correct_option_index, explanation) as (
  values
    (
      'Matematika', 4, 'Berapakah hasil 3/4 + 1/4?',
      '["1/2", "1", "1 1/4", "2"]'::jsonb, 1,
      'Penyebutnya sama, jadi 3/4 + 1/4 = 4/4 = 1.'
    ),
    (
      'Matematika', 4, 'Sebuah persegi panjang memiliki panjang 8 cm dan lebar 5 cm. Berapa kelilingnya?',
      '["26 cm", "13 cm", "40 cm", "30 cm"]'::jsonb, 0,
      'Kelilingnya adalah 2 x (8 + 5) = 26 cm.'
    ),
    (
      'Matematika', 4, 'Berapakah hasil 125 x 4?',
      '["400", "500", "450", "520"]'::jsonb, 1,
      '125 x 4 = 500.'
    ),
    (
      'Bahasa Indonesia', 4, 'Apa lawan kata dari “rajin”?',
      '["Tekun", "Malas", "Cermat", "Ramah"]'::jsonb, 1,
      'Lawan kata rajin adalah malas.'
    ),
    (
      'Bahasa Indonesia', 4, 'Tanda baca yang tepat untuk mengakhiri kalimat tanya adalah ...',
      '["Titik (.)", "Koma (,)", "Tanda tanya (?)", "Tanda seru (!)"]'::jsonb, 2,
      'Kalimat tanya diakhiri dengan tanda tanya.'
    ),
    (
      'Bahasa Indonesia', 4, 'Kalimat utama dalam sebuah paragraf berisi ...',
      '["Gagasan pokok paragraf", "Nama penulis", "Daftar pustaka", "Kata penutup surat"]'::jsonb, 0,
      'Kalimat utama menyampaikan gagasan pokok paragraf.'
    ),
    (
      'Bahasa Inggris', 4, 'Apa bahasa Inggris dari “perpustakaan”?',
      '["Hospital", "Library", "Market", "Kitchen"]'::jsonb, 1,
      '“Perpustakaan” dalam bahasa Inggris adalah library.'
    ),
    (
      'Bahasa Inggris', 4, 'Lengkapi kalimat: “They ___ playing football.”',
      '["am", "is", "are", "be"]'::jsonb, 2,
      'Subjek they menggunakan kata kerja bantu are.'
    ),
    (
      'Bahasa Inggris', 4, 'Apa lawan kata dari “big”?',
      '["Small", "Long", "Fast", "Tall"]'::jsonb, 0,
      'Lawan kata big adalah small.'
    ),
    (
      'IPA', 4, 'Bagian tumbuhan yang paling banyak menjadi tempat fotosintesis adalah ...',
      '["Akar", "Daun", "Bunga", "Buah"]'::jsonb, 1,
      'Daun mengandung klorofil yang membantu proses fotosintesis.'
    ),
    (
      'IPA', 4, 'Pakaian basah menjadi kering saat dijemur karena air mengalami ...',
      '["Pembekuan", "Penguapan", "Pengembunan", "Pencairan"]'::jsonb, 1,
      'Panas matahari membuat air pada pakaian menguap.'
    ),
    (
      'IPA', 4, 'Organ utama yang digunakan manusia untuk bernapas adalah ...',
      '["Jantung", "Paru-paru", "Lambung", "Ginjal"]'::jsonb, 1,
      'Paru-paru mengambil oksigen dan mengeluarkan karbon dioksida.'
    ),
    (
      'IPS', 4, 'Kegiatan jual beli antara penjual dan pembeli di pasar disebut kegiatan ...',
      '["Ekonomi", "Olahraga", "Kesenian", "Upacara"]'::jsonb, 0,
      'Jual beli merupakan kegiatan ekonomi.'
    ),
    (
      'IPS', 4, 'Orang yang menanam dan merawat padi disebut ...',
      '["Nelayan", "Petani", "Pedagang", "Montir"]'::jsonb, 1,
      'Petani bekerja menanam dan merawat tanaman padi.'
    ),
    (
      'IPS', 4, 'Arah mata angin tempat matahari terbit adalah ...',
      '["Barat", "Utara", "Timur", "Selatan"]'::jsonb, 2,
      'Matahari terbit dari arah timur.'
    ),
    (
      'Calistung', 4, 'Bilangan yang ditulis dengan kata “tiga ratus dua puluh lima” adalah ...',
      '["325", "352", "235", "3.025"]'::jsonb, 0,
      'Tiga ratus dua puluh lima ditulis 325.'
    ),
    (
      'Calistung', 4, 'Manakah urutan bilangan dari yang terkecil?',
      '["18, 28, 38", "28, 18, 38", "38, 28, 18", "18, 38, 28"]'::jsonb, 0,
      '18 lebih kecil dari 28, dan 28 lebih kecil dari 38.'
    ),
    (
      'Calistung', 4, 'Kata yang diawali huruf “m” adalah ...',
      '["Sapu", "Mata", "Buku", "Roti"]'::jsonb, 1,
      'Kata mata diawali dengan huruf m.'
    )
)
insert into public.questions (
  subject,
  grade_level,
  prompt,
  options,
  correct_option_index,
  explanation,
  is_published
)
select
  seed.subject,
  seed.grade_level,
  seed.prompt,
  seed.options,
  seed.correct_option_index,
  seed.explanation,
  true
from seed
where not exists (
  select 1
  from public.questions as existing
  where existing.subject = seed.subject
    and existing.grade_level = seed.grade_level
    and existing.prompt = seed.prompt
);
