import 'command.dart';
import 'document.dart';

/// The edited document together with its undo and redo stacks.
final class LogoHistory {
  /// Starts a history, keeping at most [limit] undo steps.
  LogoHistory(LogoDocument document, {this.limit = 100}) : _current = document {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
  }

  /// Maximum number of undo steps.
  final int limit;

  LogoDocument _current;
  final List<LogoDocument> _undo = [];
  final List<LogoDocument> _redo = [];

  /// The current document.
  LogoDocument get document => _current;

  /// Whether [undo] would change anything.
  bool get canUndo => _undo.isNotEmpty;

  /// Whether [redo] would change anything.
  bool get canRedo => _redo.isNotEmpty;

  /// Applies [command]; a failing or empty command changes nothing.
  LogoDocument apply(LogoCommand command) {
    final next = command.apply(_current);
    if (identical(next, _current)) return _current;
    _undo.add(_current);
    if (_undo.length > limit) _undo.removeAt(0);
    _redo.clear();
    return _current = next;
  }

  /// Steps back once.
  LogoDocument undo() {
    if (_undo.isEmpty) return _current;
    _redo.add(_current);
    return _current = _undo.removeLast();
  }

  /// Repeats the last undone step.
  LogoDocument redo() {
    if (_redo.isEmpty) return _current;
    _undo.add(_current);
    return _current = _redo.removeLast();
  }
}
