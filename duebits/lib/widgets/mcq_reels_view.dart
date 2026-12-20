import 'dart:async';
import 'package:flutter/material.dart';
import '../models/quiz_model.dart';
import '../data/quiz_data.dart';
import '../theme/duebits_theme.dart';

class MCQReelsView extends StatefulWidget {
  final VoidCallback? onClose;

  const MCQReelsView({super.key, this.onClose});

  @override
  State<MCQReelsView> createState() => _MCQReelsViewState();
}

class _MCQReelsViewState extends State<MCQReelsView> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (quizData.isEmpty) {
      return Center(
        child: Text(
          'No quiz cards available.',
          style: TextStyle(color: DuebitsColors.textSecondary),
        ),
      );
    }

    return Column(
      children: [
        // Top bar with close and navigation
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 8),
          child: Row(
            children: [
              // Card counter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: DuebitsColors.greenPriSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_currentPage + 1} / ${quizData.length}',
                  style: TextStyle(
                    color: DuebitsColors.greenPri,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Progress bar
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (_currentPage + 1) / quizData.length,
                    backgroundColor: DuebitsColors.bgInput,
                    valueColor: AlwaysStoppedAnimation<Color>(DuebitsColors.greenPri),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Navigation buttons
              _navButton(Icons.arrow_back_rounded, _currentPage > 0, () {
                _pageController.previousPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              }),
              const SizedBox(width: 6),
              _navButton(Icons.arrow_forward_rounded, _currentPage < quizData.length - 1, () {
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              }),
              if (widget.onClose != null) ...[
                const SizedBox(width: 12),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: widget.onClose,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: DuebitsColors.bgInput,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: DuebitsColors.border),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: DuebitsColors.textMuted,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Horizontal PageView for cards
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.horizontal,
            itemCount: quizData.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final quiz = quizData[index];
              return MCQReelCard(
                key: ValueKey(quiz.id),
                quiz: quiz,
                index: index + 1,
                total: quizData.length,
                onNext: () {
                  if (index < quizData.length - 1) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _navButton(IconData icon, bool enabled, VoidCallback onTap) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: enabled ? DuebitsColors.bgInput : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: enabled ? DuebitsColors.border : DuebitsColors.border.withOpacity(0.3),
            ),
          ),
          child: Icon(
            icon,
            color: enabled ? DuebitsColors.textSecondary : DuebitsColors.textMuted.withOpacity(0.3),
            size: 16,
          ),
        ),
      ),
    );
  }
}

class MCQReelCard extends StatefulWidget {
  final QuizCard quiz;
  final int index;
  final int total;
  final VoidCallback onNext;

  const MCQReelCard({
    super.key,
    required this.quiz,
    required this.index,
    required this.total,
    required this.onNext,
  });

  @override
  State<MCQReelCard> createState() => _MCQReelCardState();
}

