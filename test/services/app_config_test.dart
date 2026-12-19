import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/services/app_config.dart';

void main() {
  test(
    'loads Supabase configuration from the packaged config.env asset',
    () async {
      final config = await AppConfig.load();

      expect(config.envFileLoaded, isTrue);
    },
  );
}
