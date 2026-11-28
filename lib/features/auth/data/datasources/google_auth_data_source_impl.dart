import 'package:google_sign_in/google_sign_in.dart';

import 'google_auth_data_source.dart';

class GoogleAuthDataSourceImpl implements GoogleAuthDataSource {
  GoogleAuthDataSourceImpl({required this.serverClientId});

  final String serverClientId;

  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static Future<void>? _initialization;

  Future<void> _ensureInitialized() async {
    if (serverClientId.isEmpty) {
      throw StateError('GOOGLE_WEB_CLIENT_ID belum dikonfigurasi.');
    }

    if (_initialization != null) {
      await _initialization;
      return;
    }

    final initialization = _googleSignIn.initialize(
      serverClientId: serverClientId,
    );

    _initialization = initialization;

    try {
      await initialization;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  @override
  Future<String?> signIn() async {
    await _ensureInitialized();

    if (!_googleSignIn.supportsAuthenticate()) {
      throw UnsupportedError(
        'Platform ini tidak mendukung Google Authenticate.',
      );
    }

    try {
      // Reset previous Google account selection.
      await _googleSignIn.signOut();

      final account = await _googleSignIn.authenticate();

      final idToken = account.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw StateError('Google tidak memberikan ID Token.');
      }

      return idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }

      throw StateError(error.description ?? error.code.name);
    }
  }

  @override
  Future<void> signOut() async {
    await _ensureInitialized();

    await _googleSignIn.signOut();
  }
}
