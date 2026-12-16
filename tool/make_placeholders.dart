import 'dart:io';
import 'dart:typed_data';

void main() {
  _write(
    'assets/images/placeholder.png',
    16,
    16,
    (x, y) {
      final pink = (x ~/ 4 + y ~/ 4).isEven;
      return pink ? [232, 90, 154, 255] : [61, 126, 234, 255];
    },
  );
  _write(
    'assets/images/ui/pixel.png',
    8,
    8,
    (_, __) => [253, 246, 216, 255],
  );
}

void _write(
  String path,
  int width,
  int height,
  List<int> Function(int x, int y) pixel,
) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    for (var x = 0; x < width; x++) {
      raw.add(pixel(x, y));
    }
  }
  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 6)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  final bytes = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
    ..add(_chunk('IHDR', ihdr.buffer.asUint8List()))
    ..add(_chunk('IDAT', ZLibEncoder().convert(raw.toBytes())))
    ..add(_chunk('IEND', Uint8List(0)));
  File(path).parent.createSync(recursive: true);
  File(path).writeAsBytesSync(bytes.toBytes());
}

List<int> _chunk(String type, List<int> data) {
  final tag = type.codeUnits;
  final payload = [...tag, ...data];
  final crc = _crc32(payload);
  final out = ByteData(4 + payload.length + 4);
  out.setUint32(0, data.length);
  var i = 4;
  for (final b in payload) {
    out.setUint8(i++, b);
  }
  out.setUint32(i, crc);
  return out.buffer.asUint8List();
}

int _crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
