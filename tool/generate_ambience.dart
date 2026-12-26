// Generates the ambient loops in assets/ambience from filtered noise.
// Run with: dart run tool/generate_ambience.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const rate = 16000;
const seconds = 16;
const fade = 2;

void main() {
  write('waves', 1, cutoff: 0.12, swell: (t) => 0.25 + 0.75 * math.pow(0.5 - 0.5 * math.cos(2 * math.pi * t / 8), 2));
  write('stream', 2, cutoff: 0.45, swell: (t) => 0.55 + 0.1 * math.sin(2 * math.pi * t / 4) + 0.05 * math.sin(2 * math.pi * t * 0.75));
  write('wind', 3, cutoff: 0.035, swell: (t) => 0.5 + 0.35 * math.sin(2 * math.pi * t / 16) + 0.1 * math.sin(2 * math.pi * t / 5.3333));
}

void write(String name, int seed, {required double cutoff, required num Function(double t) swell}) {
  final random = math.Random(seed);
  const n = rate * seconds, extra = rate * fade;
  final raw = Float64List(n + extra);
  var a = 0.0, b = 0.0, slow = 0.0;
  for (var i = 0; i < raw.length; i++) {
    a += cutoff * (random.nextDouble() * 2 - 1 - a);
    b += cutoff * (a - b);
    slow += 0.002 * (b - slow); // remove rumble below hearing
    raw[i] = b - slow;
  }
  // Fade the extra tail into the start so the loop has no seam.
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final k = i / extra;
    out[i] = (k < 1 ? raw[i] * math.sqrt(k) + raw[n + i] * math.sqrt(1 - k) : raw[i]) * swell(i / rate);
  }
  final peak = out.fold(0.0, (m, v) => math.max(m, v.abs()));
  final data = ByteData(44 + n * 2);
  void text(int at, String s) => s.codeUnits.asMap().forEach((i, c) => data.setUint8(at + i, c));
  text(0, 'RIFF');
  data.setUint32(4, 36 + n * 2, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    data.setInt16(44 + i * 2, (out[i] / peak * 0.6 * 32767).round(), Endian.little);
  }
  File('assets/ambience/$name.wav').writeAsBytesSync(data.buffer.asUint8List());
}
