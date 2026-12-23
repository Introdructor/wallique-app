import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallique/theme.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/card_pager.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/sliding_segments.dart';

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
    await tester.pump(); // the route's first frame is out of sight
    await tester.pump();
    expect(tester.getRect(picture), rectMoreOrLessEquals(place, epsilon: 1));
    var last = place.width;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = tester.getRect(picture);
      expect(now.width, greaterThanOrEqualTo(last - 0.01));
      last = now.width;
    }
    await tester.pumpAndSettle();
    expect(picture, findsNothing); // the page itself is there now
    expect(find.text('page'), findsOneWidget);
    // pages have no colour of their own, so this has to lie below them
    expect(
        find.ancestor(
            of: find.text('page'), matching: find.byType(AppBackground)),
        findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 396));
    expect(tester.getRect(picture), rectMoreOrLessEquals(place, epsilon: 4));
    await tester.pumpAndSettle();
    expect(find.text('page'), findsNothing);
    expect(tester.getRect(card), place);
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
