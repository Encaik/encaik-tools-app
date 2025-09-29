import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';

/// 图片显示卡片组件
class ImageDisplayCard extends StatelessWidget {
  final String? imagePath;
  final String title;
  final IconData icon;
  final List<Color> gradientColors;
  final bool isCircular;
  final double imageSize;

  const ImageDisplayCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.icon,
    required this.gradientColors,
    this.isCircular = false,
    this.imageSize = 200,
  });

  @override
  Widget build(BuildContext context) {
    if (imagePath == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // 图片标题
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: gradientColors),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // 图片容器
          Container(
            decoration: BoxDecoration(
              borderRadius: isCircular ? null : BorderRadius.circular(16),
              shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isCircular ? 0.15 : 0.1,
                  ),
                  blurRadius: isCircular ? 20 : 15,
                  offset: Offset(0, isCircular ? 10 : 6),
                ),
              ],
            ),
            child: isCircular
                ? ClipOval(
                    child: kIsWeb
                        ? Image.network(
                            imagePath!,
                            width: imageSize,
                            height: imageSize,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(imagePath!),
                            width: imageSize,
                            height: imageSize,
                            fit: BoxFit.cover,
                          ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: kIsWeb
                        ? Image.network(
                            imagePath!,
                            width: imageSize,
                            height: imageSize,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(imagePath!),
                            width: imageSize,
                            height: imageSize,
                            fit: BoxFit.cover,
                          ),
                  ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
