import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/educational_video.dart';

class ElderlyVideoCard extends StatelessWidget {
  final EducationalVideo video;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final bool isSimpleMode;

  const ElderlyVideoCard({
    super.key,
    required this.video,
    required this.onTap,
    required this.onFavorite,
    this.isSimpleMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: Colors.green[600]!,
          width: 3,
        ),
      ),
      child: InkWell(
        onTap: () {
          onTap();
          _speakText('Membuka video ${video.title}');
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail with large play button
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      video.thumbnailUrl,
                      width: double.infinity,
                      height: isSimpleMode ? 200 : 180,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: double.infinity,
                          height: isSimpleMode ? 200 : 180,
                          color: Colors.grey[300],
                          child: const Center(
                            child: Icon(
                              Icons.image_not_supported,
                              size: 60,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.green[600],
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Title
              Text(
                video.title,
                style: TextStyle(
                  fontSize: isSimpleMode ? 32 : 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  height: 1.3,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              
              const SizedBox(height: 16),
              
              // Duration and category info
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: isSimpleMode ? 28 : 24,
                    color: Colors.green[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${video.duration.inMinutes} menit',
                    style: TextStyle(
                      fontSize: isSimpleMode ? 22 : 20,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.green[600]!,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      'Edukasi',
                      style: TextStyle(
                        fontSize: isSimpleMode ? 18 : 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Description
              Text(
                video.description,
                style: TextStyle(
                  fontSize: isSimpleMode ? 22 : 20,
                  color: Colors.black54,
                  height: 1.5,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              
              const SizedBox(height: 20),
              
              // Action buttons
              Row(
                children: [
                  // Play button
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        onTap();
                        _speakText('Memutar video ${video.title}');
                      },
                      icon: const Icon(Icons.play_arrow, size: 28),
                      label: Text(
                        'Putar',
                        style: TextStyle(
                          fontSize: isSimpleMode ? 22 : 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Favorite button
                  Container(
                    width: isSimpleMode ? 80 : 70,
                    height: isSimpleMode ? 80 : 70,
                    decoration: BoxDecoration(
                      color: video.isFavorite ? Colors.red[100] : Colors.grey[200],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: video.isFavorite ? Colors.red[600]! : Colors.grey[400]!,
                        width: 3,
                      ),
                    ),
                    child: IconButton(
                      onPressed: () {
                        onFavorite();
                        _speakText(video.isFavorite 
                            ? 'Ditambahkan ke favorit' 
                            : 'Dihapus dari favorit');
                      },
                      icon: Icon(
                        video.isFavorite ? Icons.favorite : Icons.favorite_border,
                        size: isSimpleMode ? 40 : 32,
                        color: video.isFavorite ? Colors.red[600] : Colors.grey[600],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _speakText(String text) async {
    final flutterTts = FlutterTts();
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.7);
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }
}

class ElderlyNavigationButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isSimpleMode;

  const ElderlyNavigationButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onPressed,
    this.isSimpleMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(8),
      child: ElevatedButton.icon(
        onPressed: () {
          onPressed();
          _speakText('Menekan tombol $text');
        },
        icon: Icon(
          icon,
          size: isSimpleMode ? 48 : 40,
        ),
        label: Text(
          text,
          style: TextStyle(
            fontSize: isSimpleMode ? 28 : 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green[600],
          foregroundColor: Colors.white,
          minimumSize: Size(
            double.infinity,
            isSimpleMode ? 100 : 80,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(
              color: Colors.white,
              width: 3,
            ),
          ),
        ),
      ),
    );
  }

  void _speakText(String text) async {
    final flutterTts = FlutterTts();
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.7);
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }
}

class ElderlySimpleVideoList extends StatelessWidget {
  final List<EducationalVideo> videos;
  final Function(EducationalVideo) onVideoTap;
  final Function(EducationalVideo) onFavorite;
  final bool isSimpleMode;

  const ElderlySimpleVideoList({
    super.key,
    required this.videos,
    required this.onVideoTap,
    required this.onFavorite,
    this.isSimpleMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return _buildSimpleVideoItem(video);
      },
    );
  }

  Widget _buildSimpleVideoItem(EducationalVideo video) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.green[600]!,
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title with large font
          Text(
            video.title,
            style: TextStyle(
              fontSize: isSimpleMode ? 36 : 32,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          
          const SizedBox(height: 16),
          
          // Duration
          Row(
            children: [
              Icon(
                Icons.schedule,
                size: isSimpleMode ? 32 : 28,
                color: Colors.green[600],
              ),
              const SizedBox(width: 12),
              Text(
                '${video.duration.inMinutes} menit',
                style: TextStyle(
                  fontSize: isSimpleMode ? 26 : 22,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Large play button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                onVideoTap(video);
                _speakText('Memutar video ${video.title}');
              },
              icon: const Icon(Icons.play_arrow, size: 36),
              label: Text(
                'Putar Video',
                style: TextStyle(
                  fontSize: isSimpleMode ? 26 : 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _speakText(String text) async {
    final flutterTts = FlutterTts();
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.7);
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }
}

class ElderlyVideoPlayer extends StatelessWidget {
  final EducationalVideo video;
  final VoidCallback onBackPressed;
  final bool isSimpleMode;

  const ElderlyVideoPlayer({
    super.key,
    required this.video,
    required this.onBackPressed,
    this.isSimpleMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.green[600],
        foregroundColor: Colors.white,
        title: Text(
          'Video Player',
          style: TextStyle(
            fontSize: isSimpleMode ? 32 : 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            size: isSimpleMode ? 40 : 32,
          ),
          onPressed: () {
            onBackPressed();
            _speakText('Kembali ke daftar video');
          },
        ),
      ),
      body: Column(
        children: [
          // Video placeholder (would be replaced with actual video player)
          Expanded(
            flex: 3,
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.green[600]!,
                  width: 4,
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Image.network(
                      video.thumbnailUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[800],
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_filled,
                              size: 100,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Large play button overlay
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.green[600],
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Video information
          Expanded(
            flex: 2,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.green[600]!,
                  width: 3,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: TextStyle(
                      fontSize: isSimpleMode ? 40 : 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Text(
                    video.description,
                    style: TextStyle(
                      fontSize: isSimpleMode ? 26 : 22,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Control buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _speakText('Memutar video');
                          },
                          icon: const Icon(Icons.play_arrow, size: 32),
                          label: Text(
                            'Putar',
                            style: TextStyle(
                              fontSize: isSimpleMode ? 24 : 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _speakText(video.description);
                          },
                          icon: const Icon(Icons.volume_up, size: 32),
                          label: Text(
                            'Dengarkan',
                            style: TextStyle(
                              fontSize: isSimpleMode ? 24 : 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _speakText(String text) async {
    final flutterTts = FlutterTts();
    await flutterTts.setLanguage("id-ID");
    await flutterTts.setSpeechRate(0.7);
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
  }
}
