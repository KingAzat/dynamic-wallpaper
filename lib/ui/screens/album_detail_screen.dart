// ui/screens/album_detail_screen.dart
// Matches screen.png (Album Detail):
//   - Large "Activate This Album" cyan pill
//   - "Change Interval" tile (full width card)
//   - Shuffle + Dim side-by-side toggle tiles
//   - "Photos (24)" header with grid/detail view icons
//   - 3-column rounded photo grid with "Add Photo" tile first
//   - Bottom nav: Images | Interval | Settings | Profile

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:provider/provider.dart';

import '../../models/album.dart';
import '../../providers/album_provider.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/image_thumbnail_widget.dart';
import '../../ui/widgets/interval_selector_widget.dart';

class AlbumDetailScreen extends StatefulWidget {
  final String albumId;
  const AlbumDetailScreen({super.key, required this.albumId});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  bool _editMode = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(builder: (context, provider, _) {
      final album = _findAlbum(provider);
      if (album == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Album')),
          body: const Center(child: Text('Album non trouvé')),
        );
      }

      return Scaffold(
        backgroundColor: AppTheme.background,
        body: _buildBody(context, provider, album),
      );
    });
  }

  Widget _buildBody(BuildContext context, AlbumProvider provider, Album album) {
    return CustomScrollView(
      slivers: [
        // ── AppBar ────────────────────────────────────────────────────────
        SliverAppBar(
          pinned: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, size: 24),
            onPressed: () => Navigator.pop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(album.name,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(
                'Mis à jour ${_timeAgo(album.updatedAt)}',
                style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => setState(() => _editMode = !_editMode),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: AppTheme.glassDecoration(opacity: 0.1),
                child: Text(
                  _editMode ? 'OK' : 'SÉLECTIONNER',
                  style: const TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w900),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined, size: 22),
              color: AppTheme.onSurfaceVariant,
              onPressed: () => _showAlbumSettings(context, provider, album),
            ),
          ],
        ),

        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // ── Activate button — big cyan pill with checkmark ─────────
              const _SectionTitle('CONTRÔLE'),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => album.isActive
                    ? provider.deactivateAlbum()
                    : provider.activateAlbum(album.id),
                child: Container(
                  width: double.infinity,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: album.isActive ? AppTheme.primaryGradient : null,
                    color: album.isActive ? null : AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: album.isActive
                        ? [
                            BoxShadow(
                              color: AppTheme.primary.withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            )
                          ]
                        : null,
                    border: album.isActive
                        ? null
                        : Border.all(color: AppTheme.divider),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        album.isActive
                            ? Icons.check_circle
                            : Icons.power_settings_new_rounded,
                        color: album.isActive ? Colors.black : AppTheme.primary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        album.isActive ? 'ACTIF' : 'ACTIVER L\'EXPÉRIENCE',
                        style: TextStyle(
                            color: album.isActive ? Colors.black : Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── Change interval — full-width dark card ─────────────────
              const _SectionTitle('PRÉFÉRENCES'),
              const SizedBox(height: 12),
              _IntervalTile(album: album, provider: provider),
              const SizedBox(height: 12),

              // ── Shuffle + Dim toggles side by side ─────────────────────
              Row(
                children: [
                  Expanded(
                    child: _ToggleTile(
                      icon: Icons.shuffle_rounded,
                      label: 'Aléatoire',
                      value: album.shuffleEnabled,
                      onChanged: (v) =>
                          provider.updateAlbumSettings(album.id, shuffle: v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ToggleTile(
                      icon: Icons.bedtime_rounded,
                      label: 'Sombre',
                      value: album.dimEnabled,
                      onChanged: (v) =>
                          provider.updateAlbumSettings(album.id, dim: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Photos header ──────────────────────────────────────────
              Row(
                children: [
                  Text(
                    'Photos (${album.imagePaths.length})',
                    style: const TextStyle(
                      color: AppTheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.grid_view_rounded),
                    color: AppTheme.onSurfaceVariant,
                    iconSize: 22,
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.apps),
                    color: AppTheme.primary,
                    iconSize: 22,
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ── Photo grid ─────────────────────────────────────────────
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.0,
                ),
                itemCount: album.imagePaths.length + 1,
                itemBuilder: (ctx, i) {
                  if (i == 0) {
                    return AddPhotoTile(
                        onTap: () => _pickImages(context, provider, album));
                  }
                  final path = album.imagePaths[i - 1];
                  return ImageThumbnail(
                    path: path,
                    showRemove: _editMode,
                    onRemove: () =>
                        provider.removeImageFromAlbum(album.id, path),
                    onTap:
                        _editMode ? null : () => _previewImage(context, path),
                  );
                },
              ),
            ]),
          ),
        ),
      ],
    );
  }

  // ── Photo picker using photo_manager ──────────────────────────────────────

  Future<void> _pickImages(
      BuildContext context, AlbumProvider provider, Album album) async {
    // Request permission with more detail
    final PermissionState state = await PhotoManager.requestPermissionExtend();
    debugPrint('[AlbumDetailScreen] Permission state: $state');

    if (!state.isAuth && state != PermissionState.limited) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Permission d\'accès aux photos requise (Statut: ${state.name})'),
            action: SnackBarAction(
                label: 'Paramètres', onPressed: PhotoManager.openSetting),
          ),
        );
      }
      return;
    }

    final List<AssetPathEntity> albumList = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      filterOption: FilterOptionGroup(
        imageOption: const FilterOption(
          sizeConstraint: SizeConstraint(ignoreSize: true),
        ),
      ),
    );
    debugPrint('[AlbumDetailScreen] Found ${albumList.length} photo albums');

    if (albumList.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucune photo trouvée sur l\'appareil')),
        );
      }
      return;
    }

    // Use the "All" album (index 0 is typically "Recent" or "All Photos")
    AssetPathEntity? allPhotosAlbum;
    try {
      allPhotosAlbum = albumList.firstWhere((path) => path.isAll);
    } catch (_) {
      allPhotosAlbum = albumList.first;
    }

    final int total = await allPhotosAlbum.assetCountAsync;
    debugPrint(
        '[AlbumDetailScreen] Using album: ${allPhotosAlbum.name} (Total: $total)');

    final List<AssetEntity> entities = await allPhotosAlbum.getAssetListRange(
        start: 0, end: total.clamp(0, 1000));

    if (context.mounted) {
      _showAssetPickerSheet(context, provider, album, entities);
    }
  }

  void _showAssetPickerSheet(
    BuildContext context,
    AlbumProvider provider,
    Album album,
    List<AssetEntity> entities,
  ) {
    final selected = <AssetEntity>{};
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setS) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          maxChildSize: 0.95,
          builder: (_, scrollCtrl) => Column(
            children: [
              // Handle + header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Sélectionner des Photos',
                            style: TextStyle(
                                color: AppTheme.onSurface,
                                fontSize: 18,
                                fontWeight: FontWeight.w600)),
                        const Spacer(),
                        if (selected.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              final paths = <String>[];
                              // Show generic loading if possible, or just proceed
                              for (final asset in selected) {
                                File? file = await asset.file;
                                file ??= await asset.originFile;
                                if (file != null) {
                                  paths.add(file.path);
                                }
                              }
                              if (paths.isNotEmpty) {
                                await provider.addImagesToAlbum(
                                    album.id, paths);
                              } else {
                                if (ctx2.mounted) {
                                  ScaffoldMessenger.of(ctx2).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Impossible de charger les images sélectionnées')),
                                  );
                                }
                              }
                              if (ctx2.mounted) Navigator.pop(ctx2);
                            },
                            child: Text(
                              'Ajouter (${selected.length})',
                              style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600),
                            ),
                          )
                        else
                          TextButton(
                            onPressed: () => Navigator.pop(ctx2),
                            child: const Text('Annuler',
                                style: TextStyle(
                                    color: AppTheme.onSurfaceVariant)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Grid of device photos
              Expanded(
                child: GridView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: entities.length,
                  itemBuilder: (_, i) {
                    final asset = entities[i];
                    final isSel = selected.contains(asset);
                    return GestureDetector(
                      onTap: () => setS(() {
                        isSel ? selected.remove(asset) : selected.add(asset);
                      }),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AssetEntityImage(
                            asset,
                            isOriginal: false,
                            fit: BoxFit.cover,
                            thumbnailFormat: ThumbnailFormat.jpeg,
                            errorBuilder: (_, __, ___) =>
                                Container(color: AppTheme.surfaceVariant),
                          ),
                          if (isSel) ...[
                            Container(
                                color: AppTheme.primary.withOpacity(0.35)),
                            const Center(
                              child: Icon(Icons.check_circle,
                                  color: AppTheme.primary, size: 28),
                            ),
                          ],
                          // Selection counter badge
                          if (isSel)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: AppTheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    '${selected.toList().indexOf(asset) + 1}',
                                    style: const TextStyle(
                                        color: Color(0xFF001F26),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAlbumSettings(
      BuildContext context, AlbumProvider provider, Album album) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AlbumSettingsSheet(album: album, provider: provider),
    );
  }

  void _previewImage(BuildContext context, String path) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _ImagePreviewScreen(path: path)),
    );
  }

  Album? _findAlbum(AlbumProvider provider) {
    try {
      return provider.albums.firstWhere((a) => a.id == widget.albumId);
    } catch (_) {
      return null;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}

// ── Supporting widgets ─────────────────────────────────────────────────────

/// Full-width "Change Interval" card tile
class _IntervalTile extends StatelessWidget {
  final Album album;
  final AlbumProvider provider;
  const _IntervalTile({required this.album, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.glassDecoration(opacity: 0.04),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.timer_rounded,
              color: AppTheme.secondary, size: 22),
        ),
        title: const Text(
          'Intervalle de mise à jour',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          _formatInterval(album.intervalSeconds),
          style: const TextStyle(
              fontSize: 12,
              color: AppTheme.onSurfaceVariant,
              fontWeight: FontWeight.w500),
        ),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: AppTheme.onSurfaceVariant),
        onTap: () => _showIntervalSelector(context, provider, album),
      ),
    );
  }

  String _formatInterval(int seconds) {
    if (seconds < 60) return '$seconds secondes';
    if (seconds < 3600) return '${seconds ~/ 60} minutes';
    return '${seconds ~/ 3600} heures';
  }

  void _showIntervalSelector(
      BuildContext context, AlbumProvider provider, Album album) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => IntervalSelectorWidget(
        currentInterval: album.intervalSeconds,
        onSelected: (seconds) {
          provider.updateAlbumSettings(album.id, intervalSeconds: seconds);
          Navigator.pop(context);
        },
      ),
    );
  }
}

