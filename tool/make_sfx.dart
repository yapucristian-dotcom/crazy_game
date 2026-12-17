import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// WAV cortos, 22050 Hz, mono, 16-bit. Originales para el MVP 2.
void main() {
  Directory('assets/audio').createSync(recursive: true);
  _write('assets/audio/sfx_tap.wav', _tone(freq: 1600, ms: 45, volume: 0.35));
  _write('assets/audio/sfx_shoot.wav', _sweep(from: 420, to: 880, ms: 110, volume: 0.4));
  _write('assets/audio/sfx_explode.wav', _softBoom());
  _write('assets/audio/sfx_hurt.wav', _sweep(from: 320, to: 140, ms: 160, volume: 0.4));
  _write(
    'assets/audio/sfx_win.wav',
    [
      ..._tone(freq: 523, ms: 90, volume: 0.35),
      ..._tone(freq: 659, ms: 90, volume: 0.35),
      ..._tone(freq: 784, ms: 160, volume: 0.4),
    ],
  );
  _write(
    'assets/audio/sfx_say.wav',
    [
      ..._tone(freq: 980, ms: 40, volume: 0.3),
      ..._tone(freq: 720, ms: 50, volume: 0.28),
    ],
  );
  _write('assets/audio/sfx_bounce.wav', _tone(freq: 540, ms: 70, volume: 0.3));
  _write('assets/audio/sfx_ss.wav', _sweep(from: 220, to: 1400, ms: 180, volume: 0.4));
  _write('assets/audio/sfx_item.wav', _tone(freq: 880, ms: 80, volume: 0.28));
  _write('assets/audio/sfx_wind.wav', _sweep(from: 700, to: 240, ms: 140, volume: 0.22));
}

const _rate = 22050;

List<int> _tone({required double freq, required int ms, required double volume}) {
  final n = (_rate * ms / 1000).round();
  final out = <int>[];
  for (var i = 0; i < n; i++) {
    final env = _envelope(i, n);
    final s = math.sin(2 * math.pi * freq * i / _rate) * volume * env;
    out.add(_sample(s));
  }
  return out;
}

List<int> _sweep({
  required double from,
  required double to,
  required int ms,
  required double volume,
}) {
  final n = (_rate * ms / 1000).round();
  final out = <int>[];
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final freq = from + (to - from) * t;
    final env = _envelope(i, n);
    final s = math.sin(2 * math.pi * freq * i / _rate) * volume * env;
    out.add(_sample(s));
  }
  return out;
}

/// Cráter sordo: grave + polvo filtrado. Sin chasquido de ruido blanco.
List<int> _softBoom() {
  const ms = 340;
  final n = (_rate * ms / 1000).round();
  final rng = math.Random(11);
  var dust = 0.0;
  final out = <int>[];
  final attack = (n * 0.05).clamp(1, n).toInt();
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final env = i < attack ? i / attack : math.pow(1 - t, 1.55).toDouble();
    final thud = math.sin(2 * math.pi * (68 - 24 * t) * i / _rate) * 0.2;
    final body = math.sin(2 * math.pi * (118 - 40 * t) * i / _rate) * 0.07 * (1 - t);
    dust = dust * 0.93 + (rng.nextDouble() * 2 - 1) * 0.07;
    final grit = dust * 0.1 * (1 - t);
    out.add(_sample((thud + body + grit) * env));
  }
  return out;
}

double _envelope(int i, int n) {
  final attack = (n * 0.08).clamp(1, n).toInt();
  final release = (n * 0.35).clamp(1, n).toInt();
  if (i < attack) {
    return i / attack;
  }
  if (i > n - release) {
    return (n - i) / release;
  }
  return 1;
}

int _sample(double s) {
  return (s.clamp(-1.0, 1.0) * 32767).round();
}

void _write(String path, List<int> samples) {
  final data = ByteData(samples.length * 2);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(i * 2, samples[i], Endian.little);
  }
  final pcm = data.buffer.asUint8List();
  final bytes = BytesBuilder()
    ..add('RIFF'.codeUnits)
    ..add(_u32(36 + pcm.length))
    ..add('WAVE'.codeUnits)
    ..add('fmt '.codeUnits)
    ..add(_u32(16))
    ..add(_u16(1))
    ..add(_u16(1))
    ..add(_u32(_rate))
    ..add(_u32(_rate * 2))
    ..add(_u16(2))
    ..add(_u16(16))
    ..add('data'.codeUnits)
    ..add(_u32(pcm.length))
    ..add(pcm);
  File(path).writeAsBytesSync(bytes.toBytes());
}

List<int> _u16(int v) {
  final b = ByteData(2)..setUint16(0, v, Endian.little);
  return b.buffer.asUint8List();
}

List<int> _u32(int v) {
  final b = ByteData(4)..setUint32(0, v, Endian.little);
  return b.buffer.asUint8List();
}
