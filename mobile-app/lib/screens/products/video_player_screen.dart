import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../providers/locale_provider.dart';
import '../../theme/tokens.dart';

/// Plays a product's video full screen.
///
/// The API hands us one of two things and says which: an `embed` URL for a
/// YouTube or Vimeo link, or a `file` URL for a video uploaded in the admin.
/// Both play in the same webview — the embed as the provider's own player,
/// the upload wrapped in a bare `<video controls>` — so the app needs no
/// extra video dependency and no second code path to keep working.
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.url,
    required this.type,
    this.title,
  });

  final String url;

  /// 'embed' (YouTube/Vimeo) or 'file' (an upload).
  final String type;

  final String? title;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (e) {
          debugPrint('Product video failed: ${e.description}');
          if (mounted) setState(() { _loading = false; _failed = true; });
        },
      ));

    if (widget.type == 'file') {
      _controller.loadHtmlString(_filePage(widget.url));
    } else {
      _controller.loadRequest(Uri.parse(widget.url));
    }
  }

  /// A minimal page around an uploaded file: black, edge to edge, with the
  /// platform's own controls. `playsinline` keeps iOS from hijacking it into
  /// its own full-screen player on top of this screen.
  String _filePage(String src) => '''
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, user-scalable=no">
<style>
  html, body { margin:0; height:100%; background:#000; }
  video { width:100%; height:100%; object-fit:contain; background:#000; }
</style>
</head>
<body>
<video src="$src" controls autoplay playsinline></video>
</body>
</html>
''';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          if (!_failed) WebViewWidget(controller: _controller),

          if (_loading && !_failed)
            const Center(
              child: SizedBox(
                width: 28, height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              ),
            ),

          if (_failed)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.xxl),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 48),
                  const SizedBox(height: AppSpace.lg),
                  Text(s.videoUnavailable,
                    textAlign: TextAlign.center,
                    style: AppType.body.on(Colors.white70)),
                ]),
              ),
            ),

          PositionedDirectional(
            top: AppSpace.sm,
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
        ]),
      ),
    );
  }
}
