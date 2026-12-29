import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Two-finger zoom for the whole panel: pinch on a touch screen or a trackpad.
/// While zoomed, dragging moves the view; pages keep scrolling and take the view along at their ends.
class PinchZoom extends StatefulWidget {
  final Widget child;
  const PinchZoom({super.key, required this.child});

  /// True while zoomed in.
  static final active = ValueNotifier<bool>(false);

  @override
  State<PinchZoom> createState() => _PinchZoomState();
}

class _PinchZoomState extends State<PinchZoom> {
  static const _max = 4.0;

  double _scale = 1;
  Offset _offset = Offset.zero;
  Size _size = Size.zero;

  /// Fingers on the screen, oldest first.
  final _touches = <int, Offset>{};

  void _set(double scale, Offset offset) {
    // Anything this close to 100% is meant to be 100%.
    final s = scale < 1.02 ? 1.0 : math.min(scale, _max);
    double inside(double v, double extent) => v.clamp(extent * (1 - s), 0.0);
    final o = Offset(inside(offset.dx, _size.width), inside(offset.dy, _size.height));
    if (s == _scale && o == _offset) return;
    setState(() {
      _scale = s;
      _offset = o;
    });
    PinchZoom.active.value = s > 1;
  }

  /// Zooms by [factor] keeping what was under [from] under [to].
  void _zoom(double factor, Offset from, Offset to) {
    final s = (_scale * factor).clamp(1.0, _max);
    _set(s, to - (from - _offset) * (s / _scale));
  }

  void _pan(Offset delta) => _set(_scale, _offset + delta);

  void _onMove(PointerMoveEvent e) {
    if (!_touches.containsKey(e.pointer)) return;
    if (_touches.length < 2) {
      _touches[e.pointer] = e.localPosition;
      return;
    }
    (double, Offset) pair() {
      final p = _touches.values.take(2).toList();
      return ((p[0] - p[1]).distance, (p[0] + p[1]) / 2);
    }

    final (d0, m0) = pair();
    _touches[e.pointer] = e.localPosition;
    final (d1, m1) = pair();
    if (d0 > 1 && d1 > 1) _zoom(d1 / d0, m0, m1);
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is PointerScaleEvent) {
      _zoom(e.scale, e.localPosition, e.localPosition);
    } else if (e is PointerScrollEvent && _scale > 1) {
      _pan(-e.scrollDelta);
    }
  }

  bool _onOverscroll(OverscrollNotification n) {
    if (_scale > 1 && _touches.length < 2) {
      final d = -n.overscroll * _scale;
      _pan(n.metrics.axis == Axis.vertical ? Offset(0, d) : Offset(d, 0));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size != _size) {
      _size = size;
      _offset = Offset(
        _offset.dx.clamp(size.width * (1 - _scale), 0.0),
        _offset.dy.clamp(size.height * (1 - _scale), 0.0),
      );
    }
    void release(PointerEvent e) => _touches.remove(e.pointer);

    return Listener(
      onPointerDown: (e) {
        if (e.kind == PointerDeviceKind.touch) _touches[e.pointer] = e.localPosition;
      },
      onPointerMove: _onMove,
      onPointerUp: release,
      onPointerCancel: release,
      onPointerSignal: _onSignal,
      child: RawGestureDetector(
        gestures: {
          _TwoFingerRecognizer: GestureRecognizerFactoryWithHandlers<_TwoFingerRecognizer>(
            _TwoFingerRecognizer.new,
            (_) {},
          ),
          if (_scale > 1)
            PanGestureRecognizer: GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
              PanGestureRecognizer.new,
              (r) => r.onUpdate = (d) {
                if (_touches.length < 2) _pan(d.delta);
              },
            ),
        },
        child: NotificationListener<OverscrollNotification>(
          onNotification: _onOverscroll,
          child: ClipRect(
            child: Transform(
              transform: Matrix4.identity()
                ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
                ..scaleByDouble(_scale, _scale, 1, 1),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Claims both fingers of a pinch, so the page under them neither scrolls nor taps.
class _TwoFingerRecognizer extends OneSequenceGestureRecognizer {
  _TwoFingerRecognizer() : super(supportedDevices: const {PointerDeviceKind.touch});

  int _down = 0;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (++_down >= 2) resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _down--;
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _down = 0;
    resolve(GestureDisposition.rejected);
  }

  @override
  String get debugDescription => 'two-finger zoom';
}
