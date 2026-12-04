import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

Widget buildGoogleMapEmbed({
  required double lat,
  required double lng,
  required String label,
}) {
  return _AndroidGoogleMapView(lat: lat, lng: lng, label: label);
}

class _AndroidGoogleMapView extends StatefulWidget {
  final double lat;
  final double lng;
  final String label;

  const _AndroidGoogleMapView({
    required this.lat,
    required this.lng,
    required this.label,
  });

  @override
  State<_AndroidGoogleMapView> createState() => _AndroidGoogleMapViewState();
}

class _AndroidGoogleMapViewState extends State<_AndroidGoogleMapView> {
  late final WebViewController _controller;
  bool _loading = true;

  String _embedHtml(double lat, double lng) => '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
<style>
  html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #F0FDF4; }
  iframe { border: 0; width: 100%; height: 100%; display: block; }
</style>
</head>
<body>
  <iframe
    src="https://maps.google.com/maps?q=$lat,$lng&z=14&output=embed"
    loading="eager"
    allowfullscreen
    referrerpolicy="no-referrer-when-downgrade">
  </iframe>
</body>
</html>
''';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF0FDF4))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadHtmlString(
        _embedHtml(widget.lat, widget.lng),
        baseUrl: 'https://ustaadai-backend.onrender.com',
      );
  }

  @override
  void didUpdateWidget(covariant _AndroidGoogleMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lat != widget.lat || oldWidget.lng != widget.lng) {
      setState(() => _loading = true);
      _controller.loadHtmlString(
        _embedHtml(widget.lat, widget.lng),
        baseUrl: 'https://ustaadai-backend.onrender.com',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              Container(
                color: const Color(0xFFF0FDF4),
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF006B3F)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
