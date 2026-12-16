import 'dart:io';
import 'dart:typed_data';

/// Proyectil 24×8 (3 frames de 8×8) y explosión 128×32 (4 frames de 32×32).
void main() {
  _writeProjectile('assets/images/projectile.png');
  _writeExplosion('assets/images/explosion.png');
}

const _ball = [
  [
    '........',
    '...Y....',
    '..#KK#..',
    '.#KWWK#.',
    '.#KKKK#.',
    '..#KK#..',
    '...##...',
    '........',
  ],
  [
    '........',
    '........',
    '..#KK#Y.',
    '.#KKWK#.',
    '.#KWWK#.',
    '..#KK#..',
    '...##...',
    '........',
  ],
  [
    '........',
    '........',
    '..#KK#..',
    '.#KKKK#.',
    '.#KWWK#.',
    '..#KW#..',
    '...##.Y.',
    '........',
  ],
];

void _writeProjectile(String path) {
  const frame = 8;
  const count = 3;
  final pixels = _blank(frame * count, frame);
  for (var i = 0; i < count; i++) {
    _stamp(_ball[i], pixels, i * frame, {
      '#': const [26, 26, 32, 255],
      'K': const [58, 58, 68, 255],
      'W': const [244, 228, 193, 255],
      'Y': const [255, 210, 40, 255],
    });
  }
  _writePng(path, frame * count, frame, pixels);
}

void _writeExplosion(String path) {
  const frame = 32;
  const count = 4;
  final pixels = _blank(frame * count, frame);
  _paintBurst(pixels, 0, stage: 0);
  _paintBurst(pixels, frame, stage: 1);
  _paintBurst(pixels, frame * 2, stage: 2);
  _paintSmoke(pixels, frame * 3);
  _writePng(path, frame * count, frame, pixels);
}

void _paintBurst(List<List<int>> pixels, int ox, {required int stage}) {
  const ink = [90, 28, 8, 255];
  const red = [210, 60, 20, 255];
  const orange = [230, 110, 24, 255];
  const yellow = [255, 200, 60, 255];
  const white = [255, 255, 230, 255];
  final cx = 16;
  final cy = 16;
  final radii = [
    [3, 5, 7],
    [6, 9, 12],
    [8, 12, 15],
  ][stage];

  void disk(int r, List<int> color, {int ox2 = 0, int oy2 = 0}) {
    for (var y = 0; y < 32; y++) {
      for (var x = 0; x < 32; x++) {
        final dx = x - cx - ox2;
        final dy = y - cy - oy2;
        if (dx * dx + dy * dy <= r * r) {
          _put(pixels, ox + x, y, color);
        }
      }
    }
  }

  disk(radii[2] + 1, ink);
  disk(radii[2], orange);
  disk(radii[1], yellow);
  disk(radii[0], white);
  if (stage >= 1) {
    disk(2, red, ox2: -radii[2], oy2: 0);
    disk(2, red, ox2: radii[2], oy2: 0);
    disk(2, yellow, ox2: 0, oy2: -radii[2]);
    disk(2, yellow, ox2: 0, oy2: radii[2]);
  }
  if (stage >= 2) {
    disk(2, orange, ox2: -10, oy2: -10);
    disk(2, orange, ox2: 10, oy2: -9);
    disk(2, yellow, ox2: -9, oy2: 10);
    disk(2, red, ox2: 11, oy2: 9);
  }
}

void _paintSmoke(List<List<int>> pixels, int ox) {
  const dark = [90, 90, 96, 220];
  const mid = [140, 140, 146, 200];
  const light = [188, 188, 192, 160];
  const ember = [210, 80, 24, 180];

  void puff(int px, int py, int r, List<int> color) {
    for (var y = 0; y < 32; y++) {
      for (var x = 0; x < 32; x++) {
        final dx = x - px;
        final dy = y - py;
        if (dx * dx + dy * dy <= r * r) {
          _put(pixels, ox + x, y, color);
        }
      }
    }
  }

  puff(10, 18, 6, dark);
  puff(18, 16, 7, mid);
  puff(22, 12, 5, light);
  puff(8, 12, 4, mid);
  puff(16, 22, 4, dark);
  puff(14, 14, 2, ember);
}

void _stamp(
  List<String> map,
  List<List<int>> pixels,
  int ox,
  Map<String, List<int>> palette,
) {
  for (var y = 0; y < map.length; y++) {
    final row = map[y];
    for (var x = 0; x < row.length; x++) {
      final color = palette[row[x]];
      if (color != null) {
        _put(pixels, ox + x, y, color);
      }
    }
  }
}

List<List<int>> _blank(int width, int height) {
  return List<List<int>>.generate(
    height,
    (_) => List<int>.filled(width * 4, 0),
  );
}

void _put(List<List<int>> pixels, int x, int y, List<int> color) {
  if (y < 0 || y >= pixels.length) {
    return;
  }
  final i = x * 4;
  if (i < 0 || i + 3 >= pixels[y].length) {
    return;
  }
  pixels[y][i] = color[0];
  pixels[y][i + 1] = color[1];
  pixels[y][i + 2] = color[2];
  pixels[y][i + 3] = color[3];
}

void _writePng(String path, int width, int height, List<List<int>> pixels) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    raw.add(pixels[y]);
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
