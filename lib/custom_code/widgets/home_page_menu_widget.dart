// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class HomePageMenuWidget extends StatefulWidget {
  const HomePageMenuWidget({
    super.key,
    this.width,
    this.height,
    this.onLimitationsTap,
    this.onProceduresTap,
    this.onCockpitLayoutTap,
    this.onExamTap,
    this.onTermsOfUseTap,
    this.onPrivacyPolicyTap,
    this.onContactUsTap,
  });

  final double? width;
  final double? height;
  final Future Function()? onLimitationsTap;
  final Future Function()? onProceduresTap;
  final Future Function()? onCockpitLayoutTap;
  final Future Function()? onExamTap;
  final Future Function()? onTermsOfUseTap;
  final Future Function()? onPrivacyPolicyTap;
  final Future Function()? onContactUsTap;

  @override
  State<HomePageMenuWidget> createState() => _HomePageMenuWidgetState();
}

class _HomePageMenuWidgetState extends State<HomePageMenuWidget> {
  // RevenueCat Config (B737 Instructor - Clean Setup)
  static const String _kAppleApiKey = 'appl_WmHQmYtXGnZVOknNPFomaGBjYFU';
  static const String _kProEntitlementId = 'b737_instructor_pro';
  static const String _kDefaultLifetimePackageId = '\u0024rc_lifetime';
  static const String _kDirectProductId = 'com.b737instructor.lifetime';

  // B737 Instructor Palette
  static const Color _kBgColor = Color(0xFF0B132B);
  static const Color _kCardColor = Color(0xFF1C2541);
  static const Color _kCardElevated = Color(0xFF243052);
  static const Color _kBorderColor = Color(0xFF3A506B);
  static const Color _kAccentColor = Color(0xFF5BC0BE);
  static const Color _kTextColor = Color(0xFFFFFFFF);
  static const Color _kSubTextColor = Color(0xFFA1A1AA);
  static const Color _kSuccessTeal = Color(0xFF34D399);

  // Persist confirmed purchase across widget rebuilds in session
  static bool _sessionProConfirmed = false;

  // Navigation & Pending Action
  bool _showPaywall = false;
  Future Function()? _pendingAction;

  // RevenueCat State
  bool _isPro = _sessionProConfirmed;
  bool _listenerAttached = false;
  bool _isLoadingOfferings = false;
  bool _isPurchasing = false;
  bool _isRestoring = false;
  Package? _lifetimePackage;
  StoreProduct? _directProduct;
  String? _livePriceString;
  String? _lastLoadError;

