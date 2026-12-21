import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:natural_block_flutter/natural_block_flutter.dart';

import '../rendered_spans.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: DefaultTextStyle(
      style: const TextStyle(fontSize: 14, color: Color(0xFF000000)),
      child: child,
    ),
  );

  Future<void> pumpImages(
    WidgetTester tester,
    String source, {
    NaturalBlockTheme theme = const NaturalBlockTheme(),
  }) => tester.pumpWidget(
    wrap(
      NaturalBlockView(
        source: source,
        theme: theme,
        customRuns: const [NaturalBlockImages.network],
      ),
    ),
  );

  test('sourceOf reads image(...) and declines what it cannot read', () {
    const expected = <String, String?>{
      'image(https://example.invalid/a.png)': 'https://example.invalid/a.png',
      'image(https://example.invalid/x.png?id=you&v=2)':
          'https://example.invalid/x.png?id=you&v=2',
      'image(https://example.invalid/a_(1).png)':
          'https://example.invalid/a_(1).png',
      'img(https://example.invalid/a.png)': null,
      'image( https://example.invalid/a.png )': 'https://example.invalid/a.png',
      'image(https://example.invalid/a.png, width: 800, height: fill)':
          'https://example.invalid/a.png',
      'image("https://example.invalid/a,b.png")':
          'https://example.invalid/a,b.png',
      'image(https://example.invalid/a.png) ': null,
      'image()': null,
      'image(a.png, b.png)': null,
      'image(a.png, widht: 800)': null,
      'image(a.png, width: big)': null,
      'image(a.png, width: 0)': null,
      'image(a.png, width:800)': null,
      'image(a.png, width: 1, width: 2)': null,
    };

    for (final MapEntry(key: text, value: source) in expected.entries) {
      expect(NaturalBlockImages.sourceOf(text), source, reason: '"$text"');
    }
  });

  test('kindOf classifies where a payload points', () {
    const expected = <ImageSourceKind, List<String>>{
      ImageSourceKind.network: [
        'https://example.invalid/a.png',
        'http://example.invalid/a.png',
        'https://example.invalid/x.png?id=you',
      ],
      ImageSourceKind.file: [
        r'C:\Users\sugai\a.png',
        'C:/Users/sugai/a.png',
        r'D:\photos\My Pictures\a.png',
        r'c:\lower\a.png',
        r'\\server\share\a.png',
        '/home/sugai/a.png',
        'file:///C:/Users/a.png',
      ],
      ImageSourceKind.relative: ['./assets/a.png', 'assets/a.png', 'a.png', ''],
    };

    for (final MapEntry(key: kind, value: sources) in expected.entries) {
      for (final source in sources) {
        expect(
          NaturalBlockImages.kindOf(source),
          kind,
          reason: '"$source" is $kind',
        );
      }
    }
  });

  test(
    'imageOf draws a URL or a file as fit says, and not a relative path',
    () {
      final network = NaturalBlockImages.imageOf(
        'https://example.invalid/a.png',
        fit: BoxFit.cover,
      );
      final file = NaturalBlockImages.imageOf('C:/a.png', fit: BoxFit.cover);

      expect(
        network,
        isA<Image>().having((image) => image.fit, 'fit', BoxFit.cover),
      );
      expect(
        file,
        isA<Image>().having((image) => image.fit, 'fit', BoxFit.cover),
      );
      expect(NaturalBlockImages.imageOf('images/a.png'), isNull);
    },
  );

  group('Images', () {
    testWidgets('an image payload becomes a WidgetSpan, not text', (
      tester,
    ) async {
      await pumpImages(tester, '@`image(https://example.invalid/a.png)`');

      final richText = tester.widget<RichText>(find.byType(RichText));
      final line = (richText.text as TextSpan).children!.single as TextSpan;
      final child = line.children!.single as NodeSpan;

      expect(
        child.children!.single,
        isA<WidgetSpan>(),
        reason: 'the run renders as a widget rather than as its text',
      );
      expect(
        (child.children!.single as WidgetSpan).alignment,
        PlaceholderAlignment.middle,
        reason:
            'not `WidgetSpan`\'s own default of bottom, which leaves the '
            'text beside it hanging below the image',
      );
    });

    testWidgets('width and height size an image, keeping its shape, within '
        'its space', (tester) async {
      final folder = Directory.systemTemp.createTempSync('natural_block_');
      final file = File('${folder.path}/200x100.png');
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
        final image = await recorder.endRecording().toImage(200, 100);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await file.writeAsBytes(png!.buffer.asUint8List());
      });
      addTearDown(() => folder.deleteSync(recursive: true));

      Future<Size> drawnAt(String written, {required double width}) async {
        await tester.pumpWidget(
          wrap(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: NaturalBlockView(
                  source: written.replaceAll('<file>', file.path),
                  customRuns: const [NaturalBlockImages.local],
                ),
              ),
            ),
          ),
        );
        for (var tries = 0; tries < 20; tries++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (tester.getSize(find.byType(Image)) != Size.zero) break;
        }
        return tester.getSize(find.byType(Image));
      }

      String image(String arguments) => '@`image(<file>$arguments)`';

      expect(await drawnAt(image(''), width: 1000), const Size(200, 100));
      expect(await drawnAt(image(''), width: 100), const Size(100, 50));
      expect(
        await drawnAt(image(', width: 400'), width: 1000),
        const Size(400, 200),
      );
      expect(
        await drawnAt(image(', height: 50'), width: 1000),
        const Size(100, 50),
      );
      expect(
        await drawnAt(image(', width: 400, height: 50'), width: 1000),
        const Size(100, 50),
        reason: 'both fit the image inside them',
      );
      expect(
        await drawnAt(image(', width: fill'), width: 300),
        const Size(300, 150),
      );
      expect(
        await drawnAt(image(', width: 400'), width: 100),
        const Size(100, 50),
        reason: 'never past its space',
      );
      expect(
        await drawnAt(':--${image('')}', width: 1000),
        const Size(200, 100),
        reason: 'the decoration around it does not size it',
      );
    });

    testWidgets('an image carries a semantic label', (tester) async {
      await pumpImages(tester, '@`image(https://example.invalid/a.png)`');

      expect(
        tester.widget<Image>(find.byType(Image)).semanticLabel,
        'https://example.invalid/a.png',
      );
    });

    testWidgets('networkImage gives the image network draws, as a widget', (
      tester,
    ) async {
      final image = NaturalBlockImages.networkImage(
        'image(https://example.invalid/a.png)',
        const TextStyle(fontSize: 30),
      );
      await tester.pumpWidget(wrap(image!));

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('networkBlock draws a custom block whose payload is an image', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NaturalBlockView(
            source: '@```image(https://example.invalid/a.png)\n```',
            customBlocks: [NaturalBlockImages.networkBlock],
          ),
        ),
      );

      expect(
        tester.widget<Image>(find.byType(Image)).semanticLabel,
        'https://example.invalid/a.png',
      );
    });

    testWidgets('an image block with lines in it is declined, so they show', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NaturalBlockView(
            source: '@```image(https://example.invalid/a.png)\nsay this\n```',
            customBlocks: [
              NaturalBlockImages.networkBlock,
              NaturalBlockImages.localBlock,
            ],
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.text('say this', findRichText: true), findsOneWidget);
    });

    testWidgets('a block image that cannot be read shows its payload at the '
        'size of the text around it', (tester) async {
      await tester.pumpWidget(
        wrap(
          const DefaultTextStyle(
            style: TextStyle(fontSize: 40, color: Color(0xFF000000)),
            child: NaturalBlockView(
              source: '@```image(C:/no/such/file.png)\n```',
              customBlocks: [NaturalBlockImages.localBlock],
            ),
          ),
        ),
      );
      final shown = find.text('image(C:/no/such/file.png)');
      for (var tries = 0; tries < 20 && shown.evaluate().isEmpty; tries++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }

      expect(tester.widget<Text>(shown).style!.fontSize, 40);
    });

    testWidgets('network declines a local path rather than fetching it', (
      tester,
    ) async {
      await pumpImages(tester, '@`image(C:/a.png)`');

      expect(find.byType(Image), findsNothing);
      expect(renderedSpans(tester).single.text, 'image(C:/a.png)');
    });

    testWidgets('an image that cannot be drawn falls back to its payload', (
      tester,
    ) async {
      for (final (payload, handler) in [
        ('image(https://example.invalid/a.png)', NaturalBlockImages.network),
        ('image(C:/no/such/file.png)', NaturalBlockImages.local),
      ]) {
        await tester.pumpWidget(
          // ignore: non_const_argument_for_const_parameter
          wrap(NaturalBlockView(source: '@`$payload`', customRuns: [handler])),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(Image),
            matching: find.text(payload, findRichText: true),
          ),
          findsOneWidget,
          reason: 'the image was tried, and its error shows the payload',
        );
      }
    });

    testWidgets('NaturalBlockImages.local draws a local path from a file', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NaturalBlockView(
            source: r'@`image(C:\a.png)`',
            customRuns: [NaturalBlockImages.local, NaturalBlockImages.network],
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as FileImage).scale, 1);
      expect(image.semanticLabel, r'C:\a.png');
    });

    testWidgets('NaturalBlockImages.local still draws a network image', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NaturalBlockView(
            source: '@`image(https://example.invalid/a.png)`',
            customRuns: [NaturalBlockImages.local, NaturalBlockImages.network],
          ),
        ),
      );

      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isA<NetworkImage>(),
      );
    });

    testWidgets(
      'NaturalBlockImages.local declines a file URI it cannot turn into a '
      'path, rather than throwing',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            const NaturalBlockView(
              source: '@`image(file:///a.png?v=1)`',
              customRuns: [
                NaturalBlockImages.local,
                NaturalBlockImages.network,
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(Image), findsNothing);
        expect(renderedSpans(tester).single.text, 'image(file:///a.png?v=1)');
      },
    );

    testWidgets('NaturalBlockImages.local leaves a relative path to the app', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const NaturalBlockView(
            source: '@`image(assets/a.png)`',
            customRuns: [NaturalBlockImages.local, NaturalBlockImages.network],
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(renderedSpans(tester).single.text, 'image(assets/a.png)');
    });

    test('localImage reads the path an app resolved a relative one to', () {
      const style = TextStyle(fontSize: 30);

      expect(NaturalBlockImages.localImage('image(a.png)', style), isNull);
      expect(
        NaturalBlockImages.localImage(
          'image(a.png)',
          style,
          path: 'C:/talk/a.png',
        ),
        isNotNull,
      );
    });

    testWidgets('an image read from a resolved path is labelled as written', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: NaturalBlockImages.localImage(
            'image(a.png)',
            const TextStyle(fontSize: 30),
            path: 'C:/talk/a.png',
          )!,
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as FileImage).file.path, 'C:/talk/a.png');
      expect(image.semanticLabel, 'a.png');
    });
  });
}
