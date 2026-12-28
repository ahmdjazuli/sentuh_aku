import 'package:flutter/material.dart';
import 'models.dart';

class NewPresetDraft {
  final String name;
  final String preferredMode;

  const NewPresetDraft({
    required this.name,
    required this.preferredMode,
  });
}

class SingleDelayDraft {
  final int delayValue;
  final String delayUnit;
  final bool useRandomRange;
  final int minDelayValue;
  final String minDelayUnit;
  final int maxDelayValue;
  final String maxDelayUnit;

  const SingleDelayDraft({
    required this.delayValue,
    required this.delayUnit,
    required this.useRandomRange,
    required this.minDelayValue,
    required this.minDelayUnit,
    required this.maxDelayValue,
    required this.maxDelayUnit,
  });
}

class SentuhAkuDialogs {
  static Widget unitDropdown({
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

  static Future<NewPresetDraft?> showSavePreset(
    BuildContext context, {
    required String initialMode,
  }) async {
    final controller = TextEditingController();
    String modeChoice = initialMode;

    final result = await showDialog<NewPresetDraft>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.blueCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cyan, width: 1.5),
          ),
          title: const Text(
            'Simpan Preset Baru',
            style: TextStyle(color: AppColors.white),
          ),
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
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  ctx,
                  NewPresetDraft(name: name, preferredMode: modeChoice),
                );
              },
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    return result;
  }

  static Future<void> showPermissions(
    BuildContext context, {
    required bool a11yEnabled,
    required bool overlayEnabled,
    required Future<void> Function() onOpenOverlaySettings,
    required Future<void> Function() onOpenAccessibilitySettings,
  }) async {
    await showDialog<void>(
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
              '• Layanan Aksesibilitas: ${a11yEnabled ? "Aktif" : "Belum aktif"}\n'
              '• Tampil di Atas Aplikasi: ${overlayEnabled ? "Aktif" : "Belum aktif"}',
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
                if (!overlayEnabled)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cyan,
                      foregroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await onOpenOverlaySettings();
                    },
                    child: const Text('IZIN OVERLAY'),
                  ),
                if (!overlayEnabled && !a11yEnabled) const SizedBox(height: 8),
                if (!a11yEnabled)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orange,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await onOpenAccessibilitySettings();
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

  static Future<SingleDelayDraft?> showSingleDelay(
    BuildContext context, {
    required SingleDelayDraft initial,
  }) async {
    final fixedController =
        TextEditingController(text: initial.delayValue.toString());
    final minController =
        TextEditingController(text: initial.minDelayValue.toString());
    final maxController =
        TextEditingController(text: initial.maxDelayValue.toString());

    bool useRange = initial.useRandomRange;
    String fixedUnit = initial.delayUnit;
    String minUnit = initial.minDelayUnit;
    String maxUnit = initial.maxDelayUnit;

    final result = await showDialog<SingleDelayDraft>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AppColors.blueCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cyan, width: 1.5),
          ),
          title: const Text(
            'Jeda Klik Satu Target',
            style: TextStyle(color: AppColors.white),
          ),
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
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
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
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Jeda tetap',
                            labelStyle: TextStyle(
                              color: AppColors.iceBlue,
                              fontSize: 12,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: AppColors.orange,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      unitDropdown(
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
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 17,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Minimal',
                            labelStyle: TextStyle(
                              color: AppColors.iceBlue,
                              fontSize: 12,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: AppColors.orange,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      unitDropdown(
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
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 17,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Maksimal',
                            labelStyle: TextStyle(
                              color: AppColors.iceBlue,
                              fontSize: 12,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: AppColors.iceBlue),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: AppColors.orange,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      unitDropdown(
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
              onPressed: () {
                final fixedParsed = DelayUnit.sanitizeValue(
                  int.tryParse(fixedController.text.trim()) ?? initial.delayValue,
                  fixedUnit,
                );
                final minParsed = DelayUnit.sanitizeValue(
                  int.tryParse(minController.text.trim()) ?? initial.minDelayValue,
                  minUnit,
                );
                final maxParsed = DelayUnit.sanitizeValue(
                  int.tryParse(maxController.text.trim()) ?? initial.maxDelayValue,
                  maxUnit,
                );

                final minMs = DelayUnit.toMillis(minParsed, minUnit);
                final maxMs = DelayUnit.toMillis(maxParsed, maxUnit);
                final finalMaxVal = maxMs < minMs ? minParsed : maxParsed;
                final finalMaxUnit = maxMs < minMs ? minUnit : maxUnit;

                Navigator.pop(
                  ctx,
                  SingleDelayDraft(
                    delayValue: fixedParsed,
                    delayUnit: fixedUnit,
                    useRandomRange: useRange,
                    minDelayValue: minParsed,
                    minDelayUnit: minUnit,
                    maxDelayValue: finalMaxVal,
                    maxDelayUnit: finalMaxUnit,
                  ),
                );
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
    return result;
  }

  static Future<List<MultiTargetConfig>?> showMultiTargetSettings(
    BuildContext context, {
    required List<MultiTargetConfig> initialTargets,
  }) async {
    final draft = initialTargets.map((t) => t.copyWith()).toList();

    Future<void> editTargetDelay(
      BuildContext parentCtx,
      int index,
      void Function(void Function()) setDialogState,
    ) async {
      final current = draft[index];
      final fixedController =
          TextEditingController(text: current.delayValue.toString());
      final minController =
          TextEditingController(text: current.minDelayValue.toString());
      final maxController =
          TextEditingController(text: current.maxDelayValue.toString());

      bool useRange = current.useRandomRange;
      String fixedUnit = current.delayUnit;
      String minUnit = current.minDelayUnit;
      String maxUnit = current.maxDelayUnit;

      await showDialog<void>(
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
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 17,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Jeda tetap',
                              labelStyle: TextStyle(
                                color: AppColors.iceBlue,
                                fontSize: 12,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: AppColors.orange,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        unitDropdown(
                          value: fixedUnit,
                          onChanged: (val) =>
                              setEditState(() => fixedUnit = val),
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
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 16,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Minimal',
                              labelStyle: TextStyle(
                                color: AppColors.iceBlue,
                                fontSize: 12,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: AppColors.orange,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        unitDropdown(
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
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 16,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Maksimal',
                              labelStyle: TextStyle(
                                color: AppColors.iceBlue,
                                fontSize: 12,
                              ),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: AppColors.iceBlue),
                              ),
                              focusedBorder: UnderlineInputBorder(
                                borderSide: BorderSide(
                                  color: AppColors.orange,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        unitDropdown(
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
                    int.tryParse(fixedController.text.trim()) ??
                        current.delayValue,
                    fixedUnit,
                  );
                  final minVal = DelayUnit.sanitizeValue(
                    int.tryParse(minController.text.trim()) ??
                        current.minDelayValue,
                    minUnit,
                  );
                  final maxVal = DelayUnit.sanitizeValue(
                    int.tryParse(maxController.text.trim()) ??
                        current.maxDelayValue,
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

    final result = await showDialog<List<MultiTargetConfig>>(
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
                            style: const TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Jeda: ${item.delaySummary}',
                            style: const TextStyle(
                              color: AppColors.iceBlue,
                              fontSize: 12.5,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Ubah jeda',
                                icon: const Icon(
                                  Icons.edit,
                                  color: AppColors.cyan,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    editTargetDelay(ctx, index, setDialogState),
                              ),
                              if (draft.length > 1)
                                IconButton(
                                  tooltip: 'Hapus target',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.orange,
                                    size: 20,
                                  ),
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
                          onTap: () =>
                              editTargetDelay(ctx, index, setDialogState),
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
              onPressed: () => Navigator.pop(ctx, draft),
              child: const Text('SIMPAN SEMUA'),
            ),
          ],
        ),
      ),
    );

    return result;
  }
}