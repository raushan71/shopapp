import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class ProductImageZoom extends StatefulWidget {
  final String imageUrl;
  final String? thumbnailUrl;
  final String productName;

  const ProductImageZoom({
    super.key,
    required this.imageUrl,
    required this.productName,
    this.thumbnailUrl,
  });

  @override
  State<ProductImageZoom> createState() => _ProductImageZoomState();
}

class _ProductImageZoomState extends State<ProductImageZoom> {
  double _scale = 1;
  double _startScale = 1;
  Offset _offset = Offset.zero;
  Offset _focalPoint = Offset.zero;
  Offset _doubleTapPosition = Offset.zero;
  Size _viewportSize = Size.zero;

  @override
  void didUpdateWidget(covariant ProductImageZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _scale = 1;
      _offset = Offset.zero;
    }
  }

  Offset _constrainOffset(Offset offset, double scale) => Offset(
    offset.dx.clamp(_viewportSize.width * (1 - scale), 0.0).toDouble(),
    offset.dy.clamp(_viewportSize.height * (1 - scale), 0.0).toDouble(),
  );

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _focalPoint = (details.localFocalPoint - _offset) / _scale;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _scale = (_startScale * details.scale).clamp(1.0, 5.0).toDouble();
      _offset = _constrainOffset(
        details.localFocalPoint - _focalPoint * _scale,
        _scale,
      );
    });
  }

  void _toggleZoom() {
    setState(() {
      if (_scale > 1) {
        _scale = 1;
        _offset = Offset.zero;
      } else {
        _scale = 3;
        _offset = _constrainOffset(-_doubleTapPosition * (_scale - 1), _scale);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = constraints.biggest;
        _offset = _constrainOffset(_offset, _scale);
        return RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            _ProductImageScaleGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  _ProductImageScaleGestureRecognizer
                >(() => _ProductImageScaleGestureRecognizer(), (recognizer) {
                  recognizer.canPan = () => _scale > 1;
                  recognizer.onStart = _onScaleStart;
                  recognizer.onUpdate = _onScaleUpdate;
                }),
            DoubleTapGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  DoubleTapGestureRecognizer
                >(
                  () => DoubleTapGestureRecognizer(),
                  (recognizer) => recognizer
                    ..onDoubleTapDown = (details) {
                      _doubleTapPosition = details.localPosition;
                    }
                    ..onDoubleTap = _toggleZoom,
                ),
          },
          child: ClipRect(
            child: Transform(
              transform: Matrix4.identity()
                ..setEntry(0, 0, _scale)
                ..setEntry(1, 1, _scale)
                ..setEntry(0, 3, _offset.dx)
                ..setEntry(1, 3, _offset.dy),
              child: Semantics(
                image: true,
                label: widget.productName,
                child: SizedBox.expand(
                  child: _buildImage(widget.imageUrl, allowFallback: true),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildImage(String imageUrl, {required bool allowFallback}) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
      errorWidget: (_, __, ___) {
        final thumbnailUrl = widget.thumbnailUrl;
        if (allowFallback &&
            thumbnailUrl != null &&
            thumbnailUrl.trim().isNotEmpty &&
            thumbnailUrl != imageUrl) {
          return _buildImage(thumbnailUrl, allowFallback: false);
        }
        return const Center(child: Icon(Icons.broken_image_outlined));
      },
    );
  }
}

// Leave single-finger swipes to the gallery and page until the image is zoomed.
class _ProductImageScaleGestureRecognizer extends ScaleGestureRecognizer {
  bool Function() canPan = () => false;

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    // Claim the pinch before either finger starts a gallery or page drag.
    if ((event is PointerDownEvent && pointerCount >= 2) ||
        (event is PointerMoveEvent && canPan())) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void resolve(GestureDisposition disposition) {
    if (disposition == GestureDisposition.accepted &&
        pointerCount < 2 &&
        !canPan()) {
      return;
    }
    super.resolve(disposition);
  }
}
