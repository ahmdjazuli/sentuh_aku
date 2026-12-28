import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF04397E);
  static const blueCard = Color(0xFF055FA3);
  static const cyan = Color(0xFF29B1E6);
  static const iceBlue = Color(0xFFC5F1F8);
  static const orange = Color(0xFFFF6F36);
  static const white = Color(0xFFFFFFFF);
}

class DelayUnit {
  static const millis = 'millis';
  static const seconds = 'seconds';
  static const minutes = 'minutes';

  static String normalize(String? raw) {
    switch (raw) {
      case 'md':
      case millis:
        return millis;
      case 'mnt':
      case minutes:
        return minutes;
      case 'dtk':
      case seconds:
      default:
        return seconds;
    }
  }

  static String label(String unit) {
    switch (normalize(unit)) {
      case millis:
        return 'milidetik';
      case minutes:
        return 'menit';
      case seconds:
      default:
        return 'detik';
    }
  }

  static int sanitizeValue(int value, String unit) {
    if (normalize(unit) == millis) {
      return value < 10 ? 10 : value;
    }
    return value < 1 ? 1 : value;
  }

  static int toMillis(int value, String unit) {
    final safeValue = sanitizeValue(value, unit);
    switch (normalize(unit)) {
      case millis:
        return safeValue;
      case minutes:
        return safeValue * 60000;
      case seconds:
      default:
        return safeValue * 1000;
    }
  }
}

class MultiTargetConfig {
  final int id;
  final int x;
  final int y;
  final int delayValue;
  final String delayUnit;
  final bool useRandomRange;
  final int minDelayValue;
  final String minDelayUnit;
  final int maxDelayValue;
  final String maxDelayUnit;

  const MultiTargetConfig({
    required this.id,
    required this.x,
    required this.y,
    required this.delayValue,
    required this.delayUnit,
    this.useRandomRange = false,
    this.minDelayValue = 5,
    this.minDelayUnit = DelayUnit.seconds,
    this.maxDelayValue = 10,
    this.maxDelayUnit = DelayUnit.seconds,
  });

  int get delayMs => DelayUnit.toMillis(delayValue, delayUnit);

  int get minDelayMs => DelayUnit.toMillis(minDelayValue, minDelayUnit);

  int get maxDelayMs {
    final minMs = minDelayMs;
    final maxMs = DelayUnit.toMillis(maxDelayValue, maxDelayUnit);
    return maxMs < minMs ? minMs : maxMs;
  }

  String get delaySummary {
    if (useRandomRange) {
      final sameUnit =
          DelayUnit.normalize(minDelayUnit) == DelayUnit.normalize(maxDelayUnit);
      if (sameUnit) {
        return '$minDelayValue–$maxDelayValue ${DelayUnit.label(maxDelayUnit)} (acak)';
      }
      return '$minDelayValue ${DelayUnit.label(minDelayUnit)} – $maxDelayValue ${DelayUnit.label(maxDelayUnit)} (acak)';
    }
    return '$delayValue ${DelayUnit.label(delayUnit)}';
  }

  MultiTargetConfig copyWith({
    int? id,
    int? x,
    int? y,
    int? delayValue,
    String? delayUnit,
    bool? useRandomRange,
    int? minDelayValue,
    String? minDelayUnit,
    int? maxDelayValue,
    String? maxDelayUnit,
  }) {
    return MultiTargetConfig(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      delayValue: delayValue ?? this.delayValue,
      delayUnit: delayUnit ?? this.delayUnit,
      useRandomRange: useRandomRange ?? this.useRandomRange,
      minDelayValue: minDelayValue ?? this.minDelayValue,
      minDelayUnit: minDelayUnit ?? this.minDelayUnit,
      maxDelayValue: maxDelayValue ?? this.maxDelayValue,
      maxDelayUnit: maxDelayUnit ?? this.maxDelayUnit,
    );
  }

  Map<String, dynamic> toJson() {
    final effectiveMinMs = useRandomRange ? minDelayMs : delayMs;
    final effectiveMaxMs = useRandomRange ? maxDelayMs : delayMs;
    return {
      'id': id,
      'x': x,
      'y': y,
      'delayValue': delayValue,
      'delayUnit': DelayUnit.normalize(delayUnit),
      'delayMs': delayMs,
      'useRandomRange': useRandomRange,
      'minDelayValue': minDelayValue,
      'minDelayUnit': DelayUnit.normalize(minDelayUnit),
      'maxDelayValue': maxDelayValue,
      'maxDelayUnit': DelayUnit.normalize(maxDelayUnit),
      'delayMinMs': effectiveMinMs,
      'delayMaxMs': effectiveMaxMs,
    };
  }

  factory MultiTargetConfig.fromJson(Map<String, dynamic> json, int fallbackId) {
    final rawUnit = json['delayUnit'] as String?;
    final rawValue = (json['delayValue'] as num?)?.toInt();
    final int delayVal;
    final String delayUnit;
    if (rawValue != null) {
      delayVal = rawValue;
      delayUnit = DelayUnit.normalize(rawUnit);
    } else {
      final delayMs = (json['delayMs'] as num?)?.toInt() ?? 10000;
      delayVal = (delayMs / 1000).round().clamp(1, 3600);
      delayUnit = DelayUnit.seconds;
    }

    final useRange = (json['useRandomRange'] as bool?) ?? false;
    final minVal =
        (json['minDelayValue'] as num?)?.toInt() ?? (delayVal < 5 ? delayVal : 5);
    final maxVal = (json['maxDelayValue'] as num?)?.toInt() ?? (minVal + 5);

    return MultiTargetConfig(
      id: (json['id'] as num?)?.toInt() ?? fallbackId,
      x: (json['x'] as num?)?.toInt() ?? 540,
      y: (json['y'] as num?)?.toInt() ?? 1200,
      delayValue: delayVal,
      delayUnit: delayUnit,
      useRandomRange: useRange,
      minDelayValue: minVal,
      minDelayUnit:
          DelayUnit.normalize(json['minDelayUnit'] as String? ?? delayUnit),
      maxDelayValue: maxVal,
      maxDelayUnit:
          DelayUnit.normalize(json['maxDelayUnit'] as String? ?? delayUnit),
    );
  }
}

