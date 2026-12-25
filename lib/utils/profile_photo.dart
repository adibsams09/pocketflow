import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// The chosen file could not be read as a picture.
class UnreadablePhotoException implements Exception {
  const UnreadablePhotoException();
}

/// Turns any picture into a small square PNG for the profile: the middle of
/// the picture, at most [size] pixels wide. Drawing it again also drops
/// hidden details in the original file, such as where it was taken.
Future<Uint8List> squareProfilePhoto(Uint8List bytes, {int size = 384}) async {
  final ui.Image image;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final scale = math.min(1.0, size / math.min(width, height));
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } catch (_) {
    throw const UnreadablePhotoException();
  }

  final side = math.min(image.width, image.height);
  final source = ui.Rect.fromLTWH(
      ((image.width - side) ~/ 2).toDouble(), ((image.height - side) ~/ 2).toDouble(), side.toDouble(), side.toDouble());
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
      .drawImageRect(image, source, ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), ui.Paint());
  final picture = recorder.endRecording();
  final square = await picture.toImage(side, side);
  final data = await square.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  square.dispose();
  if (data == null) throw const UnreadablePhotoException();
  return data.buffer.asUint8List();
}