class _MCQReelCardState extends State<MCQReelCard> with SingleTickerProviderStateMixin {
  String? _selectedLetter;
  bool _answered = false;
  late int _timeLeft;
  Timer? _timer;
  bool _timeUp = false;
  late AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _timeLeft = widget.quiz.thinkingTime;
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timeLeft > 1) {
          _timeLeft--;
        } else {
          _timeLeft = 0;
          _timeUp = true;
          _answered = true;
          _timer?.cancel();
          _fadeController.forward();
        }
      });
    });
  }

  void _handleOptionTap(String letter) {
    if (_answered) return;
    _timer?.cancel();
    setState(() {
      _selectedLetter = letter;
      _answered = true;
    });
    _fadeController.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;
    final ans = quiz.answer;
    final isCorrect = _selectedLetter == ans.correct;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 620),
        decoration: BoxDecoration(
          color: DuebitsColors.bgCard.withOpacity(0.95),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: DuebitsColors.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              // Header Row
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: DuebitsColors.greenPriSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        quiz.cardNumber,
                        style: TextStyle(
                          color: DuebitsColors.greenPri,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      quiz.topic,
                      style: TextStyle(
                        color: DuebitsColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    // Difficulty badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getDifficultyColor(quiz.difficulty).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _getDifficultyColor(quiz.difficulty).withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        quiz.difficulty,
                        style: TextStyle(
                          color: _getDifficultyColor(quiz.difficulty),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    // Timer badge
                    if (!_answered) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _timeLeft <= 3 ? DuebitsColors.red : DuebitsColors.greenPri,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: (_timeLeft <= 3 ? DuebitsColors.red : DuebitsColors.greenPri)
                                  .withOpacity(0.3),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.timer_outlined, size: 13, color: DuebitsColors.bgVoid),
                            const SizedBox(width: 4),
                            Text(
                              '${_timeLeft}s',
                              style: TextStyle(
                                color: DuebitsColors.bgVoid,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Scrollable card body — no conflict since PageView is horizontal
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card Type tag
                      Text(
                        quiz.cardType.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Title
                      Text(
                        quiz.title,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Question Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: DuebitsColors.border),
                        ),
                        child: Text(
                          quiz.question,
                          style: TextStyle(
                            fontSize: 15,
                            color: DuebitsColors.textPrimary,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── MCQ Options ──
                      ...quiz.options.map((opt) {
                        final letter = opt.substring(0, 1);
                        final optionText = opt.substring(3);
                        return _buildOptionButton(letter, optionText, ans.correct);
                      }),
                      const SizedBox(height: 8),

                      // ── Fade-in explanation panels ──
                      FadeTransition(
                        opacity: _fadeController,
                        child: SizeTransition(
                          sizeFactor: CurvedAnimation(
                            parent: _fadeController,
                            curve: Curves.easeInOut,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildExplanationPanel(isCorrect, ans),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Action Row
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: DuebitsColors.border, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _answered
                            ? (_timeUp
                                ? "Time's up! Study the tip below! 💡"
                                : (isCorrect ? 'Correct! 🎉 Swipe or tap → for next.' : 'Study the tip below! 💡'))
                            : 'Select an option to reveal the answer.',
                        style: TextStyle(
                          color: _answered
                              ? (isCorrect ? DuebitsColors.greenPri : DuebitsColors.orange)
                              : DuebitsColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_answered)
                      ElevatedButton.icon(
                        onPressed: widget.onNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DuebitsColors.greenPri,
                          foregroundColor: DuebitsColors.bgVoid,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text(
                          'Next',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionButton(String letter, String text, String correctLetter) {
    final isSelected = _selectedLetter == letter;
    final isThisCorrect = letter == correctLetter;

    Color borderColor = DuebitsColors.border;
    Color? bgColor = Colors.transparent;
    Color textColor = DuebitsColors.textPrimary;
    Widget? icon;

    if (_answered) {
      if (isThisCorrect) {
        borderColor = DuebitsColors.greenPri;
        bgColor = DuebitsColors.greenPriSoft.withOpacity(0.2);
        textColor = DuebitsColors.greenPri;
        icon = Icon(Icons.check_circle_rounded, color: DuebitsColors.greenPri, size: 16);
      } else if (isSelected) {
        borderColor = DuebitsColors.red;
        bgColor = DuebitsColors.red.withOpacity(0.08);
        textColor = DuebitsColors.red;
        icon = Icon(Icons.cancel_rounded, color: DuebitsColors.red, size: 16);
      } else {
        textColor = DuebitsColors.textMuted;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MouseRegion(
        cursor: _answered ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => _handleOptionTap(letter),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isThisCorrect ? DuebitsColors.greenPri : DuebitsColors.red)
                        : (_answered ? Colors.transparent : DuebitsColors.bgInput),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : (_answered ? DuebitsColors.border : DuebitsColors.textSecondary.withOpacity(0.3)),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      letter,
                      style: TextStyle(
                        color: isSelected ? DuebitsColors.bgVoid : textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: isSelected || (isThisCorrect && _answered)
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  icon,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExplanationPanel(bool isCorrect, QuizAnswer ans) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Explanation Box
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isCorrect ? DuebitsColors.greenPriSoft.withOpacity(0.1) : DuebitsColors.orangeSoft.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCorrect ? DuebitsColors.greenPri.withOpacity(0.2) : DuebitsColors.orange.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isCorrect ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
                    color: isCorrect ? DuebitsColors.greenPri : DuebitsColors.orange,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isCorrect ? 'Correct Explanation' : 'Concept Explanation',
                    style: TextStyle(
                      color: isCorrect ? DuebitsColors.greenPri : DuebitsColors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ans.explanation,
                style: TextStyle(
                  fontSize: 13,
                  color: DuebitsColors.textPrimary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Interview Tip
        _buildInfoSubCard(
          icon: Icons.lightbulb_outline_rounded,
          iconColor: DuebitsColors.amber,
          title: 'INTERVIEW TIP',
          content: ans.interviewTip,
        ),
        const SizedBox(height: 10),

        // Real-World Usage
        _buildInfoSubCard(
          icon: Icons.business_center_outlined,
          iconColor: DuebitsColors.blue,
          title: 'REAL-WORLD USAGE',
          content: ans.realWorldUsage,
        ),
      ],
    );
  }

  Widget _buildInfoSubCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DuebitsColors.bgInput,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 16),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: iconColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 12.5,
              color: DuebitsColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy':
        return DuebitsColors.greenPri;
      case 'medium':
        return DuebitsColors.orange;
      case 'hard':
        return DuebitsColors.red;
      default:
        return DuebitsColors.textSecondary;
    }
  }
}
