import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';

/// Opens a fullscreen zoomable photo preview dialog for local or network images.
void openReportPhotoPreview(
  BuildContext context,
  String path, {
  String? title,
}) {
  final isNetwork = path.startsWith('http://') || path.startsWith('https://');
  final file = isNetwork ? null : File(path);
  if (!isNetwork && (file == null || !file.existsSync())) return;

  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Center(
                  child: isNetwork
                      ? Image.network(
                          path,
                          fit: BoxFit.contain,
                          loadingBuilder: (_, child, progress) =>
                              progress == null
                              ? child
                              : const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                          errorBuilder: (_, __, ___) => const Icon(
                            AppIcons.gallery,
                            color: Colors.white54,
                            size: 48,
                          ),
                        )
                      : Image.file(file!, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  if (title != null && title.isNotEmpty)
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(AppIcons.close, size: 20),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Thumbnail widget for a local or remote photo that opens fullscreen preview on tap.
class ReportPhotoThumbnail extends StatelessWidget {
  const ReportPhotoThumbnail({
    super.key,
    required this.path,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.fallback,
    this.previewTitle,
  });

  final String path;
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final Widget fallback;
  final String? previewTitle;

  @override
  Widget build(BuildContext context) {
    Widget? imageWidget;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      imageWidget = ClipRRect(
        borderRadius: borderRadius,
        child: Image.network(
          path,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      );
    } else {
      final file = File(path);
      if (file.existsSync()) {
        imageWidget = ClipRRect(
          borderRadius: borderRadius,
          child: Image.file(
            file,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          ),
        );
      }
    }
    if (imageWidget == null) return fallback;
    return GestureDetector(
      onTap: () => openReportPhotoPreview(context, path, title: previewTitle),
      child: imageWidget,
    );
  }
}

/// Reusable multi-photo slot card with preview thumbnails, delete buttons, and "+ Tambah".
class ReportSlotPhotoCard extends StatelessWidget {
  const ReportSlotPhotoCard({
    super.key,
    required this.title,
    required this.photoPaths,
    this.isMandatory = true,
    this.isReadOnly = false,
    this.onAddTap,
    this.onRemoveAt,
  });

  final String title;
  final List<String> photoPaths;
  final bool isMandatory;
  final bool isReadOnly;
  final VoidCallback? onAddTap;
  final ValueChanged<int>? onRemoveAt;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
              ),
              if (isMandatory) ...[
                const SizedBox(width: 4),
                const Text(
                  '*',
                  style: TextStyle(
                    color: AppColors.statusError,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (int i = 0; i < photoPaths.length; i++)
                SizedBox(
                  width: 82,
                  height: 82,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.statusSuccess.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: ReportPhotoThumbnail(
                            path: photoPaths[i],
                            width: 82,
                            height: 82,
                            borderRadius: BorderRadius.circular(11),
                            previewTitle: title,
                            fallback: const Center(
                              child: Icon(
                                AppIcons.success,
                                color: AppColors.statusSuccess,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (!isReadOnly && onRemoveAt != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Tooltip(
                            message: 'Hapus foto',
                            child: InkWell(
                              onTap: () => onRemoveAt!(i),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.statusError,
                                ),
                                child: const Icon(
                                  AppIcons.close,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (!isReadOnly && onAddTap != null)
                InkWell(
                  onTap: onAddTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 24,
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Tambah',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (isReadOnly && photoPaths.isEmpty)
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        AppIcons.gallery,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Kosong',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
