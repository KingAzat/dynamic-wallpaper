// ui/widgets/image_thumbnail_widget.dart
// Displays a local image file as a rounded thumbnail with optional selection overlay.

import 'dart:io';
import 'package:flutter/material.dart';
import '../../ui/theme/app_theme.dart';

class ImageThumbnail extends StatelessWidget {
  final String path;
  final bool selected;
  final bool showRemove;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const ImageThumbnail({
    super.key,
    required this.path,
    this.selected = false,
    this.showRemove = false,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? AppTheme.primary : Colors.transparent,
            width: 3,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.2),
                    blurRadius: 12,
                    spreadRadius: 2,
                  )
                ]
              : [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Image
              Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppTheme.surface,
                  child: const Icon(Icons.broken_image_outlined,
                      color: AppTheme.onSurfaceVariant),
                ),
              ),
              // Selection Checkmark Overlay
              if (selected)
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: Icon(Icons.check_circle_rounded,
                        color: AppTheme.primary, size: 36),
                  ),
                ),
              // Remove button
              if (showRemove)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: onRemove,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black87,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddPhotoTile extends StatelessWidget {
  final VoidCallback onTap;

  const AddPhotoTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
              child: const Icon(Icons.add_photo_alternate_rounded,
                  color: AppTheme.primary, size: 28),
            ),
            const SizedBox(height: 12),
            const Text(
              'Ajouter une photo',
              style: TextStyle(
                color: AppTheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