class SavedPreset {
  final String id;
  final String name;
  final String preferredMode; // 'single' | 'multi'
  final int singleDelayValue;
  final String singleDelayUnit;
  final bool singleUseRandomRange;
  final int singleMinDelayValue;
  final String singleMinDelayUnit;
  final int singleMaxDelayValue;
  final String singleMaxDelayUnit;
  final int targetX;
  final int targetY;
  final bool showCountdown;
  final bool hapticOnClick;
  final List<MultiTargetConfig> multiTargets;

  const SavedPreset({
    required this.id,
    required this.name,
    required this.preferredMode,
    required this.singleDelayValue,
    required this.singleDelayUnit,
    this.singleUseRandomRange = false,
    this.singleMinDelayValue = 5,
    this.singleMinDelayUnit = DelayUnit.seconds,
    this.singleMaxDelayValue = 10,
    this.singleMaxDelayUnit = DelayUnit.seconds,
    required this.targetX,
    required this.targetY,
    required this.showCountdown,
    required this.hapticOnClick,
    required this.multiTargets,
  });

  SavedPreset copyWith({
    String? id,
    String? name,
    String? preferredMode,
    int? singleDelayValue,
    String? singleDelayUnit,
    bool? singleUseRandomRange,
    int? singleMinDelayValue,
    String? singleMinDelayUnit,
    int? singleMaxDelayValue,
    String? singleMaxDelayUnit,
    int? targetX,
    int? targetY,
    bool? showCountdown,
    bool? hapticOnClick,
    List<MultiTargetConfig>? multiTargets,
  }) {
    return SavedPreset(
      id: id ?? this.id,
      name: name ?? this.name,
      preferredMode: preferredMode ?? this.preferredMode,
      singleDelayValue: singleDelayValue ?? this.singleDelayValue,
      singleDelayUnit: singleDelayUnit ?? this.singleDelayUnit,
      singleUseRandomRange: singleUseRandomRange ?? this.singleUseRandomRange,
      singleMinDelayValue: singleMinDelayValue ?? this.singleMinDelayValue,
      singleMinDelayUnit: singleMinDelayUnit ?? this.singleMinDelayUnit,
      singleMaxDelayValue: singleMaxDelayValue ?? this.singleMaxDelayValue,
      singleMaxDelayUnit: singleMaxDelayUnit ?? this.singleMaxDelayUnit,
      targetX: targetX ?? this.targetX,
      targetY: targetY ?? this.targetY,
      showCountdown: showCountdown ?? this.showCountdown,
      hapticOnClick: hapticOnClick ?? this.hapticOnClick,
      multiTargets: multiTargets ?? this.multiTargets,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'preferredMode': preferredMode,
        'singleDelayValue': singleDelayValue,
        'singleDelayUnit': DelayUnit.normalize(singleDelayUnit),
        'singleUseRandomRange': singleUseRandomRange,
        'singleMinDelayValue': singleMinDelayValue,
        'singleMinDelayUnit': DelayUnit.normalize(singleMinDelayUnit),
        'singleMaxDelayValue': singleMaxDelayValue,
        'singleMaxDelayUnit': DelayUnit.normalize(singleMaxDelayUnit),
        'targetX': targetX,
        'targetY': targetY,
        'showCountdown': showCountdown,
        'hapticOnClick': hapticOnClick,
        'multiTargets': multiTargets.map((t) => t.toJson()).toList(),
      };

  factory SavedPreset.fromJson(Map<String, dynamic> json) {
    final rawTargets = (json['multiTargets'] as List<dynamic>? ?? const []);
    final targets = List.generate(rawTargets.length, (i) {
      final item = Map<String, dynamic>.from(rawTargets[i] as Map);
      return MultiTargetConfig.fromJson(item, i + 1);
    });

    final singleUnit = DelayUnit.normalize(json['singleDelayUnit'] as String?);
    final singleVal = (json['singleDelayValue'] as num?)?.toInt() ?? 5;

    return SavedPreset(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Preset',
      preferredMode:
          (json['preferredMode'] as String?) == 'multi' ? 'multi' : 'single',
      singleDelayValue: singleVal,
      singleDelayUnit: singleUnit,
      singleUseRandomRange: (json['singleUseRandomRange'] as bool?) ?? false,
      singleMinDelayValue: (json['singleMinDelayValue'] as num?)?.toInt() ?? 5,
      singleMinDelayUnit:
          DelayUnit.normalize(json['singleMinDelayUnit'] as String? ?? singleUnit),
      singleMaxDelayValue: (json['singleMaxDelayValue'] as num?)?.toInt() ?? 10,
      singleMaxDelayUnit:
          DelayUnit.normalize(json['singleMaxDelayUnit'] as String? ?? singleUnit),
      targetX: (json['targetX'] as num?)?.toInt() ?? 540,
      targetY: (json['targetY'] as num?)?.toInt() ?? 1200,
      showCountdown: (json['showCountdown'] as bool?) ?? true,
      hapticOnClick: (json['hapticOnClick'] as bool?) ?? false,
      multiTargets: targets,
    );
  }
}