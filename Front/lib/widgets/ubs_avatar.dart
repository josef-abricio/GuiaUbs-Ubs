import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/ubs_session.dart';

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

class UbsHeaderAvatar extends StatelessWidget {
  const UbsHeaderAvatar({
    super.key,
    this.imageUrl,
    this.size = 44,
    this.backgroundColor = const Color(0xFFD9D9D9),
    this.onTap,
  });

  final String? imageUrl;
  final double size;
  final Color backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final url = (imageUrl != null && imageUrl!.isNotEmpty)
        ? imageUrl
        : UbsSession.current?['imagem_url']?.toString();
    final avatar = UbsAvatarCircle(
      imageUrl: url,
      size: size,
      backgroundColor: backgroundColor,
      placeholder: Icon(
        Icons.local_hospital_rounded,
        size: size * 0.55,
        color: const Color(0xFF7D7863),
      ),
    );
    if (onTap == null) return avatar;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: avatar,
    );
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
