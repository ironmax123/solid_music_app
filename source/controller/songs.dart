import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:solid_annotations/solid_annotations.dart';

import '../model/songs_model.dart';

@immutable
class SongsController {
  SongsController();

  static const _baseUrl = 'http://localhost:8080';
  final _dio = Dio();

  @SolidQuery()
  Future<List<SongEntity>> getSongs() async {
    final response = await _dio.get('$_baseUrl/songs');
    if (response.statusCode != 200) {
      throw Exception('Error getting songs');
    }
    final list = (response.data as List).cast<Map<String, dynamic>>();
    return list.map(SongEntity.fromJson).toList();
  }
}
