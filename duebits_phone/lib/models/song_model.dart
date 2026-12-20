import 'package:audio_service/audio_service.dart';

class SongModel {
  final String id;
  final String title;
  final String artist;
  final String thumbnailUrl;
  final Duration duration;

  final String? directStreamUrl;
  final String source; // 'jiosaavn' or 'youtube'

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.thumbnailUrl,
    required this.duration,
    this.directStreamUrl,
    this.source = 'youtube',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'thumbnailUrl': thumbnailUrl,
        'durationMs': duration.inMilliseconds,
        'directStreamUrl': directStreamUrl,
        'source': source,
      };

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String,
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      directStreamUrl: json['directStreamUrl'] as String?,
      source: json['source'] as String? ?? 'youtube',
    );
  }

  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      artUri: Uri.tryParse(thumbnailUrl),
      duration: duration,
    );
  }
}
