import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

enum OcrLanguageOption {
  banglaAndEnglish('ben+eng', 'বাংলা + ইংরেজি'),
  bangla('ben', 'শুধু বাংলা'),
  english('eng', 'শুধু ইংরেজি');

  const OcrLanguageOption(this.code, this.labelBn);

  final String code;
  final String labelBn;
}

/// Zero-API, 100% offline OCR wrapper powered by Tesseract 4 + pure-Dart
/// image preprocessing (grayscale + contrast boost + optional thresholding).
class OcrService {
  static Future<String> preprocessImage(
    String sourcePath, {
    bool highContrastBinarize = false,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    final processedBytes = await compute(
      _preprocessBytes,
      _PreprocessParams(bytes: bytes, binarize: highContrastBinarize),
    );
    if (processedBytes == null) {
      return sourcePath;
    }

    final tempDir = await getTemporaryDirectory();
    final outPath =
        '${tempDir.path}/waqt_pora_ocr_${DateTime.now().millisecondsSinceEpoch}.png';
    final outFile = File(outPath);
    await outFile.writeAsBytes(processedBytes, flush: true);
    return outPath;
  }

  static Future<String> extractTextFromImage(
    String imagePath, {
    OcrLanguageOption language = OcrLanguageOption.banglaAndEnglish,
    bool enhanceImage = true,
    bool highContrastBinarize = false,
  }) async {
    String targetPath = imagePath;
    if (enhanceImage) {
      try {
        targetPath = await preprocessImage(
          imagePath,
          highContrastBinarize: highContrastBinarize,
        );
      } catch (_) {
        // Fallback to raw image if decoding fails on an unusual camera format.
        targetPath = imagePath;
      }
    }

    return TesseractOcr.extractText(
      targetPath,
      config: OCRConfig(
        language: language.code,
        engine: OCREngine.tesseract,
        options: {
          TesseractConfig.preserveInterwordSpaces: '1',
          // PSM 6 treats timetable / calendar screenshots as uniform block of text.
          TesseractConfig.pageSegMode: PageSegmentationMode.singleBlock,
        },
      ),
    );
  }
}

class _PreprocessParams {
  const _PreprocessParams({required this.bytes, required this.binarize});
  final Uint8List bytes;
  final bool binarize;
}

Uint8List? _preprocessBytes(_PreprocessParams params) {
  final decoded = img.decodeImage(params.bytes);
  if (decoded == null) return null;

  // Upscale small screenshots for sharper Tesseract recognition, cap large photos.
  img.Image working = decoded;
  if (working.width < 900) {
    working = img.copyResize(working, width: 1200, interpolation: img.Interpolation.cubic);
  } else if (working.width > 2000) {
    working = img.copyResize(working, width: 1800, interpolation: img.Interpolation.linear);
  }

  working = img.grayscale(working);
  working = img.adjustColor(working, contrast: 1.35, brightness: 1.05);

  if (params.binarize) {
    // Simple global threshold using average luminance for printed timetables.
    int sum = 0;
    int count = 0;
    for (int y = 0; y < working.height; y += 2) {
      for (int x = 0; x < working.width; x += 2) {
        final p = working.getPixel(x, y);
        sum += p.r.toInt();
        count++;
      }
    }
    final threshold = count == 0 ? 150 : ((sum / count) * 0.92).round().clamp(90, 210);
    for (int y = 0; y < working.height; y++) {
      for (int x = 0; x < working.width; x++) {
        final p = working.getPixel(x, y);
        final v = p.r >= threshold ? 255 : 0;
        working.setPixelRgb(x, y, v, v, v);
      }
    }
  }

  return Uint8List.fromList(img.encodePng(working));
}
