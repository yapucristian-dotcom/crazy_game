import 'dart:io';
import 'dart:typed_data';

/// Spritesheet 96×24: [idle | walkA | walkB | muerto], 24×24, perfil a la derecha.
///
/// # outline  B body  D shade  W muzzle  I inner ear
/// E eye  P pupil  N nose  R bow  C blush  X ojo muerto  T cola
void main() {
  _writeSheet('assets/images/cat_blue.png', female: false);
  _writeSheet('assets/images/cat_pink.png', female: true);
}

const _idleMale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........................',
  '..........##...##.......',
  '.........#II#.#II#......',
  '.........#BB###BB#......',
  '........#BBBBBBBBB#.....',
  '........#BBEEBBBBB#.....',
  '........#BBEPEBWWW#.....',
  '.......#BBBBBBBWNW#.....',
  '.......#BBBBBBBBWW#.....',
  '..##...#BBWWWWBBBB#.....',
  '.#TT#..#BWWWWWWBBB#.....',
  '.#TTT##BBWWWWWWBBB#.....',
  '..#TTBBBBBBBBBBBBB#.....',
  '...#TBBBBBBBBBBBBB#.....',
  '...#BBBBBBBBBBBBBB#.....',
  '...#BBB##BBBB##BBB#.....',
  '...#BB#..#BB#..#BB#.....',
  '....##....##....##......',
  '........................',
  '........................',
];

const _idleFemale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........R...............',
  '.......RRR.##...##......',
  '........R.#II#.#II#.....',
  '..........#BB###BB#.....',
  '.........#BBBBBBBBB#....',
  '.........#BBEEBBBBB#....',
  '.........#BBEPEBWWW#....',
  '........#BBBBCCBWNW#....',
  '........#BBBBBBBBWW#....',
  '...##...#BBWWWWBBBB#....',
  '..#TT#..#BWWWWWWBBB#....',
  '..#TTT##BBWWWWWWBBB#....',
  '...#TTBBBBBBBBBBBBB#....',
  '....#TBBBBBBBBBBBBB#....',
  '....#BBBBBBBBBBBBBB#....',
  '....#BBB##BBBB##BBB#....',
  '....#BB#..#BB#..#BB#....',
  '.....##....##....##.....',
  '........................',
  '........................',
];

const _deadMale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........................',
  '..........##...##.......',
  '.........#II#.#II#......',
  '.........#BB###BB#......',
  '........#BBBBBBBBB#.....',
  '........#BBXXBBBBB#.....',
  '........#BBXXXBWWW#.....',
  '.......#BBBBBBBWNW#.....',
  '.......#BBBBBBBBWW#.....',
  '..##...#BBWWWWBBBB#.....',
  '.#TT#..#BWWWWWWBBB#.....',
  '.#TTT##BBWWWWWWBBB#.....',
  '..#TTBBBBBBBBBBBBB#.....',
  '...#TBBBBBBBBBBBBB#.....',
  '...#BBBBBBBBBBBBBB#.....',
  '...#BBB##BBBB##BBB#.....',
  '...#BB#..#BB#..#BB#.....',
  '....##....##....##......',
  '........................',
  '........................',
];

const _walkAMale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........................',
  '..........##...##.......',
  '.........#II#.#II#......',
  '.........#BB###BB#......',
  '........#BBBBBBBBB#.....',
  '........#BBEEBBBBB#.....',
  '........#BBEPEBWWW#.....',
  '.......#BBBBBBBWNW#.....',
  '.......#BBBBBBBBWW#.....',
  '...##..#BBWWWWBBBB#.....',
  '..#TT#.#BWWWWWWBBB#.....',
  '.#TTT##BBWWWWWWBBB#.....',
  '..#TTBBBBBBBBBBBBB#.....',
  '...#TBBBBBBBBBBBBB#.....',
  '...#BBBBBBBBBBBBBB#.....',
  '...#BB##BBBBB###BB#.....',
  '...#B#..#BBB#...#B#.....',
  '...##....##......##.....',
  '........................',
  '........................',
];

const _walkBMale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........................',
  '..........##...##.......',
  '.........#II#.#II#......',
  '.........#BB###BB#......',
  '........#BBBBBBBBB#.....',
  '........#BBEEBBBBB#.....',
  '........#BBEPEBWWW#.....',
  '.......#BBBBBBBWNW#.....',
  '.......#BBBBBBBBWW#.....',
  '.##....#BBWWWWBBBB#.....',
  '#TT#...#BWWWWWWBBB#.....',
  '#TTT##BBWWWWWWBBB#......',
  '.#TTBBBBBBBBBBBBB#......',
  '..#TBBBBBBBBBBBBB#......',
  '..#BBBBBBBBBBBBBB#......',
  '..#BBB##BBBB##BB#.......',
  '..#BB#..#BB#..#B#.......',
  '..##....##....##........',
  '........................',
  '........................',
];

