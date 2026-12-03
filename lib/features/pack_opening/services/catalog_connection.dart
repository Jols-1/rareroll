/// Public project identity only. Administrator credentials never enter the app.
abstract final class CatalogConnection {
  static const projectUrl = 'https://bimbaptpquotgbrlooze.supabase.co';
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_pU2UJVpmSwn8KEWhU4926w_MCdYEj4d',
  );
  static Uri get endpoint => Uri.parse(
    const String.fromEnvironment(
      'CATALOG_URL',
      defaultValue: '$projectUrl/rest/v1/rpc/rr_catalog_v1',
    ),
  );
}
