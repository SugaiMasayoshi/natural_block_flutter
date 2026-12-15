import 'package:material_ui/material_ui.dart';

import '../widget/natural_block_theme.dart';

final _positiveLight = ColorScheme.fromSeed(seedColor: Colors.green).primary;
final _positiveDark = ColorScheme.fromSeed(
  seedColor: Colors.green,
  brightness: Brightness.dark,
).primary;

extension NaturalBlockMaterialTheme on NaturalBlockTheme {
  /// This theme with the colours it leaves open taken from [scheme]: the
  /// error colour, a green for its brightness, and the primary colour for a
  /// custom. What it sets stays.
  NaturalBlockTheme resolve(ColorScheme scheme) =>
      copyWith(custom: TextStyle(color: scheme.primary).merge(custom))
          .fillColors(
            negative: scheme.error,
            positive: scheme.brightness == Brightness.light
                ? _positiveLight
                : _positiveDark,
            rule: scheme.outlineVariant,
            stripe: scheme.surfaceContainerHigh,
            rawBackground: scheme.surfaceContainerHigh,
          );
}
