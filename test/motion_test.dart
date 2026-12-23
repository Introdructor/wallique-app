import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallique/theme.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';
import 'package:wallique/utils/travel.dart';
import 'package:wallique/widgets/card_pager.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/home_bar.dart';
import 'package:wallique/widgets/side_panel.dart';
import 'package:wallique/widgets/sliding_segments.dart';
import 'package:wallique/widgets/tab_bar.dart';

Widget _app(Widget body) => MaterialApp(
    theme: buildTheme(Brightness.dark, const Color(0xfff80759)),
    home: Scaffold(body: Center(child: body)));

Widget _button(String name, VoidCallback onTap) => Bouncy(
    pressed: 0.88,
    child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
            key: ValueKey(name),
            width: 60,
            height: 60,
            child: const ColoredBox(color: Colors.blue))));

/// The same layout as the page of a category.
class _Grid extends StatelessWidget {
  const _Grid();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('category')),
        body: JellyScroll(builder: (controller) {
          Travel.of(context)?.scroll = controller;
          return MasonryGridView.count(
            controller: controller,
            crossAxisCount: 2,
            mainAxisSpacing: Travel.gap,
            crossAxisSpacing: Travel.gap,
            padding: const EdgeInsets.all(Travel.side),
            itemCount: 20,
            itemBuilder: staggered((_, i) => TravelCard(
                index: i,
                child: SizedBox.expand(
                    key: ValueKey('card$i'),
                    child: const ColoredBox(color: Colors.orange)))),
          );
        }),
      );
}

