import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class PinLockDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool isSetup;
  final bool Function(String pin)? onVerify;

  const PinLockDialog({
    super.key,
    required this.title,
    required this.subtitle,
    this.isSetup = false,
    this.onVerify,
  });

  static Future<String?> showSetup(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const PinLockDialog(
        title: 'Set 4-Digit PIN',
        subtitle: 'Protect your hidden videos & private vault',
        isSetup: true,
      ),
    );
  }

  static Future<bool> showVerify(
    BuildContext context, {
    required bool Function(String pin) verify,
    String title = 'Enter PIN',
    String subtitle = 'Unlock Private Vault',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PinLockDialog(
        title: title,
        subtitle: subtitle,
        isSetup: false,
        onVerify: (pin) => verify(pin),
      ),
    );
    return result == true;
  }

  @override
  State<PinLockDialog> createState() => _PinLockDialogState();
}

class _PinLockDialogState extends State<PinLockDialog> {
  String _pin = '';
  String? _firstPin;
  String? _error;

  void _tapDigit(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _error = null;
      _pin += digit;
    });

    if (_pin.length == 4) {
      if (widget.isSetup) {
        if (_firstPin == null) {
          setState(() {
            _firstPin = _pin;
            _pin = '';
          });
        } else if (_firstPin == _pin) {
          Navigator.of(context).pop(_pin);
        } else {
          setState(() {
            _error = 'PINs did not match. Try again.';
            _firstPin = null;
            _pin = '';
          });
        }
      } else {
        final ok = widget.onVerify?.call(_pin) ?? false;
        if (ok) {
          Navigator.of(context).pop(true);
        } else {
          setState(() {
            _error = 'Incorrect PIN';
            _pin = '';
          });
        }
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeSubtitle = widget.isSetup && _firstPin != null
        ? 'Re-enter PIN to confirm'
        : widget.subtitle;

    return Dialog(
      backgroundColor: AppColors.surfaceElevated,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, color: AppColors.primaryBlue, size: 34),
              const SizedBox(height: 12),
              Text(
                widget.title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                activeSubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (idx) {
                  final filled = idx < _pin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppColors.primaryBlue : Colors.transparent,
                      border: Border.all(
                        color: filled ? AppColors.primaryBlue : AppColors.textMuted,
                        width: 1.5,
                      ),
                    ),
                  );
                }),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.red, fontSize: 12),
                ),
              ],
              const SizedBox(height: 20),
              for (final row in const [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: row.map(_numBtn).toList(),
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(widget.isSetup ? null : false),
                    child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                  _numBtn('0'),
                  IconButton(
                    onPressed: _backspace,
                    icon: const Icon(Icons.backspace_outlined, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numBtn(String digit) {
    return InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: () => _tapDigit(digit),
      child: Container(
        width: 58,
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceHighlight,
          shape: BoxShape.circle,
        ),
        child: Text(
          digit,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