  // Toast State
  String? _toastMessage;
  Color _toastAccent = _kAccentColor;
  IconData _toastIcon = Icons.info_outline_rounded;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _initRevenueCatCheck();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    if (_listenerAttached && !kIsWeb) {
      try {
        Purchases.removeCustomerInfoUpdateListener(_onCustomerInfoUpdated);
      } catch (_) {}
      _listenerAttached = false;
    }
    super.dispose();
  }

  // ===========================================================================
  // REVENUECAT SYNC & BULLETPROOF UNLOCK
  // ===========================================================================
  bool _hasProAccess(CustomerInfo info) {
    if (info.entitlements.active.containsKey(_kProEntitlementId)) {
      return true;
    }
    if (info.entitlements.active.isNotEmpty) {
      return true;
    }
    final String? loadedProductId =
        _lifetimePackage?.storeProduct.identifier ?? _directProduct?.identifier;
    if (info.allPurchasedProductIdentifiers.contains(_kDirectProductId) ||
        (loadedProductId != null &&
            info.allPurchasedProductIdentifiers.contains(loadedProductId))) {
      return true;
    }
    for (final StoreTransaction tx in info.nonSubscriptionTransactions) {
      if (tx.productIdentifier == _kDirectProductId ||
          (loadedProductId != null &&
              tx.productIdentifier == loadedProductId)) {
        return true;
      }
    }
    return false;
  }

  CustomerInfo? _extractCustomerInfo(dynamic result) {
    if (result is CustomerInfo) {
      return result;
    }
    try {
      final dynamic info = result.customerInfo;
      if (info is CustomerInfo) {
        return info;
      }
    } catch (_) {}
    return null;
  }

  void _onCustomerInfoUpdated(CustomerInfo info) {
    final bool hasPro = _hasProAccess(info);
    if (hasPro) {
      _sessionProConfirmed = true;
    }
    if (!mounted) return;
    if (hasPro || !_sessionProConfirmed) {
      if (_isPro != hasPro) {
        setState(() => _isPro = hasPro);
      }
    }
  }

  Future<void> _unlockProAccess({required String message}) async {
    _sessionProConfirmed = true;
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    final Future Function()? nextAction = _showPaywall ? _pendingAction : null;
    setState(() {
      _isPro = true;
      _showPaywall = false;
      _pendingAction = null;
    });
    _showToast(message, isSuccess: true);
    if (nextAction != null) {
      await nextAction();
    }
  }

  Future<bool> _ensureConfigured() async {
    if (kIsWeb) return false;
    try {
      final bool configured = await Purchases.isConfigured;
      if (!configured) {
        await Purchases.configure(PurchasesConfiguration(_kAppleApiKey));
      }
      if (!_listenerAttached) {
        Purchases.addCustomerInfoUpdateListener(_onCustomerInfoUpdated);
        _listenerAttached = true;
      }
      return true;
    } catch (e) {
      _lastLoadError = 'Config error: $e';
      return false;
    }
  }

  Future<void> _initRevenueCatCheck() async {
    if (kIsWeb) return;
    if (!await _ensureConfigured()) return;
    await Future.wait([
      _refreshEntitlementStatus(forceFresh: true),
      _loadLifetimeOffering(),
    ]);
  }

  Future<bool> _refreshEntitlementStatus({bool forceFresh = false}) async {
    if (!await _ensureConfigured()) return _isPro;
    try {
      if (forceFresh) {
        try {
          await Purchases.invalidateCustomerInfoCache();
        } catch (_) {}
      }
      final CustomerInfo info = await Purchases.getCustomerInfo();
      final bool hasPro = _hasProAccess(info);
      if (hasPro) {
        _sessionProConfirmed = true;
      }
      if (mounted && (hasPro || !_sessionProConfirmed)) {
        setState(() => _isPro = hasPro);
      }
      return hasPro || _sessionProConfirmed;
    } catch (_) {
      return _isPro;
    }
  }

  Future<void> _loadLifetimeOffering() async {
    if (!await _ensureConfigured()) return;
    if (mounted) {
      setState(() {
        _isLoadingOfferings = true;
        _lastLoadError = null;
      });
    }
    try {
      final Offerings offerings = await Purchases.getOfferings();
      final Offering? targetOffering = offerings.current ??
          offerings.getOffering('default') ??
          (offerings.all.values.isNotEmpty ? offerings.all.values.first : null);

      if (targetOffering != null) {
        final Package? pkg = targetOffering.lifetime ??
            targetOffering.getPackage(_kDefaultLifetimePackageId) ??
            (targetOffering.availablePackages.isNotEmpty
                ? targetOffering.availablePackages.first
                : null);

        if (pkg != null && mounted) {
          setState(() {
            _lifetimePackage = pkg;
            _livePriceString = pkg.storeProduct.priceString;
            _lastLoadError = null;
          });
          return;
        }
      }

      final List<StoreProduct> directProducts = await Purchases.getProducts(
        [_kDirectProductId],
        productCategory: ProductCategory.nonSubscription,
      );

      if (directProducts.isNotEmpty && mounted) {
        setState(() {
          _directProduct = directProducts.first;
          _livePriceString = directProducts.first.priceString;
          _lastLoadError = null;
        });
        return;
      }

      _lastLoadError = 'Apple returned 0 products for $_kDirectProductId';
    } on PlatformException catch (e) {
      final String detail = e.message ?? e.details?.toString() ?? 'Load error';
      _lastLoadError = 'RC [${e.code}]: $detail';
    } catch (e) {
      _lastLoadError = 'Load error: $e';
    } finally {
      if (mounted) {
        setState(() => _isLoadingOfferings = false);
      }
    }
  }

  Future<void> _handlePurchaseLifetime() async {
    if (_isPurchasing || _isRestoring) return;
    if (kIsWeb) {
      _showToast('Purchases are available on iOS devices.');
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isPurchasing = true);

    try {
      if (_lifetimePackage == null && _directProduct == null) {
        await _loadLifetimeOffering();
      }
      final Package? pkg = _lifetimePackage;
      final StoreProduct? direct = _directProduct;

      if (pkg == null && direct == null) {
        if (mounted) {
          _showToast(
            _lastLoadError ??
                'Unable to load product right now. Please try again.',
            isError: true,
          );
        }
        return;
      }

      final dynamic purchaseResult = (pkg != null)
          ? await Purchases.purchasePackage(pkg)
          : await Purchases.purchaseStoreProduct(direct!);

      final CustomerInfo? directInfo = _extractCustomerInfo(purchaseResult);
      bool hasPro = directInfo != null && _hasProAccess(directInfo);
      if (!hasPro) {
        hasPro = await _refreshEntitlementStatus(forceFresh: true);
      }

      await _unlockProAccess(
        message: 'Lifetime Pro unlocked. Welcome aboard.',
      );
    } on PlatformException catch (e) {
      final PurchasesErrorCode code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
        try {
          await Purchases.invalidateCustomerInfoCache();
        } catch (_) {}
        try {
          final CustomerInfo restoredInfo = await Purchases.restorePurchases();
          if (_hasProAccess(restoredInfo)) {
            await _unlockProAccess(
              message: 'Purchase restored. Full access unlocked.',
            );
            return;
          }
        } catch (_) {}
      }
      if (code != PurchasesErrorCode.purchaseCancelledError && mounted) {
        final String errMsg = e.message ?? 'Please try again.';
        _showToast('Purchase error [${e.code}]: $errMsg', isError: true);
      }
    } catch (e) {
      if (mounted) {
        _showToast('Error: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
      }
    }
  }

  Future<void> _handleRestorePurchases() async {
    if (_isRestoring || _isPurchasing) return;
    if (kIsWeb) {
      _showToast('Restore is available on iOS devices.');
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isRestoring = true);

    try {
      if (!await _ensureConfigured()) return;
      try {
        await Purchases.invalidateCustomerInfoCache();
      } catch (_) {}

      final CustomerInfo info = await Purchases.restorePurchases();
      final bool hasPro = _hasProAccess(info);
      if (!mounted) return;

      if (hasPro) {
        await _unlockProAccess(
          message: 'Purchase restored. Full access unlocked.',
        );
      } else {
        _showToast('No previous purchase found for this account.');
      }
    } catch (_) {
      if (mounted) {
        _showToast(
          'Restore failed. Check your connection and try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  void _showToast(
    String message, {
    bool isSuccess = false,
    bool isError = false,
  }) {
    _toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _toastMessage = message;
      _toastAccent = isSuccess
          ? _kSuccessTeal
          : isError
              ? const Color(0xFFFF5252)
              : _kAccentColor;
      _toastIcon = isSuccess
          ? Icons.check_circle_outline_rounded
          : isError
              ? Icons.error_outline_rounded
              : Icons.info_outline_rounded;
    });
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _toastMessage = null);
      }
    });
  }

  // ===========================================================================
  // ACCESS GATING (COCKPIT LAYOUT & TYPE RATING EXAM REQUIRE PRO)
  // ===========================================================================
  void _openPaywall({Future Function()? pendingAction}) {
    if (pendingAction != null) {
      _pendingAction = pendingAction;
    }
    if (_livePriceString == null && !_isLoadingOfferings && !kIsWeb) {
      _loadLifetimeOffering();
    }
    setState(() => _showPaywall = true);
  }

  Future<void> _handleProtectedModuleTap({
    required String title,
    required String description,
    required Future Function()? action,
  }) async {
    if (_isPro || _sessionProConfirmed) {
      if (action != null) {
        await action();
      }
      return;
    }

    if (_livePriceString == null && !_isLoadingOfferings && !kIsWeb) {
      _loadLifetimeOffering();
    }

    HapticFeedback.lightImpact();
    _pendingAction = action;
    await _showUnlockPromptDialog(
      title: title,
      description: description,
      action: action,
    );
  }

  Future<void> _showUnlockPromptDialog({
    required String title,
    required String description,
    required Future Function()? action,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Unlock Pro',
      barrierColor: const Color(0xC2050914),
      transitionDuration: const Duration(milliseconds: 210),
      pageBuilder: (dialogContext, anim1, anim2) {
        return BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
                    decoration: BoxDecoration(
                      color: _kCardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _kBorderColor, width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: _kAccentColor.withAlpha(24),
                          blurRadius: 28,
                          spreadRadius: 1,
                        ),
                        const BoxShadow(
                          color: Color(0xA6000000),
                          blurRadius: 32,
                          offset: Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: _kBgColor,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: _kAccentColor.withAlpha(110),
                              ),
                            ),
                            child: const Icon(
                              Icons.lock_outline_rounded,
                              color: _kAccentColor,
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kTextColor,
                            fontSize: 19.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _kSubTextColor,
                            fontSize: 13.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              _openPaywall(pendingAction: action);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _kAccentColor,
                              foregroundColor: _kBgColor,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const Text(
                              'Unlock Now',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          style: TextButton.styleFrom(
                            foregroundColor: _kSubTextColor,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: const Text(
                            'Not Now',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, secondaryAnim, child) {
        final CurvedAnimation curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  // ===========================================================================
  // ROOT BUILD
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? double.infinity,
      color: _kBgColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _showPaywall
                  ? KeyedSubtree(
                      key: const ValueKey('b737_paywall'),
                      child: _buildPaywallScreen(),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('b737_menu'),
                      child: _buildMainMenu(),
                    ),
            ),
          ),
          if (_toastMessage != null)
            Positioned(
              left: 20,
              right: 20,
              top: MediaQuery.of(context).padding.top + 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: _kCardColor.withAlpha(245),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _toastAccent.withAlpha(128),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_toastIcon, color: _toastAccent, size: 18),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              _toastMessage!,
                              style: const TextStyle(
                                color: _kTextColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // MAIN MENU SCREEN (FOOTER PINNED CLEANLY TO BOTTOM)
  // ===========================================================================
  Widget _buildMainMenu() {
    return SafeArea(
      child: CustomScrollView(
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 24.0, 16.0, 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 1),

                  // App Title Header
                  Padding(
                    padding: const EdgeInsets.only(bottom: 36.0, top: 8.0),
                    child: Text(
                      'B737 INSTRUCTOR',
                      style: TextStyle(
                        color: _kAccentColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        shadows: [
                          Shadow(
                            color: Colors.black.withAlpha(128),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  // LIMITATIONS (FREE)
                  _buildMenuButton(
                    'Limitations',
                    Icons.warning_amber_rounded,
                    () async {
                      if (widget.onLimitationsTap != null) {
                        await widget.onLimitationsTap!();
                      }
                    },
                  ),

                  // PROCEDURES (FREE)
                  _buildMenuButton(
                    'Procedures',
                    Icons.library_books_rounded,
                    () async {
                      if (widget.onProceduresTap != null) {
                        await widget.onProceduresTap!();
                      }
                    },
                  ),

                  // COCKPIT LAYOUT (PRO)
                  _buildMenuButton(
                    'Cockpit Layout',
                    Icons.dashboard_rounded,
                    () => _handleProtectedModuleTap(
                      title: 'B737 Cockpit Layout',
                      description:
                          'Unlock full Boeing 737 flight deck panel layouts, overhead switches, and visual cockpit orientation.',
                      action: widget.onCockpitLayoutTap,
                    ),
                  ),

                  // B737 TYPE RATING EXAM (PRO)
                  _buildMenuButton(
                    'B737 Type Rating Exam',
                    Icons.quiz_rounded,
                    () => _handleProtectedModuleTap(
                      title: 'B737 Type Rating Exam',
                      description:
                          'Unlock the complete Boeing 737 Type Rating exam bank with instant feedback to master oral & checkride prep.',
                      action: widget.onExamTap,
                    ),
                  ),

                  const Spacer(flex: 2),
                  const SizedBox(height: 20.0),

                  // Bottom Footer: Privacy Policy | Restore Purchases (hidden if Pro) | Terms of Use
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildFooterLink(
                          'Privacy policy',
                          widget.onPrivacyPolicyTap,
                        ),
                        if (!_isPro)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap:
                                  _isRestoring ? null : _handleRestorePurchases,
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                  horizontal: 6.0,
                                ),
                                child: Text(
                                  _isRestoring
                                      ? 'Restoring...'
                                      : 'Restore Purchases',
                                  style: const TextStyle(
                                    color: _kAccentColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                    decorationColor: _kAccentColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        _buildFooterLink(
                          'Terms of use',
                          widget.onTermsOfUseTap,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton(
    String title,
    IconData icon,
    Future<void> Function() onTapAction,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await onTapAction();
          },
          borderRadius: BorderRadius.circular(12),
          splashColor: _kAccentColor.withAlpha(51),
          highlightColor: _kAccentColor.withAlpha(26),
          child: Container(
            decoration: BoxDecoration(
              color: _kCardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kBorderColor, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(77),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding:
                const EdgeInsets.symmetric(vertical: 24.0, horizontal: 20.0),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: _kAccentColor,
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: _kTextColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: _kAccentColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterLink(String text, Future Function()? onTapAction) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          if (onTapAction != null) {
            await onTapAction();
          }
        },
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
          child: Text(
            text,
            style: const TextStyle(
              color: _kSubTextColor,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
              decorationColor: _kSubTextColor,
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // PREMIUM BOEING 737 PAYWALL SCREEN (WITH PRIVACY, TERMS & CONTACT US)
  // ===========================================================================
  Widget _buildPaywallScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF0B132B),
            Color(0xFF111C3A),
            Color(0xFF0B132B),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isTablet = constraints.maxWidth >= 650;
            return CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isTablet ? 36 : 24,
                      12,
                      isTablet ? 36 : 24,
                      18,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Top Bar: Pro Badge + Close Button
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kAccentColor.withAlpha(24),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _kAccentColor.withAlpha(90),
                                    ),
                                  ),
                                  child: const Text(
                                    'LIFETIME PRO',
                                    style: TextStyle(
                                      color: _kAccentColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _showPaywall = false),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: _kCardColor,
                                        shape: BoxShape.circle,
                                        border:
                                            Border.all(color: _kBorderColor),
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: _kSubTextColor,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(flex: 2),

                            // Flight Deck Emblem & Headline
                            Center(
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: _kCardColor,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: _kAccentColor.withAlpha(130),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kAccentColor.withAlpha(42),
                                      blurRadius: 24,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.flight_takeoff_rounded,
                                  color: _kAccentColor,
                                  size: 30,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'B737 Instructor Pro',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _kTextColor,
                                fontSize: 27,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Master the 737 flight deck. Pay once, own forever.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _kSubTextColor,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                height: 1.35,
                              ),
                            ),

                            const SizedBox(height: 28),

                            // Feature List Card
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: _kCardColor.withAlpha(185),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _kBorderColor),
                              ),
                              child: Column(
                                children: [
                                  _buildPaywallFeatureLine(
                                    'Interactive B737 Cockpit Layout & panel guide',
                                  ),
                                  const SizedBox(height: 14),
                                  _buildPaywallFeatureLine(
                                    'Full B737 Type Rating Exam bank & drills',
                                  ),
                                  const SizedBox(height: 14),
                                  _buildPaywallFeatureLine(
                                    'Complete Aircraft & Systems Limitations access',
                                  ),
                                  const SizedBox(height: 14),
                                  _buildPaywallFeatureLine(
                                    'Normal & Abnormal Procedures at your fingertips',
                                  ),
                                  const SizedBox(height: 14),
                                  _buildPaywallFeatureLine(
                                    'One-time unlock — all future updates included',
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(flex: 3),
                            const SizedBox(height: 22),

                            // Lifetime Price Strip
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: (_livePriceString == null &&
                                        !_isLoadingOfferings &&
                                        !kIsWeb)
                                    ? _loadLifetimeOffering
                                    : null,
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kCardElevated,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _kAccentColor.withAlpha(120),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Lifetime Access',
                                              style: TextStyle(
                                                color: _kTextColor,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            SizedBox(height: 3),
                                            Text(
                                              'One-time purchase • No subscription',
                                              style: TextStyle(
                                                color: _kSubTextColor,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      if (_isLoadingOfferings)
                                        const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              _kAccentColor,
                                            ),
                                          ),
                                        )
                                      else if (_livePriceString != null)
                                        Text(
                                          _livePriceString!,
                                          style: const TextStyle(
                                            color: _kAccentColor,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        )
                                      else
                                        const Text(
                                          'Once',
                                          style: TextStyle(
                                            color: _kAccentColor,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Primary CTA Button
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isPurchasing
                                    ? null
                                    : _handlePurchaseLifetime,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _kAccentColor,
                                  disabledBackgroundColor:
                                      _kAccentColor.withAlpha(170),
                                  foregroundColor: _kBgColor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                                child: _isPurchasing
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            _kBgColor,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        _livePriceString != null
                                            ? 'Unlock Lifetime • $_livePriceString'
                                            : 'Unlock Lifetime',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Paywall Footer Links: Restore Purchases | Privacy Policy | Terms of Use | Contact Us
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 2,
                              runSpacing: 4,
                              children: [
                                if (!_isPro) ...[
                                  _buildPaywallFooterAction(
                                    label: _isRestoring
                                        ? 'Restoring...'
                                        : 'Restore Purchases',
                                    onTap: _isRestoring
                                        ? () {}
                                        : _handleRestorePurchases,
                                  ),
                                  _buildPaywallDot(),
                                ],
                                _buildPaywallFooterAction(
                                  label: 'Privacy Policy',
                                  onTap: () async {
                                    await widget.onPrivacyPolicyTap?.call();
                                  },
                                ),
                                _buildPaywallDot(),
                                _buildPaywallFooterAction(
                                  label: 'Terms of Use',
                                  onTap: () async {
                                    await widget.onTermsOfUseTap?.call();
                                  },
                                ),
                                _buildPaywallDot(),
                                _buildPaywallFooterAction(
                                  label: 'Contact Us',
                                  onTap: () async {
                                    await widget.onContactUsTap?.call();
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaywallFeatureLine(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: _kAccentColor.withAlpha(32),
            shape: BoxShape.circle,
            border: Border.all(color: _kAccentColor.withAlpha(110)),
          ),
          child: const Icon(
            Icons.check_rounded,
            color: _kAccentColor,
            size: 13,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: _kTextColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaywallFooterAction({
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: Text(
            label,
            style: const TextStyle(
              color: _kSubTextColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaywallDot() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        '•',
        style: TextStyle(
          color: _kBorderColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
