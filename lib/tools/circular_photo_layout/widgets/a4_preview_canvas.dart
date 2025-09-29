import 'package:flutter/material.dart';
import 'dart:io';

/// A4预览画布组件
class A4PreviewCanvas extends StatelessWidget {
  final String imagePath;
  final VoidCallback onReturn;

  const A4PreviewCanvas({
    super.key,
    required this.imagePath,
    required this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 返回按钮
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onReturn,
            icon: const Icon(Icons.arrow_back, color: Colors.grey),
            label: const Text('返回编辑', style: TextStyle(color: Colors.grey)),
          ),
        ),

        // A4预览标题
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'A4排版预览',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),

        // A4纸张预览（带阴影效果模拟纸张）
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: AspectRatio(
            // A4比例 210:297
            aspectRatio: 210 / 297,
            child: Image.file(File(imagePath), fit: BoxFit.contain),
          ),
        ),

        // 提示文字
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            '尺寸: 210mm × 297mm (A4)\n圆形照片直径: 62mm',
            style: TextStyle(fontSize: 14, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
