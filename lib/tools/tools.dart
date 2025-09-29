import 'circular_photo_layout/circular_photo_layout.dart';
import 'package:flutter/material.dart';
import 'image_corp/image_corp.dart';
import 'random_avatar/random_avatar.dart';
import 'status_card/status_card.dart';
import 'color_channel_separator/color_channel_separator.dart';

/// 工具数据模型
class ToolItem {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Widget Function() pageBuilder;

  const ToolItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.pageBuilder,
  });
}

/// 工具配置列表
class ToolConfig {
  static final List<ToolItem> tools = [
    ToolItem(
      id: 'image_corp',
      name: '图片裁切',
      description: '将图片裁切为圆形',
      icon: Icons.crop,
      color: Colors.blue,
      pageBuilder: () => const ImageCorp(),
    ),
    ToolItem(
      id: 'circular_photo_layout',
      name: '照片A4排版',
      description: '将圆形照片排列在A4纸上',
      icon: Icons.grid_on,
      color: Colors.green,
      pageBuilder: () => const CircularPhotoLayout(),
    ),
    ToolItem(
      id: 'random_avatar',
      name: '随机头像生成',
      description: '生成现代风格的随机头像',
      icon: Icons.face,
      color: Colors.purple,
      pageBuilder: () => const RandomAvatar(),
    ),
    ToolItem(
      id: 'status_card',
      name: '状态打卡卡片',
      description: '生成可分享的个人状态打卡卡片',
      icon: Icons.card_membership,
      color: Colors.orange,
      pageBuilder: () => const StatusCard(),
    ),
    ToolItem(
      id: 'color_channel_separator',
      name: '颜色通道分离',
      description: '分离图片中的红、绿、蓝、黄色通道',
      icon: Icons.color_lens,
      color: Colors.red,
      pageBuilder: () => const ColorChannelSeparator(),
    ),
  ];
}

/// 主工具页面
class Tools extends StatelessWidget {
  const Tools({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(title),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            childAspectRatio: 1,
          ),
          itemCount: ToolConfig.tools.length,
          itemBuilder: (context, index) {
            final tool = ToolConfig.tools[index];
            return _buildToolCard(context, tool);
          },
        ),
      ),
    );
  }

  /// 构建工具卡片
  Widget _buildToolCard(BuildContext context, ToolItem tool) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _navigateToTool(context, tool),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tool.color.withValues(alpha: 0.1),
                tool.color.withValues(alpha: 0.05),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tool.icon, size: 36, color: tool.color),
              const SizedBox(height: 8),
              Text(
                tool.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                tool.description,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 导航到工具页面
  void _navigateToTool(BuildContext context, ToolItem tool) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => tool.pageBuilder()),
    );
  }
}
