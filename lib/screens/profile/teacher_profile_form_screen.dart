import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_failure.dart';
import '../../providers/auth_provider.dart';
import '../../services/location_service.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_views.dart';

/// Form profil pengajar (Slice A - T07).
///
/// Menyimpan bio, mapel, tarif, dan lokasi ke tabel profiles via AuthProvider.
class TeacherProfileFormScreen extends StatefulWidget {
  const TeacherProfileFormScreen({super.key, this.locationService});

  final LocationService? locationService;

  @override
  State<TeacherProfileFormScreen> createState() =>
      _TeacherProfileFormScreenState();
}

class _TeacherProfileFormScreenState extends State<TeacherProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  final _rateController = TextEditingController();
  final _locationController = TextEditingController();
  final _subjectController = TextEditingController();
  double? _latitude;
  double? _longitude;

  final List<String> _subjects = <String>[];
  bool _initialized = false;

  static const List<String> _suggestions = <String>[
    'Matematika',
    'Bahasa Indonesia',
    'Bahasa Inggris',
    'IPA',
    'IPS',
    'Calistung',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _rateController.dispose();
    _locationController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  void _initFromProfile() {
    if (_initialized) return;
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    _nameController.text = profile.fullName;
    _phoneController.text = profile.phone ?? '';
    _bioController.text = profile.bio ?? '';
    _rateController.text = profile.hourlyRate?.toString() ?? '';
    _locationController.text = profile.locationName ?? '';
    _latitude = profile.latitude;
    _longitude = profile.longitude;
    _subjects
      ..clear()
      ..addAll(profile.subjects);
    _initialized = true;
  }

  void _addSubject([String? raw]) {
    final value = (raw ?? _subjectController.text).trim();
    if (value.isEmpty) return;
    final exists = _subjects.any((s) => s.toLowerCase() == value.toLowerCase());
    if (!exists) {
      setState(() => _subjects.add(value));
    }
    _subjectController.clear();
  }

  void _removeSubject(String subject) {
    setState(() => _subjects.remove(subject));
  }

  String? _validateRate(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Tarif belum diisi.';
    final number = int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (number == null || number <= 0) return 'Masukkan tarif berupa angka.';
    if (number < 10000) return 'Tarif minimal Rp 10.000.';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final provider = context.read<AuthProvider>();
    if (provider.isBusy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_subjects.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Pilih atau tambah minimal 1 mata pelajaran.'),
          ),
        );
      return;
    }

    final rate = int.parse(
      _rateController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final ok = await provider.saveTeacherProfile(
      fullName: _nameController.text,
      phone: _phoneController.text,
      bio: _bioController.text,
      subjects: List<String>.from(_subjects),
      hourlyRate: rate,
      locationName: _locationController.text,
      latitude: _latitude,
      longitude: _longitude,
    );

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profil pengajar disimpan.')),
        );
      Navigator.of(context).pop();
    }
  }

  Future<void> _captureLocation() async {
    if (context.read<AuthProvider>().isBusy) return;
    try {
      final position = await (widget.locationService ?? LocationService())
          .getCurrentPosition();
      if (!mounted) return;
      final label =
          'GPS ${position.latitude.toStringAsFixed(5)}, '
          '${position.longitude.toStringAsFixed(5)}';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Gunakan lokasi saat ini?'),
          content: Text('$label akan disimpan sebagai lokasi mengajar.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Gunakan lokasi'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationController.text = label;
      });
    } on AppFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Lokasi gagal diperoleh. Coba lagi.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    _initFromProfile();
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil pengajar')),
        body: const EmptyStateView(
          title: 'Belum masuk',
          message: 'Masuk terlebih dahulu untuk mengisi profil.',
          icon: Icons.person_off_outlined,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lengkapi profil pengajar')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Profil ini akan dilihat orang tua saat mencari pengajar.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (provider.errorMessage != null) ...[
            InlineMessage(
              message: provider.errorMessage!,
              kind: MessageKind.error,
              onDismiss: provider.clearMessages,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Nama lengkap',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'Nama minimal 3 huruf.'
                      : null,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Nomor WhatsApp/HP',
                  hint: '08xxxxxxxxxx',
                  controller: _phoneController,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.isEmpty) return 'Nomor HP belum diisi.';
                    if (text.length < 9) return 'Nomor HP tidak valid.';
                    return null;
                  },
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Bio singkat',
                  hint: 'Contoh: Mahasiswa PGSD, sabar mengajar anak SD kelas 1-3.',
                  controller: _bioController,
                  prefixIcon: Icons.edit_note_outlined,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 4,
                  validator: (v) => (v == null || v.trim().length < 15)
                      ? 'Bio minimal 15 karakter agar orang tua lebih yakin.'
                      : null,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Mata pelajaran', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final subject in _suggestions)
                      FilterChip(
                        label: Text(subject),
                        selected: _subjects.any(
                          (s) => s.toLowerCase() == subject.toLowerCase(),
                        ),
                        onSelected: provider.isBusy
                            ? null
                            : (selected) {
                                if (selected) {
                                  _addSubject(subject);
                                } else {
                                  final match = _subjects.firstWhere(
                                    (s) =>
                                        s.toLowerCase() ==
                                        subject.toLowerCase(),
                                    orElse: () => subject,
                                  );
                                  _removeSubject(match);
                                }
                              },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _subjectController,
                        enabled: !provider.isBusy,
                        decoration: const InputDecoration(
                          labelText: 'Tambah mapel lain',
                          hintText: 'Contoh: IPAS',
                          prefixIcon: Icon(Icons.add),
                        ),
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: _addSubject,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filledTonal(
                      onPressed: provider.isBusy ? null : _addSubject,
                      icon: const Icon(Icons.add),
                      tooltip: 'Tambah',
                    ),
                  ],
                ),
                if (_subjects.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final subject in _subjects)
                        InputChip(
                          label: Text(subject),
                          onDeleted: provider.isBusy
                              ? null
                              : () => _removeSubject(subject),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Tarif per sesi (Rp)',
                  hint: '50000',
                  controller: _rateController,
                  prefixIcon: Icons.payments_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: _validateRate,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Lokasi/area mengajar',
                  hint: 'Contoh: Denpasar Selatan, Sesetan',
                  controller: _locationController,
                  prefixIcon: Icons.location_on_outlined,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'Lokasi belum diisi.'
                      : null,
                  enabled: !provider.isBusy,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: provider.isBusy ? null : _captureLocation,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Gunakan lokasi GPS'),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  label: 'Simpan profil',
                  icon: Icons.save_outlined,
                  isLoading: provider.isBusy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
