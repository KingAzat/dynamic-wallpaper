// ui/widgets/interval_selector_widget.dart
// Bottom sheet dialog for picking the wallpaper change interval.

import 'package:flutter/material.dart';
import '../../ui/theme/app_theme.dart';

class IntervalSelectorWidget extends StatefulWidget {
  final int currentInterval;
  final ValueChanged<int> onSelected;

  const IntervalSelectorWidget({
    super.key,
    required this.currentInterval,
    required this.onSelected,
  });

  @override
  State<IntervalSelectorWidget> createState() => _IntervalSelectorWidgetState();
}

class _IntervalSelectorWidgetState extends State<IntervalSelectorWidget> {
  late int _selected;

  static const _presets = [
    (label: '30 secondes', seconds: 30),
    (label: '1 minute', seconds: 60),
    (label: '5 minutes', seconds: 300),
    (label: '15 minutes', seconds: 900),
    (label: '30 minutes', seconds: 1800),
    (label: '1 heure', seconds: 3600),
    (label: '3 heures', seconds: 10800),
    (label: '6 heures', seconds: 21600),
    (label: '12 heures', seconds: 43200),
    (label: '24 heures', seconds: 86400),
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.currentInterval;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Intervalle de mise à jour',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.onSurface,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _presets.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppTheme.divider),
              itemBuilder: (context, i) {
                final preset = _presets[i];
                final isSelected = preset.seconds == _selected;
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  title: Text(
                    preset.label,
                    style: TextStyle(
                      color: isSelected ? AppTheme.primary : AppTheme.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  trailing: isSelected
                      ? Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check,
                              color: Colors.black, size: 16),
                        )
                      : null,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  onTap: () {
                    setState(() => _selected = preset.seconds);
                    widget.onSelected(preset.seconds);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Returns a human-readable label for a given number of seconds.
String intervalLabel(int seconds) {
  if (seconds < 60) return '$seconds secondes';
  if (seconds < 3600) return '${seconds ~/ 60} minutes';
  if (seconds < 86400) {
    final h = seconds ~/ 3600;
    return h == 1 ? 'Chaque heure' : 'Toutes les $h heures';
  }
  return 'Toutes les 24 heures';
}
