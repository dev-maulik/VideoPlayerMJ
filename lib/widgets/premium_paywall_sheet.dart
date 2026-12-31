import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../providers/settings_provider.dart';
import '../services/iap_service.dart';
import '../theme/app_theme.dart';

class PremiumPaywallSheet extends StatefulWidget {
  final bool delayCloseButton;

  const PremiumPaywallSheet({super.key, this.delayCloseButton = false});

  static Future<void> show(
    BuildContext context, {
    bool delayCloseButton = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: !delayCloseButton,
      enableDrag: !delayCloseButton,
      backgroundColor: Colors.transparent,
      builder: (_) => PremiumPaywallSheet(delayCloseButton: delayCloseButton),
    );
  }

  static Future<bool> requirePremium(BuildContext context) async {
    final settingsProv = context.read<SettingsProvider>();
    if (settingsProv.settings.isPremium) return true;
    await show(context);
    if (!context.mounted) return false;
    return context.read<SettingsProvider>().settings.isPremium;
  }

  @override
  State<PremiumPaywallSheet> createState() => _PremiumPaywallSheetState();
}

class _PremiumPaywallSheetState extends State<PremiumPaywallSheet> {
  String _selectedPlan = 'Yearly';
  late final IapService _iapService;
  bool _showCloseButton = true;
  Timer? _closeDelayTimer;

  static const _fallbackPlans = [
    _PlanOption(
      name: 'Monthly',
      price: '₹299.00',
      sub: '3 Day Free',
      badge: null,
    ),
    _PlanOption(
      name: 'Yearly',
      price: '₹1,299.00',
      sub: '7 Day Free',
      badge: 'MOST POPULAR',
    ),
    _PlanOption(
      name: 'LifeTime',
      price: '₹1,999.00',
      sub: 'One time',
      badge: null,
    ),
  ];

  static const _features = [
    (
      Icons.block_rounded,
      'Remove All Ads',
      'Enjoy videos without ads or interruptions',
    ),
    (
      Icons.play_circle_fill_rounded,
      'Play All Video Formats',
      'Play MP4, MKV, AVI, MOV, and more in stunning 4K Ultra HD',
    ),
    (
      Icons.cast_rounded,
      'Cast to TV',
      'Watch your videos on the big screen with AirPlay and Google Cast.',
    ),
    (
      Icons.cloud_rounded,
      'Cloud Streaming',
      'Stream videos directly from Dropbox, Box, and other cloud services',
    ),
    (
      Icons.tv_rounded,
      'Unlimited IPTV Playlists',
      'Add unlimited M3U playlists and stream your favorite live TV channels.',
    ),
    (
      Icons.picture_in_picture_alt_rounded,
      'Picture-in-Picture',
      'Keep videos playing while you browse, work, or use other apps',
    ),
    (
      Icons.folder_rounded,
      'Manage Your Folders',
      'Create and organize folders to keep your video library organized',
    ),
    (
      Icons.bookmark_rounded,
      'Unlimited Bookmarks',
      'Save unlimited video moments and jump back anytime',
    ),
    (
      Icons.closed_caption_rounded,
      'Download Subtitles',
      'Search and download subtitles for your videos with ease',
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.delayCloseButton) {
      _showCloseButton = false;
      _closeDelayTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showCloseButton = true);
      });
    }
    _iapService = IapService(
      onPlanActivated: (plan) async {
        if (!mounted) return;
        await context.read<SettingsProvider>().activatePremium(plan);
        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PlayAll Premium ($plan) unlocked!')),
        );
      },
      onPurchaseError: (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      },
    );
    _iapService.addListener(_onIapChange);
    _iapService.initialize();
  }

  void _onIapChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _closeDelayTimer?.cancel();
    _iapService.removeListener(_onIapChange);
    _iapService.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final settingsProv = context.watch<SettingsProvider>();
    final isPro = settingsProv.settings.isPremium;
    final iap = _iapService.state;

    return PopScope(
      canPop: _showCloseButton,
      child: Container(
        height: widget.delayCloseButton
            ? MediaQuery.of(context).size.height
            : MediaQuery.of(context).size.height * 0.94,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF191D26), Color(0xFF0E1014)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: widget.delayCloseButton
              ? BorderRadius.zero
              : const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: widget.delayCloseButton,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedOpacity(
                      opacity: _showCloseButton ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 250),
                      child: IgnorePointer(
                        ignoring: !_showCloseButton,
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded,
                                size: 18, color: Colors.white70),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                        children: [
                          TextSpan(
                            text: 'Video Player ',
                            style: TextStyle(color: Colors.white),
                          ),
                          TextSpan(
                            text: 'Premium!',
                            style: TextStyle(color: AppColors.premiumPurple),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Unlock premium features for a powerful video experience.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Plans Row (uses live App Store price when StoreKit responds)
                    Row(
                      children: _fallbackPlans.map((plan) {
                        final selected = _selectedPlan == plan.name;
                        final productId = IapService.productIdForPlan(plan.name);
                        final storeProduct = iap.productsById[productId];
                        final displayPrice = storeProduct?.price ?? plan.price;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _selectedPlan = plan.name),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.topCenter,
                                children: [
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 18, horizontal: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.primaryBlue
                                            : AppColors.border,
                                        width: selected ? 1.8 : 0.8,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          plan.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          displayPrice,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          plan.sub,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (plan.badge != null)
                                    Positioned(
                                      top: -10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryBlue,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          plan.badge!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _selectedPlan == 'Yearly'
                            ? '7 Day Free Trial'
                            : (_selectedPlan == 'Monthly'
                                ? '3 Day Free Trial'
                                : 'Lifetime Unlock'),
                        style: const TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border, width: 0.7),
                      ),
                      child: Column(
                        children: _features.map((f) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(f.$1,
                                    color: AppColors.primaryBlue, size: 22),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        f.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        f.$3,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: const BoxDecoration(
                color: Color(0xFF0E1014),
                border: Border(
                    top: BorderSide(color: AppColors.border, width: 0.5)),
              ),
              child: Column(
                children: [
                  const Text(
                    'All Subscriptions start with a free trial. Cancel anytime.',
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: iap.purchasePending
                          ? null
                          : () => _iapService.buyPlan(_selectedPlan),
                      child: iap.purchasePending
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isPro
                                  ? 'Premium Active (${settingsProv.settings.selectedPlan ?? _selectedPlan})'
                                  : (_selectedPlan == 'LifeTime'
                                      ? 'Unlock Lifetime'
                                      : 'Start Free Trial'),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => _openUrl(AppConfig.termsOfUseUrl),
                        child: const Text(
                          'Terms of Use',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: iap.purchasePending
                            ? null
                            : _iapService.restorePurchases,
                        child: const Text(
                          'Restore',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openUrl(AppConfig.privacyPolicyUrl),
                        child: const Text(
                          'Privacy Policy',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _PlanOption {
  final String name;
  final String price;
  final String sub;
  final String? badge;

  const _PlanOption({
    required this.name,
    required this.price,
    required this.sub,
    required this.badge,
  });
}
