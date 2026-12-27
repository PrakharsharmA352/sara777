import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('document.documentElement.requestFullscreen')
external void _requestFullscreen();

@JS('document.exitFullscreen')
external void _exitFullscreen();

@JS('document.fullscreenElement')
external JSAny? get _fullscreenElement;

@JS('window.open')
external void _windowOpen(JSString url, JSString target);

bool isWebFullscreen() {
  try {
    return _fullscreenElement != null;
  } catch (_) {
    return false;
  }
}

void toggleWebFullscreen() {
  try {
    if (_fullscreenElement != null) {
      _exitFullscreen();
    } else {
      _requestFullscreen();
    }
  } catch (_) {}
}

void openExternalUrl(String url) {
  try {
    _windowOpen(url.toJS, '_blank'.toJS);
  } catch (_) {}
}

@JS('document.createElement')
external JSObject _createElement(JSString tag);

void downloadCsvFile(String filename, String csvContent) {
  try {
    final encoded = Uri.encodeComponent(csvContent);
    final anchor = _createElement('a'.toJS);
    anchor.setProperty('href'.toJS, 'data:text/csv;charset=utf-8,$encoded'.toJS);
    anchor.setProperty('download'.toJS, filename.toJS);
    anchor.callMethod('click'.toJS);
  } catch (_) {}
}
