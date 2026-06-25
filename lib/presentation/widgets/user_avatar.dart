import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UserAvatar extends StatelessWidget {
  final String? image;
  final String username;
  final double radius;
  final double? fontSize;

  const UserAvatar({
    super.key,
    this.image,
    required this.username,
    this.radius = 20,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider? avatarImage;
    if (image != null && image!.isNotEmpty) {
      try {
        avatarImage = MemoryImage(base64Decode(image!));
      } catch (e) {
        debugPrint("UserAvatar decode error: $e");
      }
    }

    if (avatarImage != null) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: avatarImage,
        backgroundColor: Colors.transparent,
      );
    }

    // Fallback: Default Cartoon Avatar
    return CircleAvatar(
      radius: radius,
      backgroundImage: const AssetImage('assets/images/default_avatar.png'),
      backgroundColor: Colors.transparent,
    );
  }
}
