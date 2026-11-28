enum LampMode { auto, forcedOn, forcedOff }

class LampStatus {
  const LampStatus(this.on, this.mode, this.ldr);
  final bool on;
  final LampMode mode;
  final int ldr;
  factory LampStatus.fromJson(Map<String, dynamic> j) {
    final value = j['ldr'] as int;
    if (value < 0 || value > 4095) {
      throw const FormatException('LDR is outside the ADC range');
    }
    return LampStatus(j['on'] as bool, switch (j['mode']) {
      'AUTO' => LampMode.auto,
      'FORCED_ON' => LampMode.forcedOn,
      'FORCED_OFF' => LampMode.forcedOff,
      _ => throw const FormatException('Unknown lamp mode'),
    }, value);
  }
}
