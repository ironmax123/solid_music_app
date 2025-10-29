import 'dart:convert';
import 'dart:io';

void main() async {
  final server = await HttpServer.bind(InternetAddress.anyIPv4, 8080);
  print('✅ Mock API listening on http://localhost:${server.port}');
  await for (HttpRequest req in server) {
    _addCors(req.response);
    if (req.method == 'OPTIONS') {
      // CORS preflight
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      continue;
    }
    try {
      await _route(req);
    } catch (e, st) {
      stderr.writeln('Error: $e\n$st');
      _json(req.response, {'error': 'internal_server_error'}, status: 500);
    }
  }
}

void _addCors(HttpResponse res) {
  res.headers.set('Access-Control-Allow-Origin', '*');
  res.headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.headers.set(
    'Access-Control-Allow-Headers',
    'Origin, Content-Type, Accept',
  );
}

Future<void> _route(HttpRequest req) async {
  final path = req.uri.path; // e.g. "/songs", "/songs/1"
  final segments = req.uri.pathSegments;

  if (path == '/' || path == '/health') {
    return _json(req.response, {'status': 'ok'});
  }

  // /songs
  if (segments.length == 1 && segments[0] == 'songs') {
    if (req.method == 'GET') {
      final limitStr = req.uri.queryParameters['limit'];
      final limit = (limitStr == null) ? null : int.tryParse(limitStr);
      final out = (limit == null) ? _songs : _songs.take(limit).toList();
      return _json(req.response, out);
    } else if (req.method == 'POST') {
      final body = await utf8.decoder.bind(req).join();
      Map<String, dynamic> payload;
      try {
        payload = jsonDecode(body) as Map<String, dynamic>;
      } catch (_) {
        return _json(req.response, {'error': 'invalid_json'}, status: 400);
      }
      // In a real app you'd persist. Here we just echo back with a fake id.
      final created = {
        'id': (_songs.length + 1).toString(),
        'title': payload['title'] ?? '',
        'imageUrl': payload['imageUrl'] ?? '',
        // Accept seconds (songLengthSec), ms (songLengthMs) or "mm:ss"
        'songLengthMs': _durationMsFromFlexible(payload),
      };
      _songs.add(created);
      return _json(req.response, created, status: 201);
    }
  }

  // /songs/:id
  if (segments.length == 2 && segments[0] == 'songs' && req.method == 'GET') {
    final id = segments[1];
    final found = _songs.where((s) => s['id'] == id).toList();
    if (found.isEmpty)
      return _json(req.response, {'error': 'not_found'}, status: 404);
    return _json(req.response, found.first);
  }

  // 404
  _json(req.response, {'error': 'not_found'}, status: 404);
}

void _json(HttpResponse res, Object data, {int status = 200}) {
  res
    ..statusCode = status
    ..headers.contentType = ContentType('application', 'json', charset: 'utf-8')
    ..write(const JsonEncoder.withIndent('  ').convert(data))
    ..close();
}

int _durationMsFromFlexible(Map<String, dynamic> json) {
  if (json.containsKey('songLengthMs')) {
    final v = json['songLengthMs'];
    if (v is num) return v.round();
  }
  if (json.containsKey('songLengthSec')) {
    final v = json['songLengthSec'];
    if (v is num) return (v * 1000).round();
  }
  if (json.containsKey('songLength')) {
    final v = json['songLength'];
    if (v is String) {
      final parts = v.split(':');
      if (parts.length == 2) {
        final m = int.tryParse(parts[0]) ?? 0;
        final s = int.tryParse(parts[1]) ?? 0;
        return Duration(minutes: m, seconds: s).inMilliseconds;
      } else if (parts.length == 3) {
        final h = int.tryParse(parts[0]) ?? 0;
        final m = int.tryParse(parts[1]) ?? 0;
        final s = int.tryParse(parts[2]) ?? 0;
        return Duration(hours: h, minutes: m, seconds: s).inMilliseconds;
      }
    } else if (v is num) {
      return v.round(); // assume ms
    }
  }
  return 0;
}

// Seed data
final List<Map<String, dynamic>> _songs = [
  {
    'id': '1',
    'title': 'End Credits - E.T.',
    'imageUrl':
        'https://i.scdn.co/image/ab67616d00001e02b3628988023c95d8600585ac',
    'artist': 'John Williams',
    'songLengthMs': 213000, // 3:33
  },
  {
    'id': '2',
    'title': 'Journey To The Island - Jurassic Park',
    'imageUrl':
        'https://i.scdn.co/image/ab67616d00001e0292f051ce3c585b5c2db21d52',
    'artist': 'John Williams',
    'songLengthMs': 186000, // 3:06
  },
  {
    'id': '3',
    'title': 'End Credits - Jurassic Park',
    'imageUrl':
        'https://i.scdn.co/image/ab67616d00001e0292f051ce3c585b5c2db21d52',
    'artist': 'John Williams',
    'songLengthMs': 242000, // 4:02
  },
  {
    'id': '4',
    'title': 'Duel of the Fates -Star Wars ファントム・メナス',
    'imageUrl':
        'https://i.scdn.co/image/ab67616d00001e02f44f265edd3e82f9f13c6df2',
    'artist': 'John Williams',
    'songLengthMs': 198000, // 3:18
  },
  {
    'id': '5',
    'title': 'A New Hope and End Credits - Star Wars シスの復讐',
    'imageUrl':
        'https://content-jp.umgi.net/products/uw/UWCD-1067_hJf_extralarge.jpg?07062024044843',
    'artist': 'John Williams',
    'songLengthMs': 175000, // 2:55
  },
];