const _walkAFemale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........R...............',
  '.......RRR.##...##......',
  '........R.#II#.#II#.....',
  '..........#BB###BB#.....',
  '.........#BBBBBBBBB#....',
  '.........#BBEEBBBBB#....',
  '.........#BBEPEBWWW#....',
  '........#BBBBCCBWNW#....',
  '........#BBBBBBBBWW#....',
  '....##..#BBWWWWBBBB#....',
  '...#TT#.#BWWWWWWBBB#....',
  '..#TTT##BBWWWWWWBBB#....',
  '...#TTBBBBBBBBBBBBB#....',
  '....#TBBBBBBBBBBBBB#....',
  '....#BBBBBBBBBBBBBB#....',
  '....#BB##BBBBB###BB#....',
  '....#B#..#BBB#...#B#....',
  '....##....##......##....',
  '........................',
  '........................',
];

const _walkBFemale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........R...............',
  '.......RRR.##...##......',
  '........R.#II#.#II#.....',
  '..........#BB###BB#.....',
  '.........#BBBBBBBBB#....',
  '.........#BBEEBBBBB#....',
  '.........#BBEPEBWWW#....',
  '........#BBBBCCBWNW#....',
  '........#BBBBBBBBWW#....',
  '..##....#BBWWWWBBBB#....',
  '.#TT#...#BWWWWWWBBB#....',
  '.#TTT##BBWWWWWWBBB#.....',
  '..#TTBBBBBBBBBBBBB#.....',
  '...#TBBBBBBBBBBBBB#.....',
  '...#BBBBBBBBBBBBBB#.....',
  '...#BBB##BBBB##BB#......',
  '...#BB#..#BB#..#B#......',
  '...##....##....##.......',
  '........................',
  '........................',
];

const _deadFemale = [
  '........................',
  '........................',
  '........................',
  '........................',
  '........R...............',
  '.......RRR.##...##......',
  '........R.#II#.#II#.....',
  '..........#BB###BB#.....',
  '.........#BBBBBBBBB#....',
  '.........#BBXXBBBBB#....',
  '.........#BBXXXBWWW#....',
  '........#BBBBCCBWNW#....',
  '........#BBBBBBBBWW#....',
  '...##...#BBWWWWBBBB#....',
  '..#TT#..#BWWWWWWBBB#....',
  '..#TTT##BBWWWWWWBBB#....',
  '...#TTBBBBBBBBBBBBB#....',
  '....#TBBBBBBBBBBBBB#....',
  '....#BBBBBBBBBBBBBB#....',
  '....#BBB##BBBB##BBB#....',
  '....#BB#..#BB#..#BB#....',
  '.....##....##....##.....',
  '........................',
  '........................',
];

void _writeSheet(String path, {required bool female}) {
  const frame = 24;
  const count = 4;
  final pixels = List<List<int>>.generate(
    frame,
    (_) => List<int>.filled(frame * count * 4, 0),
  );
  final idle = female ? _idleFemale : _idleMale;
  final walkA = female ? _walkAFemale : _walkAMale;
  final walkB = female ? _walkBFemale : _walkBMale;
  final dead = female ? _deadFemale : _deadMale;
  _stamp(pixels, idle, 0, female: female, dead: false);
  _stamp(pixels, walkA, frame, female: female, dead: false);
  _stamp(pixels, walkB, frame * 2, female: female, dead: false);
  _stamp(pixels, dead, frame * 3, female: female, dead: true);
  _writePng(path, frame * count, frame, pixels);
}

void _stamp(
  List<List<int>> pixels,
  List<String> map,
  int ox, {
  required bool female,
  required bool dead,
}) {
  final outline = dead ? const [90, 90, 90, 255] : const [26, 58, 107, 255];
  final body = dead
      ? const [154, 154, 154, 255]
      : female
          ? const [232, 90, 154, 255]
          : const [61, 126, 234, 255];
  final shade = dead
      ? const [120, 120, 120, 255]
      : female
          ? const [176, 48, 112, 255]
          : const [26, 74, 154, 255];
  const muzzle = [255, 236, 214, 255];
  const innerEar = [255, 186, 198, 255];
  const eye = [255, 255, 255, 255];
  const pupil = [20, 24, 40, 255];
  const nose = [255, 120, 150, 255];
  const bow = [196, 32, 72, 255];
  const blush = [255, 150, 176, 255];

  if (map.length != 24) {
    throw StateError('El mapa debe tener 24 filas');
  }
  for (var y = 0; y < map.length; y++) {
    final row = map[y].padRight(24, '.').substring(0, 24);
    for (var x = 0; x < row.length; x++) {
      final color = switch (row[x]) {
        '#' => outline,
        'B' => body,
        'D' => shade,
        'T' => shade,
        'W' => muzzle,
        'I' => innerEar,
        'E' => eye,
        'P' => pupil,
        'N' => nose,
        'R' => bow,
        'C' => blush,
        'X' => outline,
        _ => null,
      };
      if (color == null) {
        continue;
      }
      final i = (ox + x) * 4;
      pixels[y][i] = color[0];
      pixels[y][i + 1] = color[1];
      pixels[y][i + 2] = color[2];
      pixels[y][i + 3] = color[3];
    }
  }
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
