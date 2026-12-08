import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'models/food_item.dart';
import 'models/penawaran.dart';

/// Canonical named route constants for TitikLapar screens.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/';
  static const String inventory = '/inventory';
  static const String addFood = '/food/add';
  static const String editFood = '/inventory/edit';
  static const String sharing = '/sharing';
  static const String createOffer = '/sharing/new';
  static const String map = '/map';
  static const String locations = '/locations';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';

  static String offerDetail(int id) => '$sharing/$id';
  static String offerEdit(int id) => '${offerDetail(id)}/edit';

  static String offerForFood(String foodId) =>
      Uri(path: createOffer, queryParameters: {'food': foodId}).toString();

  static String focusOnMap(String offerId) =>
      Uri(path: map, queryParameters: {'offer': offerId}).toString();
}

typedef FoodItemCallback = void Function(FoodItem food);
typedef OfferIdCallback = void Function(String offerId);

class OfferRoutePreview {
  const OfferRoutePreview(this.offer, {this.onUnavailable});

  final Penawaran offer;
  final VoidCallback? onUnavailable;
}

Future<T?> openAppPage<T>(
  BuildContext context,
  String path, {
  Object? extra,
  required WidgetBuilder fallback,
}) {
  final router = GoRouter.maybeOf(context);
  return router?.push<T>(path, extra: extra) ??
      Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: fallback));
}

/// Strongly typed navigation callback contract shared across screen workers.
class TitikRouteCallbacks {
  const TitikRouteCallbacks({
    this.onOpenAddFood,
    this.onOpenFoodDetail,
    this.onEditFood,
    this.onShareFood,
    this.onOpenCreateOffer,
    //this.onOpenOfferDetail,
    this.onOpenMapForOffer,
    this.onOpenLocations,
    this.onOpenNotifications,
    this.onOpenProfile,
    this.onOpenEditProfile,
    this.onOpenServerSettings,
    this.onDeleteAccountDone,
    this.onOpenOnboarding,
    this.onOpenLogin,
    this.onOpenRegister,
    this.onEnterApp,
  });

  final VoidCallback? onOpenAddFood;
  final FoodItemCallback? onOpenFoodDetail;
  final FoodItemCallback? onEditFood;
  final FoodItemCallback? onShareFood;
  final VoidCallback? onOpenCreateOffer;
  //final FoodOfferCallback? onOpenOfferDetail;
  final OfferIdCallback? onOpenMapForOffer;
  final VoidCallback? onOpenLocations;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenEditProfile;
  final VoidCallback? onOpenServerSettings;
  final VoidCallback? onDeleteAccountDone;
  final VoidCallback? onOpenOnboarding;
  final VoidCallback? onOpenLogin;
  final VoidCallback? onOpenRegister;
  final VoidCallback? onEnterApp;
}
