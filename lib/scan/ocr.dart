import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

abstract class TextReader {
  /// Text lines of the image, top to bottom.
  Future<List<String>> read(String imagePath);
}

typedef TextBox = ({double top, double bottom, double left, String text});

/// ML Kit often returns an item name and its price as separate pieces on the same row.
/// Joins pieces whose vertical centres are within half a row height, left to right.
List<String> linesFromBoxes(List<TextBox> boxes) {
  double centre(TextBox b) => (b.top + b.bottom) / 2;
  final sorted = [...boxes]..sort((a, b) => centre(a).compareTo(centre(b)));
  final rows = <List<TextBox>>[];
  for (final b in sorted) {
    final row = rows.isEmpty ? null : rows.last;
    final first = row?.first;
    if (first != null &&
        (centre(b) - centre(first)).abs() < (first.bottom - first.top) / 2) {
      row!.add(b);
    } else {
      rows.add([b]);
    }
  }
  return [
    for (final row in rows)
      (row..sort((a, b) => a.left.compareTo(b.left)))
          .map((b) => b.text)
          .join(' '),
  ];
}

class MlKitTextReader implements TextReader {
  @override
  Future<List<String>> read(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return linesFromBoxes([
        for (final block in result.blocks)
          for (final line in block.lines)
            (
              top: line.boundingBox.top,
              bottom: line.boundingBox.bottom,
              left: line.boundingBox.left,
              text: line.text,
            ),
      ]);
    } finally {
      await recognizer.close();
    }
  }
}

final textReaderProvider = Provider<TextReader>((ref) => MlKitTextReader());
