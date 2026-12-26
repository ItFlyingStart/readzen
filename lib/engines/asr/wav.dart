import 'dart:typed_data';

/// Reads 16-bit mono PCM from a WAV file.
({Float32List samples, int rate}) readWav(Uint8List bytes) {
  final d = ByteData.sublistView(bytes);
  String tag(int at) => String.fromCharCodes(bytes, at, at + 4);
  if (bytes.length < 12 || tag(0) != 'RIFF' || tag(8) != 'WAVE') throw const FormatException('not a WAV file');
  var rate = 0;
  var at = 12;
  while (at + 8 <= bytes.length) {
    final id = tag(at);
    var size = d.getUint32(at + 4, Endian.little);
    final start = at + 8;
    if (id == 'fmt ') {
      if (d.getUint16(start, Endian.little) != 1 || d.getUint16(start + 2, Endian.little) != 1 || d.getUint16(start + 14, Endian.little) != 16) {
        throw const FormatException('expected 16-bit mono PCM');
      }
      rate = d.getUint32(start + 4, Endian.little);
    } else if (id == 'data') {
      if (rate == 0) throw const FormatException('missing format');
      // An interrupted recording may not have its final size written.
      if (size == 0 || start + size > bytes.length) size = bytes.length - start;
      final out = Float32List(size ~/ 2);
      for (var i = 0; i < out.length; i++) {
        out[i] = d.getInt16(start + i * 2, Endian.little) / 32768;
      }
      return (samples: out, rate: rate);
    }
    at = start + size + (size & 1);
  }
  throw const FormatException('no audio data');
}
