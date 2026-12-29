import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Full-screen image with zoom buttons, mouse-wheel / pinch zoom and dragging.
Future<void> showImageViewer(BuildContext context, String url) => showDialog<void>(
      context: context,
      barrierColor: const Color(0xF20E0E0E),
      builder: (_) => _ImageViewer(url),
    );

class _ImageViewer extends StatefulWidget {
  final String url;
  const _ImageViewer(this.url);

  @override
  State<_ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<_ImageViewer> {
  static const _min = 0.5, _max = 6.0;
  final _view = TransformationController();

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  /// Zooms around the middle of the screen.
  void _zoom(double factor, Size size) {
    final now = _view.value.getMaxScaleOnAxis();
    final f = (now * factor).clamp(_min, _max) / now;
    final c = size.center(Offset.zero);
    _view.value = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(f, f, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1)
      ..multiply(_view.value);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        Widget tool(IconData icon, String tip, VoidCallback onTap) => IconButton(
              tooltip: tip,
              onPressed: onTap,
              color: Colors.white,
              icon: Icon(icon),
            );
        return Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _view,
                minScale: _min,
                maxScale: _max,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                trackpadScrollCausesScale: true,
                child: Center(
                  child: GestureDetector(
                    onDoubleTap: () => _zoom(2, box.biggest),
                    dragStartBehavior: DragStartBehavior.down,
                    child: Image.network(
                      widget.url,
                      errorBuilder: (_, __, ___) =>
                          const Text('This image could not be loaded', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: tool(Icons.close, 'Close', () => Navigator.of(context).pop()),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    tool(Icons.zoom_out, 'Zoom out', () => _zoom(1 / 1.25, box.biggest)),
                    ValueListenableBuilder(
                      valueListenable: _view,
                      builder: (_, m, __) => InkWell(
                        onTap: () => _view.value = Matrix4.identity(),
                        child: SizedBox(
                          width: 52,
                          child: Text(
                            '${(m.getMaxScaleOnAxis() * 100).round()}%',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                    tool(Icons.zoom_in, 'Zoom in', () => _zoom(1.25, box.biggest)),
                  ]),
                ),
              ),
            ),
          ]),
        );
      });
}
