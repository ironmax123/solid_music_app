import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_solidart/flutter_solidart.dart';
import 'package:solid_annotations/extensions.dart';
import 'package:solid_annotations/solid_annotations.dart';

import '../../controller/songs.dart';

class MusicScreen extends StatelessWidget {
  MusicScreen({super.key});
  final SongsController songsController = SongsController();
  @SolidState()
  int i = 0;
  @SolidState()
  int positionMs = 0;
  @SolidState()
  bool playing = false;
  @SolidState()
  int trackLengthMs = 0;

  Timer? _timer;

  @SolidEffect()
  void _tickPosition() {
    // Start or stop the timer based on `playing`.
    if (playing) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!playing) return;
        if (positionMs < trackLengthMs) {
          positionMs = math.min(positionMs + 1000, trackLengthMs);
        }
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: SignalBuilder(
          builder: (_, __) {
            return songsController.getSongs().when(
              ready: (data) {
                final songData = data[i];
                // Clamp current position to the new song length just in case
                final lengthMs = songData.songLengthMs;
                trackLengthMs = lengthMs;
                if (positionMs > lengthMs) {
                  positionMs = lengthMs;
                }
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AlbumArtwork(imageUrl: songData.imageUrl),
                      const SizedBox(height: 20),
                      Text(
                        songData.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        songData.artist ?? '不明なアーティスト',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _TimeSeekBar(
                        lengthMs: lengthMs,
                        positionMs: positionMs,
                        onSeek: (ms) {
                          positionMs = ms;
                        },
                      ),
                      const SizedBox(height: 20),
                      _PlaybackControlsRow(
                        playing: playing,
                        onTogglePlay: () {
                          playing = !playing;
                          // Timer will be started/stopped by the SolidEffect above on next reactive pass
                        },
                        onMinus: () {
                          // -10 seconds
                          positionMs = math.max(0, positionMs - 10000);
                        },
                        onPlus: () {
                          // +10 seconds
                          positionMs = math.min(lengthMs, positionMs + 10000);
                        },
                      ),
                      const SizedBox(height: 20),
                      _VolumeRow(
                        onLeft: () {
                          if (i > 0) {
                            i--;
                            positionMs = 0;
                          }
                        },
                        onRight: () {
                          if (i < data.length - 1) {
                            i++;
                            positionMs = 0;
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      const _FooterRow(),
                    ],
                  ),
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (error, stackTrace) => Text('Error: $error'),
            );
          },
        ),
      ),
    );
  }
}

class _AlbumArtwork extends StatelessWidget {
  const _AlbumArtwork({required this.imageUrl});
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 0.8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 1 / 1,
          child: Image.network(
            imageUrl,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

class _TimeSeekBar extends StatelessWidget {
  const _TimeSeekBar({
    required this.lengthMs,
    required this.positionMs,
    required this.onSeek,
  });
  final int lengthMs;
  final int positionMs;
  final ValueChanged<int> onSeek;

  String _formatMs(int ms) {
    final totalSeconds = (ms / 1000).floor();
    final m = (totalSeconds ~/ 60).toString().padLeft(1, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;
    final int total = math.max(1, lengthMs); // avoid div by zero
    final int current = positionMs.clamp(0, total).toInt();
    return Row(
      children: [
        Text(
          _formatMs(current),
          style: ts.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              activeTrackColor: cs.primary,
              inactiveTrackColor: cs.surfaceVariant,
              thumbColor: cs.primary,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
            ),
            child: Slider(
              value: current.toDouble(),
              onChanged: (v) => onSeek(v.round()),
              min: 0.0,
              max: total.toDouble(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          _formatMs(total),
          style: ts.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _PlaybackControlsRow extends StatelessWidget {
  const _PlaybackControlsRow({
    required this.onPlus,
    required this.onMinus,
    required this.playing,
    required this.onTogglePlay,
  });
  final VoidCallback onPlus;
  final VoidCallback onMinus;
  final bool playing;
  final VoidCallback onTogglePlay;

  @override
  Widget build(BuildContext context) {
    final gap = ((MediaQuery.of(context).size.width) * 0.03).clamp(8.0, 12.0);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _SquareControl(
          icon: Icons.replay_30,
          onPressed: onMinus,
        ),
        SizedBox(width: gap),
        _SquareControl(
          icon: playing ? Icons.pause : Icons.play_arrow,
          filled: true,
          big: true,
          onPressed: onTogglePlay,
        ),
        SizedBox(width: gap),
        _SquareControl(
          icon: Icons.forward_30,
          onPressed: onPlus,
        ),
      ],
    );
  }
}

class _SquareControl extends StatelessWidget {
  const _SquareControl({
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.big = false,
  });
  final IconData icon;
  final bool filled;
  final bool big;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final base = (width * 0.14).clamp(48.0, 80.0);
    final size = big ? base * 1.3 : base;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: filled ? cs.primary : cs.surfaceVariant,
        borderRadius: BorderRadius.circular(24),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: big ? 28 : 22,
          color: filled ? cs.onPrimary : cs.primary,
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({required this.onLeft, required this.onRight});
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      children: [
        _PillControl(
          icon: Icons.keyboard_double_arrow_left,
          onPressed: onLeft,
        ),
        _PillControl(
          icon: Icons.keyboard_double_arrow_right,
          onPressed: onRight,
        ),
      ],
    );
  }
}

class _CircleMuteButton extends StatelessWidget {
  const _CircleMuteButton();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 44,
      width: 44,
      decoration: BoxDecoration(
        color: cs.surface,
        shape: BoxShape.circle,
        border: Border.all(color: cs.outlineVariant),
      ),
      child: IconButton(
        onPressed: () {},
        icon: Icon(Icons.volume_off, color: cs.onSurfaceVariant),
        tooltip: 'Mute',
      ),
    );
  }
}

class _PillControl extends StatelessWidget {
  const _PillControl({
    required this.icon,
    required this.onPressed,
    this.active = false,
  });
  final IconData icon;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final pillWidth = (width * 0.26).clamp(120.0, 220.0);

    return Container(
      height: 44,
      width: pillWidth,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: active ? cs.primary : cs.outlineVariant,
          width: active ? 2 : 1,
        ),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: active ? cs.primary : cs.onSurfaceVariant),
        tooltip: 'Volume',
      ),
    );
  }
}

class _FooterRow extends StatelessWidget {
  const _FooterRow();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      children: [
        _GreyChip(icon: Icons.format_list_bulleted, label: 'Queue'),
      ],
    );
  }
}

class _GreyChip extends StatelessWidget {
  const _GreyChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ts = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label, style: ts.labelMedium?.copyWith(color: cs.onSurface)),
        ],
      ),
    );
  }
}
