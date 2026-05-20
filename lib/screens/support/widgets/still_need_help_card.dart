import 'package:flutter/material.dart';

class StillNeedHelpCard extends StatelessWidget {
  final VoidCallback onContactSupport;

  const StillNeedHelpCard({super.key, required this.onContactSupport});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF5A7BFF).withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF5A7BFF).withOpacity(0.1)),
      ),
      child: Column(
        children: [
          const Text(
            'Still need help?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF5A7BFF)),
          ),
          const SizedBox(height: 8),
          const Text(
            'If you can\'t find what you\'re looking for, our support team is here to assist.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onContactSupport,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5A7BFF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'Contact Support',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
