/// Versi yang terpasang, diisi saat build: --dart-define=BUILD=7des.2 (APK) atau kosong ("dev").
const appBuild = String.fromEnvironment('BUILD', defaultValue: 'dev');
