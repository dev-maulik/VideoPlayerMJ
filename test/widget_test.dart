import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playall_player/models/media_item.dart';
import 'package:playall_player/providers/library_provider.dart';
import 'package:playall_player/providers/settings_provider.dart';
import 'package:playall_player/screens/browse_screen.dart';
import 'package:playall_player/screens/onboarding_screen.dart';
import 'package:playall_player/screens/playlist_screen.dart';
import 'package:playall_player/screens/settings_screen.dart';
import 'package:playall_player/services/iptv_service.dart';
import 'package:playall_player/services/storage_service.dart';
import 'package:playall_player/services/web_sniffer_service.dart';
import 'package:playall_player/theme/app_theme.dart';
import 'package:playall_player/utils/formatters.dart';
import 'package:playall_player/widgets/glass_bottom_nav.dart';
import 'package:playall_player/widgets/premium_paywall_sheet.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('IPTV M3U parser extracts channels, groups, and logos', () {
    const sampleM3u = '''
#EXTM3U
#EXTINF:-1 tvg-logo="https://example.com/news.png" group-title="News",World News HD
https://stream.example.com/news.m3u8
#EXTINF:-1 group-title="Sports",Sports Arena
http://stream.example.com/sports.ts
''';
    final channels = IptvService.parseM3uContent(sampleM3u);
    expect(channels.length, 2);
    expect(channels[0].name, 'World News HD');
    expect(channels[0].group, 'News');
    expect(channels[0].logoUrl, 'https://example.com/news.png');
    expect(channels[0].streamUrl, 'https://stream.example.com/news.m3u8');
    expect(channels[1].group, 'Sports');
  });

  test('WebSnifferService normalizes URLs and search queries', () {
    expect(
      WebSnifferService.normalizeInput('https://rumble.com'),
      'https://rumble.com',
    );
    expect(
      WebSnifferService.normalizeInput('example.com'),
      'https://example.com',
    );
    expect(
      WebSnifferService.normalizeInput('flutter video player'),
      contains('duckduckgo.com/?q=flutter'),
    );
  });

  test('Formatters classify media paths and format durations', () {
    expect(Formatters.isVideoPath('/movies/demo.mkv'), isTrue);
    expect(Formatters.isVideoPath('/movies/song.flac'), isFalse);
    expect(Formatters.isAudioPath('/music/song.flac'), isTrue);
    expect(Formatters.formatDuration(const Duration(minutes: 4, seconds: 9)), '04:09');
    expect(
      Formatters.formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
    expect(Formatters.formatBytes(1024 * 1024 * 2), '2.0 MB');
  });

  test('MediaItem and AppSettings JSON serialization round-trip', () {
    final item = MediaItem(
      id: 'id-1',
      title: 'Sample MKV',
      pathOrUrl: '/tmp/sample.mkv',
      type: MediaType.video,
      durationMs: 120000,
      positionMs: 45000,
      addedAt: DateTime.utc(2026, 12, 31),
    );
    final decodedItem = MediaItem.fromJson(item.toJson());
    expect(decodedItem.id, item.id);
    expect(decodedItem.title, item.title);
    expect(decodedItem.positionMs, 45000);

    const settings = AppSettings(
      hasCompletedOnboarding: true,
      notificationsEnabled: true,
      isPremium: true,
      selectedPlan: 'Yearly',
      skipDurationSeconds: 15,
      longPress2xSpeed: true,
    );
    final decodedSettings = AppSettings.decode(settings.encode());
    expect(decodedSettings.hasCompletedOnboarding, isTrue);
    expect(decodedSettings.notificationsEnabled, isTrue);
    expect(decodedSettings.isPremium, isTrue);
    expect(decodedSettings.selectedPlan, 'Yearly');
    expect(decodedSettings.skipDurationSeconds, 15);
  });

  testWidgets('Onboarding walkthrough reaches Get Started and delayed paywall close',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    final settingsProv = SettingsProvider(storage);
    final libraryProv = LibraryProvider(storage);
    await settingsProv.load();
    await libraryProv.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: settingsProv),
          ChangeNotifierProvider.value(value: libraryProv),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to PlayAll'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Import & Stream'), findsOneWidget);
    for (int i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Live TV Channels'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Test 2-second delayed close button on PremiumPaywallSheet
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: settingsProv),
          ChangeNotifierProvider.value(value: libraryProv),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: PremiumPaywallSheet(delayCloseButton: true),
          ),
        ),
      ),
    );
    await tester.pump();

    var opacityWidget = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(opacityWidget.opacity, 0.0);

    await tester.pump(const Duration(seconds: 2, milliseconds: 100));
    opacityWidget = tester.widget<AnimatedOpacity>(
      find.byType(AnimatedOpacity),
    );
    expect(opacityWidget.opacity, 1.0);
  });

  testWidgets('PlaylistDetailScreen offers Songs and Videos choices',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    final settingsProv = SettingsProvider(storage);
    final libraryProv = LibraryProvider(storage);
    await settingsProv.load();
    await libraryProv.load();
    final pl = await libraryProv.createPlaylist('mkp');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: settingsProv),
          ChangeNotifierProvider.value(value: libraryProv),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: PlaylistDetailScreen(playlistId: pl.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('mkp'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Songs'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
  });

  testWidgets('GlassBottomNav, BrowseScreen, and SettingsScreen render cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    final settingsProv = SettingsProvider(storage);
    final libraryProv = LibraryProvider(storage);
    await settingsProv.load();
    await libraryProv.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: settingsProv),
          ChangeNotifierProvider.value(value: libraryProv),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: const BrowseScreen(),
            bottomNavigationBar: GlassBottomNav(
              currentIndex: 3,
              onTap: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Youtube With PIP'), findsOneWidget);
    expect(find.text('Video To Mp3'), findsOneWidget);
    expect(find.text('URL Streaming'), findsOneWidget);

    // Focus search field -> scroll view locks (NeverScrollableScrollPhysics)
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    final scroll = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect(scroll.physics, isA<NeverScrollableScrollPhysics>());
    expect(find.text('Done'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storage),
          ChangeNotifierProvider.value(value: settingsProv),
          ChangeNotifierProvider.value(value: libraryProv),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Upgrade'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Playback'), findsOneWidget);
    expect(find.text('Gesture'), findsOneWidget);
  });
}
