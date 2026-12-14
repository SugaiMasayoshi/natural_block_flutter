import 'package:flutter/widgets.dart';
import 'package:natural_block/natural_block.dart';

import 'natural_block_builders.dart';

/// A widget for each of [nodes]: the blocks, rows and spacers a document
/// holds, or the blocks and spacers of a row's cell.
List<Widget> buildLayouts(List<LayoutNode> nodes, NaturalBlockScope scope) =>
    List.generate(nodes.length, (i) {
      final node = nodes[i];
      return switch (node) {
        RowNode() => scope.builders.row(node, scope),
        ColumnNode() => scope.builders.column(node, scope),
        SpacerNode() => scope.builders.spacer(node, scope),
      };
    });

/// A widget for each of [nodes]: the lines, raw blocks, custom blocks and
/// tables a block or a table cell holds.
List<Widget> buildContents(List<ContentNode> nodes, NaturalBlockScope scope) =>
    List.generate(nodes.length, (i) {
      final node = nodes[i];
      return switch (node) {
        TableNode() => scope.builders.table(node, scope),
        TextNode() => scope.builders.text(node, scope),
        RawNode() => scope.builders.raw(node, scope),
        CustomNode() => scope.builders.custom(node, scope),
      };
    });
