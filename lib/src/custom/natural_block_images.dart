import 'package:flutter/widgets.dart';
import 'package:natural_block/natural_block.dart';

import 'custom_block.dart';
import 'local_file_image_stub.dart'
    if (dart.library.io) 'local_file_image_io.dart';
import 'run_handler.dart';
import 'shaped_size.dart';

enum ImageSourceKind { network, file, relative }

/// Draws `image(<source>, width: …, height: …)`, a size being logical pixels
/// or `fill`. An image that cannot be drawn shows its payload as text.
abstract final class NaturalBlockImages {
  /// Draws `image(<url>)` by fetching it.
  static RunRendering? network(CustomRun run) =>
      _drawn(networkImage(run.text, run.style));

  /// Draws `image(<path>)` or `image(file:...)` by reading the file. Declines
  /// where there is no `dart:io`, the web.
  static RunRendering? local(CustomRun run) =>
      _drawn(localImage(run.text, run.style));

  /// [network] for a custom block. Declines one with lines in it.
  static Widget? networkBlock(CustomBlock block) =>
      block.text.isEmpty ? networkImage(block.payload, block.style) : null;

  /// [local] for a custom block. Declines one with lines in it.
  static Widget? localBlock(CustomBlock block) =>
      block.text.isEmpty ? localImage(block.payload, block.style) : null;

  /// The image of a [payload] that `network` draws, or null where it declines.
  /// One that cannot be drawn shows [payload] in [style].
  static Widget? networkImage(String payload, TextStyle style) {
    final image = _read(payload);
    if (image == null || kindOf(image.source) != ImageSourceKind.network) {
      return null;
    }

    return ShapedSize(
      width: image.width,
      height: image.height,
      child: Image.network(
        image.source,
        fit: BoxFit.contain,
        semanticLabel: image.source,
        errorBuilder: (_, _, _) => Text(payload, style: style),
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : SizedBox.square(dimension: style.fontSize),
      ),
    );
  }

  /// The image of a [payload] that `local` draws, or null where it declines.
  /// [path] reads a file the app resolved from the payload, a relative one for
  /// instance; an image that cannot be drawn still shows [payload] in [style].
  static Widget? localImage(String payload, TextStyle style, {String? path}) {
    final written = _read(payload);
    final source = path ?? written?.source;
    if (source == null || kindOf(source) != ImageSourceKind.file) return null;

    final image = localFileImage(
      source,
      label: written?.source ?? source,
      errorBuilder: (_, _, _) => Text(payload, style: style),
    );
    return image == null
        ? null
        : ShapedSize(
            width: written?.width,
            height: written?.height,
            child: image,
          );
  }

  /// An image of [source], a URL or a file path, as [fit] places it in its
  /// space; null for a relative path, or a file where there is no `dart:io`.
  static Widget? imageOf(
    String source, {
    BoxFit fit = BoxFit.contain,
    ImageErrorWidgetBuilder? errorBuilder,
  }) {
    final shown = errorBuilder ?? (_, _, _) => const SizedBox.shrink();
    return switch (kindOf(source)) {
      ImageSourceKind.network => Image.network(
        source,
        fit: fit,
        semanticLabel: source,
        errorBuilder: shown,
      ),
      ImageSourceKind.file => localFileImage(
        source,
        label: source,
        errorBuilder: shown,
        fit: fit,
      ),
      ImageSourceKind.relative => null,
    };
  }

  static RunRendering? _drawn(Widget? image) =>
      image == null ? null : widgetRun(image);

  /// The source of an `image(...)` payload, or null when it cannot be read.
  static String? sourceOf(String text) => _read(text)?.source;

  static ({String source, double? width, double? height})? _read(String text) {
    final argument = payloadArgument(text, 'image');
    if (argument == null) return null;
    if (readArguments(argument) case (positional: [final source], :final named)
        when source.isNotEmpty && named.keys.every(_sizeNames.contains)) {
      final sizes = named.map(
        (name, written) => MapEntry(name, _size(written)),
      );
      if (sizes.containsValue(null)) return null;
      return (source: source, width: sizes['width'], height: sizes['height']);
    }
    return null;
  }

  static const _sizeNames = {'width', 'height'};

  static double? _size(String written) {
    if (written == 'fill') return double.infinity;
    final size = double.tryParse(written);
    return size != null && size > 0 ? size : null;
  }

  /// Where a source points: a network URL, a local file, or a path relative to
  /// something only the app knows.
  static ImageSourceKind kindOf(String source) {
    final uri = Uri.tryParse(source);
    if (uri == null) return ImageSourceKind.relative;

    // `Uri` reads `C:/Users/a.png` as scheme `c`, and no registered scheme
    // is one letter, so a one-letter scheme is a drive.
    if (uri.scheme.length == 1 || uri.scheme == 'file') {
      return ImageSourceKind.file;
    }
    if (uri.hasScheme) return ImageSourceKind.network;

    // Rooted with no scheme is this machine's, UNC included. Unrooted
    // needs a base only the app has.
    return uri.hasAbsolutePath
        ? ImageSourceKind.file
        : ImageSourceKind.relative;
  }
}
