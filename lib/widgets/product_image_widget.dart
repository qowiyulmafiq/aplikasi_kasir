import 'dart:io';
import 'package:flutter/material.dart';

class ProductImageWidget extends StatelessWidget {
  final String? imagePath;
  final String namaBarang;
  final String? kategori;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  const ProductImageWidget({
    super.key,
    required this.imagePath,
    required this.namaBarang,
    this.kategori,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 0.0,
  });

  /// Palet tonal muted yang serasi dengan Deep Navy brand (#12263A) dan
  /// memenuhi kontras WCAG AA untuk mode terang maupun gelap.
  static const List<(Color bg, Color fg)> _lightPalette = [
    (Color(0xFFDCE8F2), Color(0xFF163854)), // Slate Blue
    (Color(0xFFD7EFE4), Color(0xFF0E4D31)), // Sage Emerald
    (Color(0xFFF4E7D1), Color(0xFF66410B)), // Warm Sand
    (Color(0xFFD6ECEE), Color(0xFF0E4752)), // Dusty Teal
    (Color(0xFFF2DFD9), Color(0xFF6B2D1E)), // Muted Terracotta
    (Color(0xFFE3E0F2), Color(0xFF342B63)), // Cool Indigo
  ];

  static const List<(Color bg, Color fg)> _darkPalette = [
    (Color(0xFF1A3147), Color(0xFFB8DAFA)), // Slate Blue
    (Color(0xFF123A2B), Color(0xFFA5E8C8)), // Sage Emerald
    (Color(0xFF3E2E17), Color(0xFFF2D29B)), // Warm Sand
    (Color(0xFF14363D), Color(0xFFA7DFE6)), // Dusty Teal
    (Color(0xFF42251E), Color(0xFFF2BEB0)), // Muted Terracotta
    (Color(0xFF292545), Color(0xFFC9C2F2)), // Cool Indigo
  ];

  /// Mengambil inisial 1–2 huruf yang bersih dari nama barang.
  static String extractInitials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.replaceAll(RegExp(r'[^a-zA-Z0-9]'), ''))
        .where((w) => w.isNotEmpty)
        .toList();

    if (words.isEmpty) return '?';
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    final single = words.first;
    return single.length >= 2
        ? single.substring(0, 2).toUpperCase()
        : single[0].toUpperCase();
  }

  /// Memilih pasangan warna tonal secara deterministik berdasarkan kategori
  /// (fallback ke nama barang jika kategori tidak diberikan).
  static (Color bg, Color fg) resolveTone({
    required String? kategori,
    required String namaBarang,
    required Brightness brightness,
  }) {
    final rawKey = (kategori != null && kategori.trim().isNotEmpty)
        ? kategori.trim().toLowerCase()
        : namaBarang.trim().toLowerCase();

    var hash = 0x811c9dc5;
    for (final unit in rawKey.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }

    final palette =
        brightness == Brightness.dark ? _darkPalette : _lightPalette;
    return palette[hash % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final bool hasImage = imagePath != null && imagePath!.isNotEmpty;

    Widget imageContent;

    if (hasImage) {
      imageContent = Image.file(
        File(imagePath!),
        width: width,
        height: height,
        fit: fit,
        cacheWidth: 300, // Membatasi ukuran decode RAM agar tidak berat
        errorBuilder: (context, error, stackTrace) => _buildFallback(context),
      );
    } else {
      imageContent = _buildFallback(context);
    }

    if (borderRadius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: imageContent,
      );
    }

    return imageContent;
  }

  Widget _buildFallback(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = resolveTone(
      kategori: kategori,
      namaBarang: namaBarang,
      brightness: theme.brightness,
    );
    final initials = extractInitials(namaBarang);

    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        color: bg,
        alignment: Alignment.center,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shortest = constraints.hasBoundedWidth &&
                    constraints.hasBoundedHeight
                ? (constraints.maxWidth < constraints.maxHeight
                    ? constraints.maxWidth
                    : constraints.maxHeight)
                : (height ?? width ?? 60.0);
            final fontSize = (shortest * 0.34).clamp(13.0, 26.0);

            return Text(
              initials,
              maxLines: 1,
              style: (theme.textTheme.titleMedium ?? const TextStyle())
                  .copyWith(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                height: 1.0,
                color: fg,
              ),
            );
          },
        ),
      ),
    );
  }
}
