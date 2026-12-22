import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_client.dart';
import 'app_config.dart';
import 'auth_service.dart';
import 'catalog_repository.dart';
import 'secure_session_storage.dart';
import 'user_data_repository.dart';

/// Everything that talks to the real backend: Supabase Auth (session in
/// secure storage), the Roomora API, and the user's RLS-protected tables.
///
/// Provided above the app only in live builds. Screens check
/// [LiveBackend.maybeOf]; when it is `null` (tests, previews, builds without
/// configuration) they keep their demo behavior.
class LiveBackend {
  LiveBackend({
    required this.config,
    required this.auth,
    required this.api,
    required this.catalog,
    required this.userData,
  });

  final AppConfig config;
  final AuthService auth;
  final ApiClient api;
  final CatalogRepository catalog;
  final UserDataRepository userData;

  /// Signed-in user's id, or `null` for guests.
  String? get userId => auth.currentUser?.id;

  bool get isSignedIn => userId != null;

  static LiveBackend? maybeOf(BuildContext context) =>
      context.read<LiveBackend?>();

  /// Initializes Supabase (restoring a saved session from secure storage)
  /// and wires the API client to the current access token.
  static Future<LiveBackend> initialize(AppConfig config) async {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureSessionStorage(),
        pkceAsyncStorage: SecureAuthAsyncStorage(),
      ),
    );
    final client = Supabase.instance.client;
    final auth = AuthService(client.auth);
    final api = ApiClient(
      baseUrl: config.apiBaseUrl,
      accessToken: () => auth.accessToken,
    );
    return LiveBackend(
      config: config,
      auth: auth,
      api: api,
      catalog: CatalogRepository(api),
      userData: UserDataRepository(client, api),
    );
  }
}
