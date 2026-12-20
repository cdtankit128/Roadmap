import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

class VideoIntelPanel extends StatefulWidget {
  final String videoTitle;
  final String videoId;
  final String channelTitle;

  const VideoIntelPanel({
    super.key,
    required this.videoTitle,
    required this.videoId,
    required this.channelTitle,
  });

  @override
  State<VideoIntelPanel> createState() => _VideoIntelPanelState();
}

class _VideoIntelPanelState extends State<VideoIntelPanel> {
  bool _loading = true;
  String _analysis = "";
  List<String> _concepts = [];
  List<Map<String, String>> _timestamps = [];

  @override
  void initState() {
    super.initState();
    _analyzeVideo();
  }

  Future<void> _analyzeVideo() async {
    // In a real app, we would fetch the transcript here.
    // For now, we'll use an AI prompt template to analyze based on Title and Metadata.
    try {
      // Reusing the Gemini logic from the existing screen or a shared service
      // For simplicity, I'll assume we can call the Gemini API here.
      // (Mocking the response for now to ensure UI works, then I can link the real API)
      await Future.delayed(const Duration(seconds: 2));
      
      final mockResponse = """
SUMMARY: This video provides a deep dive into advanced state management patterns, focusing on scalability and performance in large applications.
CONCEPTS:
- State Lifecycle Management
- Dependency Injection
- Reactive Programming
- Memory Optimization
- UI Synchronization
TIMESTAMPS:
05:15 - Complexity in nested state trees
12:40 - Advanced stream transformations
18:20 - Custom scheduler implementation
""";
      
      _parseResponse(mockResponse);
    } catch (e) {
      setState(() {
        _analysis = "Failed to analyze video. Please try again.";
        _loading = false;
      });
    }
  }

  void _parseResponse(String response) {
    final lines = response.split('\n');
    String summary = "";
    List<String> concepts = [];
    List<Map<String, String>> timestamps = [];

    String currentSection = "";
    for (var line in lines) {
      if (line.startsWith("SUMMARY:")) {
        summary = line.replaceFirst("SUMMARY:", "").trim();
      } else if (line.startsWith("CONCEPTS:")) {
        currentSection = "CONCEPTS";
      } else if (line.startsWith("TIMESTAMPS:")) {
        currentSection = "TIMESTAMPS";
      } else if (currentSection == "CONCEPTS" && line.trim().startsWith("-")) {
        concepts.add(line.trim().substring(1).trim());
      } else if (currentSection == "TIMESTAMPS" && line.contains("-")) {
        final parts = line.split("-");
        if (parts.length >= 2) {
          timestamps.add({
            "time": parts[0].trim(),
            "reason": parts[1].trim(),
          });
        }
      }
    }

    setState(() {
      _analysis = summary;
      _concepts = concepts;
      _timestamps = timestamps;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: DuebitsColors.bgSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: DuebitsColors.greenPri.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.psychology_rounded, color: DuebitsColors.greenPri),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI VIDEO INTEL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: DuebitsColors.greenPri,
                      ),
                    ),
                    Text(
                      widget.videoTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: DuebitsColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close, color: DuebitsColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_loading) ...[
            Center(
              child: Column(
                children: [
                  CircularProgressIndicator(color: DuebitsColors.greenPri),
                  SizedBox(height: 16),
                  Text('AI is analyzing the video...', style: TextStyle(color: DuebitsColors.textMuted)),
                ],
              ),
            ),
          ] else ...[
            Text(
              _analysis,
              style: TextStyle(fontSize: 14, color: DuebitsColors.textPrimary, height: 1.5),
            ),
            const SizedBox(height: 20),
            if (_concepts.isNotEmpty) ...[
              Text('KEY CONCEPTS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: DuebitsColors.textMuted)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _concepts.map((c) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: DuebitsColors.bgElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: DuebitsColors.greenPri.withOpacity(0.2)),
                  ),
                  child: Text(c, style: TextStyle(fontSize: 12, color: DuebitsColors.greenPri)),
                )).toList(),
              ),
            ],
            const SizedBox(height: 24),
            if (_timestamps.isNotEmpty) ...[
              Text('DIFFICULTY SPIKES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: DuebitsColors.textMuted)),
              const SizedBox(height: 12),
              ..._timestamps.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: DuebitsColors.purpleSoft,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Center(
                        child: Text(t["time"]!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: DuebitsColors.purple)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t["reason"]!, style: TextStyle(fontSize: 13, color: DuebitsColors.textSecondary)),
                    ),
                  ],
                ),
              )),
            ],
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
