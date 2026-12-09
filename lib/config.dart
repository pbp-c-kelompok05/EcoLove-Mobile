/// Base URL of the Django REST Framework backend.
///
/// Defaults to the production PWS deployment and can be overridden with
/// `--dart-define=API_URL=...` (or legacy `API_BASE_URL=...`).
const String _rawApiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://qanita-syafika-ecolove.pws.cs.ui.ac.id/',
  ),
);

final String apiBaseUrl =
    _rawApiUrl.endsWith('/') ? _rawApiUrl : '$_rawApiUrl/';
