import 'dart:math' as math;
import 'dart:typed_data';

class ClientVad {
  final double energyThreshold;
  bool isAcousticEchoGuardActive = false;

  ClientVad({this.energyThreshold = 0.012});

  bool isSpeaking(Uint8List pcmBytes) {
    if (pcmBytes.length < 4 || isAcousticEchoGuardActive) {
      return false;
    }

    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) return false;

    final byteData = ByteData.sublistView(pcmBytes);
    double sumSquares = 0;

    for (int i = 0; i < sampleCount; i++) {
      final sample = byteData.getInt16(i * 2, Endian.little);
      final normalized = sample / 32768.0;
      sumSquares += normalized * normalized;
    }

    final rms = math.sqrt(sumSquares / sampleCount);
    return rms >= energyThreshold;
  }

  double calculateRms(Uint8List pcmBytes) {
    if (pcmBytes.length < 4) return 0.0;
    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) return 0.0;

    final byteData = ByteData.sublistView(pcmBytes);
    double sumSquares = 0;

    for (int i = 0; i < sampleCount; i++) {
      final sample = byteData.getInt16(i * 2, Endian.little);
      final normalized = sample / 32768.0;
      sumSquares += normalized * normalized;
    }

    return math.sqrt(sumSquares / sampleCount);
  }
}
