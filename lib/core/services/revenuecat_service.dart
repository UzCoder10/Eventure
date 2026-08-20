import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class RevenueCatService {
  static String get _apiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? "appl_UAaMSiyaAdDDOGJSSeGPozCIney"
      : "goog_cmGOufJaDFKpYNvqsxOFrnrcKhR";
  static const String entitlementId = "Eventure Pro";

  static bool _isConfigured = false;

  static Future<void> init() async {
    try {
      if (kDebugMode) {
        await Purchases.setLogLevel(LogLevel.debug);
      } else {
        await Purchases.setLogLevel(LogLevel.info);
      }
      PurchasesConfiguration configuration = PurchasesConfiguration(_apiKey)
        ..diagnosticsEnabled = kDebugMode;
      await Purchases.configure(configuration);
      _isConfigured = true;
      if (kDebugMode) {
        print("RevenueCat configured successfully with platform API key.");
      }
    } catch (e) {
      debugPrint("Failed to configure RevenueCat: $e");
    }
  }

  /// Logs in the user with their Firebase UID to sync purchases
  static Future<CustomerInfo?> logIn(String uid) async {
    if (!_isConfigured) {
      debugPrint("RevenueCat logIn skipped: SDK not initialized.");
      return null;
    }
    try {
      final isConfigured = await Purchases.isConfigured;
      if (!isConfigured) return null;
      final loginResult = await Purchases.logIn(uid);
      if (kDebugMode) {
        print("RevenueCat logged in user: $uid");
      }
      return loginResult.customerInfo;
    } catch (e) {
      debugPrint("RevenueCat logIn failed: $e");
      return null;
    }
  }

  /// Logs out the user from RevenueCat on session end
  static Future<void> logOut() async {
    try {
      await Purchases.logOut();
      if (kDebugMode) {
        print("RevenueCat logged out user.");
      }
    } catch (e) {
      debugPrint("RevenueCat logOut failed: $e");
    }
  }

  /// Triggers a purchase for the selected Package. Returns true if entitlement became active.
  static Future<bool> purchasePackage(Package package) async {
    try {
      // ignore: deprecated_member_use
      final purchaseResult = await Purchases.purchasePackage(package);
      final isPro = purchaseResult.customerInfo.entitlements.all[entitlementId]?.isActive == true ||
          purchaseResult.customerInfo.activeSubscriptions.contains('eventure_premium_monthly') ||
          purchaseResult.customerInfo.activeSubscriptions.contains('eventure_premium_yearly');
      return isPro;
    } catch (e) {
      debugPrint("RevenueCat purchase failed: $e");
      rethrow;
    }
  }

  /// Restores previous purchases for the user. Returns true if entitlement is active.
  static Future<bool> restorePurchases() async {
    try {
      CustomerInfo customerInfo = await Purchases.restorePurchases();
      final isPro = customerInfo.entitlements.all[entitlementId]?.isActive == true ||
          customerInfo.activeSubscriptions.contains('eventure_premium_monthly') ||
          customerInfo.activeSubscriptions.contains('eventure_premium_yearly');
      return isPro;
    } catch (e) {
      debugPrint("RevenueCat restore failed: $e");
      return false;
    }
  }

  /// Retrieves the active offerings packages from RevenueCat
  static Future<List<Package>> getOfferingPackages() async {
    try {
      Offerings offerings = await Purchases.getOfferings();
      if (offerings.current != null) {
        return offerings.current!.availablePackages;
      }
    } catch (e) {
      debugPrint("RevenueCat getOfferings failed: $e");
    }
    return [];
  }
}