void main() {
  testWidgets('the bubble never leaves its bar', (tester) async {
    var selected = 0;
    var allowed = true;
    await tester.pumpWidget(_app(SizedBox(
      width: 320,
      child: StatefulBuilder(
        builder: (_, update) => SlidingSegments(
          count: 3,
          selected: selected,
          labels: const ['One', 'Two', 'Three'],
          onSelect: (i) {
            if (allowed) update(() => selected = i);
          },
          itemBuilder: (_, i, __) =>
              Center(child: Text(const ['One', 'Two', 'Three'][i])),
        ),
      ),
    )));
    final bubble = find.byKey(const ValueKey('bubble'));
    final track = tester.getRect(find.byType(SlidingSegments));
    final rest = tester.getRect(bubble);
    var stretched = 0.0;
    var turned = 0; // times it changed direction: the bounce
    var last = rest.center.dx, before = 0.0;

    void inside() {
      final now = tester.getRect(bubble);
      expect(now.left, greaterThanOrEqualTo(track.left - 0.001));
      expect(now.right, lessThanOrEqualTo(track.right + 0.001));
      expect(now.top, greaterThanOrEqualTo(track.top - 0.001));
      expect(now.bottom, lessThanOrEqualTo(track.bottom + 0.001));
    }

    Future<void> watch() async {
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 8));
        inside();
        final now = tester.getRect(bubble);
        stretched = now.width > stretched ? now.width : stretched;
        final step = now.center.dx - last;
        if (step.abs() > 0.01) {
          if (before != 0 && step.sign != before.sign) turned++;
          before = step;
        }
        last = now.center.dx;
      }
    }

    await tester.tap(find.text('Three'));
    await watch();
    expect(selected, 2);
    expect(turned, greaterThan(0));
    expect(stretched, greaterThan(rest.width * 1.05));

    final finger = await tester.startGesture(tester.getCenter(bubble));
    for (var i = 0; i < 40; i++) {
      await finger.moveBy(const Offset(-12, 0)); // far past the end
      await tester.pump(const Duration(milliseconds: 8));
      inside();
    }
    // it is under the finger while that moves, not only after it lets go
    expect(tester.getRect(bubble).center.dx, closeTo(rest.center.dx, 6));
    for (var i = 0; i < 12; i++) {
      await finger.moveTo(Offset(track.left + 60 + i * 9, track.center.dy));
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(tester.getRect(bubble).center.dx, greaterThan(rest.center.dx + 30));
    await finger.moveTo(Offset(track.left + 20, track.center.dy));
    await finger.up();
    await watch();
    expect(selected, 0);

    allowed = false; // it goes back when a choice is turned down
    await tester.tap(find.text('Two'));
    await watch();
    await tester.pumpAndSettle();
    expect(tester.getRect(bubble).center.dx, closeTo(rest.center.dx, 0.5));
  });

  test('highlights stay inside at every bounce', () {
    const size = Size(300, 60);
    for (var x = -0.6; x <= 2.6; x += 0.01) {
      for (final stretch in [0.0, 0.5, 1.0, 3.0]) {
        final r = bubbleAt(x, 3, size, stretch);
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(size.width + 0.001));
        expect(r.width, greaterThan(50));
      }
    }
  });

  testWidgets('buttons answer to a gliding finger, but only a tap counts',
      (tester) async {
    final tapped = <String>[];
    await tester.pumpWidget(_app(Glide(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final name in ['a', 'b', 'c']) ...[
          _button(name, () => tapped.add(name)),
          const SizedBox(width: 10),
        ],
        SizedBox(
          width: 160,
          child: SlidingSegments(
              count: 2,
              selected: 0,
              labels: const ['x', 'y'],
              onSelect: (_) {},
              itemBuilder: (_, __, ___) => const SizedBox()),
        ),
      ]),
    )));
    double width(String name) =>
        tester.getRect(find.byKey(ValueKey(name))).width;

    final from = tester.getCenter(find.byKey(const ValueKey('a')));
    final to = tester.getCenter(find.byKey(const ValueKey('b')));
    final finger = await tester.startGesture(from);
    for (var i = 1; i <= 20; i++) {
      await finger.moveTo(Offset.lerp(from, to, i / 20)!);
      await tester.pump(const Duration(milliseconds: 8));
    }
    await tester.pump(const Duration(milliseconds: 700));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(width('b'), lessThan(56)); // pressed in
    expect(width('a'), greaterThan(61)); // swells
    expect(width('c'), greaterThan(61));
    expect(tester.state<GlideState>(find.byType(Glide)).fromButton, isTrue);
    await finger.up();
    await tester.pumpAndSettle();
    expect(width('b'), closeTo(60, 0.2));
    expect(width('a'), closeTo(60, 0.2));
    expect(tapped, isEmpty);

    // a finger on a slider leaves the buttons beside it alone
    final bar = tester.getRect(find.byType(SlidingSegments));
    final slide = await tester
        .startGesture(Offset(bar.left + 60, bar.center.dy));
    for (var i = 0; i < 10; i++) {
      await slide.moveBy(const Offset(-5, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(width('c'), closeTo(60, 0.01));
    await slide.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('b')));
    await tester.pumpAndSettle();
    expect(tapped, ['b']);
  });

  testWidgets('a page grows out of what was touched and back into it',
      (tester) async {
    await tester.pumpWidget(_app(Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Builder(
          builder: (card) => GestureDetector(
            onTap: () => Navigator.push(
                card,
                GrowRoute<void>(const Scaffold(body: Text('page')),
                    source: card,
                    picture: const ColoredBox(
                        key: ValueKey('picture'), color: Colors.red))),
            child: const SizedBox(
                key: ValueKey('card'),
                width: 100,
                height: 160,
                child: ColoredBox(color: Colors.blue)),
          ),
        ),
      ),
    )));
    final card = find.byKey(const ValueKey('card'));
    final picture = find.byKey(const ValueKey('picture'));
    final place = tester.getRect(card);
    await tester.tap(card);
    await tester.pump();
    expect(tester.getRect(picture), rectMoreOrLessEquals(place, epsilon: 1));
    var last = place.width;
    for (var i = 0; i < 60 && picture.evaluate().isNotEmpty; i++) {
      final now = tester.getRect(picture);
      expect(now.width, greaterThanOrEqualTo(last - 0.01));
      last = now.width;
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(last, greaterThan(780)); // and only then the page takes over
    await tester.pumpAndSettle();
    expect(picture, findsNothing);
    expect(find.text('page'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    var end = Rect.zero;
    for (var i = 0; i < 90 && picture.evaluate().isNotEmpty; i++) {
      end = tester.getRect(picture);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(end, rectMoreOrLessEquals(place, epsilon: 3));
    await tester.pumpAndSettle();
    expect(find.text('page'), findsNothing);
    expect(tester.getRect(card), place);
  });

  testWidgets('a banner sends its picture to the same place every time',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    testPicture = (_) => const ColoredBox(color: Colors.blue);
    addTearDown(() => testPicture = null);
    await tester.pumpWidget(_app(ListView(children: [
      for (var b = 0; b < 4; b++)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Bouncy(
            child: Builder(
              builder: (banner) => GestureDetector(
                onTap: () => Navigator.push(
                    banner,
                    GrowRoute<void>(const _Grid(),
                        source: banner,
                        travel: Travel(
                            picture: 'p',
                            name: 'banner $b',
                            detail: '3 wallpapers',
                            first: 'first'))),
                child: SizedBox(
                    key: ValueKey('banner$b'),
                    height: 148,
                    child: const ColoredBox(color: Colors.green)),
              ),
            ),
          ),
        ),
    ])));
    final flying = find.byKey(const ValueKey('travelling'));
    Finder card(int i) => find.byKey(ValueKey('card$i'));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    for (final (round, b) in [0, 2, 1, 1, 3, 0, 2].indexed) {
      final banner = find.byKey(ValueKey('banner$b'));
      final place = tester.getRect(banner);
      await tester.tap(banner);
      await tester.pump();
      expect(tester.getRect(flying), rectMoreOrLessEquals(place, epsilon: 1.5));
      var picture = Rect.zero, second = Rect.zero, below = Rect.zero;
      for (var i = 0; i < 90 && flying.evaluate().isNotEmpty; i++) {
        picture = tester.getRect(flying);
        second = tester.getRect(card(1));
        below = tester.getRect(card(3));
        // the gaps stay as they are, so nothing opens up between the cards
        expect(second.left - picture.right, closeTo(Travel.gap, 0.1));
        expect(below.top - picture.bottom, closeTo(Travel.gap, 0.1));
        expect(below.width, closeTo(picture.width, 0.1));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(picture, rectMoreOrLessEquals(tester.getRect(card(0)), epsilon: 1));
      expect(second, rectMoreOrLessEquals(tester.getRect(card(1)), epsilon: 1));
      expect(below, rectMoreOrLessEquals(tester.getRect(card(3)), epsilon: 1));

      // where the grid puts its cards is what the motion counts on
      final columns = Travel.columns(6);
      for (var i = 0; i < 6; i++) {
        if (card(i).evaluate().isEmpty) continue;
        expect(tester.getRect(card(i)).left > 100 ? 1 : 0, columns[i]);
      }

      final far = round == 4;
      if (far) {
        await tester.drag(find.byType(MasonryGridView), const Offset(0, -900));
        await tester.pumpAndSettle();
      }
      navigator.pop();
      await tester.pump();
      if (far) expect(flying, findsNothing); // it is out of sight up there
      var end = place;
      for (var i = 0; i < 90 && flying.evaluate().isNotEmpty; i++) {
        end = tester.getRect(flying);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(end, rectMoreOrLessEquals(place, epsilon: 1.5));
      await tester.pumpAndSettle();
      expect(card(0), findsNothing);
      expect(tester.takeException(), isNull);
    }

    // touched again while it closes, it turns round from where it is
    final banner = find.byKey(const ValueKey('banner1'));
    await tester.tap(banner);
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final before = tester.getRect(flying);
    await tester.tap(banner, warnIfMissed: false);
    await tester.pump();
    expect(flying, findsOneWidget);
    expect((tester.getRect(flying).width - before.width).abs(), lessThan(25));
    await tester.pumpAndSettle();
    expect(card(0), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(card(0), findsNothing);
  });

  testWidgets('the tab bar glides away whole and comes back', (tester) async {
    final pages = PageController();
    addTearDown(pages.dispose);
    late BuildContext home;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.dark, const Color(0xfff80759)),
      home: Scaffold(
        body: Stack(children: [
          PageView(controller: pages, children: [
            Builder(builder: (context) {
              home = context;
              return const SizedBox.expand();
            }),
            for (var i = 0; i < 3; i++) const SizedBox.expand(),
          ]),
          HomeBar(pages: pages, onTap: (_) {}),
        ]),
      ),
    ));
    final bars = find.byType(FloatingTabBar);
    final place = tester.getRect(bars);
    growInto<void>(home, const Scaffold(body: Text('page')));
    await tester.pump();
    expect(HomeBar.now!.away, isTrue); // the page draws it now
    expect(bars, findsNWidgets(2));
    expect(tester.getRect(bars.last), rectMoreOrLessEquals(place, epsilon: 1));
    var last = place.top;
    for (var i = 0; i < 60 && bars.evaluate().length == 2; i++) {
      final now = tester.getRect(bars.last);
      expect(now.top, greaterThanOrEqualTo(last - 0.01));
      expect(now.size, place.size);
      last = now.top;
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(last, greaterThan(575)); // below the edge of the screen
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    var end = Rect.zero;
    for (var i = 0; i < 160 && find.text('page').evaluate().isNotEmpty; i++) {
      if (bars.evaluate().length == 2) end = tester.getRect(bars.last);
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(end, rectMoreOrLessEquals(place, epsilon: 1));
    await tester.pumpAndSettle();
    expect(HomeBar.now!.away, isFalse);
    expect(tester.getRect(bars), place);
  });

  testWidgets('the side menu comes from the side and leaves completely',
      (tester) async {
    final key = GlobalKey<SidePanelState>();
    await tester.pumpWidget(_app(SidePanel(
        key: key,
        panel: const ColoredBox(key: ValueKey('menu'), color: Colors.purple),
        child: const SizedBox.expand())));
    final menu = find.byKey(const ValueKey('menu'));

    Future<Rect> leave() async {
      var last = Rect.zero;
      for (var i = 0; i < 160 && menu.evaluate().isNotEmpty; i++) {
        last = tester.getRect(menu);
        await tester.pump(const Duration(milliseconds: 8));
      }
      return last;
    }

    expect(menu, findsNothing);
    key.currentState!.open();
    await tester.pumpAndSettle();
    expect(tester.getRect(menu).left, closeTo(0, 0.5));
    await tester.tapAt(const Offset(700, 300)); // beside it
    await tester.pump();
    expect((await leave()).right, lessThan(-28)); // its shadow too
    expect(menu, findsNothing);
    expect(key.currentState!.isOpen, isFalse);

    key.currentState!.open();
    await tester.pumpAndSettle();
    await tester.drag(menu, const Offset(-60, 0)); // not far enough
    await tester.pumpAndSettle();
    expect(tester.getRect(menu).left, closeTo(0, 0.5));
    await tester.fling(menu, const Offset(-200, 0), 1500);
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    await tester.dragFrom(const Offset(5, 300), const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(key.currentState!.isOpen, isTrue);
  });

  test('corners stay round until a page fills the screen', () {
    for (final radius in [20.0, 22.0]) {
      for (var t = 0.0; t <= 0.985; t += 0.005) {
        expect(cornerAt(t, radius), greaterThanOrEqualTo(radius));
      }
      expect(cornerAt(1, radius), 0);
    }
  });

  testWidgets('two quick taps open a page once, news opens above a page',
      (tester) async {
    late BuildContext home;
    await tester.pumpWidget(_app(Builder(builder: (context) {
      home = context;
      return const SizedBox(width: 50, height: 50);
    })));
    growInto<void>(home, const Text('first'));
    growInto<void>(home, const Text('second'));
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);
    // pages have no colour of their own, so this has to lie below them
    expect(
        find.ancestor(
            of: find.text('first'), matching: find.byType(AppBackground)),
        findsOneWidget);
    growInto<void>(home, const Text('news'), fromHere: false);
    await tester.pumpAndSettle();
    expect(find.text('news'), findsOneWidget);
  });

  testWidgets('Home brings the first card back', (tester) async {
    final again = ValueNotifier<int>(0);
    final position = ValueNotifier<double>(0);
    addTearDown(again.dispose);
    addTearDown(position.dispose);
    await tester.pumpWidget(_app(CardPager(
        count: 6,
        position: position,
        toFirst: again,
        onOpen: (_, __) {},
        itemBuilder: (_, i, __) => Center(child: Text('card $i')))));
    for (var i = 0; i < 3; i++) {
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
      await tester.pumpAndSettle();
    }
    expect(position.value, greaterThan(1.5));
    again.value++;
    await tester.pumpAndSettle();
    expect(position.value, closeTo(0, 0.01));
    expect(find.text('card 0'), findsOneWidget);
  });

  testWidgets('a card opens at once after a swipe', (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(_app(CardPager(
        count: 6,
        onOpen: (_, i) => opened.add(i),
        itemBuilder: (_, i, __) => ColoredBox(
            color: Colors.blue, child: Center(child: Text('card $i'))))));
    final middle = tester.getCenter(find.byType(PageView));
    await tester.tapAt(middle); // at rest it opens once, not twice
    await tester.pumpAndSettle();
    expect(opened, [0]);
    for (final wait in [120, 200, 280, 360]) {
      opened.clear();
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
      for (var ms = 0; ms < wait; ms += 8) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      await tester.tapAt(middle); // it still settles
      await tester.pump();
      expect(opened, hasLength(1), reason: 'after $wait ms');
      await tester.pumpAndSettle();
      expect(find.text('card ${opened.single}'), findsOneWidget);
    }
  });

  testWidgets('only the controls of a wallpaper show above its picture',
      (tester) async {
    late bool flying;
    late BuildContext home;
    await tester.pumpWidget(_app(Builder(builder: (context) {
      home = context;
      return const SizedBox(width: 100, height: 200);
    })));
    Navigator.push(
        home,
        GrowRoute<void>(Builder(builder: (context) {
          flying = InFlight.of(context);
          return const Text('controls');
        }), source: home, picture: const ColoredBox(color: Colors.red)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(flying, isTrue);
    await tester.pumpAndSettle();
    expect(flying, isFalse);
    final place = tester.getRect(find.text('controls'));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(flying, isTrue);
    // they are not shrunk along with the picture
    expect(tester.getRect(find.text('controls')), place);
    await tester.pumpAndSettle();
    expect(find.text('controls'), findsNothing);
  });

  testWidgets('a note folds away', (tester) async {
    Widget note(bool on) => _app(Column(children: [
          Fold(on ? const SizedBox(height: 80, child: Text('note')) : null),
          const Text('below'),
        ]));
    await tester.pumpWidget(note(true));
    final open = tester.getTopLeft(find.text('below')).dy;
    await tester.pumpWidget(note(false));
    await tester.pumpAndSettle();
    expect(find.text('note'), findsNothing);
    expect(tester.getTopLeft(find.text('below')).dy, closeTo(open - 80, 0.5));
  });
}
