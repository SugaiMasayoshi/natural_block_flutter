import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Its child at [width] and [height], keeping its shape; infinite is all the
/// space there is. Not `Image`'s own sizes: those leave space around the
/// picture and break in tables and unbounded space.
class ShapedSize extends SingleChildRenderObjectWidget {
  final double? width;
  final double? height;

  const ShapedSize({
    super.key,
    required this.width,
    required this.height,
    required Widget super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderShapedSize(width, height);

  @override
  void updateRenderObject(BuildContext context, RenderShapedSize renderObject) {
    renderObject
      ..width = width
      ..height = height;
  }
}

class RenderShapedSize extends RenderProxyBox {
  RenderShapedSize(this._width, this._height);

  double? _width;
  set width(double? value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  double? _height;
  set height(double? value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  Size _sizeWithin(BoxConstraints constraints, RenderBox child) {
    final own = child.getDryLayout(constraints.loosen());
    if (own.isEmpty) return constraints.constrain(own);

    final width = _within(_width, constraints.maxWidth);
    final height = _within(_height, constraints.maxHeight);
    final scale = switch ((width, height)) {
      (null, null) => 1.0,
      (final width?, null) => width / own.width,
      (null, final height?) => height / own.height,
      (final width?, final height?) => min(
        width / own.width,
        height / own.height,
      ),
    };
    return constraints.constrainSizeAndAttemptToPreserveAspectRatio(
      own * scale,
    );
  }

  /// Null when not written, or infinite with no end to the space.
  static double? _within(double? written, double space) {
    if (written == null) return null;
    final length = min(written, space);
    return length.isFinite ? length : null;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => switch (child) {
    final child? => _sizeWithin(constraints, child),
    null => constraints.smallest,
  };

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    size = _sizeWithin(constraints, child);
    child.layout(BoxConstraints.tight(size));
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      getDryLayout(BoxConstraints(maxHeight: height)).width;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      getDryLayout(BoxConstraints(maxHeight: height)).width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;
}
