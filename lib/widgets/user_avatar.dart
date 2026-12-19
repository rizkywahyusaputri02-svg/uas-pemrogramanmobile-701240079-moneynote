import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/profile_provider.dart';

class UserAvatar extends StatelessWidget {
  final double size;
  final double fontSize;
  final double radius;

  const UserAvatar({
    super.key,
    this.size = 54,
    this.fontSize = 29,
    this.radius = 19,
  });

  static const String _photoPrefix = 'custom_base64:';

  static const Map<String, String> _avatars = {
    'cat': '🐱',
    'dog': '🐶',
    'bear': '🐻',
    'rabbit': '🐰',
    'fox': '🦊',
    'panda': '🐼',
    'koala': '🐨',
    'lion': '🦁',
  };

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    final avatarKey = profile?.avatarKey ?? 'cat';

    Widget child;

    if (avatarKey.startsWith(_photoPrefix)) {
      try {
        final bytes = base64Decode(
          avatarKey.substring(_photoPrefix.length),
        );

        child = ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _emoji('🐱'),
          ),
        );
      } catch (_) {
        child = _emoji('🐱');
      }
    } else {
      child = _emoji(_avatars[avatarKey] ?? '🐱');
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FF),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _emoji(String value) {
    return Center(
      child: Text(
        value,
        style: TextStyle(fontSize: fontSize),
      ),
    );
  }
}