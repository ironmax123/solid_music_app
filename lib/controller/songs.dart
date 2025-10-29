import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:music_app_solid/model/songs_model.dart';

@immutable
class SongsController {
  SongsController();

  static const _baseUrl = 'http://localhost:8080';
  final _dio = Dio();

  // ← ジェネレーターに任せず手書きでOK
  late final getSongs = Resource<List<SongEntity>>(() async {
    final response = await _dio.get('$_baseUrl/songs');
    if (response.statusCode != 200) {
      throw Exception('Error getting songs');
    }
    final list = (response.data as List).cast<Map<String, dynamic>>();
    return list.map(SongEntity.fromJson).toList();
  }, name: 'getSongs');
}
