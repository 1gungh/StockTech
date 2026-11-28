abstract interface class GoogleAuthDataSource {
  Future<String?> signIn();

  Future<void> signOut();
}
