import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/educational_video_provider.dart';
import '../models/educational_video.dart';
import '../core/theme/accessibility_theme.dart';

/// FIX: Controller dibuat langsung di screen agar widget tree YouTube player
/// mendapat controller yang fresh — ini menyelesaikan bug audio-only.
class VideoPlayerScreen extends StatefulWidget {
  final EducationalVideo? video;

  const VideoPlayerScreen({super.key, this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  YoutubePlayerController? _controller;
  bool _isDescriptionExpanded = false;
  bool _playerReady = false;
  String? _videoError;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  void _initPlayer() {
    final video = widget.video;
    if (video == null) return;

    // Ambil videoId menggunakan helper dari model ATAU YoutubePlayer.convertUrlToId
    final videoId = video.youtubeVideoId.isNotEmpty
        ? video.youtubeVideoId
        : YoutubePlayer.convertUrlToId(video.youtubeUrl) ?? '';

    if (videoId.isEmpty) {
      setState(() => _videoError = 'ID video tidak valid. Periksa URL YouTube.');
      return;
    }

    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: false, // caption dimatikan default, bisa toggle
        forceHD: false,
        useHybridComposition: true, // FIX utama bug video hitam/audio only
        loop: false,
        isLive: false,
        hideControls: false,
        controlsVisibleAtStart: true,
        disableDragSeek: false,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    // Restore orientasi portrait setelah keluar
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;

    if (video == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor:
              AccessibilityTheme.highContrastTheme.appBarTheme.backgroundColor,
          foregroundColor: Colors.white,
          title: const Text('Video Player'),
        ),
        body: const Center(
          child: Text('Tidak ada video yang diputar',
              style: TextStyle(fontSize: 18)),
        ),
      );
    }

    if (_videoError != null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          title: const Text('Video Player'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(_videoError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Kembali'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return YoutubePlayerBuilder(
      // YoutubePlayerBuilder menangani fullscreen + orientasi secara otomatis
      player: YoutubePlayer(
        controller: _controller!,
        showVideoProgressIndicator: true,
        progressIndicatorColor: const Color(0xFF2E7D32),
        progressColors: const ProgressBarColors(
          playedColor: Color(0xFF2E7D32),
          handleColor: Color(0xFF66BB6A),
          backgroundColor: Colors.white24,
          bufferedColor: Colors.white54,
        ),
        onReady: () {
          setState(() => _playerReady = true);
        },
        onEnded: (meta) {
          // Tandai video selesai
        },
        bottomActions: [
          CurrentPosition(),
          ProgressBar(
            isExpanded: true,
            colors: const ProgressBarColors(
              playedColor: Color(0xFF2E7D32),
              handleColor: Color(0xFF66BB6A),
            ),
          ),
          RemainingDuration(),
          const PlaybackSpeedButton(),
          FullScreenButton(),
        ],
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F5),
          appBar: AppBar(
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            title: Text(
              video.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            actions: [
              Consumer<EducationalVideoProvider>(
                builder: (context, provider, _) {
                  final isFav = provider.videos
                      .where((v) => v.id == video.id)
                      .firstOrNull
                      ?.isFavorite ?? video.isFavorite;
                  return IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? Colors.red[300] : Colors.white,
                    ),
                    onPressed: () => provider.toggleFavorite(video),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── VIDEO PLAYER ─────────────────────────────────────────
                Hero(
                  tag: 'video_thumb_${video.id}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: player,
                  ),
                ),

                // Loading overlay saat player belum siap
                if (!_playerReady)
                  Container(
                    color: Colors.black,
                    height: 8,
                    child: const LinearProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF2E7D32)),
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── JUDUL ───────────────────────────────────────────
                      Text(
                        video.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ── TAGS ─────────────────────────────────────────────
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: video.tags.map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                color: Color(0xFF2E7D32),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // ── DESKRIPSI ─────────────────────────────────────────
                      GestureDetector(
                        onTap: () => setState(() =>
                            _isDescriptionExpanded =
                                !_isDescriptionExpanded),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Deskripsi',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Icon(
                                    _isDescriptionExpanded
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    color: Colors.black54,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                video.description,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black87,
                                  height: 1.5,
                                ),
                                maxLines:
                                    _isDescriptionExpanded ? null : 3,
                                overflow: _isDescriptionExpanded
                                    ? null
                                    : TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── KECEPATAN ──────────────────────────────────────
                      Consumer<EducationalVideoProvider>(
                        builder: (context, provider, _) {
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.speed,
                                    color: Color(0xFF2E7D32)),
                                const SizedBox(width: 10),
                                const Text('Kecepatan:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w500)),
                                const Spacer(),
                                DropdownButton<double>(
                                  value: provider.playbackSpeed,
                                  underline: const SizedBox(),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 0.5,
                                        child: Text('0.5x')),
                                    DropdownMenuItem(
                                        value: 0.75,
                                        child: Text('0.75x')),
                                    DropdownMenuItem(
                                        value: 1.0,
                                        child: Text('1.0x')),
                                    DropdownMenuItem(
                                        value: 1.25,
                                        child: Text('1.25x')),
                                    DropdownMenuItem(
                                        value: 1.5,
                                        child: Text('1.5x')),
                                    DropdownMenuItem(
                                        value: 2.0,
                                        child: Text('2.0x')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      provider.setPlaybackSpeed(val);
                                      _controller?.setPlaybackRate(val);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
