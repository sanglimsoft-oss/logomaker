import 'command.dart';
import 'document.dart';
import 'geometry.dart';
import 'objects.dart';

/// Where [Reorder] sends an object.
enum ZOrder {
  /// Above everything.
  front,

  /// Below everything.
  back,

  /// One step up.
  forward,

  /// One step down.
  backward,
}

/// Changes the drawing order of one object.
final class Reorder extends LogoCommand {
  /// Creates the command.
  const Reorder(this.id, this.order);

  /// Object to move.
  final String id;

  /// Direction.
  final ZOrder order;

  @override
  LogoDocument apply(LogoDocument document) {
    final from = indexOfObject(document, id);
    final last = document.objects.length - 1;
    final to = switch (order) {
      ZOrder.front => last,
      ZOrder.back => 0,
      ZOrder.forward => from < last ? from + 1 : from,
      ZOrder.backward => from > 0 ? from - 1 : from,
    };
    if (to == from) return document;
    final objects = [...document.objects];
    objects.insert(to, objects.removeAt(from));
    return document.copyWith(objects: objects);
  }
}

/// Puts objects into a new group at the level of the highest member.
final class Group extends LogoCommand {
  /// Creates the command.
  const Group(this.ids, this.groupId);

  /// Members; at least two.
  final Set<String> ids;

  /// Id of the new group.
  final String groupId;

  @override
  LogoDocument apply(LogoDocument document) {
    final members = pickObjects(document, ids);
    if (members.length < 2) throw ArgumentError.value(ids, 'ids', 'need two');
    final top = indexOfObject(document, members.last.id);
    final group = GroupObject(id: groupId, children: members);
    return document.copyWith(
      objects: [
        for (var i = 0; i < document.objects.length; i++)
          if (i == top)
            group
          else if (!ids.contains(document.objects[i].id))
            document.objects[i],
      ],
    );
  }
}

/// Dissolves a group without changing how its members look in place.
final class Ungroup extends LogoCommand {
  /// Creates the command.
  const Ungroup(this.id);

  /// Group to dissolve.
  final String id;

  @override
  LogoDocument apply(LogoDocument document) {
    final index = indexOfObject(document, id);
    final group = document.objects[index];
    if (group is! GroupObject) {
      throw ArgumentError.value(id, 'id', 'not a group');
    }
    return document.copyWith(
      objects: [...document.objects]..replaceRange(index, index + 1, [
          for (final child in group.children)
            child.withStyle(
              child.style.copyWith(
                transform: group.style.transform * child.style.transform,
                opacity: group.style.opacity * child.style.opacity,
              ),
            ),
        ]),
    );
  }
}

/// Copies objects, each copy just above its original and slightly shifted.
final class Duplicate extends LogoCommand {
  /// Creates the command; [newId] names the copy of each original id,
  /// including group members.
  const Duplicate(this.ids, this.newId, {this.dx = 10, this.dy = 10});

  /// Objects to copy.
  final Set<String> ids;

  /// Supplies unused ids.
  final String Function(String original) newId;

  /// Horizontal shift of the copies.
  final double dx;

  /// Vertical shift of the copies.
  final double dy;

  LogoObject _copy(LogoObject object) {
    final renamed = object is GroupObject
        ? GroupObject(
            id: newId(object.id),
            style: object.style,
            children: object.children.map(_copy),
          )
        : object.withId(newId(object.id));
    return renamed;
  }

  @override
  LogoDocument apply(LogoDocument document) {
    if (pickObjects(document, ids).isEmpty) return document;
    final shift = Matrix2x3.translation(dx, dy);
    return document.copyWith(
      objects: [
        for (final o in document.objects) ...[
          o,
          if (ids.contains(o.id)) transformed(_copy(o), shift),
        ],
      ],
    );
  }
}

/// Removes objects.
final class Delete extends LogoCommand {
  /// Creates the command.
  const Delete(this.ids);

  /// Objects to remove.
  final Set<String> ids;

  @override
  LogoDocument apply(LogoDocument document) {
    if (pickObjects(document, ids).isEmpty) return document;
    return document.copyWith(
      objects: document.objects.where((o) => !ids.contains(o.id)),
    );
  }
}
