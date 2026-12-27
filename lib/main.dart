import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SentuhAkuApp());
}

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
      final sameUnit = DelayUnit.normalize(minDelayUnit) == DelayUnit.normalize(maxDelayUnit);
      if (sameUnit) {
        return '$minDelayValue–$maxDelayValue ${DelayUnit.label(maxDelayUnit)} (acak)';
      }
      return '${minDelayValue} ${DelayUnit.label(minDelayUnit)} – ${maxDelayValue} ${DelayUnit.label(maxDelayUnit)} (acak)';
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
    final minVal = (json['minDelayValue'] as num?)?.toInt() ?? (delayVal < 5 ? delayVal : 5);
    final maxVal = (json['maxDelayValue'] as num?)?.toInt() ?? (minVal + 5);

    return MultiTargetConfig(
      id: (json['id'] as num?)?.toInt() ?? fallbackId,
      x: (json['x'] as num?)?.toInt() ?? 540,
      y: (json['y'] as num?)?.toInt() ?? 1200,
      delayValue: delayVal,
      delayUnit: delayUnit,
      useRandomRange: useRange,
      minDelayValue: minVal,
      minDelayUnit: DelayUnit.normalize(json['minDelayUnit'] as String? ?? delayUnit),
      maxDelayValue: maxVal,
      maxDelayUnit: DelayUnit.normalize(json['maxDelayUnit'] as String? ?? delayUnit),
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
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Preset',
      preferredMode: (json['preferredMode'] as String?) == 'multi' ? 'multi' : 'single',
      singleDelayValue: singleVal,
      singleDelayUnit: singleUnit,
      singleUseRandomRange: (json['singleUseRandomRange'] as bool?) ?? false,
      singleMinDelayValue: (json['singleMinDelayValue'] as num?)?.toInt() ?? 5,
      singleMinDelayUnit: DelayUnit.normalize(json['singleMinDelayUnit'] as String? ?? singleUnit),
      singleMaxDelayValue: (json['singleMaxDelayValue'] as num?)?.toInt() ?? 10,
      singleMaxDelayUnit: DelayUnit.normalize(json['singleMaxDelayUnit'] as String? ?? singleUnit),
      targetX: (json['targetX'] as num?)?.toInt() ?? 540,
      targetY: (json['targetY'] as num?)?.toInt() ?? 1200,
      showCountdown: (json['showCountdown'] as bool?) ?? true,
      hapticOnClick: (json['hapticOnClick'] as bool?) ?? false,
      multiTargets: targets,
    );
  }
}

class SentuhAkuApp extends StatelessWidget {
  const SentuhAkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sentuh Aku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.transparent,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.orange,
          secondary: AppColors.cyan,
          surface: AppColors.blueCard,
          onPrimary: AppColors.white,
          onSurface: AppColors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.white,
          elevation: 0,
          centerTitle: false,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            foregroundColor: AppColors.white,
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.sentuhaku/control');
  static const _presetsKey = 'saved_presets_json';
  static const _activePresetKey = 'active_preset_id';

  bool _a11yEnabled = false;
  bool _overlayEnabled = false;

  // Konfigurasi Mode Satu Target (default detik & rentang 5-10 detik)
  int _singleDelayValue = 5;
  String _singleDelayUnit = DelayUnit.seconds;
  bool _singleUseRandomRange = false;
  int _singleMinDelayValue = 5;
  String _singleMinDelayUnit = DelayUnit.seconds;
  int _singleMaxDelayValue = 10;
  String _singleMaxDelayUnit = DelayUnit.seconds;

  int _targetX = 540;
  int _targetY = 1200;
  bool _showCountdown = true;
  bool _hapticOnClick = false;
  String _lastMode = 'single';

  List<MultiTargetConfig> _multiTargets = const [
    MultiTargetConfig(
      id: 1,
      x: 420,
      y: 900,
      delayValue: 10,
      delayUnit: DelayUnit.seconds,
      useRandomRange: false,
      minDelayValue: 5,
      minDelayUnit: DelayUnit.seconds,
      maxDelayValue: 10,
      maxDelayUnit: DelayUnit.seconds,
    ),
    MultiTargetConfig(
      id: 2,
      x: 660,
      y: 1280,
      delayValue: 15,
      delayUnit: DelayUnit.seconds,
      useRandomRange: false,
      minDelayValue: 10,
      minDelayUnit: DelayUnit.seconds,
      maxDelayValue: 15,
      maxDelayUnit: DelayUnit.seconds,
    ),
  ];

