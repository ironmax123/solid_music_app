import 'package:flutter/foundation.dart';

/// Simple entity for demo apps.
/// Supports parsing song length from:
/// - `songLengthMs` (milliseconds, num)
/// - `songLengthSec` (seconds, num)
/// - `songLength` ("mm:ss" or "hh:mm:ss" string, or milliseconds as num)
@immutable
class SongEntity {
  const SongEntity({
    required this.title,
    required this.artist,
    required this.imageUrl,
    required this.songLength,
  });
  factory SongEntity.fromJson(Map<String, dynamic> json) {
    return SongEntity(
      title: (json['title'] as String?) ?? '',
      imageUrl: (json['imageUrl'] as String?) ?? '',
      songLength: _parseDuration(json),
      artist: (json['artist'] as String?) ?? '',
    );
  }
  final String title;
  final String imageUrl;
  final Duration songLength;
  final String? artist;

  /// Convenience getters for UI (e.g., slider range).
  int get songLengthMs => songLength.inMilliseconds;
  int get songLengthSec => songLength.inSeconds;

  static Duration _parseDuration(Map<String, dynamic> json) {
    if (json.containsKey('songLengthMs')) {
      final v = json['songLengthMs'];
      if (v is num) return Duration(milliseconds: v.round());
    }
    if (json.containsKey('songLengthSec')) {
      final v = json['songLengthSec'];
      if (v is num) return Duration(seconds: v.round());
    }
    if (json.containsKey('songLength')) {
      final v = json['songLength'];
      if (v is String) {
        final parts = v
            .split(':')
            .map((e) => int.tryParse(e) ?? 0)
            .toList(growable: false);
        if (parts.length == 2) {
          return Duration(minutes: parts[0], seconds: parts[1]);
        }
        if (parts.length == 3) {
          return Duration(
            hours: parts[0],
            minutes: parts[1],
            seconds: parts[2],
          );
        }
      } else if (v is num) {
        return Duration(milliseconds: v.round());
      }
    }
    return Duration.zero;
  }
}
