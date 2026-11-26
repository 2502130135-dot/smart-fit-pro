import 'dart:io';
import 'dart:ui' as ui;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Convierte un widget (tarjeta de logro) en imagen PNG y abre el menú de compartir.
class ShareService {
  ShareService._();

  static Future<bool> shareWidgetImage(GlobalKey boundaryKey, {required String text}) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary) return false;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return false;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/smartfit_logro_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(data.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(text: text, files: [XFile(file.path)]));
      return true;
    } catch (e) {
      debugPrint('[Share] Error: $e');
      return false;
    }
  }
}
