// ui/screens/home_screen.dart
// Landing screen showing the active wallpaper status + quick stats.
// Nav: Home (selected) | Albums | Schedule | Settings

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/album.dart';
import '../../providers/album_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../ui/theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(
      builder: (context, provider, _) {
        final active = provider.activeAlbum;
        final paused = provider.settings.automationPaused;

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 60,
                backgroundColor: AppTheme.background,
                title: Text(
                  'WallScape',
                  style: Theme.of(context).appBarTheme.titleTextStyle,
                ),
                centerTitle: false,
                actions: [
                  // Global automation toggle
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: AppTheme.glassDecoration(opacity: 0.05),
                      child: Row(
                        children: [
                          Text(
                            paused ? 'En pause' : 'Actif',
                            style: TextStyle(
                              color: paused
                                  ? AppTheme.onSurfaceVariant
                                  : AppTheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Switch(
                            value: !paused,
                            activeColor: AppTheme.primary,
                            onChanged: (v) => provider.setAutomationPaused(!v),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Active wallpaper ─────────────────────────────────────
                    const _SectionTitle('EXPÉRIENCE ACTUELLE'),
                    const SizedBox(height: 16),
                    if (active != null)
                      _ActiveWallpaperHero(album: active, provider: provider)
                    else
                      _EmptyActiveCard(provider: provider),
                    const SizedBox(height: 32),

                    // ── Quick stats ──────────────────────────────────────────
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          _StatCard(
                            icon: Icons.photo_library_rounded,
                            label: 'Albums',
                            value: '${provider.albums.length}',
                            color: AppTheme.primary,
                          ),
                          const SizedBox(width: 12),
                          _StatCard(
                            icon: Icons.image_rounded,
                            label: 'Photos',
                            value: '${provider.totalPhotos}',
                            color: AppTheme.secondary,
                          ),
                          const SizedBox(width: 12),
                          _StatCard(
                            icon: Icons.calendar_today_rounded,
                            label: 'Règles actives',
                            value: '${provider.enabledRulesCount}',
                            color: AppTheme.accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // ── Quick actions ────────────────────────────────────────
                    const _SectionTitle('EXPLORER'),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.collections_rounded,
                            label: 'Ma Bibliothèque',
                            subtitle: 'Gérer vos albums',
                            onTap: () => _goToTab(context, 1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.auto_awesome_rounded,
                            label: 'Automatisations',
                            subtitle: 'Plannings intelligents',
                            onTap: () => _goToTab(context, 2),
                          ),
                        ),
                      ],
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _goToTab(BuildContext context, int index) {
    context.read<NavigationProvider>().setTab(index);
  }
}

// ── Widgets ────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          color: AppTheme.onSurfaceVariant.withOpacity(0.7),
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.0,
        ),
      );
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110, // Fixed width for horizontal scroll items
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassDecoration(opacity: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              color: AppTheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ActiveWallpaperHero extends StatelessWidget {
  final Album album;
  final AlbumProvider provider;
  const _ActiveWallpaperHero({required this.album, required this.provider});

  @override
  Widget build(BuildContext context) {
    final imagePaths = album.imagePaths;
    return Container(
      height: 240,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: imagePaths.isNotEmpty
                ? Image.file(
                    File(imagePaths[0]),
                    fit: BoxFit.cover,
                  )
                : Container(color: AppTheme.surface),
          ),
          // Gradient Overlay
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black26,
                    Colors.black87,
                  ],
                ),
              ),
            ),
          ),
          // Content
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: AppTheme.glassDecoration(opacity: 0.2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle,
                              color: AppTheme.primary, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            'ACTUEL',
                            style: TextStyle(
                              color: AppTheme.onSurface,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.read<NavigationProvider>().setTab(1),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: AppTheme.glassDecoration(opacity: 0.2),
                        child: const Icon(Icons.edit_note_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  album.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${imagePaths.length} fonds d\'écran',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.circle,
                          size: 4, color: Colors.white.withOpacity(0.3)),
                    ),
                    Text(
                      album.shuffleEnabled ? 'Mode Aléatoire' : 'Séquentiel',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(
                    value: 0.4, // Placeholder for interval progress
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyActiveCard extends StatelessWidget {
  final AlbumProvider provider;
  const _EmptyActiveCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      decoration: AppTheme.glassDecoration(opacity: 0.05),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.wallpaper_rounded,
                color: AppTheme.primary, size: 32),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune Expérience Active',
            style: TextStyle(
              color: AppTheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choisissez un album pour commencer la magie',
            style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.glassDecoration(opacity: 0.05),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppTheme.secondary, size: 28),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppTheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
