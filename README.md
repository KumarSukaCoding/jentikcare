# jentikcare_final

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Akun lokal

Pengguna dapat mendaftar dengan username dan password langsung dari halaman
login. Akun disimpan di perangkat/browser yang digunakan; akun dan data tidak
tersinkron ke perangkat lain. Data JentikCare pada satu perangkat dipakai
bersama oleh akun-akun lokal di perangkat tersebut. Password disimpan sebagai
hash bersalt, bukan teks biasa. Cache sesi akun lama dihapus satu kali saat
aplikasi diperbarui.

Akun lokal tidak menggantikan autentikasi server dan tidak menyediakan
pemulihan password. Gunakan backend bila memerlukan sinkronisasi atau
perlindungan data tingkat server.
