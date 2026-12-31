import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'video_player_screen.dart';

class VaultIntroScreen extends StatelessWidget {
  const VaultIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Private Vault')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF38BDF8), AppColors.primaryBlue],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.play_arrow_rounded,
                          size: 46, color: Colors.white),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.indigo,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.key_rounded,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Keep your videos private',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hide and lock videos with Face ID, Touch ID, or passcode.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 210,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const SetupPrivateVaultScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Set Up Vault',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SetupPrivateVaultScreen extends StatefulWidget {
  const SetupPrivateVaultScreen({super.key});

  @override
  State<SetupPrivateVaultScreen> createState() =>
      _SetupPrivateVaultScreenState();
}

class _SetupPrivateVaultScreenState extends State<SetupPrivateVaultScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _answerCtrl = TextEditingController();
  bool _useFaceId = true;
  String _question = "What is your mother's name?";

  static const _questions = [
    "What is your mother's name?",
    'What was your first school?',
    'What is your favorite movie?',
    'What city were you born in?',
  ];

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveVault() async {
    final pin = _passCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    if (pin.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter at least a 4-digit passcode.')),
      );
      return;
    }
    if (pin != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passcodes do not match.')),
      );
      return;
    }
    await context.read<SettingsProvider>().setupVault(
          pin: pin,
          faceIdEnabled: _useFaceId,
          recoveryQuestion: _question,
          recoveryAnswer: _answerCtrl.text,
        );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HiddenVaultScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Set Up Private Vault'),
        actions: [
          TextButton(
            onPressed: _saveVault,
            child: const Text(
              'Done',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Private Vault Passcode',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Passcode',
                    hintText: 'Required (4+ digits)',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Confirm',
                    hintText: 'Required',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SwitchListTile(
              title: const Text('Use Face ID / Touch ID'),
              value: _useFaceId,
              onChanged: (v) => setState(() => _useFaceId = v),
            ),
          ),
          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Vault Recovery',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _question,
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  items: _questions
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _question = v);
                  },
                ),
                const Divider(),
                TextField(
                  controller: _answerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Answer',
                    hintText: 'Enter answer',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'If you forget your vault passcode, this question will be used to recover access. Keep your answer safe and memorable.',
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class HiddenVaultScreen extends StatelessWidget {
  const HiddenVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final hidden = lib.hiddenVideos;

    return Scaffold(
      appBar: AppBar(title: const Text('Private Vault')),
      body: hidden.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.security_rounded,
                        size: 54, color: AppColors.indigo),
                    SizedBox(height: 12),
                    Text(
                      'Your Private Vault is Empty',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Use the menu on any video to move it into your locked vault.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: hidden.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final item = hidden[idx];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 0.6),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.lock_open_rounded,
                        color: AppColors.indigo),
                    title: Text(item.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      Formatters.formatBytes(item.fileSizeBytes),
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    trailing: TextButton(
                      onPressed: () => lib.toggleHidden(item.id),
                      child: const Text('Unhide'),
                    ),
                    onTap: () {
                      context
                          .read<PlayerProvider>()
                          .playMedia(item, queue: hidden);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => VideoPlayerScreen(item: item),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
