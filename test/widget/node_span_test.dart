import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

RunRendering? _shout(CustomRun run) => run.text == 'shout'
    ? (span: const TextSpan(text: 'HEY'), dispose: () {})
    : null;

RunRendering? _box(CustomRun run) => run.text == 'box'
    ? (
        span: const WidgetSpan(child: SizedBox(width: 4, height: 4)),
        dispose: () {},
      )
    : null;

Future<List<RenderParagraph>> _paragraphsOf(
  WidgetTester tester,
  String source,
) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: NaturalBlockView(source: source, customRuns: const [_shout, _box]),
    ),
  );
  return tester
      .renderObjectList<RenderParagraph>(find.byType(RichText))
      .toList();
}

NaturalBlockNode? _nodeAt(RenderParagraph paragraph, int offset) =>
    NodeSpan.at(paragraph.text, offset)?.node;

void main() {
  testWidgets('every character of a line leads to the run it was drawn for', (
    tester,
  ) async {
    final paragraph = (await _paragraphsOf(
      tester,
      'a:!b:! `c` @`shout` @`plain`',
    )).single;
    final drawn = paragraph.text.toPlainText(includeSemanticsLabels: false);

    expect(drawn, 'ab c HEY plain');
    final nodes = [
      for (var offset = 0; offset < drawn.length; offset++)
        _nodeAt(paragraph, offset),
    ];
    expect(nodes[0], isA<TextSpanNode>());
    expect(
      (nodes[1]! as TextSpanNode).decoration,
      const SpanDecoration(tone: Tone.negative),
    );
    expect(nodes[3], isA<RawSpanNode>());
    for (final offset in [5, 6, 7]) {
      expect(
        nodes[offset],
        isA<CustomSpanNode>().having((node) => node.text, 'text', 'shout'),
        reason: 'what a handler draws still leads to its run',
      );
    }
    expect(
      nodes[9],
      isA<CustomSpanNode>().having((node) => node.text, 'text', 'plain'),
    );
  });

  testWidgets('a widget in a line counts as one character', (tester) async {
    final paragraph = (await _paragraphsOf(tester, '@`box`x')).single;

    expect(_nodeAt(paragraph, 0), isA<CustomSpanNode>());
    expect(
      _nodeAt(paragraph, 1),
      isA<TextSpanNode>().having((node) => node.text, 'text', 'x'),
    );
    expect(_nodeAt(paragraph, 2), isNull);
  });

  testWidgets('a raw block leads to its node', (tester) async {
    final paragraph = (await _paragraphsOf(tester, ':+```\nline\n```')).single;

    expect(
      _nodeAt(paragraph, 0),
      isA<RawNode>().having(
        (node) => node.decoration,
        'decoration',
        const SpanDecoration(sizeOffset: 1),
      ),
    );
  });
}
