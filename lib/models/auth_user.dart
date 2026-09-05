import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.providerIds,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final String id;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final Set<String> providerIds;

  String get initials {
    final source = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : email?.trim() ?? '';
    if (source.isEmpty) return 'P';
    final words = source.split(RegExp(r'\s+'));
    if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}
