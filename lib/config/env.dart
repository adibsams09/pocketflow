/// Supabase connection settings.
///
/// Values are injected at build time with `--dart-define-from-file=env.json`
/// (see `env.example.json` and `docs/SUPABASE_SETUP.md`), so no key is
/// written in the source code or committed to Git.
///
/// Only the public anon / publishable key belongs here.
/// NEVER put the service_role (secret) key in the Flutter app.
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