  // Mulai dari daftar kosong (tidak ada preset bawaan)
  List<SavedPreset> _presets = const [];
  String? _activePresetId;
  int _overlaySessionNonce = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPrefs();
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    List<MultiTargetConfig> loadedTargets = _multiTargets;
    final rawTargets = prefs.getString('multi_targets_json');
    if (rawTargets != null && rawTargets.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawTargets) as List<dynamic>;
        if (decoded.isNotEmpty) {
          loadedTargets = List.generate(decoded.length, (i) {
            final item = Map<String, dynamic>.from(decoded[i] as Map);
            return MultiTargetConfig.fromJson(item, i + 1);
          });
        }
      } catch (_) {}
    }

    List<SavedPreset> loadedPresets = const [];
    final rawPresets = prefs.getString(_presetsKey);
    if (rawPresets != null && rawPresets.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPresets) as List<dynamic>;
        loadedPresets = decoded
            .map((e) => SavedPreset.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }

    final singleUnit = DelayUnit.normalize(prefs.getString('single_delay_unit'));
    setState(() {
      _singleDelayValue = prefs.getInt('single_delay_value') ?? 5;
      _singleDelayUnit = singleUnit;
      _singleUseRandomRange = prefs.getBool('single_use_random_range') ?? false;
      _singleMinDelayValue = prefs.getInt('single_min_delay_value') ?? 5;
      _singleMinDelayUnit =
          DelayUnit.normalize(prefs.getString('single_min_delay_unit') ?? singleUnit);
      _singleMaxDelayValue = prefs.getInt('single_max_delay_value') ?? 10;
      _singleMaxDelayUnit =
          DelayUnit.normalize(prefs.getString('single_max_delay_unit') ?? singleUnit);
      _targetX = prefs.getInt('target_x') ?? 540;
      _targetY = prefs.getInt('target_y') ?? 1200;
      _showCountdown = prefs.getBool('show_countdown') ?? true;
      _hapticOnClick = prefs.getBool('haptic_on_click') ?? false;
      _lastMode = prefs.getString('last_mode') ?? 'single';
      _multiTargets = loadedTargets;
      _presets = loadedPresets;
      _activePresetId = prefs.getString(_activePresetKey);
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('single_delay_value', _singleDelayValue);
    await prefs.setString('single_delay_unit', _singleDelayUnit);
    await prefs.setBool('single_use_random_range', _singleUseRandomRange);
    await prefs.setInt('single_min_delay_value', _singleMinDelayValue);
    await prefs.setString('single_min_delay_unit', _singleMinDelayUnit);
    await prefs.setInt('single_max_delay_value', _singleMaxDelayValue);
    await prefs.setString('single_max_delay_unit', _singleMaxDelayUnit);
    await prefs.setInt('target_x', _targetX);
    await prefs.setInt('target_y', _targetY);
    await prefs.setBool('show_countdown', _showCountdown);
    await prefs.setBool('haptic_on_click', _hapticOnClick);
    await prefs.setString('last_mode', _lastMode);
    await prefs.setString(
      'multi_targets_json',
      jsonEncode(_multiTargets.map((t) => t.toJson()).toList()),
    );
    await prefs.setString(
      _presetsKey,
      jsonEncode(_presets.map((p) => p.toJson()).toList()),
    );
    if (_activePresetId != null) {
      await prefs.setString(_activePresetKey, _activePresetId!);
    } else {
      await prefs.remove(_activePresetKey);
    }
  }

  String _singleSummaryText() {
    if (_singleUseRandomRange) {
      if (_singleMinDelayUnit == _singleMaxDelayUnit) {
        return 'Jeda acak: $_singleMinDelayValue–$_singleMaxDelayValue ${DelayUnit.label(_singleMaxDelayUnit)}';
      }
      return 'Jeda acak: $_singleMinDelayValue ${DelayUnit.label(_singleMinDelayUnit)} – $_singleMaxDelayValue ${DelayUnit.label(_singleMaxDelayUnit)}';
    }
    return 'Jeda saat ini: $_singleDelayValue ${DelayUnit.label(_singleDelayUnit)}';
  }

  Future<void> _saveNewPresetDialog() async {
    final controller = TextEditingController();
    String modeChoice = _lastMode;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.blueCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cyan, width: 1.5),
          ),
          title: const Text('Simpan Preset Baru', style: TextStyle(color: AppColors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Simpan konfigurasi saat ini (termasuk jeda rentang acak) agar bisa dipakai kapan saja.',
                style: TextStyle(color: AppColors.iceBlue, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: AppColors.white),
                decoration: const InputDecoration(
                  hintText: 'Contoh: TikTok, Shopee, Game',
                  hintStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.iceBlue),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: AppColors.orange, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: modeChoice,
                dropdownColor: AppColors.navy,
                decoration: const InputDecoration(
                  labelText: 'Mode Utama',
                  labelStyle: TextStyle(color: AppColors.iceBlue),
                ),
                items: const [
                  DropdownMenuItem(value: 'single', child: Text('Mode Satu Target')),
                  DropdownMenuItem(value: 'multi', child: Text('Mode Multi Target')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => modeChoice = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('BATAL', style: TextStyle(color: AppColors.iceBlue)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange),
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;

                final newPreset = SavedPreset(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  name: name,
                  preferredMode: modeChoice,
                  singleDelayValue: _singleDelayValue,
                  singleDelayUnit: _singleDelayUnit,
                  singleUseRandomRange: _singleUseRandomRange,
                  singleMinDelayValue: _singleMinDelayValue,
                  singleMinDelayUnit: _singleMinDelayUnit,
                  singleMaxDelayValue: _singleMaxDelayValue,
                  singleMaxDelayUnit: _singleMaxDelayUnit,
                  targetX: _targetX,
                  targetY: _targetY,
                  showCountdown: _showCountdown,
                  hapticOnClick: _hapticOnClick,
                  multiTargets: _multiTargets.map((t) => t.copyWith()).toList(),
                );

                if (mounted) {
                  setState(() {
                    _presets = [newPreset, ..._presets];
                    _activePresetId = newPreset.id;
                  });
                }
                await _savePrefs();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  Future<void> _applyPreset(SavedPreset preset) async {
    setState(() {
      _activePresetId = preset.id;
      _lastMode = preset.preferredMode;
      _singleDelayValue = preset.singleDelayValue;
      _singleDelayUnit = DelayUnit.normalize(preset.singleDelayUnit);
      _singleUseRandomRange = preset.singleUseRandomRange;
      _singleMinDelayValue = preset.singleMinDelayValue;
      _singleMinDelayUnit = DelayUnit.normalize(preset.singleMinDelayUnit);
      _singleMaxDelayValue = preset.singleMaxDelayValue;
      _singleMaxDelayUnit = DelayUnit.normalize(preset.singleMaxDelayUnit);
      _targetX = preset.targetX;
      _targetY = preset.targetY;
      _showCountdown = preset.showCountdown;
      _hapticOnClick = preset.hapticOnClick;
      if (preset.multiTargets.isNotEmpty) {
        _multiTargets = preset.multiTargets.map((t) => t.copyWith()).toList();
      }
      _overlaySessionNonce++;
    });
    await _savePrefs();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preset "${preset.name}" diterapkan.'),
        backgroundColor: AppColors.navy,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _overwritePreset(SavedPreset preset) async {
    final updated = preset.copyWith(
      preferredMode: _lastMode,
      singleDelayValue: _singleDelayValue,
      singleDelayUnit: _singleDelayUnit,
      singleUseRandomRange: _singleUseRandomRange,
      singleMinDelayValue: _singleMinDelayValue,
      singleMinDelayUnit: _singleMinDelayUnit,
      singleMaxDelayValue: _singleMaxDelayValue,
      singleMaxDelayUnit: _singleMaxDelayUnit,
      targetX: _targetX,
      targetY: _targetY,
      showCountdown: _showCountdown,
      hapticOnClick: _hapticOnClick,
      multiTargets: _multiTargets.map((t) => t.copyWith()).toList(),
    );

    setState(() {
      _presets = _presets.map((p) => p.id == preset.id ? updated : p).toList();
      _activePresetId = preset.id;
    });
    await _savePrefs();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preset "${preset.name}" diperbarui dengan pengaturan aktif.'),
        backgroundColor: AppColors.navy,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deletePreset(SavedPreset preset) async {
    setState(() {
      _presets = _presets.where((p) => p.id != preset.id).toList();
      if (_activePresetId == preset.id) {
        _activePresetId = null;
      }
    });
    await _savePrefs();
  }

  Future<void> _checkPermissions() async {
    try {
      final a11y = await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
      final overlay = await _channel.invokeMethod<bool>('canDrawOverlay') ?? false;
      if (mounted) {
        setState(() {
          _a11yEnabled = a11y;
          _overlayEnabled = overlay;
        });
      }
    } catch (_) {}
  }

  Future<void> _showPermissionDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.blueCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.cyan, width: 1.5),
        ),
        title: const Text('Izin Diperlukan', style: TextStyle(color: AppColors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• Layanan Aksesibilitas: ${_a11yEnabled ? "Aktif" : "Belum aktif"}\n'
              '• Tampil di Atas Aplikasi: ${_overlayEnabled ? "Aktif" : "Belum aktif"}',
              style: const TextStyle(color: AppColors.iceBlue, height: 1.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'Sentuh Aku membutuhkan izin ini untuk menyimulasikan klik & geser secara offline.',
              style: TextStyle(color: AppColors.white, fontSize: 13),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_overlayEnabled)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _channel.invokeMethod('openOverlaySettings');
                    },
                    child: const Text('IZIN OVERLAY'),
                  ),
                if (!_overlayEnabled && !_a11yEnabled) const SizedBox(height: 8),
                if (!_a11yEnabled)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _channel.invokeMethod('openAccessibilitySettings');
                    },
                    child: const Text('BUKA AKSESIBILITAS'),
                  ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('BATAL', style: TextStyle(color: AppColors.iceBlue)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _unitDropdown({
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return DropdownButton<String>(
      value: value,
      dropdownColor: AppColors.navy,
      style: const TextStyle(color: AppColors.white, fontSize: 14),
      items: const [
        DropdownMenuItem(value: DelayUnit.millis, child: Text('Milidetik')),
        DropdownMenuItem(value: DelayUnit.seconds, child: Text('Detik')),
        DropdownMenuItem(value: DelayUnit.minutes, child: Text('Menit')),
      ],
      onChanged: (val) {
        if (val != null) onChanged(val);
      },
    );
  }

  Future<void> _showSingleDelayDialog() async {
    final fixedController = TextEditingController(text: _singleDelayValue.toString());
    final minController = TextEditingController(text: _singleMinDelayValue.toString());
    final maxController = TextEditingController(text: _singleMaxDelayValue.toString());

    bool useRange = _singleUseRandomRange;
    String fixedUnit = _singleDelayUnit;
    String minUnit = _singleMinDelayUnit;
    String maxUnit = _singleMaxDelayUnit;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.blueCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cyan, width: 1.5),
          ),
          title: const Text('Jeda Klik Satu Target', style: TextStyle(color: AppColors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.white,
                  activeTrackColor: AppColors.orange,
                  title: const Text(
                    'Rentang Otomatis (Acak)',
                    style: TextStyle(color: AppColors.white, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Contoh: 5–10 detik, nanti otomatis 6, 8, dst.',
                    style: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                  ),
                  value: useRange,
                  onChanged: (val) => setModalState(() => useRange = val),
                ),
                const SizedBox(height: 8),
                if (!useRange)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: fixedController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: AppColors.white, fontSize: 18),
                          decoration: const InputDecoration(
                            labelText: 'Jeda tetap',
                            labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.orange, width: 2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _unitDropdown(
                        value: fixedUnit,
                        onChanged: (val) => setModalState(() => fixedUnit = val),
                      ),
                    ],
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: AppColors.white, fontSize: 17),
                          decoration: const InputDecoration(
                            labelText: 'Minimal',
                            labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.orange, width: 2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _unitDropdown(
                        value: minUnit,
                        onChanged: (val) => setModalState(() => minUnit = val),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: maxController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: AppColors.white, fontSize: 17),
                          decoration: const InputDecoration(
                            labelText: 'Maksimal',
                            labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.orange, width: 2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _unitDropdown(
                        value: maxUnit,
                        onChanged: (val) => setModalState(() => maxUnit = val),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('BATAL', style: TextStyle(color: AppColors.iceBlue)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange),
              onPressed: () async {
                final fixedParsed = DelayUnit.sanitizeValue(
                  int.tryParse(fixedController.text.trim()) ?? _singleDelayValue,
                  fixedUnit,
                );
                final minParsed = DelayUnit.sanitizeValue(
                  int.tryParse(minController.text.trim()) ?? _singleMinDelayValue,
                  minUnit,
                );
                final maxParsed = DelayUnit.sanitizeValue(
                  int.tryParse(maxController.text.trim()) ?? _singleMaxDelayValue,
                  maxUnit,
                );

                final minMs = DelayUnit.toMillis(minParsed, minUnit);
                final maxMs = DelayUnit.toMillis(maxParsed, maxUnit);
                final finalMaxVal = maxMs < minMs ? minParsed : maxParsed;
                final finalMaxUnit = maxMs < minMs ? minUnit : maxUnit;

                if (mounted) {
                  setState(() {
                    _singleDelayValue = fixedParsed;
                    _singleDelayUnit = fixedUnit;
                    _singleUseRandomRange = useRange;
                    _singleMinDelayValue = minParsed;
                    _singleMinDelayUnit = minUnit;
                    _singleMaxDelayValue = finalMaxVal;
                    _singleMaxDelayUnit = finalMaxUnit;
                    _overlaySessionNonce++;
                  });
                }
                await _savePrefs();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('OKE'),
            ),
          ],
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      fixedController.dispose();
      minController.dispose();
      maxController.dispose();
    });
  }

  Future<void> _showMultiTargetSettingsDialog() async {
    List<MultiTargetConfig> draft = _multiTargets.map((t) => t.copyWith()).toList();

    Future<void> editTargetDelay(
      BuildContext parentCtx,
      int index,
      void Function(void Function()) setDialogState,
    ) async {
      final current = draft[index];
      final fixedController = TextEditingController(text: current.delayValue.toString());
      final minController = TextEditingController(text: current.minDelayValue.toString());
      final maxController = TextEditingController(text: current.maxDelayValue.toString());

      bool useRange = current.useRandomRange;
      String fixedUnit = current.delayUnit;
      String minUnit = current.minDelayUnit;
      String maxUnit = current.maxDelayUnit;

      await showDialog(
        context: parentCtx,
        builder: (editCtx) => StatefulBuilder(
          builder: (editCtx, setEditState) => AlertDialog(
            backgroundColor: AppColors.navy,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.orange, width: 1.5),
            ),
            title: Text(
              'Jeda Klik ${current.id}',
              style: const TextStyle(color: AppColors.white, fontSize: 18),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.white,
                    activeTrackColor: AppColors.orange,
                    title: const Text(
                      'Rentang Otomatis (Acak)',
                      style: TextStyle(color: AppColors.white, fontSize: 13.5),
                    ),
                    value: useRange,
                    onChanged: (val) => setEditState(() => useRange = val),
                  ),
                  const SizedBox(height: 6),
                  if (!useRange)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: fixedController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: AppColors.white, fontSize: 17),
                            decoration: const InputDecoration(
                              labelText: 'Jeda tetap',
                              labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.orange, width: 2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _unitDropdown(
                          value: fixedUnit,
                          onChanged: (val) => setEditState(() => fixedUnit = val),
                        ),
                      ],
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: AppColors.white, fontSize: 16),
                            decoration: const InputDecoration(
                              labelText: 'Minimal',
                              labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.orange, width: 2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _unitDropdown(
                          value: minUnit,
                          onChanged: (val) => setEditState(() => minUnit = val),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: maxController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: AppColors.white, fontSize: 16),
                            decoration: const InputDecoration(
                              labelText: 'Maksimal',
                              labelStyle: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.orange, width: 2),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _unitDropdown(
                          value: maxUnit,
                          onChanged: (val) => setEditState(() => maxUnit = val),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(editCtx),
                child: const Text('BATAL', style: TextStyle(color: AppColors.iceBlue)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange),
                onPressed: () {
                  final fixedVal = DelayUnit.sanitizeValue(
                    int.tryParse(fixedController.text.trim()) ?? current.delayValue,
                    fixedUnit,
                  );
                  final minVal = DelayUnit.sanitizeValue(
                    int.tryParse(minController.text.trim()) ?? current.minDelayValue,
                    minUnit,
                  );
                  final maxVal = DelayUnit.sanitizeValue(
                    int.tryParse(maxController.text.trim()) ?? current.maxDelayValue,
                    maxUnit,
                  );
                  final minMs = DelayUnit.toMillis(minVal, minUnit);
                  final maxMs = DelayUnit.toMillis(maxVal, maxUnit);
                  final finalMaxVal = maxMs < minMs ? minVal : maxVal;
                  final finalMaxUnit = maxMs < minMs ? minUnit : maxUnit;

                  setDialogState(() {
                    draft[index] = current.copyWith(
                      delayValue: fixedVal,
                      delayUnit: fixedUnit,
                      useRandomRange: useRange,
                      minDelayValue: minVal,
                      minDelayUnit: minUnit,
                      maxDelayValue: finalMaxVal,
                      maxDelayUnit: finalMaxUnit,
                    );
                  });
                  Navigator.pop(editCtx);
                },
                child: const Text('SIMPAN'),
              ),
            ],
          ),
        ),
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        fixedController.dispose();
        minController.dispose();
        maxController.dispose();
      });
    }

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.blueCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cyan, width: 1.5),
          ),
          title: const Text(
            'Jeda Per Klik (Multi Target)',
            style: TextStyle(color: AppColors.white, fontSize: 18),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Atur jeda tetap atau rentang acak (misal 5–10 detik) per target.',
                  style: TextStyle(color: AppColors.iceBlue, fontSize: 12.5),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: draft.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final item = draft[index];
                      return Material(
                        color: AppColors.navy.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 15,
                            backgroundColor: AppColors.orange,
                            child: Text(
                              '${item.id}',
                              style: const TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          title: Text(
                            'Klik ${item.id}',
                            style: const TextStyle(color: AppColors.white, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Jeda: ${item.delaySummary}',
                            style: const TextStyle(color: AppColors.iceBlue, fontSize: 12.5),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Ubah jeda',
                                icon: const Icon(Icons.edit, color: AppColors.cyan, size: 20),
                                onPressed: () => editTargetDelay(ctx, index, setDialogState),
                              ),
                              if (draft.length > 1)
                                IconButton(
                                  tooltip: 'Hapus target',
                                  icon: const Icon(Icons.delete_outline, color: AppColors.orange, size: 20),
                                  onPressed: () {
                                    setDialogState(() {
                                      draft.removeAt(index);
                                      for (var i = 0; i < draft.length; i++) {
                                        draft[i] = draft[i].copyWith(id: i + 1);
                                      }
                                    });
                                  },
                                ),
                            ],
                          ),
                          onTap: () => editTargetDelay(ctx, index, setDialogState),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.iceBlue,
                    side: const BorderSide(color: AppColors.cyan),
                  ),
                  onPressed: () {
                    final nextId = draft.length + 1;
                    setDialogState(() {
                      draft.add(
                        MultiTargetConfig(
                          id: nextId,
                          x: 540,
                          y: 1100 + (nextId * 90),
                          delayValue: 10,
                          delayUnit: DelayUnit.seconds,
                        ),
                      );
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Klik / Target'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('BATAL', style: TextStyle(color: AppColors.iceBlue)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orange),
              onPressed: () async {
                if (mounted) {
                  setState(() {
                    _multiTargets = draft;
                    _overlaySessionNonce++;
                  });
                }
                await _savePrefs();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('SIMPAN SEMUA'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _activateMode(String mode) async {
    if (!_a11yEnabled || !_overlayEnabled) {
      await _showPermissionDialog();
      return;
    }

    _lastMode = mode;
    await _savePrefs();

    final singleDelayMs = DelayUnit.toMillis(_singleDelayValue, _singleDelayUnit);
    final singleMinMs = DelayUnit.toMillis(_singleMinDelayValue, _singleMinDelayUnit);
    final singleMaxRawMs = DelayUnit.toMillis(_singleMaxDelayValue, _singleMaxDelayUnit);
    final singleMaxMs = singleMaxRawMs < singleMinMs ? singleMinMs : singleMaxRawMs;

    final config = jsonEncode({
      'mode': mode,
      'sessionNonce': _overlaySessionNonce,
      'delayMs': mode == 'multi' && _multiTargets.isNotEmpty
          ? _multiTargets.first.delayMs
          : singleDelayMs,
      'useRandomRange': mode == 'multi' && _multiTargets.isNotEmpty
          ? _multiTargets.first.useRandomRange
          : _singleUseRandomRange,
      'delayMinMs': mode == 'multi' && _multiTargets.isNotEmpty
          ? _multiTargets.first.minDelayMs
          : singleMinMs,
      'delayMaxMs': mode == 'multi' && _multiTargets.isNotEmpty
          ? _multiTargets.first.maxDelayMs
          : singleMaxMs,
      'x': _targetX,
      'y': _targetY,
      'showCountdown': _showCountdown,
      'hapticOnClick': _hapticOnClick,
      'targets': _multiTargets.map((t) => t.toJson()).toList(),
    });
    await _channel.invokeMethod('startOverlay', {'config': config});
  }

  String _multiSummaryText() {
    final preview = _multiTargets
        .take(2)
        .map((t) => 'Klik ${t.id}: ${t.delaySummary}')
        .join(' • ');
    final extra = _multiTargets.length > 2 ? ' (+${_multiTargets.length - 2} lagi)' : '';
    return '$preview$extra';
  }

  @override
  Widget build(BuildContext context) {
    final permissionsReady = _a11yEnabled && _overlayEnabled;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/img/app_icon_background.jpeg', fit: BoxFit.cover),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.navy.withValues(alpha: 0.62),
                AppColors.navy.withValues(alpha: 0.84),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.touch_app_rounded, color: AppColors.orange),
                SizedBox(width: 8),
                Text('Sentuh Aku', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  tooltip: 'Cek Izin',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.blueCard.withValues(alpha: 0.9),
                    side: BorderSide(
                      color: permissionsReady ? AppColors.cyan : AppColors.orange,
                      width: 1.2,
                    ),
                  ),
                  icon: Icon(
                    permissionsReady
                        ? Icons.verified_user_rounded
                        : Icons.warning_amber_rounded,
                    color: permissionsReady ? AppColors.iceBlue : AppColors.white,
                  ),
                  onPressed: _showPermissionDialog,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildPresetsCard(),
              const SizedBox(height: 16),
              _buildModeCard(
                title: 'MODE SATU TARGET',
                subtitle: _singleSummaryText(),
                onSettings: _showSingleDelayDialog,
                onActivate: () => _activateMode('single'),
              ),
              const SizedBox(height: 16),
              _buildModeCard(
                title: 'MODE MULTI TARGET',
                subtitle: _multiSummaryText(),
                onSettings: _showMultiTargetSettingsDialog,
                onActivate: () => _activateMode('multi'),
              ),
              const SizedBox(height: 16),
              Material(
                color: AppColors.blueCard.withValues(alpha: 0.88),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.65)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'EFEK & PANEL OVERLAY',
                        style: TextStyle(
                          color: AppColors.iceBlue,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.white,
                        activeTrackColor: AppColors.orange,
                        title: const Text(
                          'Tampilkan Countdown',
                          style: TextStyle(color: AppColors.white, fontSize: 14),
                        ),
                        subtitle: const Text(
                          'Sisa jeda di panel kontrol samping',
                          style: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                        ),
                        value: _showCountdown,
                        onChanged: (val) async {
                          setState(() => _showCountdown = val);
                          await _savePrefs();
                        },
                      ),
                      const Divider(color: Colors.white24, height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeThumbColor: AppColors.white,
                        activeTrackColor: AppColors.orange,
                        title: const Text(
                          'Getar Halus saat Klik',
                          style: TextStyle(color: AppColors.white, fontSize: 14),
                        ),
                        subtitle: const Text(
                          'Tambahkan getaran singkat saat efek klik muncul',
                          style: TextStyle(color: AppColors.iceBlue, fontSize: 12),
                        ),
                        value: _hapticOnClick,
                        onChanged: (val) async {
                          setState(() => _hapticOnClick = val);
                          await _savePrefs();
                          if (val) HapticFeedback.selectionClick();
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: AppColors.blueCard.withValues(alpha: 0.88),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.65)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'STATUS LOKAL (OFFLINE)',
                        style: TextStyle(
                          color: AppColors.iceBlue,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _statusRow('Aksesibilitas', _a11yEnabled),
                      const SizedBox(height: 6),
                      _statusRow('Izin Overlay', _overlayEnabled),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPresetsCard() {
    return Material(
      color: AppColors.blueCard.withValues(alpha: 0.88),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cyan, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'PRESET TERSIMPAN',
                    style: TextStyle(
                      color: AppColors.iceBlue,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.orange,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: _saveNewPresetDialog,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_presets.isEmpty)
              const Text(
                'Belum ada preset tersimpan. Tekan "Simpan" untuk membuat preset sendiri (misalnya TikTok atau Shopee).',
                style: TextStyle(color: AppColors.white, fontSize: 12.5, height: 1.4),
              )
            else
              Column(
                children: _presets.map((preset) {
                  final isActive = preset.id == _activePresetId;
                  final modeLabel = preset.preferredMode == 'multi' ? 'Multi Target' : 'Satu Target';
                  final delayLabel = preset.preferredMode == 'multi'
                      ? '${preset.multiTargets.length} klik'
                      : preset.singleUseRandomRange
                          ? '${preset.singleMinDelayValue}–${preset.singleMaxDelayValue} ${DelayUnit.label(preset.singleMaxDelayUnit)} (acak)'
                          : '${preset.singleDelayValue} ${DelayUnit.label(preset.singleDelayUnit)}';

                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    child: Material(
                      color: AppColors.navy.withValues(alpha: isActive ? 0.92 : 0.65),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isActive ? AppColors.orange : AppColors.cyan.withValues(alpha: 0.4),
                          width: isActive ? 1.4 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        title: Text(
                          preset.name,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '$modeLabel • $delayLabel',
                          style: const TextStyle(color: AppColors.iceBlue, fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.cyan,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              onPressed: () => _applyPreset(preset),
                              child: Text(isActive ? 'Aktif' : 'Pakai'),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, color: AppColors.iceBlue, size: 20),
                              color: AppColors.navy,
                              onSelected: (action) async {
                                if (action == 'overwrite') {
                                  await _overwritePreset(preset);
                                } else if (action == 'delete') {
                                  await _deletePreset(preset);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'overwrite',
                                  child: Text('Timpa dengan setelan aktif'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus preset'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => _applyPreset(preset),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required VoidCallback onSettings,
    required VoidCallback onActivate,
  }) {
    return Material(
      color: AppColors.blueCard.withValues(alpha: 0.88),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cyan, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.iceBlue,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: AppColors.white, fontSize: 13)),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.settings, color: AppColors.iceBlue),
              title: const Text('Pengaturan', style: TextStyle(color: AppColors.white)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.cyan),
              onTap: onSettings,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: onActivate,
                child: const Text(
                  'AKTIFKAN',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String label, bool active) {
    return Row(
      children: [
        Icon(
          active ? Icons.check_circle : Icons.cancel,
          color: active ? AppColors.cyan : AppColors.orange,
          size: 18,
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ${active ? "Aktif" : "Belum Aktif"}',
          style: const TextStyle(color: AppColors.white),
        ),
      ],
    );
  }
}