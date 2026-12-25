import 'document.dart';
import 'geometry.dart';
import 'objects.dart';

/// An edit of a document.
///
/// Commands address top-level objects; ungroup to edit a member.
abstract class LogoCommand {
  /// Lets subclasses be constant.
  const LogoCommand();

  /// Returns the edited document, or [document] itself when nothing changes.
  LogoDocument apply(LogoDocument document);
}

/// Position of the top-level object [id]; throws when absent.
int indexOfObject(LogoDocument document, String id) {
  final index = document.objects.indexWhere((o) => o.id == id);
  if (index < 0) throw ArgumentError.value(id, 'id', 'no such object');
  return index;
}

/// The top-level objects named by [ids], in drawing order.
List<LogoObject> pickObjects(LogoDocument document, Set<String> ids) {
  for (final id in ids) {
    indexOfObject(document, id);
  }
  return [
    for (final o in document.objects)
      if (ids.contains(o.id)) o,
  ];
}

/// [object] moved by [world] in canvas coordinates.
LogoObject transformed(LogoObject object, Matrix2x3 world) => object.withStyle(
      object.style.copyWith(transform: world * object.style.transform),
    );

/// Applies a canvas transform to each object in [ids].
LogoDocument transformObjects(
  LogoDocument document,
  Set<String> ids,
  Matrix2x3 Function(LogoObject) world,
) {
  if (pickObjects(document, ids).isEmpty) return document;
  return document.copyWith(
    objects: [
      for (final o in document.objects)
        ids.contains(o.id) ? transformed(o, world(o)) : o,
    ],
  );
}
