import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:native_cutout/native_cutout.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ClothingAiResult {
  final String? name;
  final String? category;
  final String? color;
  final String? season;
  final File? cleanedImage; // garment on a transparent square (PNG)
  final String? cutoutNote; // why there is no cutout (diagnostics)

  const ClothingAiResult({
    this.name,
    this.category,
    this.color,
    this.season,
    this.cleanedImage,
    this.cutoutNote,
  });

  bool get hasAttributes =>
      name != null || category != null || color != null || season != null;
  bool get hasAnything => hasAttributes || cleanedImage != null;
}

/// Description: Gemini via the `analyze-clothing` Edge Function.
/// Background removal: ML Kit on the phone (free, no key).
class ClothingAiService {
  ClothingAiService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<ClothingAiResult> analyze(
      File photo, {
        required List<String> categories,
        required List<String> colors,
        required List<String> seasons,
      }) async {
    // Normalised copy: orientation fixed, max 1024px.
    final jpeg = await compute(_prepare, await photo.readAsBytes());
    final prepared = File(
      '${Directory.systemTemp.path}/prepared_'
          '${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await prepared.writeAsBytes(jpeg);

    // Two independent jobs in parallel. Each catches its own errors,
    // so one failing never breaks the other.
    final describeJob = _describe(jpeg, categories, colors, seasons);
    final cutoutJob = _cutout(prepared);
    final attrs = await describeJob;
    final cutout = await cutoutJob;

    try {
      await prepared.delete();
    } catch (_) {}

    return ClothingAiResult(
      name: attrs?['name'],
      category: attrs?['category'],
      color: attrs?['color'],
      season: attrs?['season'],
      cleanedImage: cutout.file,
      cutoutNote: cutout.note,
    );
  }

  Future<Map<String, String?>?> _describe(
      Uint8List jpeg,
      List<String> categories,
      List<String> colors,
      List<String> seasons,
      ) async {
    try {
      final response = await _client.functions
          .invoke(
        'analyze-clothing',
        body: {
          'image': base64Encode(jpeg),
          'mime': 'image/jpeg',
          'categories': categories,
          'colors': colors,
          'seasons': seasons,
        },
      )
          .timeout(const Duration(seconds: 45));

      final data = response.data;
      final attrs = data is Map ? data['attributes'] : null;
      if (attrs is! Map) {
        debugPrint('ClothingAi: no attributes in response: $data');
        return null;
      }

      String? allowed(dynamic v, List<String> options) =>
          (v is String && options.contains(v)) ? v : null;
      final n = attrs['name'];
      return {
        'name': (n is String && n.trim().isNotEmpty) ? n.trim() : null,
        'category': allowed(attrs['category'], categories),
        'color': allowed(attrs['color'], colors),
        'season': allowed(attrs['season'], seasons),
      };
    } catch (e) {
      debugPrint('ClothingAi: description failed - $e');
      return null;
    }
  }

  /// Returns the transparent cutout (PNG), or a short note explaining why
  /// there is none.
  Future<({File? file, String? note})> _cutout(File prepared) async {
    try {
      // The ML Kit model is delivered by Google Play services on first use.
      if (!await NativeCutout.isModelAvailable()) {
        debugPrint('ClothingAi: cutout model not available, downloading…');
        final ok = await NativeCutout.downloadModel();
        if (!ok) {
          return (
          file: null,
          note: 'the on-device model could not be downloaded '
              '(needs Google Play services and internet)',
          );
        }
      }

      final result = await NativeCutout.removeBackground(
        prepared.path,
        options: const CutoutOptions(cropToSubject: true, writeToCache: false),
      );
      if (result is CutoutFailure) {
        debugPrint(
          'ClothingAi: cutout failed - ${result.code.name}: ${result.message}',
        );
        return (file: null, note: result.code.name);
      }
      if (result is! CutoutBytesSuccess) {
        return (file: null, note: 'unexpected result');
      }

      final out = await compute(_toTransparentSquare, result.pngBytes);
      if (out == null) {
        return (file: null, note: 'could not prepare the transparent image');
      }

      // .png matters: the closet uses the extension to recognise cutouts.
      final file = File(
        '${Directory.systemTemp.path}/cutout_'
            '${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(out);
      return (file: file, note: null);
    } catch (e) {
      debugPrint('ClothingAi: cutout error - $e');
      return (file: null, note: 'error: $e');
    }
  }
}

// ───────────────────────── image work (runs in an isolate) ─────────────────────────

Uint8List _prepare(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) throw Exception('Unsupported image format');
  image = img.bakeOrientation(image);
  const maxSide = 1024;
  if (image.width > maxSide || image.height > maxSide) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? maxSide : null,
      height: image.height > image.width ? maxSide : null,
      interpolation: img.Interpolation.average,
    );
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 88));
}

/// Puts the transparent cutout in the middle of a transparent square with a
/// small margin. The cutout is NOT resized, so its edges stay clean (no dark
/// fringes), and every item fills the same share of its square.
Uint8List? _toTransparentSquare(Uint8List pngBytes) {
  final subject = img.decodePng(pngBytes);
  if (subject == null) return null;

  final longest =
  subject.width > subject.height ? subject.width : subject.height;
  final side = (longest / 0.86).ceil();
  final offsetX = (side - subject.width) ~/ 2;
  final offsetY = (side - subject.height) ~/ 2;

  // 4 channels, all zeros = fully transparent.
  final canvas = img.Image(width: side, height: side, numChannels: 4);
  for (var y = 0; y < subject.height; y++) {
    for (var x = 0; x < subject.width; x++) {
      final p = subject.getPixel(x, y);
      canvas.setPixelRgba(
        offsetX + x,
        offsetY + y,
        p.r.toInt(),
        p.g.toInt(),
        p.b.toInt(),
        p.a.toInt(),
      );
    }
  }
  return Uint8List.fromList(img.encodePng(canvas));
}