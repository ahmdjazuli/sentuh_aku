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

class SentuhAkuApp extends StatelessWidget {
  const SentuhAkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sentuh Aku',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.navy,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.orange,
          secondary: AppColors.cyan,
          surface: AppColors.blueCard,
          onPrimary: AppColors.white,
          onSurface: AppColors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.navy,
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

  bool _a11yEnabled = false;
  bool _overlayEnabled = false;

  // Default konfigurasi lokal (offline)
  int _singleDelayValue = 35;
  String _singleDelayUnit = 'md'; // md, dtk, mnt
  int _targetX = 540;
  int _targetY = 1200;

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
    setState(() {
      _singleDelayValue = prefs.getInt('single_delay_value') ?? 35;
      _singleDelayUnit = prefs.getString('single_delay_unit') ?? 'md';
      _targetX = prefs.getInt('target_x') ?? 540;
      _targetY = prefs.getInt('target_y') ?? 1200;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('single_delay_value', _singleDelayValue);
    await prefs.setString('single_delay_unit', _singleDelayUnit);
    await prefs.setInt('target_x', _targetX);
    await prefs.setInt('target_y', _targetY);
  }

  int _toMillis(int value, String unit) {
    switch (unit) {
      case 'dtk':
        return value * 1000;
      case 'mnt':
        return value * 60000;
      default:
        return value;
    }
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
    } catch (_) {
      // Abaikan saat jalan di preview non-Android
    }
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
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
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
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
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

  Future<void> _showDelayDialog() async {
    final controller = TextEditingController(text: _singleDelayValue.toString());
    String selectedUnit = _singleDelayUnit;

    try {
      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            backgroundColor: AppColors.blueCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.cyan, width: 1.5),
            ),
            title: const Text('Jeda Klik Selanjutnya', style: TextStyle(color: AppColors.white)),
            content: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.white, fontSize: 18),
                    decoration: const InputDecoration(
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.iceBlue),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: AppColors.orange, width: 2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<String>(
                  value: selectedUnit,
                  dropdownColor: AppColors.navy,
                  style: const TextStyle(color: AppColors.white, fontSize: 16),
                  items: const [
                    DropdownMenuItem(value: 'md', child: Text('md')),
                    DropdownMenuItem(value: 'dtk', child: Text('dtk')),
                    DropdownMenuItem(value: 'mnt', child: Text('mnt')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedUnit = val);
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: AppColors.white,
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  final parsed = int.tryParse(controller.text) ?? 35;
                  setState(() {
                    _singleDelayValue = parsed < 10 && selectedUnit == 'md' ? 10 : parsed;
                    _singleDelayUnit = selectedUnit;
                  });
                  await _savePrefs();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('OKE'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _activateMode(String mode) async {
    if (!_a11yEnabled || !_overlayEnabled) {
      await _showPermissionDialog();
      return;
    }
    final config = jsonEncode({
      'mode': mode,
      'delayMs': _toMillis(_singleDelayValue, _singleDelayUnit),
      'x': _targetX,
      'y': _targetY,
    });
    await _channel.invokeMethod('startOverlay', {'config': config});
  }

  @override
  Widget build(BuildContext context) {
    final permissionsReady = _a11yEnabled && _overlayEnabled;

    return Scaffold(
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
                backgroundColor: AppColors.blueCard,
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
          _buildModeCard(
            title: 'MODE SATU TARGET',
            subtitle: 'Jeda saat ini: $_singleDelayValue $_singleDelayUnit',
            onSettings: _showDelayDialog,
            onActivate: () => _activateMode('single'),
          ),
          const SizedBox(height: 16),
          _buildModeCard(
            title: 'MODE MULTI TARGET',
            subtitle: 'Siap untuk rangkaian klik & auto-scroll',
            onSettings: () {},
            onActivate: () => _activateMode('multi'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.blueCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
            ),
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
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required VoidCallback onSettings,
    required VoidCallback onActivate,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blueCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cyan, width: 1.2),
      ),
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
          ListTile(
            contentPadding: EdgeInsets.zero,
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