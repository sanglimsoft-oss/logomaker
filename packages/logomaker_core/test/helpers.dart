import 'package:logomaker_core/logomaker_core.dart';

/// A rectangle object placed at ([x], [y]).
PathObject box(String id, double x, double y, double width, double height) =>
    PathObject(
      id: id,
      pathData: rectanglePath(width, height),
      width: width,
      height: height,
      style: Style(transform: Matrix2x3.translation(x, y)),
    );
