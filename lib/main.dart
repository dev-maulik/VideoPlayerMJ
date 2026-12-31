import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:provider/provider.dart';
import 'providers/library_provider.dart';
import 'providers/player_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_shell.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Allows running in test/non-Firebase environments without crashing
  }
  runApp(const PlayAllApp());
}

class PlayAllApp extends StatelessWidget {
  const PlayAllApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = StorageService();
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(storage)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => LibraryProvider(storage)..load(),
        ),
        ChangeNotifierProxyProvider2<LibraryProvider, SettingsProvider,
            PlayerProvider>(
          create: (ctx) => PlayerProvider(
            storage,
            ctx.read<LibraryProvider>(),
            ctx.read<SettingsProvider>(),
          ),
          update: (_, _, _, prev) => prev!,
        ),
      ],
      child: MaterialApp(
        title: 'PlayAll — Video Player All in One',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const HomeShell(),
      ),
    );
  }
}
