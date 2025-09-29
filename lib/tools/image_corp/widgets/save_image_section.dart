import 'package:flutter/material.dart';

/// 保存图片区域组件
class SaveImageSection extends StatelessWidget {
  final VoidCallback onSave;
  final String saveFormat;

  const SaveImageSection({
    super.key,
    required this.onSave,
    required this.saveFormat,
  });

  @override
  Widget build(BuildContext context) {
    return // 保存按钮
    Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF56ab2f), Color(0xFFa8e6cf)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF56ab2f).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onSave,
        icon: const Icon(Icons.save, size: 22),
        label: const Text(
          '保存图片',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
