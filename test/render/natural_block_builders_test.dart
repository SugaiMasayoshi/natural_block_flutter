import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

import '../rendered_spans.dart';

Widget _row(RowNode node, NaturalBlockScope scope) => const SizedBox();
Widget _cell(CellNode node, NaturalBlockScope scope) => const SizedBox();
Widget _column(ColumnNode node, NaturalBlockScope scope) => const SizedBox();
Widget _table(TableNode node, NaturalBlockScope scope) => const SizedBox();
Widget _tableCell(TableCellNode node, NaturalBlockScope scope) =>
    const SizedBox();
Widget _text(TextNode node, NaturalBlockScope scope) => const SizedBox();
Widget _raw(RawNode node, NaturalBlockScope scope) => const SizedBox();
Widget _custom(CustomNode node, NaturalBlockScope scope) => const SizedBox();
Widget _spacer(SpacerNode node, NaturalBlockScope scope) => const SizedBox();

void main() {
  group('NaturalBlockBuilders equality', () {
    const variants = <String, NaturalBlockBuilders>{
      'row': NaturalBlockBuilders(row: _row),
      'cell': NaturalBlockBuilders(cell: _cell),
      'column': NaturalBlockBuilders(column: _column),
      'table': NaturalBlockBuilders(table: _table),
      'tableCell': NaturalBlockBuilders(tableCell: _tableCell),
      'text': NaturalBlockBuilders(text: _text),
      'raw': NaturalBlockBuilders(raw: _raw),
      'custom': NaturalBlockBuilders(custom: _custom),
      'spacer': NaturalBlockBuilders(spacer: _spacer),
    };

    for (final entry in variants.entries) {
      test('${entry.key} is part of equality', () {
        expect(entry.value, isNot(NaturalBlockBuilders.defaults));
      });
    }
  });

  group('nested nodes are drawn through the scope', () {
    Future<void> pump(
      WidgetTester tester,
      String source,
      NaturalBlockBuilders builders,
    ) => tester.pumpWidget(
      MaterialApp(
        // ignore: non_const_argument_for_const_parameter
        home: NaturalBlockView(source: source, builders: builders),
      ),
    );

    testWidgets('a row cell is a column', (tester) async {
      await pump(
        tester,
        '^a^b^',
        NaturalBlockBuilders(column: (node, scope) => const Placeholder()),
      );

      expect(find.byType(Placeholder), findsNWidgets(2));
      expect(find.byType(TextNodeView), findsNothing);
    });

    testWidgets('the handlers reach a run in a row cell and a table cell', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NaturalBlockView(
            source: '^x^@`a`^\n~\n@`b`^c\n~',
            // ignore: non_const_argument_for_const_parameter
            customRuns: [(run) => tappableText(run, onTap: (_) {})],
          ),
        ),
      );

      final paragraphs = find.byType(RichText).evaluate().length;
      final tappable = [
        for (var i = 0; i < paragraphs; i++)
          for (final span in renderedSpans(tester, index: i))
            if (span.recognizer != null) span.text,
      ];
      expect(tappable, ['a', 'b']);
    });

    testWidgets('a spacer is a spacer, which can be a fixed gap', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            height: 300,
            child: NaturalBlockView(
              source: 'a\n|\nb',
              // ignore: non_const_argument_for_const_parameter
              builders: NaturalBlockBuilders(
                spacer: (node, scope) => const SizedBox(height: 40),
              ),
            ),
          ),
        ),
      );

      final a = tester.getRect(find.textContaining('a', findRichText: true));
      final b = tester.getRect(find.textContaining('b', findRichText: true));
      expect(b.top - a.bottom, 40);
    });

    testWidgets('a table cell is a tableCell', (tester) async {
      await pump(
        tester,
        '~\na^b\n~',
        NaturalBlockBuilders(tableCell: (node, scope) => const Placeholder()),
      );

      expect(find.byType(Placeholder), findsNWidgets(2));
      expect(find.byType(TextNodeView), findsNothing);
    });

    testWidgets('a custom block goes to custom, in a table cell too', (
      tester,
    ) async {
      final payloads = <String>[];
      await pump(
        tester,
        '@```note(slow)\nx\n```\n~\n@```page\n```^b\n~',
        NaturalBlockBuilders(
          custom: (node, scope) {
            payloads.add(node.payload);
            return const SizedBox.square(dimension: 10);
          },
        ),
      );

      expect(payloads, ['note(slow)', 'page']);
      expect(find.byType(RawNodeView), findsNothing);
    });

    testWidgets('a custom block no app took shows its text as raw', (
      tester,
    ) async {
      await pump(
        tester,
        '@```note(slow)\nsay this\n```\n@```page\n```',
        NaturalBlockBuilders.defaults,
      );

      expect(find.byType(RawNodeView), findsOneWidget);
      expect(find.text('say this', findRichText: true), findsOneWidget);
      expect(find.textContaining('note', findRichText: true), findsNothing);
    });
  });
}
