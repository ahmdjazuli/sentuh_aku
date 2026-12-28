import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'settings_dialogs.dart';

void main() {
  runApp(const SentuhAkuApp());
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

  int _singleDelayValue = 5;
  String _singleDelayUnit = DelayUnit.seconds;
  bool _singleUseRandomRange = false;
  int _singleMinDelayValue = 5;
  String _singleMinDelayUnit = DelayUnit.seconds;
  int _singleMaxDelayValue = 10;
  String _singleMaxDelayUnit = DelayUnit.seconds;

  int _targetX = 540;
  int _targetY = 1200;
  double _gestureOffsetY = 0;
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
      _singleMinDelayUnit = DelayUnit.normalize(
        prefs.getString('single_min_delay_unit') ?? singleUnit,
      );
      _singleMaxDelayValue = prefs.getInt('single_max_delay_value') ?? 10;
      _singleMaxDelayUnit = DelayUnit.normalize(
        prefs.getString('single_max_delay_unit') ?? singleUnit,
      );
      _targetX = prefs.getInt('target_x') ?? 540;
      _targetY = prefs.getInt('target_y') ?? 1200;
      _gestureOffsetY = prefs.getDouble('gesture_offset_y') ?? 0;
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
    await prefs.setDouble('gesture_offset_y', _gestureOffsetY);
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
    final draft = await SentuhAkuDialogs.showSavePreset(
      context,
      initialMode: _lastMode,
    );
    if (draft == null || !mounted) return;

    final newPreset = SavedPreset(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: draft.name,
      preferredMode: draft.preferredMode,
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
      _presets = [newPreset, ..._presets];
      _activePresetId = newPreset.id;
    });
    await _savePrefs();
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
        content: Text(
          'Preset "${preset.name}" diperbarui dengan pengaturan aktif.',
        ),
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
      final a11y =
          await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
      final overlay =
          await _channel.invokeMethod<bool>('canDrawOverlay') ?? false;
      if (mounted) {
        setState(() {
          _a11yEnabled = a11y;
          _overlayEnabled = overlay;
        });
      }
    } catch (_) {}
  }

  Future<void> _showPermissionDialog() async {
    await SentuhAkuDialogs.showPermissions(
      context,
      a11yEnabled: _a11yEnabled,
      overlayEnabled: _overlayEnabled,
      onOpenOverlaySettings: () async {
        await _channel.invokeMethod('openOverlaySettings');
      },
      onOpenAccessibilitySettings: () async {
        await _channel.invokeMethod('openAccessibilitySettings');
      },
    );
  }

  Future<void> _showSingleDelayDialog() async {
    final draft = await SentuhAkuDialogs.showSingleDelay(
      context,
      initial: SingleDelayDraft(
        delayValue: _singleDelayValue,
        delayUnit: _singleDelayUnit,
        useRandomRange: _singleUseRandomRange,
        minDelayValue: _singleMinDelayValue,
        minDelayUnit: _singleMinDelayUnit,
        maxDelayValue: _singleMaxDelayValue,
        maxDelayUnit: _singleMaxDelayUnit,
      ),
    );
    if (draft == null || !mounted) return;

    setState(() {
      _singleDelayValue = draft.delayValue;
      _singleDelayUnit = draft.delayUnit;
      _singleUseRandomRange = draft.useRandomRange;
      _singleMinDelayValue = draft.minDelayValue;
      _singleMinDelayUnit = draft.minDelayUnit;
      _singleMaxDelayValue = draft.maxDelayValue;
      _singleMaxDelayUnit = draft.maxDelayUnit;
      _overlaySessionNonce++;
    });
    await _savePrefs();
  }

  Future<void> _showMultiTargetSettingsDialog() async {
    final updatedTargets = await SentuhAkuDialogs.showMultiTargetSettings(
      context,
      initialTargets: _multiTargets,
    );
    if (updatedTargets == null || !mounted) return;

    setState(() {
      _multiTargets = updatedTargets;
      _overlaySessionNonce++;
    });
    await _savePrefs();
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
      'gestureOffsetX': 0,
      'gestureOffsetY': _gestureOffsetY,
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
    final extra =
        _multiTargets.length > 2 ? ' (+${_multiTargets.length - 2} lagi)' : '';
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
                    minimumSize: const Size(88, 44),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: _saveNewPresetDialog,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text(
                    'Simpan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_presets.isEmpty)
              const Text(
                'Belum ada preset tersimpan. Tekan "Simpan" untuk membuat preset sendiri (misalnya TikTok atau Shopee).',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              )
            else
              Column(
                children: _presets.map((preset) {
                  final isActive = preset.id == _activePresetId;
                  final modeLabel = preset.preferredMode == 'multi'
                      ? 'Multi Target'
                      : 'Satu Target';
                  final delayLabel = preset.preferredMode == 'multi'
                      ? '${preset.multiTargets.length} klik'
                      : preset.singleUseRandomRange
                          ? '${preset.singleMinDelayValue}–${preset.singleMaxDelayValue} ${DelayUnit.label(preset.singleMaxDelayUnit)} (acak)'
                          : '${preset.singleDelayValue} ${DelayUnit.label(preset.singleDelayUnit)}';

                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    child: Material(
                      color: AppColors.navy.withValues(
                        alpha: isActive ? 0.92 : 0.65,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: isActive
                              ? AppColors.orange
                              : AppColors.cyan.withValues(alpha: 0.4),
                          width: isActive ? 1.4 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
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
                          style: const TextStyle(
                            color: AppColors.iceBlue,
                            fontSize: 12,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.cyan,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              onPressed: () => _applyPreset(preset),
                              child: Text(isActive ? 'Aktif' : 'Pakai'),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert,
                                color: AppColors.iceBlue,
                                size: 20,
                              ),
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
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.white, fontSize: 13),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(Icons.settings, color: AppColors.iceBlue),
                title: const Text(
                  'Pengaturan',
                  style: TextStyle(color: AppColors.white),
                ),
                trailing: const Icon(Icons.chevron_right, color: AppColors.cyan),
                onTap: onSettings,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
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