/// Shuffle / Dim toggle pill card
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(
          color: AppTheme.onSurfaceVariant.withOpacity(0.7),
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      );
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: AppTheme.glassDecoration(opacity: 0.04),
      child: Row(
        children: [
          Icon(icon,
              color: value ? AppTheme.primary : AppTheme.onSurfaceVariant,
              size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Transform.scale(
            scale: 0.7,
            child: Switch(
              value: value,
              activeColor: AppTheme.primary,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Album settings bottom sheet (target: home/lock/both + rename)
class _AlbumSettingsSheet extends StatelessWidget {
  final Album album;
  final AlbumProvider provider;
  const _AlbumSettingsSheet({required this.album, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 16,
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
          const Text('Appliquer le fond d\'écran à',
              style: TextStyle(
                  color: AppTheme.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Row(
            children: WallpaperTarget.values.map((t) {
              final selected = album.target == t;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    provider.updateAlbumSettings(album.id, target: t);
                    Navigator.pop(context);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primary.withOpacity(0.15)
                          : AppTheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppTheme.primary : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          t == WallpaperTarget.home
                              ? Icons.home_outlined
                              : t == WallpaperTarget.lock
                                  ? Icons.lock_outline
                                  : Icons.smartphone,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t == WallpaperTarget.home
                              ? 'Accueil'
                              : t == WallpaperTarget.lock
                                  ? 'Verrouillage'
                                  : 'Les deux',
                          style: TextStyle(
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ImagePreviewScreen extends StatelessWidget {
  final String path;
  const _ImagePreviewScreen({required this.path});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          child: Image.file(
            File(path),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, color: Colors.white54, size: 64),
          ),
        ),
      ),
    );
  }
}
