import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';

extension type _JsEditor(JSObject _) implements JSObject {
  external String html();
  external String text();
  external void dispose();
}

@JS('skAdmin.createEditor')
external _JsEditor _createEditor(JSObject host, String html, JSFunction onHeight, JSFunction onChange);

/// The text of a [RichEditor], kept while the editor itself is rebuilt.
class RichEditorController {
  String _html = '';
  String? _text;
  _JsEditor? _editor;

  /// Formatted content, for showing in this editor again.
  String get html => _editor?.html() ?? _html;

  /// The same content as plain text, one line per paragraph or list item, or null if never shown.
  String? get text => _editor?.text() ?? _text;

  /// Content for the next time the editor is shown.
  void load({required String? html, required Iterable<String> lines}) {
    _html = html ??
        lines.map((l) => '<p>${l.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')}</p>').join();
    _text = null;
  }

  /// Empties it; give the [RichEditor] a new key so it is built again.
  void clear() {
    _editor?.dispose();
    _editor = null;
    _html = '';
    _text = null;
  }

  void _attach(_JsEditor editor) => _editor = editor;

  void _detach(_JsEditor? editor) {
    if (editor == null || _editor != editor) return;
    _html = editor.html();
    _text = editor.text();
    _editor = null;
    editor.dispose();
  }
}

/// Word-processor style editor (see web/admin.js). Grows with its content.
class RichEditor extends StatefulWidget {
  final RichEditorController controller;
  const RichEditor(this.controller, {super.key});

  @override
  State<RichEditor> createState() => _RichEditorState();
}

class _RichEditorState extends State<RichEditor> {
  double _height = 120;
  _JsEditor? _editor;

  void _create(Object element) {
    final editor = _createEditor(
      element as JSObject,
      widget.controller._html,
      (double height) {
        // The browser reports sizes in the middle of its own layout.
        if (height > 0 && height != _height) {
          scheduleMicrotask(() {
            if (mounted) setState(() => _height = height);
          });
        }
      }.toJS,
      () {}.toJS,
    );
    _editor = editor;
    widget.controller._attach(editor);
  }

  @override
  void dispose() {
    widget.controller._detach(_editor);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _height,
        child: HtmlElementView.fromTagName(tagName: 'div', onElementCreated: _create),
      );
}
