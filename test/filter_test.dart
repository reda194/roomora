import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:roomora/app.dart';
import 'package:roomora/core/routing/app_routes.dart';
import 'package:roomora/core/theme/app_theme.dart';
import 'package:roomora/features/filter/presentation/models/filter_criteria.dart';
import 'package:roomora/features/filter/presentation/widgets/filter_sheet.dart';
import 'package:roomora/features/home/presentation/screens/home_screen.dart';

import 'helpers/fonts.dart';

void _setFigmaView(WidgetTester tester) {
  tester.view.physicalSize = const Size(428, 926);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  addTearDown(tester.view.reset);
}

/// [home] behind a router with a stub product list (where Home's
/// "Apply Filter" now navigates). Tap "LIST" to come back.
Widget _app(Widget home) => ScreenUtilInit(
  designSize: RoomoraApp.designSize,
  builder: (_, __) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    routerConfig: GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, __) => home),
        GoRoute(
          path: AppRoutes.products,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: const Text('LIST'),
            ),
          ),
        ),
      ],
    ),
  ),
);

/// Opens the sheet from Home by tapping the already-selected "All" chip.
Future<void> _openFromHome(WidgetTester tester) async {
  _setFigmaView(tester);
  await tester.pumpWidget(_app(const HomeScreen()));
  await tester.pump();
  await tester.tap(find.bySemanticsLabel('All'));
  await tester.pumpAndSettle();
}

/// Host with a button that opens the sheet and records the result.
class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  FilterCriteria? result;
  bool closed = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final r = await showFilterSheet(context);
          setState(() {
            result = r;
            closed = true;
          });
        },
        child: const Text('open'),
      ),
    ),
  );
}

void main() {
  setUpAll(loadPoppins);

  testWidgets('Tapping the selected "All" chip opens the Filter sheet', (
    tester,
  ) async {
    await _openFromHome(tester);
    expect(find.byType(FilterSheet), findsOneWidget);
  });

  testWidgets('Filter sheet matches Figma geometry at 428x926', (tester) async {
    await _openFromHome(tester);
    Rect r(Finder f) => tester.getRect(f);

    final sheet = r(find.byType(FilterSheet));
    expect(sheet.top, closeTo(389, 1.5));
    expect(sheet.bottom, 926);
    expect(r(find.bySemanticsLabel('Close')).topLeft.dx, closeTo(24, 0.5));
    expect(r(find.bySemanticsLabel('Close')).top, closeTo(405, 1.5));
    expect(r(find.text('Filter')).center.dx, closeTo(214, 1));

    expect(r(find.text('Price Range')).top, closeTo(469, 1.5));
    final slider = r(find.byType(RangeSlider));
    expect(slider.left, closeTo(24, 0.5));
    expect(slider.width, closeTo(380, 0.5));
    expect(slider.top, closeTo(577, 1.5));
    // Value labels centered under the Figma thumbs (x 113 / 318).
    expect(r(find.text(r'$100')).center.dx, closeTo(113, 2));
    expect(r(find.text(r'$500')).center.dx, closeTo(318, 2));

    expect(r(find.text('Category')).top, closeTo(646, 1.5));
    expect(r(find.text('Armchairs')).left, closeTo(40, 0.5)); // 24 + 16
    // The furniture tags wrap onto Figma's second row (y 733).
    expect(r(find.text('Desks')).top, closeTo(733 + 8, 1.5));
    expect(r(find.text('Apply Filter')).center.dy, closeTo(784 + 28, 1.5));
    expect(r(find.text('Clear All')).top, closeTo(856, 1.5));
  });

  testWidgets('Tags toggle; Clear All resets; Apply returns the criteria', (
    tester,
  ) async {
    _setFigmaView(tester);
    await tester.pumpWidget(_app(const _Host()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stools'));
    await tester.tap(find.text('Tables'));
    await tester.pump();
    await tester.tap(find.text('Tables')); // toggle off
    await tester.pump();

    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    final host = tester.state<_HostState>(find.byType(_Host));
    expect(host.result, const FilterCriteria(categories: {'Stools'}));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stools'));
    await tester.tap(find.text('Clear All'));
    await tester.pump();
    expect(find.text(r'$0'), findsOneWidget);
    expect(find.text(r'$600'), findsOneWidget);
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    expect(host.result, FilterCriteria.cleared);
  });

  testWidgets('Close button and backdrop tap dismiss without a result', (
    tester,
  ) async {
    _setFigmaView(tester);
    await tester.pumpWidget(_app(const _Host()));
    final host = tester.state<_HostState>(find.byType(_Host));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(FilterSheet), findsNothing);
    expect(host.closed, isTrue);
    expect(host.result, isNull);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 100)); // backdrop
    await tester.pumpAndSettle();
    expect(find.byType(FilterSheet), findsNothing);
  });

  testWidgets('Home keeps the applied filter when the sheet reopens', (
    tester,
  ) async {
    await _openFromHome(tester);
    await tester.tap(find.text('Stools'));
    await tester.tap(find.text('Apply Filter'));
    await tester.pumpAndSettle();
    // Applying opens the filtered list; come back to Home.
    await tester.tap(find.text('LIST'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('All'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Stools')),
      containsSemantics(label: 'Stools', isSelected: true, isButton: true),
    );
  });

  testWidgets('Filter over Home matches golden (Stools selected)', (
    tester,
  ) async {
    await _openFromHome(tester);
    await tester.tap(find.text('Stools'));
    await tester.pumpAndSettle(); // let the tag's selection animation finish
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/filter.png'),
    );
  });

  testWidgets('Sheet fits (scrolls) in landscape without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(926, 428);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const _Host()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(FilterSheet)).top, greaterThan(0));
    await tester.scrollUntilVisible(find.text('Clear All'), 100);
    expect(find.text('Clear All').hitTestable(), findsOneWidget);
  });
}
