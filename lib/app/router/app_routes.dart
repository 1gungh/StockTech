abstract final class AppRoutes {
  // Application entry
  static const splash = '/splash';
  static const welcome = '/welcome';

  // Onboarding
  static const onboarding = '/onboarding';
  static const onboardingReview = '/onboarding/review';

  // Authentication
  static const login = '/login';
  static const register = '/register';

  // Main navigation
  static const home = '/home';
  static const market = '/market';
  static const aiAnalysis = '/ai';
  static const strategyLab = '/strategy';
  static const watchlist = '/watchlist';

  // Supporting pages
  static const profile = '/home/profile';
  static const stockDetail = '/stock/:ticker';

  static String stock(String ticker) {
    return '/stock/${Uri.encodeComponent(ticker)}';
  }
}
