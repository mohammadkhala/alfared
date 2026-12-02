import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../theme/tokens.dart';

/// Full-screen photo viewer opened by tapping a product image.
///
/// Product shots on the detail page sit in a 260dp box, which is too small
/// to judge a shade of lipstick or read the text on a bottle — the one
/// thing a cosmetics shopper actually needs from a photo. This opens the
/// image full-bleed with pinch-to-zoom, double-tap-to-zoom and swipe
/// between the product's other images.
class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.heroTag,
  });

  final List<String> images;
  final int initialIndex;

  /// Hero tag of the thumbnail that opened this, so the first image flies
  /// in from where it was tapped instead of cutting.
  final String? heroTag;

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  late final PageController _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  /// One controller per page so zoom resets when you swipe away.
  final Map<int, TransformationController> _zoom = {};

  @override
  void dispose() {
    _pages.dispose();
    for (final c in _zoom.values) {
      c.dispose();
    }
    super.dispose();
  }

  TransformationController _controllerFor(int i) =>
      _zoom.putIfAbsent(i, TransformationController.new);

  /// Double tap toggles between fit and 2.5×, centred on the tap, which is
  /// faster than pinching when you just want a closer look.
  void _toggleZoom(int i, TapDownDetails details) {
    final c = _controllerFor(i);
    if (c.value != Matrix4.identity()) {
      c.value = Matrix4.identity();
      return;
    }
    const scale = 2.5;
    final p = details.localPosition;
    c.value = Matrix4.identity()
      ..translateByDouble(-p.dx * (scale - 1), -p.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    final many = widget.images.length > 1;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pages,
          itemCount: widget.images.length,
          onPageChanged: (i) {
            // Reset the page we left so coming back shows it unzoomed.
            _zoom[_index]?.value = Matrix4.identity();
            setState(() => _index = i);
          },
          itemBuilder: (_, i) {
            Widget image = CachedNetworkImage(
              imageUrl: widget.images[i],
              fit: BoxFit.contain,
              placeholder: (_, __) => const Center(
                child: SizedBox(width: 28, height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)),
              ),
              errorWidget: (_, __, ___) => const Center(
                child: Icon(Icons.image_not_supported_outlined, color: Colors.white54, size: 48)),
            );

            if (i == widget.initialIndex && widget.heroTag != null) {
              image = Hero(tag: widget.heroTag!, child: image);
            }

            return GestureDetector(
              onDoubleTapDown: (d) => _toggleZoom(i, d),
              // onDoubleTap must exist for onDoubleTapDown to fire.
              onDoubleTap: () {},
              child: InteractiveViewer(
                transformationController: _controllerFor(i),
                minScale: 1,
                maxScale: 5,
                child: SizedBox.expand(child: image),
              ),
            );
          },
        ),

        // Close button, inset from the status bar.
        PositionedDirectional(
          top: MediaQuery.of(context).padding.top + AppSpace.sm,
          end: AppSpace.sm,
          child: Semantics(
            button: true,
            label: s.close,
            child: InkResponse(
              onTap: () => Navigator.of(context).pop(),
              radius: AppSize.tap / 2,
              child: Container(
                width: AppSize.tap, height: AppSize.tap,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
              ),
            ),
          ),
        ),

        if (many)
          PositionedDirectional(
            bottom: MediaQuery.of(context).padding.bottom + AppSpace.xl,
            start: 0, end: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.images.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 6, height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: active ? 1 : 0.4),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
      ]),
    );
  }
}
