import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../core/layout/cashier_breakpoints.dart';
import '../core/theme/app_theme.dart';

class ImagePickerHelper {
  static final ImagePicker _picker = ImagePicker();

  /// Menampilkan pemilih sumber foto adaptif (Kamera atau Galeri), lalu
  /// mengambil, mengompresi, dan menyalin foto ke penyimpanan permanen aplikasi.
  static Future<String?> pickAndSaveImageWithSourcePicker(
    BuildContext context,
  ) async {
    final source = await showSourcePicker(context);
    if (source == null) return null;
    return pickAndSaveImage(source: source);
  }

  /// Menampilkan pilihan sumber foto (Kamera / Galeri) secara adaptif:
  /// Dialog di layar lebar (`>= 600dp`), BottomSheet di ponsel.
  static Future<ImageSource?> showSourcePicker(BuildContext context) {
    final isDialog = MediaQuery.sizeOf(context).width >= kTabletBreakpoint;

    Widget buildBody(BuildContext ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final surface = theme.brightness == Brightness.dark
          ? (isDialog ? scheme.surfaceContainer : scheme.surfaceContainerLow)
          : scheme.surfaceContainerLowest;

      return Material(
        color: surface,
        shape: RoundedRectangleBorder(
          side: isDialog
              ? BorderSide(color: scheme.outlineVariant)
              : BorderSide.none,
          borderRadius: isDialog
              ? BorderRadius.circular(AppRadius.lg)
              : const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isDialog) ...[
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pilih Sumber Foto',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ListTile(
                  key: const ValueKey('imageSourceCamera'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  title: const Text(
                    'Ambil Foto dengan Kamera',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Foto langsung produk atau profil',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                const SizedBox(height: AppSpacing.xs),
                ListTile(
                  key: const ValueKey('imageSourceGallery'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: scheme.secondaryContainer,
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Gunakan gambar yang sudah tersimpan',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isDialog) {
      return showDialog<ImageSource>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: buildBody(ctx),
          ),
        ),
      );
    }

    return showModalBottomSheet<ImageSource>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: buildBody,
    );
  }

  /// Mengambil foto dari galeri/kamera, mengkompresnya, lalu menyimpannya secara permanen.
  /// Mengembalikan path lokal yang aman untuk disimpan ke database.
  static Future<String?> pickAndSaveImage({ImageSource source = ImageSource.gallery}) async {
    try {
      // 1. Ambil foto dari sumber (otomatis dikompresi)
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 80,
      );

      if (pickedFile == null) return null;

      // 2. Dapatkan folder internal permanen milik aplikasi
      final Directory appDir = await getApplicationDocumentsDirectory();

      // 3. Buat nama file baru yang unik (misal: product_1722849200.jpg)
      final String fileName = 'product_${DateTime.now().millisecondsSinceEpoch}${p.extension(pickedFile.path)}';
      final String permanentPath = p.join(appDir.path, fileName);

      // 4. SALIN (COPY) file ke folder permanen
      final File savedImage = await File(pickedFile.path).copy(permanentPath);

      // 5. Kembalikan path permanen
      return savedImage.path;
    } catch (e) {
      // Jika terjadi error, kembalikan null
      debugPrint('Error picking image: $e');
      return null;
    }
  }
}
