import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// UC001 "Text to voice" mode: speaks the current screen and app messages with
/// the phone's text-to-speech engine.
///
/// The screen text comes from Flutter's semantics tree (the same labels a
/// screen reader uses), so every screen is covered without per-screen code.
/// The tree is only built while [enable] holds a handle.
class ReadAloudService {
  ReadAloudService._();
  static final instance = ReadAloudService._();

  /// Label of the read-aloud button itself, left out of what is read.
  static const ownLabels = {'Read aloud', 'Stop reading', 'القراءة بصوت عالٍ', 'إيقاف القراءة'};

  final _tts = FlutterTts();
  final speaking = ValueNotifier<bool>(false);
  SemanticsHandle? _semantics;
  bool _ready = false;
  int _pending = 0;

  bool get enabled => _semantics != null;

  /// Turns the mode on: keeps the semantics tree built so the screen can be read.
  void enable() => _semantics ??= SemanticsBinding.instance.ensureSemantics();

  void disable() {
    stop();
    _semantics?.dispose();
    _semantics = null;
  }

  Future<void> _init(String languageCode) async {
    if (!_ready) {
      _ready = true;
      await _tts.setQueueMode(1); // Android: queue utterances instead of flushing
      await _tts.setSpeechRate(0.45);
      void done() {
        if (--_pending <= 0) {
          _pending = 0;
          speaking.value = false;
        }
      }

      _tts.setCompletionHandler(done);
      _tts.setErrorHandler((_) => done());
      _tts.setCancelHandler(() {
        _pending = 0;
        speaking.value = false;
      });
    }
    await _tts.setLanguage(languageCode == 'ar' ? 'ar' : 'en-US');
  }

  /// Speaks [parts] one after the other.
  Future<void> speak(List<String> parts, String languageCode) async {
    final items = parts.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (items.isEmpty) return;
    await _init(languageCode);
    speaking.value = true;
    for (final item in items) {
      _pending++;
      await _tts.speak(item);
    }
  }

  Future<void> stop() async {
    _pending = 0;
    speaking.value = false;
    await _tts.stop();
  }

  /// Reads the visible screen top to bottom (screen reader order).
  Future<void> readScreen(String languageCode) async {
    await stop();
    final parts = screenText();
    if (kDebugMode) debugPrint('ReadAloud: ${parts.join(' | ')}');
    await speak(parts, languageCode);
  }

  /// The labels and values of the visible screen in traversal order,
  /// without repeats and without the read-aloud button.
  static List<String> screenText() {
    final out = <String>[];
    void visit(SemanticsNode node) {
      if (node.isInvisible) return;
      final data = node.getSemanticsData();
      // Icon-only buttons carry their name as a tooltip, not a label.
      final name = data.label.trim().isNotEmpty ? data.label : data.tooltip;
      final text = [name, data.value].where((s) => s.trim().isNotEmpty).join(', ');
      final line = text.isNotEmpty ? text : data.hint;
      if (line.trim().isNotEmpty &&
          !ownLabels.contains(data.label) &&
          (out.isEmpty || out.last != line)) {
        out.add(line.replaceAll('\n', '. '));
      }
      for (final child in node.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
        visit(child);
      }
    }

    for (final view in RendererBinding.instance.renderViews) {
      final root = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (root != null) visit(root);
    }
    return out;
  }
}
