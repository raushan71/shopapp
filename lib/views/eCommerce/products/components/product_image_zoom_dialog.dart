import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:itrsp_shop/generated/l10n.dart';

class ProductImageZoomDialog extends StatefulWidget {
  final String imageUrl;
  final String? thumbnailUrl;
  final String productName;

  const ProductImageZoomDialog({
    super.key,
    required this.imageUrl,
    required this.productName,
    this.thumbnailUrl,
  });

  @override
  State<ProductImageZoomDialog> createState() => _ProductImageZoomDialogState();
}

class _ProductImageZoomDialogState extends State<ProductImageZoomDialog> {
  final _transformationController = TransformationController();
  Offset _doubleTapPosition = Offset.zero;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_transformationController.value.getMaxScaleOnAxis() > 1) {
      _transformationController.value = Matrix4.identity();
    } else {
      const scale = 3.0;
      _transformationController.value = Matrix4.identity()
        ..setEntry(0, 0, scale)
        ..setEntry(1, 1, scale)
        ..setEntry(0, 3, -_doubleTapPosition.dx * (scale - 1))
        ..setEntry(1, 3, -_doubleTapPosition.dy * (scale - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                const CloseButton(color: Colors.white),
              ],
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTapDown: (details) {
                  _doubleTapPosition = details.localPosition;
                },
                onDoubleTap: _toggleZoom,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 1,
                  maxScale: 5,
                  child: SizedBox.expand(
                    child: _buildImage(widget.imageUrl, allowFallback: true),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                S.of(context).imageZoomHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(String imageUrl, {required bool allowFallback}) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.contain,
      placeholder: (_, __) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
      errorWidget: (_, __, ___) {
        final thumbnailUrl = widget.thumbnailUrl;
        if (allowFallback &&
            thumbnailUrl != null &&
            thumbnailUrl.trim().isNotEmpty &&
            thumbnailUrl != imageUrl) {
          return _buildImage(thumbnailUrl, allowFallback: false);
        }
        return const Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: Colors.white70,
            size: 48,
          ),
        );
      },
    );
  }
}
