import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../config/app_config.dart';

class IapState {
  final bool available;
  final bool loading;
  final bool purchasePending;
  final Map<String, ProductDetails> productsById;
  final String? statusMessage;

  const IapState({
    this.available = false,
    this.loading = false,
    this.purchasePending = false,
    this.productsById = const {},
    this.statusMessage,
  });

  IapState copyWith({
    bool? available,
    bool? loading,
    bool? purchasePending,
    Map<String, ProductDetails>? productsById,
    String? statusMessage,
    bool clearStatus = false,
  }) {
    return IapState(
      available: available ?? this.available,
      loading: loading ?? this.loading,
      purchasePending: purchasePending ?? this.purchasePending,
      productsById: productsById ?? this.productsById,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class IapService extends ChangeNotifier {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  IapState _state = const IapState();
  IapState get state => _state;

  final void Function(String planName)? onPlanActivated;
  final void Function(String error)? onPurchaseError;

  IapService({this.onPlanActivated, this.onPurchaseError});

  static String productIdForPlan(String planName) {
    switch (planName) {
      case 'Monthly':
        return AppConfig.iapMonthlyId;
      case 'LifeTime':
        return AppConfig.iapLifetimeId;
      case 'Yearly':
      default:
        return AppConfig.iapYearlyId;
    }
  }

  static String planNameForProductId(String productId) {
    if (productId == AppConfig.iapMonthlyId) return 'Monthly';
    if (productId == AppConfig.iapLifetimeId) return 'LifeTime';
    return 'Yearly';
  }

  Future<void> initialize() async {
    if (kIsWeb) return;
    _state = _state.copyWith(loading: true, clearStatus: true);
    notifyListeners();

    try {
      final available = await _iap.isAvailable();
      if (!available) {
        _state = _state.copyWith(
          available: false,
          loading: false,
          statusMessage: 'App Store is unavailable on this device/simulator.',
        );
        notifyListeners();
        return;
      }

      _sub?.cancel();
      _sub = _iap.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (Object err) {
          _state = _state.copyWith(
            purchasePending: false,
            statusMessage: err.toString(),
          );
          notifyListeners();
          onPurchaseError?.call(err.toString());
        },
      );

      final response =
          await _iap.queryProductDetails(AppConfig.allIapProductIds);
      final map = <String, ProductDetails>{
        for (final p in response.productDetails) p.id: p,
      };

      _state = _state.copyWith(
        available: true,
        loading: false,
        productsById: map,
        statusMessage: response.notFoundIDs.isNotEmpty
            ? 'Configure ${response.notFoundIDs.join(", ")} in App Store Connect to display live pricing.'
            : null,
      );
      notifyListeners();
    } catch (e) {
      _state = _state.copyWith(
        available: false,
        loading: false,
        statusMessage: 'StoreKit init skipped: $e',
      );
      notifyListeners();
    }
  }

  Future<void> buyPlan(String planName) async {
    final productId = productIdForPlan(planName);
    final product = _state.productsById[productId];
    if (product == null) {
      _state = _state.copyWith(
        statusMessage:
            'Product "$productId" not found in App Store Connect yet.',
      );
      notifyListeners();
      onPurchaseError?.call(
        'Product "$productId" is not configured in App Store Connect yet.',
      );
      return;
    }

    _state = _state.copyWith(purchasePending: true, clearStatus: true);
    notifyListeners();

    final param = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() async {
    if (!_state.available) {
      onPurchaseError?.call('App Store is unavailable to restore purchases.');
      return;
    }
    _state = _state.copyWith(purchasePending: true, clearStatus: true);
    notifyListeners();
    await _iap.restorePurchases();
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _state = _state.copyWith(purchasePending: true);
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final plan = planNameForProductId(purchase.productID);
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _state = _state.copyWith(
            purchasePending: false,
            statusMessage: 'Premium unlocked ($plan)',
          );
          notifyListeners();
          onPlanActivated?.call(plan);
          break;
        case PurchaseStatus.error:
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          final msg = purchase.error?.message ?? 'Purchase failed.';
          _state = _state.copyWith(
            purchasePending: false,
            statusMessage: msg,
          );
          notifyListeners();
          onPurchaseError?.call(msg);
          break;
        case PurchaseStatus.canceled:
          _state = _state.copyWith(
            purchasePending: false,
            statusMessage: 'Purchase cancelled.',
          );
          notifyListeners();
          break;
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
