import 'dart:convert';
import 'package:flutter/material.dart';

/// Menampilkan logo perusahaan: pakai [dataUri] kustom bila ada,
/// jika null jatuh ke logo bawaan (assets/images/logo.png).
class LogoImage extends StatelessWidget {
  final String? dataUri;
  final double? width;
  final double? height;
  final BoxFit fit;

  const LogoImage({
    super.key,
    required this.dataUri,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    if (dataUri != null && dataUri!.contains(',')) {
      try {
        return Image.memory(
          base64Decode(dataUri!.split(',').last),
          width: width,
          height: height,
          fit: fit,
          gaplessPlayback: true,
        );
      } catch (_) {
        // fall back ke asset bila data rusak
      }
    }
    return Image.asset(
      'assets/images/logo.png',
      width: width,
      height: height,
      fit: fit,
    );
  }
}
