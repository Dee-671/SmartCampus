import 'package:flutter/material.dart';

class SupportEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const SupportEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.help_center_outlined, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}
