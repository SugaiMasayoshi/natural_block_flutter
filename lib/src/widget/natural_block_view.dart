import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';
import 'package:natural_block/natural_block.dart';

import '../custom/custom_block.dart';
import '../custom/run_handler.dart';
import '../render/natural_block_builders.dart';
import '../render/natural_block_render.dart';
import '../theme/natural_block_theme.dart';
import 'column_node_view.dart';

/// Draws natural_block markup: from a [NaturalBlockView.new] source, or from
/// a [NaturalBlockView.document] tree already parsed.
sealed class NaturalBlockView extends StatefulWidget {
  /// Null is `const NaturalBlockTheme()`. The colours it leaves open come
  /// from the text colour.
  final NaturalBlockTheme? theme;

  /// Must be `const`: a builder that reads your state would draw it once and
  /// keep it.
  final NaturalBlockBuilders builders;

  /// The handlers a custom run is offered to, in order, until one claims it.
  /// With none, custom runs are styled and nothing more.
  ///
  /// Must be `const`: the drawn lines are kept while this is the same list, so
  /// one written afresh each build redraws every line, and a handler that
  /// reads your state would draw it once and keep it. A tap gets the current
  /// `BuildContext` through `tappableText`'s `onTap` instead.
  final List<RunHandler> customRuns;

  /// The handlers a custom block is offered to, in order, until one claims
  /// it. Must be `const`, as [customRuns] must.
  final List<BlockHandler> customBlocks;

  const NaturalBlockView._({
    super.key,
    required this.theme,
    required this.builders,
    required this.customRuns,
    required this.customBlocks,
  });

  /// Parses [source] and draws it.
  const factory NaturalBlockView({
    Key? key,
    required String source,
    NaturalBlockTheme? theme,
    @mustBeConst NaturalBlockBuilders builders,
    @mustBeConst List<RunHandler> customRuns,
    @mustBeConst List<BlockHandler> customBlocks,
  }) = _SourceView;

  /// Draws [document] without parsing, for a tree that was parsed to be read
  /// first, or one built or cut apart by hand.
  const factory NaturalBlockView.document({
    Key? key,
    required DocumentNode document,
    NaturalBlockTheme? theme,
    @mustBeConst NaturalBlockBuilders builders,
    @mustBeConst List<RunHandler> customRuns,
    @mustBeConst List<BlockHandler> customBlocks,
  }) = _DocumentView;

  @override
  State<NaturalBlockView> createState() => _NaturalBlockViewState();
}

final class _SourceView extends NaturalBlockView {
  final String source;

  const _SourceView({
    super.key,
    required this.source,
    super.theme,
    super.builders = NaturalBlockBuilders.defaults,
    super.customRuns = const [],
    super.customBlocks = const [],
  }) : super._();
}

final class _DocumentView extends NaturalBlockView {
  final DocumentNode document;

  const _DocumentView({
    super.key,
    required this.document,
    super.theme,
    super.builders = NaturalBlockBuilders.defaults,
    super.customRuns = const [],
    super.customBlocks = const [],
  }) : super._();
}

class _NaturalBlockViewState extends State<NaturalBlockView> {
  DocumentNode _read() => switch (widget) {
    _SourceView(:final source) => NaturalBlockParser.parse(source),
    _DocumentView(:final document) => document,
  };

  late DocumentNode _document = _read();

  final _selection = _LineBreakSelection();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(NaturalBlockView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final unchanged = switch ((widget, oldWidget)) {
      (_SourceView(:final source), _SourceView(source: final was)) =>
        source == was,
      (_DocumentView(:final document), _DocumentView(document: final was)) =>
        identical(document, was),
      _ => false,
    };
    if (!unchanged) _document = _read();
  }

  // The same widget object lets Flutter skip the whole subtree.
  Widget? _cached;
  DocumentNode? _drawnDocument;
  NaturalBlockScope? _drawnScope;

  // Hot reload changes code, not inputs, so nothing drawn is kept.
  @override
  void reassemble() {
    super.reassemble();
    _document = _read();
    _cached = null;
  }

  @override
  Widget build(BuildContext context) {
    final given = widget.theme ?? const NaturalBlockTheme();
    final text = DefaultTextStyle.of(context).style.merge(given.base).color;
    final theme = text == null
        ? given
        : given.fillColors(
            negative: _toned(text, hue: 0),
            positive: _toned(text, hue: 130),
            rule: text.withValues(alpha: 0.2),
            stripe: text.withValues(alpha: 0.06),
            rawBackground: text.withValues(alpha: 0.08),
          );

    final scope = NaturalBlockScope(
      theme: theme,
      builders: widget.builders,
      customRuns: widget.customRuns,
      customBlocks: widget.customBlocks,
    );

    if (_cached == null ||
        _document != _drawnDocument ||
        scope != _drawnScope) {
      _drawnDocument = _document;
      _drawnScope = scope;
      _cached = ColumnNodeView(
        children: buildLayouts(_document.children, scope),
      );
    }

    return SelectionContainer(delegate: _selection, child: _cached!);
  }
}

/// Copies each paragraph it holds on a line of its own: Flutter joins them
/// with nothing between.
class _LineBreakSelection extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final texts = [
      for (final selectable in selectables)
        if (selectable.getSelectedContent() case final content?)
          content.plainText,
    ];
    if (texts.isEmpty) return null;
    return SelectedContent(plainText: texts.join('\n'));
  }
}

/// A colour of [hue] as bright as suits text drawn in [text], the same for
/// every hue.
Color _toned(Color text, {required double hue}) {
  final target = text.computeLuminance() < 0.5 ? 0.12 : 0.45;
  var dark = 0.0;
  var light = 1.0;
  for (var i = 0; i < 20; i++) {
    final middle = (dark + light) / 2;
    final color = HSLColor.fromAHSL(1, hue, 0.55, middle).toColor();
    if (color.computeLuminance() < target) {
      dark = middle;
    } else {
      light = middle;
    }
  }
  return HSLColor.fromAHSL(1, hue, 0.55, dark).toColor();
}
