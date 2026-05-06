// ui/screens/scheduler_screen.dart
// Matches screen1.png (Scheduler):
//   - "Automation Active" toggle card + subtitle
//   - 6-day horizontal selector (MON highlighted)
//   - Timeline with "3 Active Rules" badge
//   - Multiple rule cards with time, cover, name, repeat, ends-at
//   - "Active Now" line at current time
//   - "Add slot" row + cyan FAB

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/schedule_rule.dart';
import '../../providers/album_provider.dart';
import '../../ui/theme/app_theme.dart';

class SchedulerScreen extends StatefulWidget {
  const SchedulerScreen({super.key});
  @override
  State<SchedulerScreen> createState() => _SchedulerScreenState();
}

class _SchedulerScreenState extends State<SchedulerScreen> {
  DateTime _selectedDay = DateTime.now();

  List<DateTime> get _weekDays {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(6, (i) => monday.add(Duration(days: i)));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(
      builder: (context, provider, _) {
        final automationActive = !provider.settings.automationPaused;
        final rules = provider.scheduleRules;
        final enabledCount = rules.where((r) => r.enabled).length;

        return Scaffold(
          backgroundColor: AppTheme.background,
          appBar: AppBar(
            backgroundColor: AppTheme.background,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 20),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: const Text(
              'Planning',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add, color: AppTheme.primary, size: 26),
                onPressed: () => _showAddRuleSheet(context, provider),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            children: [
              // ── Automation Active card ──────────────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Automatisation active',
                            style: TextStyle(
                              color: AppTheme.onSurface,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            automationActive
                                ? 'Pause pour réglage manuel'
                                : 'En pause — appuyez pour reprendre',
                            style: const TextStyle(
                              color: AppTheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: automationActive,
                      onChanged: (v) => provider.setAutomationPaused(!v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Week day selector ───────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _weekDays.map((day) {
                  final isSelected = _isSameDay(day, _selectedDay);
                  final isToday = _isSameDay(day, DateTime.now());
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDay = day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 48,
                      height: 64,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primary
                            : AppTheme.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _dayAbbr(day),
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF001F26)
                                  : AppTheme.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF001F26)
                                  : isToday
                                      ? AppTheme.primary
                                      : AppTheme.onSurface,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // ── Timeline header ─────────────────────────────────────────
              Row(
                children: [
                  const Text(
                    'Timeline',
                    style: TextStyle(
                      color: AppTheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.primary.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      '$enabledCount Règle${enabledCount != 1 ? 's' : ''} active${enabledCount != 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Timeline entries ────────────────────────────────────────
              if (rules.isEmpty)
                _EmptyTimeline(
                  onAdd: () => _showAddRuleSheet(context, provider),
                )
              else
                ...rules.map(
                  (rule) => _TimelineEntry(
                    rule: rule,
                    isLast: rule == rules.last,
                    onDelete: () => provider.deleteScheduleRule(rule.id),
                    onToggle: () => provider.toggleScheduleRule(rule.id),
                  ),
                ),

              const SizedBox(height: 12),

              // ── Add slot row ─────────────────────────────────────────────
              GestureDetector(
                onTap: () => _showAddRuleSheet(context, provider),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.divider, width: 1.5),
                        color: AppTheme.surfaceVariant,
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 16,
                        color: AppTheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Divider(color: AppTheme.divider)),
                    const SizedBox(width: 8),
                    const Text(
                      'Ajouter',
                      style: TextStyle(
                        color: AppTheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppTheme.primary,
            foregroundColor: const Color(0xFF001F26),
            onPressed: () => _showAddRuleSheet(context, provider),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  // ── Add rule sheet ─────────────────────────────────────────────────────

  void _showAddRuleSheet(BuildContext context, AlbumProvider provider) {
    if (provider.albums.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Créez d\'abord un album')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _AddRuleSheet(provider: provider),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dayAbbr(DateTime d) {
    const n = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];
    return n[d.weekday - 1];
  }
}

// ── Timeline entry widget ────────────────────────────────────────────────────

class _TimelineEntry extends StatelessWidget {
  final ScheduleRule rule;
  final bool isLast;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const _TimelineEntry({
    required this.rule,
    required this.isLast,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = rule.isActiveNow && rule.enabled;
    final now = DateTime.now();
    final nowLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} ${now.hour < 12 ? 'AM' : 'PM'}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time column
          SizedBox(
            width: 58,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                rule.startLabel,
                style: TextStyle(
                  color:
                      isActive ? AppTheme.primary : AppTheme.onSurfaceVariant,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
                ),
              ),
            ),
          ),
          // Vertical line + dot
          Column(
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.primary : const Color(0xFF3D4451),
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: isActive
                        ? AppTheme.primary.withOpacity(0.35)
                        : AppTheme.divider,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Card
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // "Active Now" current time indicator
                if (isActive) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Text(
                          nowLabel,
                          style: const TextStyle(
                            color: AppTheme.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            margin: const EdgeInsets.only(left: 4),
                            color: AppTheme.primary.withOpacity(0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Rule card
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                    border: isActive
                        ? Border.all(
                            color: AppTheme.primary.withOpacity(0.6),
                            width: 1.5,
                          )
                        : null,
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cover thumbnail
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: rule.coverImagePath != null
                                    ? Image.file(
                                        File(rule.coverImagePath!),
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            Container(color: AppTheme.surface),
                                      )
                                    : Container(
                                        color: AppTheme.surface,
                                        child: const Icon(
                                          Icons.image_outlined,
                                          color: AppTheme.onSurfaceVariant,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rule.name,
                                    style: TextStyle(
                                      color: isActive
                                          ? AppTheme.primary
                                          : AppTheme.onSurface,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${rule.albumName} • ${rule.enabled ? 'activée' : 'désactivée'}',
                                    style: const TextStyle(
                                      color: AppTheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  // Active Now badge
                                  if (isActive) ...[
                                    const SizedBox(height: 6),
                                    const Divider(
                                      color: AppTheme.divider,
                                      height: 8,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: const [
                                        Icon(
                                          Icons.play_arrow,
                                          color: AppTheme.primary,
                                          size: 14,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Actif maintenant',
                                          style: TextStyle(
                                            color: AppTheme.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // Three-dot menu
                            GestureDetector(
                              onTap: () => _showRuleMenu(context),
                              child: const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.more_horiz,
                                  color: AppTheme.onSurfaceVariant,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Footer: repeat badge + ends-at
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.repeat,
                                    size: 12,
                                    color: AppTheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    rule.repeatLabel,
                                    style: const TextStyle(
                                      color: AppTheme.onSurfaceVariant,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Se termine à ${rule.endLabel}',
                                style: const TextStyle(
                                  color: AppTheme.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRuleMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                rule.enabled ? Icons.pause_outlined : Icons.play_arrow_outlined,
                color: AppTheme.primary,
              ),
              title: Text(
                rule.enabled ? 'Désactiver la règle' : 'Activer la règle',
                style: const TextStyle(color: AppTheme.onSurface),
              ),
              onTap: () {
                Navigator.pop(context);
                onToggle();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Color(0xFFFF6B6B),
              ),
              title: const Text(
                'Supprimer la règle',
                style: TextStyle(color: Color(0xFFFF6B6B)),
              ),
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyTimeline({required this.onAdd});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 52,
              color: AppTheme.onSurfaceVariant.withOpacity(0.4),
            ),
            const SizedBox(height: 14),
            const Text(
              'Aucune règle de planning',
              style: TextStyle(
                color: AppTheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Appuyez sur + pour ajouter une règle',
              style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, color: AppTheme.primary),
              label: const Text(
                'Ajouter une règle',
                style: TextStyle(color: AppTheme.primary),
              ),
            ),
          ],
        ),
      );
}

class _AddRuleSheet extends StatefulWidget {
  final AlbumProvider provider;
  const _AddRuleSheet({required this.provider});

  @override
  State<_AddRuleSheet> createState() => _AddRuleSheetState();
}

class _AddRuleSheetState extends State<_AddRuleSheet> {
  late TextEditingController _nameCtrl;
  late String _selectedAlbumId;
  late int _startH, _startM, _endH, _endM;
  late RepeatType _repeat;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: 'Nouvelle règle');
    _selectedAlbumId = widget.provider.albums.first.id;
    _startH = 8;
    _startM = 0;
    _endH = 18;
    _endM = 0;
    _repeat = RepeatType.daily;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Nouvelle règle de planning',
            style: TextStyle(
              color: AppTheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Nom de la règle',
              labelStyle: TextStyle(color: AppTheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _selectedAlbumId,
            dropdownColor: AppTheme.surface,
            style: const TextStyle(color: AppTheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Album',
              labelStyle: TextStyle(color: AppTheme.onSurfaceVariant),
            ),
            items: widget.provider.albums
                .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                .toList(),
            onChanged: (v) => setState(() => _selectedAlbumId = v!),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TimePickerButton(
                  label: 'Début',
                  hour: _startH,
                  minute: _startM,
                  onPick: (h, m) => setState(() {
                    _startH = h;
                    _startM = m;
                  }),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.arrow_forward,
                  color: AppTheme.onSurfaceVariant,
                  size: 18,
                ),
              ),
              Expanded(
                child: _TimePickerButton(
                  label: 'Fin',
                  hour: _endH,
                  minute: _endM,
                  onPick: (h, m) => setState(() {
                    _endH = h;
                    _endM = m;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: RepeatType.values.map((r) {
              final isSel = r == _repeat;
              final labels = {
                'daily': 'Quotidien',
                'weekdays': 'Semaine',
                'weekends': 'Week-end',
                'custom': 'Personnalisé',
              };
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _repeat = r),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel
                          ? AppTheme.primary.withOpacity(0.15)
                          : AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSel ? AppTheme.primary : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      labels[r.name] ?? r.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSel
                            ? AppTheme.primary
                            : AppTheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: isSel ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                final name = _nameCtrl.text.trim();
                await widget.provider.addScheduleRule(
                  name: name.isNotEmpty ? name : 'Rule',
                  albumId: _selectedAlbumId,
                  startHour: _startH,
                  startMinute: _startM,
                  endHour: _endH,
                  endMinute: _endM,
                  repeat: _repeat,
                );
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Add Rule'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePickerButton extends StatelessWidget {
  final String label;
  final int hour;
  final int minute;
  final void Function(int h, int m) onPick;

  const _TimePickerButton({
    required this.label,
    required this.hour,
    required this.minute,
    required this.onPick,
  });

  String get _display {
    final ampm = hour < 12 ? 'AM' : 'PM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${h.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: hour, minute: minute),
          builder: (ctx, child) => Theme(
            data: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(primary: AppTheme.primary),
            ),
            child: child!,
          ),
        );
        if (picked != null) onPick(picked.hour, picked.minute);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _display,
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
