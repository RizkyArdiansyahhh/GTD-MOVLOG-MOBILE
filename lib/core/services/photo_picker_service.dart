import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';

/// User-facing exception thrown when picking a photo fails (e.g. permission denied
/// or camera unavailable on an emulator/simulator).
class PhotoPickerException implements Exception {
  const PhotoPickerException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Shared cross-platform photo picker wrapper for iOS and Android.
///
/// Prevents concurrent picker invocations, handles permission/unavailable
/// errors cleanly, and supports Android lifecycle recovery via [retrieveLostData].
class PhotoPickerService {
  PhotoPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  bool _isPicking = false;

  bool get isPicking => _isPicking;

  Future<XFile?> pickPhoto({
    required ImageSource source,
    int imageQuality = 80,
    double maxWidth = 1600,
    double maxHeight = 1600,
  }) async {
    if (_isPicking) return null;
    _isPicking = true;
    try {
      return await _picker.pickImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
    } on PlatformException catch (e) {
      throw PhotoPickerException(_mapPlatformError(e, source));
    } catch (e) {
      throw PhotoPickerException(_mapGenericError(e, source));
    } finally {
      _isPicking = false;
    }
  }

  /// Picks multiple images from the device gallery at once.
  Future<List<XFile>> pickMultiImages({
    int imageQuality = 80,
    double maxWidth = 1600,
    double maxHeight = 1600,
  }) async {
    if (_isPicking) return const [];
    _isPicking = true;
    try {
      return await _picker.pickMultiImage(
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      );
    } on PlatformException catch (e) {
      throw PhotoPickerException(_mapPlatformError(e, ImageSource.gallery));
    } catch (e) {
      throw PhotoPickerException(_mapGenericError(e, ImageSource.gallery));
    } finally {
      _isPicking = false;
    }
  }

  /// Recovers a photo captured before Android killed the MainActivity.
  Future<XFile?> recoverLostPhoto() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return null;
      if (response.file != null) {
        return response.file;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _mapPlatformError(PlatformException e, ImageSource source) {
    final code = e.code.toLowerCase();
    if (code.contains('camera_access_denied') ||
        code.contains('photo_access_denied') ||
        code.contains('permission')) {
      return 'Izin akses ${source == ImageSource.camera ? 'kamera' : 'galeri'} ditolak. Aktifkan izin di Pengaturan perangkat.';
    }
    if (source == ImageSource.camera &&
        (code.contains('camera') ||
            code.contains('no_available_camera') ||
            code.contains('unavailable'))) {
      return 'Kamera tidak tersedia pada perangkat atau simulator ini. Silakan pilih foto dari Galeri.';
    }
    return 'Gagal memilih foto: ${e.message ?? e.code}';
  }

  String _mapGenericError(Object e, ImageSource source) {
    final lower = e.toString().toLowerCase();
    if (source == ImageSource.camera &&
        (lower.contains('camera') || lower.contains('simulator'))) {
      return 'Kamera tidak tersedia pada perangkat atau simulator ini. Silakan pilih foto dari Galeri.';
    }
    return 'Gagal mengambil foto: $e';
  }
}

/// Shared bottom sheet to choose between Camera and Gallery.
Future<ImageSource?> showPhotoSourcePicker(BuildContext context) {
  return showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pilih Sumber Foto',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ambil foto baru atau pilih dari galeri perangkat.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _PhotoSourceOptionCard(
              hugeIcon: HugeIcons.strokeRoundedCamera01,
              title: 'Kamera',
              subtitle: 'Ambil foto langsung menggunakan kamera',
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            const SizedBox(height: 10),
            _PhotoSourceOptionCard(
              hugeIcon: HugeIcons.strokeRoundedImage01,
              title: 'Galeri',
              subtitle: 'Pilih foto yang tersimpan di perangkat',
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PhotoSourceOptionCard extends StatelessWidget {
  const _PhotoSourceOptionCard({
    required this.hugeIcon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final List<List<dynamic>> hugeIcon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              HugeIcon(
                icon: hugeIcon,
                size: 22,
                strokeWidth: 1.9,
                color: AppColors.primary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
