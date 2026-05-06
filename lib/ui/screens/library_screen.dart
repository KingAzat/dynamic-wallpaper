// ui/screens/library_screen.dart
// Matches screen2.png (Library): search bar, stats chips, active wallpaper
// panoramic card, 2-column album grid with ... menus and toggles.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/album.dart';
import '../../providers/album_provider.dart';
import '../../ui/theme/app_theme.dart';
import 'album_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(
      builder: (context, provider, _) {
        if (provider.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        final active = provider.activeAlbum;
        final allAlbums = provider.albums.where((a) => !a.isActive).toList();
        final filtered = _query.isEmpty
            ? allAlbums
            : allAlbums
                .where(
                  (a) => a.name.toLowerCase().contains(_query.toLowerCase()),
                )
                .toList();

        return Scaffold(
          backgroundColor: AppTheme.background,
          body: CustomScrollView(
            slivers: [
              // ── Large title AppBar ─────────────────────────────────────────
              SliverAppBar(
                pinned: true,
                backgroundColor: AppTheme.background,
                automaticallyImplyLeading: false,
                title: const Text(
                  'Bibliothèque',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                centerTitle: false,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.filter_list),
                    color: AppTheme.onSurfaceVariant,
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert),
                    color: AppTheme.onSurfaceVariant,
                    onPressed: () {},
                  ),
                ],
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Search bar ─────────────────────────────────────────
                    Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(
                          color: AppTheme.onSurface,
                          fontSize: 14,
                        ),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(
                            Icons.search,
                            color: AppTheme.onSurfaceVariant,
                            size: 20,
                          ),
                          hintText: 'Rechercher des albums',
                          hintStyle: TextStyle(
                            color: AppTheme.onSurfaceVariant,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Stats chips ────────────────────────────────────────
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _StatChip(
                            icon: Icons.check_circle,
                            label: '${active != null ? 1 : 0} Actif',
                            selected: true,
                          ),
                          const SizedBox(width: 8),
                          _StatChip(
                            icon: Icons.photo_library_outlined,
                            label: '${provider.albums.length} Albums',
                          ),
                          const SizedBox(width: 8),
                          _StatChip(
                            icon: Icons.image_outlined,
                            label: '${provider.totalPhotos} Photos',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Active wallpaper ───────────────────────────────────
                    if (active != null) ...[
                      const _SectionLabel('FOND D\'ÉCRAN ACTIF'),
                      const SizedBox(height: 10),
                      _ActivePanoramicCard(album: active, provider: provider),
                      const SizedBox(height: 22),
                    ],

                    // ── All albums ─────────────────────────────────────────
                    const _SectionLabel('TOUS LES ALBUMS'),
                    const SizedBox(height: 12),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.82,
                      ),
                      itemCount: filtered.length + 1,
                      itemBuilder: (ctx, i) {
                        if (i == filtered.length) {
                          return _CreateAlbumTile(provider: provider);
                        }
                        return _AlbumCard(
                          album: filtered[i],
                          provider: provider,
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppTheme.primary,
            foregroundColor: const Color(0xFF001F26),
            onPressed: () => _createAlbum(context, provider),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _createAlbum(BuildContext context, AlbumProvider provider) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'New Album',
          style: TextStyle(color: AppTheme.onSurface),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AppTheme.onSurface),
          decoration: const InputDecoration(hintText: 'Nom de l\'album'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final album = await provider.createAlbum(name);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlbumDetailScreen(albumId: album.id),
                  ),
                );
              }
            },
            child: const Text(
              'Créer',
              style: TextStyle(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section label ──────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: AppTheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      );
}

// ── Stats chip ─────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  const _StatChip({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: selected
            ? AppTheme.primary.withOpacity(0.12)
            : AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              selected ? AppTheme.primary.withOpacity(0.5) : Colors.transparent,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: selected ? AppTheme.primary : AppTheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: selected ? AppTheme.primary : AppTheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Active panoramic card (like screen2.png) ────────────────────────────────

class _ActivePanoramicCard extends StatelessWidget {
  final Album album;
  final AlbumProvider provider;
  const _ActivePanoramicCard({required this.album, required this.provider});

  @override
  Widget build(BuildContext context) {
    final paths = album.imagePaths;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AlbumDetailScreen(albumId: album.id)),
      ),
      child: Container(
        height: 210,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.primary.withOpacity(0.4),
            width: 1.5,
          ),
          color: AppTheme.surfaceVariant,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Panoramic image layout
            ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: paths.length >= 3
                  ? Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Image.file(File(paths[0]), fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Column(
                            children: [
                              Expanded(
                                child: Image.file(
                                  File(paths[1]),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Expanded(
                                child: Image.file(
                                  File(paths[2]),
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : paths.isNotEmpty
                      ? Image.file(File(paths[0]), fit: BoxFit.cover)
                      : Container(
                          color: AppTheme.surface,
                          child: const Icon(
                            Icons.wallpaper,
                            size: 48,
                            color: AppTheme.onSurfaceVariant,
                          ),
                        ),
            ),
            // Gradient overlay
            ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC000000)],
                    stops: [0.45, 1.0],
                  ),
                ),
              ),
            ),
            // ACTIVE badge
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'ACTIF',
                  style: TextStyle(
                    color: Color(0xFF001F26),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            // Pencil edit button
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0x99000000),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit, color: Colors.white, size: 16),
              ),
            ),
            // Bottom info + toggle
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        album.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${paths.length} photos • ${album.shuffleEnabled ? 'Aléatoire' : 'Séquentiel'}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  Switch(
                    value: album.isActive,
                    onChanged: (_) => provider.deactivateAlbum(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Album card (2-col grid) ────────────────────────────────────────────────

class _AlbumCard extends StatelessWidget {
  final Album album;
  final AlbumProvider provider;
  const _AlbumCard({required this.album, required this.provider});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AlbumDetailScreen(albumId: album.id)),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: AppTheme.surfaceVariant,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Cover image
            if (album.imagePaths.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  File(album.imagePaths.first),
                  fit: BoxFit.cover,
                ),
              ),
            // Gradient
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xBB000000)],
                    stops: [0.45, 1.0],
                  ),
                ),
              ),
            ),
            // ··· menu
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => _showMenu(context),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0x88000000),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_horiz,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
            // Album info + toggle at bottom
            Positioned(
              left: 10,
              right: 4,
              bottom: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          album.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${album.imagePaths.length} photos',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Transform.scale(
                    scale: 0.75,
                    child: Switch(
                      value: album.isActive,
                      onChanged: (_) => provider.activateAlbum(album.id),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.wallpaper, color: AppTheme.primary),
              title: const Text(
                'Définir comme actif',
                style: TextStyle(color: AppTheme.onSurface),
              ),
              onTap: () {
                Navigator.pop(context);
                provider.activateAlbum(album.id);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.edit_outlined,
                color: AppTheme.onSurfaceVariant,
              ),
              title: const Text(
                'Modifier l\'album',
                style: TextStyle(color: AppTheme.onSurface),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlbumDetailScreen(albumId: album.id),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: Color(0xFFFF6B6B),
              ),
              title: const Text(
                'Supprimer',
                style: TextStyle(color: Color(0xFFFF6B6B)),
              ),
              onTap: () {
                Navigator.pop(context);
                provider.deleteAlbum(album.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateAlbumTile extends StatelessWidget {
  final AlbumProvider provider;
  const _CreateAlbumTile({required this.provider});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _create(context),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.primary.withOpacity(0.35),
            width: 1.5,
          ),
          color: AppTheme.primary.withOpacity(0.04),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: AppTheme.primary, size: 26),
            ),
            const SizedBox(height: 10),
            const Text(
              'Créer un Album',
              style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  void _create(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'New Album',
          style: TextStyle(color: AppTheme.onSurface),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AppTheme.onSurface),
          decoration: const InputDecoration(hintText: 'Nom de l\'album'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              final album = await provider.createAlbum(name);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlbumDetailScreen(albumId: album.id),
                  ),
                );
              }
            },
            child: const Text(
              'Créer',
              style: TextStyle(color: AppTheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}
