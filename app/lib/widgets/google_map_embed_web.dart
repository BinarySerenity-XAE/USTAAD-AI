import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget buildGoogleMapEmbed({
  required double lat,
  required double lng,
  required String label,
}) {
  final viewId = 'gmap-${lat.toStringAsFixed(4)}-${lng.toStringAsFixed(4)}-${label.hashCode}';
  ui_web.platformViewRegistry.registerViewFactory(viewId, (int id) {
    final iframe = web.HTMLIFrameElement()
      ..src = 'https://maps.google.com/maps?q=$lat,$lng&z=13&output=embed'
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..allowFullscreen = true;
    return iframe;
  });

  return ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      height: 210,
      width: double.infinity,
      child: HtmlElementView(viewType: viewId),
    ),
  );
}
