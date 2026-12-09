import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/core/widgets/app_back_button.dart';
import 'package:roomora/features/home/presentation/models/home_catalog.dart';
import 'package:roomora/features/home/presentation/models/home_models.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';
import 'package:roomora/features/home/presentation/widgets/collection_card.dart';
import 'package:roomora/features/product/presentation/screens/product_details_screen.dart';
import 'package:roomora/features/search/presentation/cubit/search_history_cubit.dart';

import 'helpers/fonts.dart';

final _duplo = HomeCatalog.newCollections.first; // the Figma product

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

Future<void> _pump(WidgetTester tester, Product product) async {
  _setFigmaView(tester);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: RoomoraApp.designSize,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: ProductDetailsScreen(product: product),
      ),
    ),
  );
  await tester.pump();
}

GoRouter _router({String initial = AppRoutes.home, Object? extra}) => GoRouter(
  initialLocation: initial,
  initialExtra: extra,
  routes: [
    GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
    GoRoute(
      path: AppRoutes.productDetails,
      redirect: (_, s) => s.extra is Product ? null : AppRoutes.home,
      builder: (_, s) => ProductDetailsScreen(product: s.extra! as Product),
    ),
  ],
);

Future<void> _pumpRouter(WidgetTester tester, GoRouter router) async {
  _setFigmaView(tester);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider(
      create: (_) => SearchHistoryCubit(),
      child: ScreenUtilInit(
        designSize: RoomoraApp.designSize,
        builder: (_, __) =>
            MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPoppins);

  testWidgets('Details matches Figma geometry at 428x926', (tester) async {
    await _pump(tester, _duplo);
    Rect r(Finder f) => tester.getRect(f);

    expect(r(find.byType(AppBackButton)).topLeft, const Offset(24, 63));
    expect(r(find.text('Details')).center.dx, closeTo(214, 1));
    final cart = r(find.bySemanticsLabel('Cart'));
    expect(cart.right, closeTo(404, 0.5));
    expect(cart.top, closeTo(63, 0.5));

    final image = r(find.byType(ClipRRect).first);
    expect(image, const Rect.fromLTWH(24, 135, 380, 324));

    expect(r(find.text('Duplo high chair')).top, closeTo(480, 1.5));
    expect(
      r(find.bySemanticsLabel('Rated 4.8 from 251 reviews')).top,
      closeTo(518, 1.5),
    );
    expect(r(find.text(_duplo.displayDescription)).top, closeTo(552, 1.5));

    final avatar = r(find.byType(ClipOval));
    expect(avatar.topLeft.dx, closeTo(24, 0.5));
    expect(avatar.center.dy, closeTo(683 + 19.6, 2)); // row centre
    expect(r(find.text('Follow')).right, closeTo(404 - 18, 0.5));

    expect(r(find.text('Price')).top, closeTo(804, 1));
    final addToCart = r(find.byType(FilledButton));
    expect(addToCart.left, closeTo(225, 0.5));
    expect(addToCart.top, closeTo(808, 2));
    expect(addToCart.size, const Size(179, 56));
  });

  testWidgets('Description is clipped to 5 lines with an ellipsis', (
    tester,
  ) async {
    await _pump(tester, _duplo);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(_duplo.displayDescription),
    );
    expect(paragraph.didExceedMaxLines, isTrue);
    expect(paragraph.maxLines, ProductDetailsScreen.descriptionMaxLines);
  });

  testWidgets('Follow toggles to Following and back', (tester) async {
    await _pump(tester, _duplo);
    await tester.tap(find.text('Follow'));
    await tester.pump();
    expect(find.text('Following'), findsOneWidget);
    await tester.tap(find.text('Following'));
    await tester.pump();
    expect(find.text('Follow'), findsOneWidget);
  });

  testWidgets('Products without Figma art direction still render', (
    tester,
  ) async {
    final armchair = HomeCatalog.featured[1];
    await _pump(tester, armchair);
    expect(find.text('Elegant Armchair'), findsOneWidget);
    expect(find.text(r'$340.00'), findsOneWidget);
    expect(find.textContaining('Elegant Armchair –'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home → Details from both card types, and back', (tester) async {
    await _pumpRouter(tester, _router());

    // The floating nav bar covers most of the collection card (as in Figma),
    // so tap the card's visible top strip.
    final card = tester.getRect(find.byType(CollectionCard).first);
    await tester.tapAt(Offset(card.left + 40, card.top + 12));
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailsScreen), findsOneWidget);
    expect(find.text(r'$172.00'), findsOneWidget);

    await tester.tap(find.byType(AppBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.text('Elegant Armchair'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
          .product
          .id,
      'elegant-armchair',
    );
  });

  testWidgets('Opening /product without a product redirects Home', (
    tester,
  ) async {
    await _pumpRouter(tester, _router(initial: AppRoutes.productDetails));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ProductDetailsScreen), findsNothing);
  });

  testWidgets('Details matches golden', (tester) async {
    await _pump(tester, _duplo);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(ProductDetailsScreen),
      matchesGoldenFile('goldens/product_details.png'),
    );
  });
}
