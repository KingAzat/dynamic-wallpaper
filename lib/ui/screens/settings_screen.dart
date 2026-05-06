// ui/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/album_provider.dart';
import '../../services/wallpaper_service.dart';
import '../../ui/theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AlbumProvider>(builder: (context, provider, _) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Paramètres')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section(
              title: 'Fond d\'écran',
              children: [
                _SettingItem(
                  icon: Icons.battery_saver_outlined,
                  title: 'Optimisation de la batterie',
                  subtitle:
                      'Exclure l\'application pour un fonctionnement en arrière-plan ininterrompu',
                  onTap: () => WallpaperService.instance
                      .requestBatteryOptimizationExemption(),
                ),
                _SettingItem(
                  icon: Icons.info_outline,
                  title: 'Fonctionnement',
                  subtitle:
                      'Utilise Android WorkManager pour un planning économe en batterie',
                  onTap: () => _showHowItWorks(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'Données',
              children: [
                _SettingItem(
                  icon: Icons.delete_sweep_outlined,
                  title: 'Effacer toutes les données',
                  subtitle:
                      'Supprimer tous les albums et réinitialiser les paramètres',
                  onTap: () => _confirmClear(context, provider),
                  destructive: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: 'À propos',
              children: [
                const _SettingItem(
                  icon: Icons.info_outline,
                  title: 'Version',
                  subtitle: '1.0.0',
                ),
                const _SettingItem(
                  icon: Icons.code,
                  title: 'Technologies',
                  subtitle: 'Flutter · WorkManager · WallpaperManager',
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  void _showHowItWorks(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Comment ça marche',
            style: TextStyle(color: AppTheme.onSurface)),
        content: const Text(
          'WallScape utilise le WorkManager d\'Android pour planifier '
          'les changements périodiques de fond d\'écran. C\'est efficace '
          'pour la batterie car WorkManager respecte le mode Doze et '
          'regroupe le travail intelligemment.\n\n'
          'Un Worker Kotlin natif lit vos paramètres d\'album depuis le '
          'stockage et appelle WallpaperManager pour appliquer l\'image '
          'suivante — aucun service de premier plan n\'est requis sur '
          'Android 8+.\n\n'
          'Un récepteur BOOT_COMPLETED garantit que votre planning '
          'redémarre automatiquement après un redémarrage de l\'appareil.',
          style: TextStyle(color: AppTheme.onSurfaceVariant, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris',
                style: TextStyle(color: AppTheme.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear(
      BuildContext context, AlbumProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Effacer toutes les données ?',
            style: TextStyle(color: AppTheme.onSurface)),
        content: const Text(
          'Cela supprimera tous les albums et arrêtera le changeur de fond d\'écran.',
          style: TextStyle(color: AppTheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Effacer',
                style: TextStyle(color: Color(0xFFFF6B6B))),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await provider.deactivateAlbum();
      for (final album in List.from(provider.albums)) {
        await provider.deleteAlbum(album.id);
      }
    }
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: AppTheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariant,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: children
                .expand((w) => [
                      w,
                      if (w != children.last)
                        const Divider(
                            height: 1,
                            color: AppTheme.divider,
                            indent: 56,
                            endIndent: 16),
                    ])
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool destructive;

  const _SettingItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        icon,
        color:
            destructive ? const Color(0xFFFF6B6B) : AppTheme.onSurfaceVariant,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: destructive ? const Color(0xFFFF6B6B) : AppTheme.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right,
              color: AppTheme.onSurfaceVariant, size: 18)
          : null,
    );
  }
}
