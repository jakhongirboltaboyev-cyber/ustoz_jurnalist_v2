import 'package:flutter/widgets.dart';

import '../features/cv_editor.dart';
import '../features/admin/admin_page.dart';
import '../features/admin/news_page.dart';
import '../features/community/page.dart';
import '../features/home.dart';
import '../features/ranking.dart';
import '../features/lego.dart';
import '../pages/media_profile.dart';
import '../core/journey/ui.dart';

/// Selected at build time, never inferred from viewport width or platform.
enum ProductVariant { store, miniApp }

ProductVariant parseProductVariant(String value) => switch (value) {
  'store' => ProductVariant.store,
  'miniapp' => ProductVariant.miniApp,
  _ => throw StateError('USTOZ_VARIANT must be store or miniapp'),
};

final productVariant = parseProductVariant(
  const String.fromEnvironment('USTOZ_VARIANT', defaultValue: 'store'),
);

class ProductScope extends InheritedWidget {
  final bool limited;
  const ProductScope({super.key, required this.limited, required super.child});
  static bool limitedOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProductScope>()?.limited ??
      productVariant == ProductVariant.miniApp;
  @override
  bool updateShouldNotify(ProductScope oldWidget) =>
      limited != oldWidget.limited;
}

/// Restricts every shared openPage call, including old recommendation links.
/// Course-internal result pages remain available. No public named routes exist.
bool limitedPageAllowed(Widget page) =>
    !(page is CvPage ||
        page is ProfilePage ||
        page is EditProfilePage ||
        page is PortfolioPage ||
        page is RatingPage ||
        page is RankingBoard ||
        page is PublicAccountPage ||
        page is MediaPage ||
        page is MaterialPage ||
        page is CommunityPage ||
        page is CommunityChat ||
        page is AdminPage ||
        page is NewsAdminPage ||
        page is CommunityModerationPage ||
        page is EcosystemHome ||
        page is JourneyHistory ||
        page is SavedPage ||
        page is PersonalLego ||
        page is LegoEditPage);
