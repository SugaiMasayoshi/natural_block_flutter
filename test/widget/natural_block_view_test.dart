import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

import '../rendered_spans.dart';

void main() {
  for (final text in const [Color(0xFF000000), Color(0xFFFFFFFF)]) {
    testWidgets('with no theme, the tones are coloured apart from $text', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: TextStyle(color: text),
            child: const NaturalBlockView(source: ':!a:! :%b:%'),
          ),
        ),
      );

      final colors = renderedSpans(tester)
          .where((span) => span.text != ' ')
          .map((span) => span.style!.color)
          .toList();
      expect(colors, hasLength(2));
      expect(colors.toSet(), hasLength(2));
      expect(colors, isNot(contains(text)));
      expect(
        colors.first!.computeLuminance(),
        closeTo(colors.last!.computeLuminance(), 0.01),
        reason: 'one tone stands out no less than the other',
      );
    });
  }

  group('Selectable text', () {
    testWidgets('a drag selects across cells, rows, a box and a raw block', (
      tester,
    ) async {
      RunRendering? boxed(CustomRun run) =>
          widgetRun(const SizedBox(width: 20, height: 10));

      SelectedContent? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (content) => selected = content,
            child: NaturalBlockView(
              source: '^a^b^\nc @`x` d\n`raw`\ne',
              // ignore: non_const_argument_for_const_parameter
              customRuns: [boxed],
            ),
          ),
        ),
      );

      final paragraphs = find.byType(RichText);
      final drag = await tester.startGesture(
        tester.getTopLeft(paragraphs.first) + const Offset(1, 1),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await drag.moveTo(
        tester.getBottomRight(paragraphs.last) - const Offset(1, 1),
      );
      await tester.pump();
      await drag.up();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(selected!.plainText.replaceAll(RegExp(r'\s'), ''), 'abcdrawe');
    });

    testWidgets('a copy puts each line, block and cell on a line', (
      tester,
    ) async {
      SelectedContent? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: SelectionArea(
            onSelectionChanged: (content) => selected = content,
            child: const NaturalBlockView(source: '上\n:+中\n=下\n^左^右^'),
          ),
        ),
      );

      final paragraphs = find.byType(RichText);
      final drag = await tester.startGesture(
        tester.getTopLeft(paragraphs.first) + const Offset(1, 1),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await drag.moveTo(
        tester.getBottomRight(paragraphs.last) - const Offset(1, 1),
      );
      await tester.pump();
      await drag.up();
      await tester.pump();

      expect(selected!.plainText, '上\n中\n下\n左\n右');
    });
  });

  group('the document is drawn once per source, not once per frame', () {
    testWidgets('a hot reload draws it again', (tester) async {
      // Stands in for handler and builder code a hot reload replaces.
      var drawnAs = 'old';
      RunRendering? handler(CustomRun run) =>
          (span: TextSpan(text: '$drawnAs ${run.text}'), dispose: () {});
      Widget raw(RawNode node, NaturalBlockScope scope) =>
          Text('$drawnAs ${node.text}');

      await tester.pumpWidget(
        MaterialApp(
          home: NaturalBlockView(
            source: '@`x`\n```\nr\n```',
            // ignore: non_const_argument_for_const_parameter
            builders: NaturalBlockBuilders(raw: raw),
            // ignore: non_const_argument_for_const_parameter
            customRuns: [handler],
          ),
        ),
      );
      expect(renderedSpans(tester).first.text, 'old x');
      expect(find.text('old r'), findsOneWidget);

      drawnAs = 'new';
      tester.binding.buildOwner!.reassemble(tester.binding.rootElement!);
      await tester.pump();

      expect(renderedSpans(tester).first.text, 'new x', reason: 'a handler');
      expect(find.text('new r'), findsOneWidget, reason: 'a builder');
    });

    testWidgets('a handler reading an inherited widget sees it change', (
      tester,
    ) async {
      RunRendering? reads(CustomRun run) => widgetRun(
        Builder(
          builder: (context) =>
              Text('${MediaQuery.sizeOf(context).width.round()}'),
        ),
      );

      final customRuns = <RunHandler>[reads];
      Widget view(double width) => MediaQuery(
        data: MediaQueryData(size: Size(width, 600)),
        child: MaterialApp(
          // ignore: non_const_argument_for_const_parameter
          home: NaturalBlockView(source: '@`x`', customRuns: customRuns),
        ),
      );

      await tester.pumpWidget(view(300));
      expect(find.text('300'), findsOneWidget);

      await tester.pumpWidget(view(500));
      expect(find.text('500'), findsOneWidget);
    });

    testWidgets('a builder reading an inherited widget sees it change', (
      tester,
    ) async {
      final builders = NaturalBlockBuilders(
        text: (node, scope) => Builder(
          builder: (context) =>
              Text('${MediaQuery.sizeOf(context).width.round()}'),
        ),
      );

      Widget view(double width) => MediaQuery(
        data: MediaQueryData(size: Size(width, 600)),
        child: MaterialApp(
          // ignore: non_const_argument_for_const_parameter
          home: NaturalBlockView(source: 'anything', builders: builders),
        ),
      );

      await tester.pumpWidget(view(300));
      expect(find.text('300'), findsOneWidget);

      await tester.pumpWidget(view(500));
      expect(find.text('500'), findsOneWidget);
    });

    testWidgets('editing one line leaves the other lines as they were', (
      tester,
    ) async {
      var calls = 0;
      RunRendering? counting(CustomRun run) {
        calls++;
        return null;
      }

      final customRuns = <RunHandler>[counting];

      Widget view(String source) => MaterialApp(
        // ignore: non_const_argument_for_const_parameter
        home: NaturalBlockView(source: source, customRuns: customRuns),
      );

      await tester.pumpWidget(view('<one @`a`\n<two @`b`'));
      expect(calls, 2, reason: 'both lines built their custom span');

      calls = 0;
      await tester.pumpWidget(view('<ONE @`a`\n<two @`b`'));

      expect(calls, 1, reason: 'only the edited line builds its spans again');
    });

    testWidgets('every part of the scope reaches the comparison', (
      tester,
    ) async {
      const inert = <RunHandler>[];
      final wired = <RunHandler>[(run) => tappableText(run, onTap: (_) {})];

      Widget view({
        NaturalBlockTheme? theme,
        NaturalBlockBuilders builders = NaturalBlockBuilders.defaults,
        List<RunHandler>? customRuns,
      }) => MaterialApp(
        home: NaturalBlockView(
          source: '@`tap`',
          theme: theme,
          // ignore: non_const_argument_for_const_parameter
          builders: builders,
          // ignore: non_const_argument_for_const_parameter
          customRuns: customRuns ?? wired,
        ),
      );

      await tester.pumpWidget(view(customRuns: inert));
      expect(renderedSpans(tester).single.recognizer, isNull);

      await tester.pumpWidget(view());
      expect(
        renderedSpans(tester).single.recognizer,
        isNotNull,
        reason: 'customRuns',
      );

      const sized = NaturalBlockTheme(
        custom: TextStyle(color: Color(0xFF123456)),
      );

      await tester.pumpWidget(view(theme: sized));
      expect(
        renderedSpans(tester).single.style!.color,
        const Color(0xFF123456),
        reason: 'theme',
      );

      await tester.pumpWidget(
        view(
          theme: sized,
          builders: NaturalBlockBuilders(
            text: (node, scope) => const Placeholder(),
          ),
        ),
      );
      expect(find.byType(Placeholder), findsOneWidget, reason: 'builders');
    });

    testWidgets('a parsed tree draws as its source does', (tester) async {
      const source = '<one\n^two^three^';
      await tester.pumpWidget(
        const MaterialApp(home: NaturalBlockView(source: source)),
      );
      final fromSource = renderedSpans(tester, index: 1).single.toPlainText();

      await tester.pumpWidget(
        MaterialApp(
          home: NaturalBlockView.document(
            document: NaturalBlockParser.parse(source),
          ),
        ),
      );
      expect(find.text('one'), findsOneWidget);
      expect(renderedSpans(tester, index: 1).single.toPlainText(), fromSource);
    });

    testWidgets('a different tree draws again, an equal one does not', (
      tester,
    ) async {
      var builds = 0;
      Widget countingText(TextNode node, NaturalBlockScope scope) {
        builds++;
        return Text(node.children.whereType<TextSpanNode>().single.text);
      }

      Widget view(String source) => MaterialApp(
        home: NaturalBlockView.document(
          document: NaturalBlockParser.parse(source),
          // ignore: non_const_argument_for_const_parameter
          builders: NaturalBlockBuilders(text: countingText),
        ),
      );

      await tester.pumpWidget(view('one'));
      expect(builds, 1);

      await tester.pumpWidget(view('one'));
      expect(builds, 1, reason: 'an equal tree, parsed afresh, is kept');

      await tester.pumpWidget(view('two'));
      expect(builds, 2);
      expect(find.text('two'), findsOneWidget);
    });

    testWidgets('an ancestor rebuild does not re-parse', (tester) async {
      var builds = 0;
      Widget countingText(TextNode node, NaturalBlockScope scope) {
        builds++;
        return const SizedBox.shrink();
      }

      final rebuild = ValueNotifier<int>(0);
      addTearDown(rebuild.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<int>(
            valueListenable: rebuild,
            builder: (context, value, _) => Column(
              children: [
                Text('rebuild $value'),
                NaturalBlockView(
                  source: '<one\n<two\n<three',
                  // ignore: non_const_argument_for_const_parameter
                  builders: NaturalBlockBuilders(text: countingText),
                ),
              ],
            ),
          ),
        ),
      );

      expect(builds, 3, reason: 'three blocks on the first build');

      for (var i = 1; i <= 5; i++) {
        rebuild.value = i;
        await tester.pump();
      }

      expect(
        find.text('rebuild 5'),
        findsOneWidget,
        reason: 'the ancestor really did rebuild',
      );
      expect(
        builds,
        3,
        reason:
            'the view hands back the very same tree, so nothing below it is '
            'built again -- not the parse, and not the widgets either',
      );
    });
  });

  group('Tables', () {
    testWidgets('every kind of block renders in an unbounded width', (
      tester,
    ) async {
      for (final source in [
        'plain',
        '=A',
        '>A',
        '`code here`',
        '^a^b^',
        '=~\nA^B^\nC^D^\n~',
        '   ',
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: NaturalBlockView(source: source),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull, reason: '"$source"');
      }
    });
  });

  testWidgets('right to left, < is the right edge and > the left', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              child: NaturalBlockView(source: '<A\n>B'),
            ),
          ),
        ),
      ),
    );

    Rect rectOf(String text) =>
        tester.getRect(find.text(text, findRichText: true));

    expect(rectOf('A').right, closeTo(400, 1));
    expect(rectOf('B').left, closeTo(0, 1));
  });
}
