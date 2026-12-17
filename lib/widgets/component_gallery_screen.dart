import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_avatar.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_chip.dart';
import 'app_text_field.dart';
import 'bottom_action_bar.dart';
import 'state_views.dart';

/// Halaman uji (T03): menampilkan semua komponen bersama dalam satu layar
/// untuk memeriksa tampilan dan konsistensinya di HP.
///
/// Belum terhubung ke menu mana pun. Untuk membukanya saat pengembangan,
/// ganti sementara `home:` di `lib/app.dart` (jangan di-commit).
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  static const _hours = ['15.30', '16.00', '16.30', '17.00'];

  String _selectedHour = _hours.first;
  bool _buttonLoading = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Galeri Komponen')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _Section(
            title: 'Warna',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: const [
                _Swatch('Primary', AppColors.primary),
                _Swatch('Blue', AppColors.brandBlue),
                _Swatch('Purple', AppColors.brandPurple),
                _Swatch('Gold', AppColors.brandGold),
                _Swatch('Navy', AppColors.deepNavy),
                _Swatch('Info', AppColors.infoSurface, darkText: true),
              ],
            ),
          ),
          _Section(
            title: 'Teks',
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Judul besar', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Judul bagian', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Teks isi biasa untuk paragraf.',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Teks keterangan, lebih kecil dan redup.',
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          _Section(
            title: 'Tombol',
            child: Column(
              children: [
                AppPrimaryButton(
                  label: 'Tombol utama',
                  icon: Icons.check,
                  onPressed: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                AppPrimaryButton(
                  label: _buttonLoading ? 'Memuat' : 'Ketuk untuk loading',
                  isLoading: _buttonLoading,
                  onPressed: () async {
                    setState(() => _buttonLoading = true);
                    await Future<void>.delayed(const Duration(seconds: 2));
                    if (mounted) setState(() => _buttonLoading = false);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                const AppPrimaryButton(label: 'Tombol nonaktif'),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(onPressed: () {}, child: const Text('Tombol garis')),
                const SizedBox(height: AppSpacing.sm),
                TextButton(onPressed: () {}, child: const Text('Tombol teks')),
              ],
            ),
          ),
          _Section(
            title: 'Kolom input',
            child: const AppTextField(
              label: 'Catatan untuk pengajar',
              hint: 'Contoh: anak masih bingung soal pecahan',
              maxLines: 3,
            ),
          ),
          _Section(
            title: 'Kartu dan avatar',
            child: Column(
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md - 4),
                  child: Row(
                    children: [
                      const AppAvatar(name: 'Kak Putu Dewi'),
                      const SizedBox(width: AppSpacing.md - 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kak Putu Dewi',
                                style: theme.textTheme.titleMedium),
                            Text('Rp25.000/jam - 0,8 km',
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppMenuTile(
                  icon: Icons.event_note_outlined,
                  title: 'Pesanan saya',
                  subtitle: 'Pantau status sesi belajar anak',
                  onTap: () {},
                ),
                const SizedBox(height: AppSpacing.sm),
                const AppMenuTile(
                  icon: Icons.quiz_outlined,
                  title: 'Bank soal',
                  subtitle: 'Dengan label status',
                  badge: 'Segera',
                ),
              ],
            ),
          ),
          _Section(
            title: 'Chip pilihan',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final hour in _hours)
                  AppChoiceChip(
                    label: hour,
                    selected: hour == _selectedHour,
                    onSelected: () => setState(() => _selectedHour = hour),
                  ),
              ],
            ),
          ),
          _Section(
            title: 'Pesan di halaman',
            child: const Column(
              children: [
                InlineMessage(message: 'Ini pesan informasi.'),
                SizedBox(height: AppSpacing.sm),
                InlineMessage(
                  message: 'Permintaan berhasil dikirim.',
                  kind: MessageKind.success,
                ),
                SizedBox(height: AppSpacing.sm),
                InlineMessage(
                  message: 'Jadwal bentrok, pilih jam lain.',
                  kind: MessageKind.error,
                ),
              ],
            ),
          ),
          _Section(
            title: 'Loading',
            child: const SizedBox(
              height: 120,
              child: LoadingView(message: 'Memuat pesanan...'),
            ),
          ),
          _Section(
            title: 'Data kosong',
            child: SizedBox(
              height: 200,
              child: EmptyStateView(
                title: 'Belum ada pesanan',
                message: 'Pesanan sesi belajar akan muncul di sini.',
                icon: Icons.event_note_outlined,
                actionLabel: 'Cari pengajar',
                onAction: () {},
              ),
            ),
          ),
          _Section(
            title: 'Gagal memuat',
            child: SizedBox(
              height: 220,
              child: ErrorStateView(
                message: 'Periksa koneksi internet lalu coba lagi.',
                onRetry: () {},
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomActionBar(
        caption: 'Total - 1 jam',
        value: 'Rp25.000',
        actionLabel: 'Kirim Permintaan',
        onPressed: () {},
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color, {this.darkText = false});

  final String name;
  final Color color;
  final bool darkText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        name,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: darkText ? AppColors.primaryDark : Colors.white,
        ),
      ),
    );
  }
}
