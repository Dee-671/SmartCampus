import 'package:flutter/material.dart';
import '../../models/quiz_models.dart';

class QuizResultScreen extends StatelessWidget {
  final QuizAttemptResult result;
  final Quiz quiz;

  const QuizResultScreen({super.key, required this.result, required this.quiz});

  @override
  Widget build(BuildContext context) {
    double percentage = (result.score / result.total) * 100;
    bool isPassed = percentage >= 40.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Celebration Icon
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: (isPassed ? Colors.green : Colors.orange).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPassed ? Icons.emoji_events : Icons.sentiment_satisfied_alt,
                  size: 80,
                  color: isPassed ? Colors.green : Colors.orange,
                ),
              ),
              const SizedBox(height: 32),
              
              // Congratulatory Text
              Text(
                isPassed ? "Great Job!" : "Nice Try!",
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF2D3142)),
              ),
              const SizedBox(height: 8),
              Text(
                "You have completed your monthly quiz.",
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
              
              const SizedBox(height: 48),

              // Score Card
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                child: Column(
                  children: [
                    const Text("YOUR SCORE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5, color: Colors.grey)),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          result.score.toInt().toString(),
                          style: TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: isPassed ? const Color(0xFF5A7BFF) : Colors.orange),
                        ),
                        Text(
                          " / ${result.total}",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    
                    // Simple Stats (Correct/Incorrect - Placeholder logic)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem("Accuracy", "${percentage.toInt()}%", Colors.blue),
                        _buildStatItem("Attempt Status", "Completed", Colors.green),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // Action Buttons
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5A7BFF),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text("Back to Dashboard", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
