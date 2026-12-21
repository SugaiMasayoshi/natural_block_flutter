import 'package:flutter/foundation.dart';

/// The first answer of [handlers] to [offered] that is not null. One that
/// throws is reported and passed over.
T? firstClaimed<A, T extends Object>(
  List<T? Function(A offered)> handlers,
  A offered, {
  required String written,
}) {
  for (final handler in handlers) {
    try {
      if (handler(offered) case final claimed?) return claimed;
    } catch (exception, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: exception,
          stack: stack,
          library: 'natural_block_flutter',
          context: ErrorDescription('while a handler drew "$written"'),
        ),
      );
    }
  }
  return null;
}
