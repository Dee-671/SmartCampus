import 'package:flutter/material.dart';
import '../../../models/support_model.dart';

class FAQCard extends StatelessWidget {
  final FAQModel faq;
  final bool isAdmin;
  final Function(int, String) onFeedback;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const FAQCard({
    super.key,
    required this.faq,
    required this.isAdmin,
    required this.onFeedback,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: Colors.white10) : null,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Row(
            children: [
              if (faq.isImportant)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.star, color: Colors.amber, size: 16),
                ),
              Expanded(
                child: Text(
                  faq.question,
                  style: TextStyle(
                    fontWeight: FontWeight.bold, 
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              if (faq.isTrending)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Trending',
                    style: TextStyle(fontSize: 8, color: Colors.orange, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          subtitle: Text(
            faq.category,
            style: TextStyle(fontSize: 10, color: isDark ? Colors.blue.shade300 : Colors.blue.shade700, fontWeight: FontWeight.bold),
          ),
          iconColor: isDark ? Colors.white70 : Colors.grey,
          collapsedIconColor: isDark ? Colors.white70 : Colors.grey,
          childrenPadding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                faq.answer,
                style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade800, height: 1.5),
              ),
            ),
          const Divider(),
          Row(
            children: [
              const Text('Was this helpful?', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const Spacer(),
              _buildFeedbackBtn(
                Icons.thumb_up_alt_outlined,
                '(${faq.likes})',
                () => onFeedback(faq.id, 'helpful'),
              ),
              const SizedBox(width: 8),
              _buildFeedbackBtn(
                Icons.thumb_down_alt_outlined,
                '(${faq.dislikes})',
                () => onFeedback(faq.id, 'not_helpful'),
              ),
            ],
          ),
          if (isAdmin) ...[
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit, size: 16, color: Colors.indigo),
                  label: const Text('Edit', style: TextStyle(color: Colors.indigo)),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                  label: const Text('Delete', style: TextStyle(color: Colors.red)),
                ),
              ],
            )
          ],
        ],
      ),
      ),
    );
  }

  Widget _buildFeedbackBtn(IconData icon, String count, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 4),
          Text(count, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}
