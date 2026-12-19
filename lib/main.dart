import 'package:flutter/material.dart';

import 'app.dart';
import 'services/app_config.dart';
import 'services/supabase_service.dart';

/// Titik masuk aplikasi Luminusa.
///
/// Urutannya: baca konfigurasi `config.env`, sambungkan Supabase, lalu jalankan UI.
/// Bila kunci Supabase belum diisi, aplikasi tetap terbuka dan menampilkan
/// petunjuk, bukan layar error atau crash.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = await AppConfig.load();
  await SupabaseService.instance.initialize(config);

  runApp(LuminusaApp(config: config));
}
