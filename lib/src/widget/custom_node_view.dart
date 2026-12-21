import 'package:flutter/widgets.dart';
import 'package:natural_block/natural_block.dart';

import '../custom/custom_block.dart';
import '../custom/first_claimed.dart';
import '../render/natural_block_builders.dart';

class CustomNodeView extends StatelessWidget {
  final CustomNode node;

  final NaturalBlockScope scope;

  const CustomNodeView({super.key, required this.node, required this.scope});

  @override
  Widget build(BuildContext context) {
    final theme = scope.theme;
    final rootStyle = DefaultTextStyle.of(context).style.merge(theme.base);
    final block = CustomBlock(
      payload: node.payload,
      text: node.text,
      style: theme.styleFor(
        node.decoration,
        baseSize: rootStyle.fontSize ?? kDefaultFontSize,
        kind: theme.custom,
      ),
      theme: theme,
      decoration: node.decoration,
    );
    return firstClaimed(scope.customBlocks, block, written: node.payload) ??
        unclaimedBlock(block);
  }
}
