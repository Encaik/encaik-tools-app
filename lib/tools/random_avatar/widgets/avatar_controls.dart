import 'package:flutter/material.dart';

class AvatarControls extends StatelessWidget {
  final Function(String) onStyleChanged;
  final Function(int) onComplexityChanged;
  final VoidCallback onRegenerate;
  final String currentStyle;
  final int currentComplexity;

  const AvatarControls({
    super.key,
    required this.onStyleChanged,
    required this.onComplexityChanged,
    required this.onRegenerate,
    required this.currentStyle,
    required this.currentComplexity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '头像设置',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),

          // 样式选择
          const Text(
            '选择样式:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStyleButton(
                context,
                'geometric',
                '几何',
                Icons.category,
                currentStyle == 'geometric',
              ),
              _buildStyleButton(
                context,
                'pixel',
                '像素',
                Icons.grid_4x4,
                currentStyle == 'pixel',
              ),
              _buildStyleButton(
                context,
                'abstract',
                '抽象',
                Icons.blur_on,
                currentStyle == 'abstract',
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 复杂度滑块
          const Text(
            '复杂度:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          Slider(
            value: currentComplexity.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: currentComplexity.toString(),
            onChanged: (value) {
              onComplexityChanged(value.toInt());
            },
            activeColor: const Color(0xFF56ab2f),
          ),

          const SizedBox(height: 20),

          // 重新生成按钮
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4facfe).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: onRegenerate,
              icon: const Icon(Icons.refresh, size: 22),
              label: const Text(
                '重新生成',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStyleButton(
    BuildContext context,
    String style,
    String label,
    IconData icon,
    bool isSelected,
  ) {
    return GestureDetector(
      onTap: () => onStyleChanged(style),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF56ab2f) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF56ab2f).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey.shade700,
              size: 24,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey.shade700,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
