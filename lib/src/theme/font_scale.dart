import 'dart:math' as math;

/// How many times the size around it a run `sizeOffset` steps of `:+` or
/// `:-` is drawn. Override `==` in a subclass to keep a theme equal between
/// builds.
abstract class FontScale {
  const FontScale();

  /// [step] times per step, kept between [min] and [max] times.
  const factory FontScale.steps(double step, {double? min, double? max}) =
      _StepFontScale;

  double scaleFor(int sizeOffset);
}

class _StepFontScale extends FontScale {
  final double step;
  final double? min;
  final double? max;

  const _StepFontScale(this.step, {this.min, this.max});

  @override
  double scaleFor(int sizeOffset) {
    var scale = math.pow(step, sizeOffset).toDouble();
    if (max case final max?) scale = math.min(scale, max);
    if (min case final min?) scale = math.max(scale, min);
    return scale;
  }

  @override
  bool operator ==(Object other) =>
      other is _StepFontScale &&
      other.step == step &&
      other.min == min &&
      other.max == max;

  @override
  int get hashCode => Object.hash(step, min, max);
}
