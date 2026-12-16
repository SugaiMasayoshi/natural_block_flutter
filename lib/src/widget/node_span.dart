import 'package:flutter/painting.dart';
import 'package:natural_block/natural_block.dart';

/// A span drawn for [node], a run or a raw block, so what reads the drawn
/// text can tell what was written with [NodeSpan.at].
class NodeSpan extends TextSpan {
  final NaturalBlockNode node;

  const NodeSpan({required this.node, super.text, super.children, super.style});

  /// The [NodeSpan] in [span] that holds the character at [offset], counted
  /// as a `RenderParagraph` counts it.
  static NodeSpan? at(InlineSpan span, int offset) {
    if (span is NodeSpan) return span;
    if (span is! TextSpan) return null;
    var start = span.text?.length ?? 0;
    if (offset < start) return null;
    for (final child in span.children ?? const <InlineSpan>[]) {
      final end =
          start + child.toPlainText(includeSemanticsLabels: false).length;
      if (offset < end) return at(child, offset - start);
      start = end;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is NodeSpan && node == other.node && super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, node);
}
