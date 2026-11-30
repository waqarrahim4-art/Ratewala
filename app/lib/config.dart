// App settings that change between builds.

/// Address of our price server, e.g. `https://ratewala-api.NAME.workers.dev`
/// Set at build time:  flutter build apk --dart-define=API_BASE=https://...
/// When empty, the app shows clearly-marked SAMPLE prices (for previews only).
const String apiBase = String.fromEnvironment('API_BASE');

/// Link put on every WhatsApp share card.
const String downloadLink = String.fromEnvironment(
  'DOWNLOAD_LINK',
  defaultValue: 'https://play.google.com/store/apps/details?id=pk.ratewala.app',
);

/// AdMob banner id. Defaults to Google's official TEST id (safe to use while building).
/// Replace with your real id from AdMob before publishing.
const String admobBannerId = String.fromEnvironment(
  'ADMOB_BANNER_ID',
  defaultValue: 'ca-app-pub-3940256099942544/6300978111',
);
