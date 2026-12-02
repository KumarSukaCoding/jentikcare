import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jentikcare_final/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'clears the legacy login cache once and preserves theme settings',
    () async {
      SharedPreferences.setMockInitialValues({
        'nama_kader': 'Kader Lama',
        'wilayah': 'Wilayah Lama',
        'status_login': true,
        'tema': 'dark',
      });

      await StorageService.clearPreviousAccountCache();

      expect(await StorageService.isLoggedIn(), isFalse);
      expect(await StorageService.getName(), isEmpty);
      expect(await StorageService.getRegion(), isEmpty);
      expect((await StorageService.getThemeMode()).name, 'dark');

      await StorageService.saveProfile('ANTON', 'Wilayah Baru');
      await StorageService.clearPreviousAccountCache();

      expect(await StorageService.getName(), 'ANTON');
      expect(await StorageService.getRegion(), 'Wilayah Baru');
    },
  );

  test(
    'registers local accounts and stores only salted password hashes',
    () async {
      SharedPreferences.setMockInitialValues({});

      expect(await StorageService.register('Pengguna', 'password123'), isTrue);
      expect(await StorageService.isLoggedIn(), isTrue);
      expect(await StorageService.getName(), 'Pengguna');

      final prefs = await SharedPreferences.getInstance();
      final storedAccounts = prefs.getString('akun_lokal')!;
      expect(storedAccounts, isNot(contains('password123')));
    },
  );

  test('rejects duplicate usernames and validates local login', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await StorageService.register('Pengguna', 'password123'), isTrue);
    expect(await StorageService.register('pengguna', 'password456'), isFalse);
    expect(await StorageService.login('PENGGUNA', 'wrongpass'), isFalse);
    expect(await StorageService.login('PENGGUNA', 'password123'), isTrue);
  });
}
