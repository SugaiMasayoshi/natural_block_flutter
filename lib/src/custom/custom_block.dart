import 'package:flutter/widgets.dart';
import 'package:natural_block/natural_block.dart';

import '../theme/natural_block_theme.dart';
import '../widget/raw_node_view.dart';

final class CustomBlock {
  /// What follows the opening fence on its line.
  final String payload;

  /// The lines between the fences.
  final String text;

  /// What a custom run with the block's decoration would be drawn with,
  /// `fontSize` always resolved.
  final TextStyle style;

  final NaturalBlockTheme theme;

  final SpanDecoration decoration;

  const CustomBlock({
    required this.payload,
    required this.text,
    required this.style,
    required this.theme,
    required this.decoration,
  });
}

/// Answers how [block] is drawn, or null to leave it to the next handler.
typedef BlockHandler = Widget? Function(CustomBlock block);

/// A custom block as drawn when no handler claims it: its text as a raw block,
/// or nothing when that is empty.
Widget unclaimedBlock(CustomBlock block) => block.text.isEmpty
    ? const SizedBox.shrink()
    : RawNodeView(
        node: RawNode(text: block.text, decoration: block.decoration),
        theme: block.theme,
      );
