class AppConfig {
  static const String bundleId = 'com.playall.videoplayer';

  // App Store Connect In-App Purchase Product IDs
  static const String iapMonthlyId = 'com.playall.videoplayer.monthly';
  static const String iapYearlyId = 'com.playall.videoplayer.yearly';
  static const String iapLifetimeId = 'com.playall.videoplayer.lifetime';

  static const Set<String> allIapProductIds = {
    iapMonthlyId,
    iapYearlyId,
    iapLifetimeId,
  };

  // OpenSubtitles REST API v1 Consumer Key
  static const String defaultOpenSubtitlesApiKey =
      'x22FpMGX00UDyA3YajD7wVcRyyevudkd';

  // Legal links
  static const String termsOfUseUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const String privacyPolicyUrl =
      'https://chief-cheque-627.notion.site/Privacy-Policy-2cc6adfdb3748165bbe8d7157b25aaa0';
}
