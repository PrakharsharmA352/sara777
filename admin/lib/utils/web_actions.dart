import 'dart:js_interop';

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
