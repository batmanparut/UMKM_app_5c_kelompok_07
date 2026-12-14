import 'package:flutter/material.dart';

import '../services/tema_service.dart';
import '../theme.dart';

IconData _ikonMode(ThemeMode m) {
  switch (m) {
    case ThemeMode.light:
      return Icons.light_mode_outlined;
    case ThemeMode.dark:
      return Icons.dark_mode_outlined;
    case ThemeMode.system:
      return Icons.brightness_auto_outlined;
  }
}

String _namaMode(ThemeMode m) {
  switch (m) {
    case ThemeMode.light:
      return 'Terang';
    case ThemeMode.dark:
      return 'Gelap';
    case ThemeMode.system:
      return 'Ikuti Sistem';
  }
}

const _urutan = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];

/// Tombol ikon + menu pilihan tema.
/// Dipakai di bar atas (HP) dan di sidebar ringkas (tablet).
class TemaMenuButton extends StatelessWidget {
  const TemaMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TemaService.instance,
      builder: (context, _) {
        final mode = TemaService.instance.mode;
        return PopupMenuButton<ThemeMode>(
          tooltip: 'Tema tampilan',
          initialValue: mode,
          icon: Icon(_ikonMode(mode), color: AppColors.textMuted),
          onSelected: (m) => TemaService.instance.ubah(m),
          itemBuilder: (_) => [
            for (final m in _urutan)
              PopupMenuItem<ThemeMode>(
                value: m,
                child: Row(
                  children: [
                    Icon(_ikonMode(m),
                        size: 20,
                        color: m == mode
                            ? AppColors.accent
                            : AppColors.textMuted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_namaMode(m),
                          style: TextStyle(
                              fontWeight: m == mode
                                  ? FontWeight.w700
                                  : FontWeight.w500)),
                    ),
                    if (m == mode)
                      Icon(Icons.check, size: 18, color: AppColors.accent),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Tiga tombol sejajar: Terang / Gelap / Ikuti Sistem.
/// Dipakai di sidebar penuh (PC).
class TemaSegmen extends StatelessWidget {
  const TemaSegmen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TemaService.instance,
      builder: (context, _) {
        return SizedBox(
          width: double.infinity,
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              for (final m in _urutan)
                ButtonSegment<ThemeMode>(
                  value: m,
                  icon: Icon(_ikonMode(m), size: 18),
                  tooltip: _namaMode(m),
                ),
            ],
            selected: {TemaService.instance.mode},
            onSelectionChanged: (s) => TemaService.instance.ubah(s.first),
          ),
        );
      },
    );
  }
}
