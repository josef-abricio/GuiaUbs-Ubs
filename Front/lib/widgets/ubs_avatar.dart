import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

Uint8List? decodeUbsImageBytes(String? imageUrl) {
  if (imageUrl == null || imageUrl.isEmpty) return null;
  if (!imageUrl.startsWith('data:image')) return null;
  final commaIndex = imageUrl.indexOf(',');
  if (commaIndex < 0) return null;
  try {
    return base64Decode(imageUrl.substring(commaIndex + 1));
  } catch (_) {
    return null;
  }
}

class UbsAvatarCircle extends StatelessWidget {
  const UbsAvatarCircle({
    super.key,
    required this.imageUrl,
    required this.size,
    required this.backgroundColor,
    this.placeholder,
  });

  final String? imageUrl;
  final double size;
  final Color backgroundColor;
  final Widget? placeholder;

  @override
  Widget build(BuildContext context) {
    final bytes = decodeUbsImageBytes(imageUrl);
    final isNetwork = imageUrl != null &&
        (imageUrl!.startsWith('http://') || imageUrl!.startsWith('https://'));

    Widget child;
    if (bytes != null) {
      child = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else if (isNetwork) {
      child = Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder ?? const SizedBox.shrink(),
      );
    } else {
      child = placeholder ?? const SizedBox.shrink();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(child: child),
    );
  }
}
