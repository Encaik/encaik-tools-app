import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:developer';
import 'package:image/image.dart' as img;

// 导入工具和组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';

class ColorChannelSeparator extends StatefulWidget {
  const ColorChannelSeparator({super.key});

  @override
  State<ColorChannelSeparator> createState() => _ColorChannelSeparatorState();
}

class _ColorChannelSeparatorState extends State<ColorChannelSeparator> {
  // 原始图片路径
  String? _originalImagePath;

  // 处理后的图片路径
  String? _redChannelPath;
  String? _greenChannelPath;
  String? _blueChannelPath;
  String? _yellowChannelPath;

  // 处理状态
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
  }

  /// 选择图片
  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _originalImagePath = file.path;
            // 重置处理结果
            _redChannelPath = null;
            _greenChannelPath = null;
            _blueChannelPath = null;
            _yellowChannelPath = null;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        Msg.showSnackBar(context, '选择图片失败: $e');
      }
    }
  }

  /// 处理图片，分离颜色通道
  Future<void> _processImage() async {
    if (_originalImagePath == null || _isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // 显示加载对话框
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );
      }

      // 读取原始图片
      final File imageFile = File(_originalImagePath!);
      final Uint8List bytes = await imageFile.readAsBytes();
      final img.Image? originalImage = img.decodeImage(bytes);

      if (originalImage == null) {
        throw Exception('无法解码图片');
      }

      // 创建颜色通道分离图片
      final img.Image redChannel = _createRedChannel(originalImage);
      final img.Image greenChannel = _createGreenChannel(originalImage);
      final img.Image blueChannel = _createBlueChannel(originalImage);
      final img.Image yellowChannel = _createYellowChannel(originalImage);

      // 保存处理后的图片到临时目录
      final Directory tempDir = await getTemporaryDirectory();

      final String redPath =
          '${tempDir.path}/red_channel_${DateTime.now().millisecondsSinceEpoch}.png';
      final String greenPath =
          '${tempDir.path}/green_channel_${DateTime.now().millisecondsSinceEpoch}.png';
      final String bluePath =
          '${tempDir.path}/blue_channel_${DateTime.now().millisecondsSinceEpoch}.png';
      final String yellowPath =
          '${tempDir.path}/yellow_channel_${DateTime.now().millisecondsSinceEpoch}.png';

      await File(redPath).writeAsBytes(img.encodePng(redChannel));
      await File(greenPath).writeAsBytes(img.encodePng(greenChannel));
      await File(bluePath).writeAsBytes(img.encodePng(blueChannel));
      await File(yellowPath).writeAsBytes(img.encodePng(yellowChannel));

      setState(() {
        _redChannelPath = redPath;
        _greenChannelPath = greenPath;
        _blueChannelPath = bluePath;
        _yellowChannelPath = yellowPath;
        _isProcessing = false;
      });

      // 关闭加载对话框
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });

      // 关闭加载对话框
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (mounted) {
        Msg.showSnackBar(context, '处理图片失败: $e');
      }

      log('处理图片失败: $e');
    }
  }

  /// 通用颜色通道处理函数
  img.Image _processColorChannel(img.Image original, String channelType) {
    final img.Image result = img.Image.from(original);

    // 颜色阈值，更高的值意味着更严格的颜色筛选
    const double threshold = 2.0;
    const double yellowThreshold = 2.2;

    // 最小颜色强度要求，确保颜色足够浓才会被保留
    const int minColorIntensity = 60;

    for (int y = 0; y < result.height; y++) {
      for (int x = 0; x < result.width; x++) {
        final pixel = result.getPixel(x, y);
        final r = (pixel.r.toDouble() * 255).toInt();
        final g = (pixel.g.toDouble() * 255).toInt();
        final b = (pixel.b.toDouble() * 255).toInt();
        final a = (pixel.a.toDouble() * 255).toInt();

        // 计算亮度 - 用于灰度转换
        final luminance = (0.299 * r + 0.587 * g + 0.114 * b).round();

        // 默认将像素设置为灰度
        int newR = luminance;
        int newG = luminance;
        int newB = luminance;
        bool keepColor = false;

        switch (channelType) {
          case 'red':
            // 红色通道：红色值必须显著高于绿色和蓝色，且红色值必须足够高
            if (r > threshold * g &&
                r > threshold * b &&
                r >= minColorIntensity) {
              keepColor = true;
              // 只保留红色，其他颜色置为0，使红色更纯净
              newR = r;
              newG = 0;
              newB = 0;
            }
            break;

          case 'green':
            // 绿色通道：绿色值必须显著高于红色和蓝色，且绿色值必须足够高
            if (g > threshold * r &&
                g > threshold * b &&
                g >= minColorIntensity) {
              keepColor = true;
              // 只保留绿色，其他颜色置为0，使绿色更纯净
              newR = 0;
              newG = g;
              newB = 0;
            }
            break;

          case 'blue':
            // 蓝色通道：蓝色值必须显著高于红色和绿色，且蓝色值必须足够高
            if (b > threshold * r &&
                b > threshold * g &&
                b >= minColorIntensity) {
              keepColor = true;
              // 只保留蓝色，其他颜色置为0，使蓝色更纯净
              newR = 0;
              newG = 0;
              newB = b;
            }
            break;

          case 'yellow':
            // 黄色通道：红色和绿色值必须都高，且显著高于蓝色，同时红绿值之和必须足够高
            if (r >= minColorIntensity &&
                g >= minColorIntensity &&
                r > yellowThreshold * b &&
                g > yellowThreshold * b &&
                (r + g) > yellowThreshold * 2 * b) {
              keepColor = true;
              // 只保留红色和绿色（组成黄色），蓝色置为0，使黄色更纯净
              newR = r;
              newG = g;
              newB = 0;
            }
            break;
        }

        // 设置像素颜色
        if (keepColor) {
          result.setPixel(x, y, img.ColorRgba8(newR, newG, newB, a));
        } else {
          result.setPixel(
            x,
            y,
            img.ColorRgba8(luminance, luminance, luminance, a),
          );
        }
      }
    }

    return result;
  }

  /// 创建红色通道图片
  img.Image _createRedChannel(img.Image original) {
    return _processColorChannel(original, 'red');
  }

  /// 创建绿色通道图片
  img.Image _createGreenChannel(img.Image original) {
    return _processColorChannel(original, 'green');
  }

  /// 创建蓝色通道图片
  img.Image _createBlueChannel(img.Image original) {
    return _processColorChannel(original, 'blue');
  }

  /// 创建黄色通道图片
  img.Image _createYellowChannel(img.Image original) {
    return _processColorChannel(original, 'yellow');
  }

  /// 保存所有通道图片
  Future<void> _saveAllChannels() async {
    if (_redChannelPath == null ||
        _greenChannelPath == null ||
        _blueChannelPath == null ||
        _yellowChannelPath == null) {
      if (mounted) {
        Msg.showSnackBar(context, '请先处理图片');
      }
      return;
    }

    try {
      // 检查权限
      final permissionGranted = await _requestStoragePermission();
      if (!permissionGranted) {
        if (mounted) {
          Msg.showSnackBar(context, '需要存储权限才能保存图片');
        }
        return;
      }

      // 获取公共图片目录
      final publicDir = await _getPublicImagePath();
      if (publicDir == null) {
        if (mounted) {
          Msg.showSnackBar(context, '无法获取公共图片目录');
        }
        return;
      }

      // 创建目标目录
      final targetDir = Directory(
        '$publicDir/ColorChannels_${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      // 复制文件到公共目录
      final redFile = File(_redChannelPath!);
      final greenFile = File(_greenChannelPath!);
      final blueFile = File(_blueChannelPath!);
      final yellowFile = File(_yellowChannelPath!);

      final redTargetPath = '${targetDir.path}/red_channel.png';
      final greenTargetPath = '${targetDir.path}/green_channel.png';
      final blueTargetPath = '${targetDir.path}/blue_channel.png';
      final yellowTargetPath = '${targetDir.path}/yellow_channel.png';

      await redFile.copy(redTargetPath);
      await greenFile.copy(greenTargetPath);
      await blueFile.copy(blueTargetPath);
      await yellowFile.copy(yellowTargetPath);

      // 通知媒体扫描器更新
      await MediaScanner.loadMedia(path: redTargetPath);
      await MediaScanner.loadMedia(path: greenTargetPath);
      await MediaScanner.loadMedia(path: blueTargetPath);
      await MediaScanner.loadMedia(path: yellowTargetPath);

      if (mounted) {
        Msg.showSnackBar(context, '所有通道图片已保存到: ${targetDir.path}');
      }
    } catch (e) {
      if (mounted) {
        Msg.showSnackBar(context, '保存图片失败: $e');
      }
      log('保存图片失败: $e');
    }
  }

  /// 请求存储权限
  Future<bool> _requestStoragePermission() async {
    // 检查 Android 版本
    if (Platform.isAndroid) {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;

      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+ 需要照片和视频权限
        final status = await Permission.photos.request();
        return status.isGranted;
      } else {
        // Android 12 及以下需要存储权限
        final status = await Permission.storage.request();
        return status.isGranted;
      }
    } else if (Platform.isIOS) {
      final status = await Permission.photos.request();
      return status.isGranted;
    }

    return false;
  }

  /// 获取公共图片路径
  Future<String?> _getPublicImagePath() async {
    try {
      if (Platform.isAndroid) {
        final directory = await getExternalStorageDirectory();
        if (directory != null) {
          // 通常为 /storage/emulated/0/Android/data/com.example.app/files
          // 我们需要获取 /storage/emulated/0/Pictures
          final String newPath = directory.path.replaceAll(
            RegExp(r'Android/data/.*?/files'),
            'Pictures',
          );
          return newPath;
        }
      } else if (Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        return directory.path;
      }
    } catch (e) {
      log('获取公共图片路径失败: $e');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: '颜色通道分离'),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 选择图片按钮
              _buildSelectImageButton(),
              const SizedBox(height: 20),

              // 原始图片预览
              if (_originalImagePath != null) ...[
                _buildImagePreview('原始图片', _originalImagePath!),
                const SizedBox(height: 20),

                // 处理图片按钮
                _buildProcessButton(),
                const SizedBox(height: 20),
              ],

              // 处理结果预览
              if (_redChannelPath != null) ...[
                _buildImagePreview('红色通道', _redChannelPath!),
                const SizedBox(height: 16),
              ],

              if (_greenChannelPath != null) ...[
                _buildImagePreview('绿色通道', _greenChannelPath!),
                const SizedBox(height: 16),
              ],

              if (_blueChannelPath != null) ...[
                _buildImagePreview('蓝色通道', _blueChannelPath!),
                const SizedBox(height: 16),
              ],

              if (_yellowChannelPath != null) ...[
                _buildImagePreview('黄色通道', _yellowChannelPath!),
                const SizedBox(height: 20),

                // 保存所有通道按钮
                _buildSaveAllButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 选择图片按钮
  Widget _buildSelectImageButton() {
    return ElevatedButton(
      onPressed: _pickImage,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: const Color(0xFF1565C0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_library, color: Colors.white),
          SizedBox(width: 8),
          Text(
            '选择图片',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // 处理图片按钮
  Widget _buildProcessButton() {
    return ElevatedButton(
      onPressed: _isProcessing ? null : _processImage,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: const Color(0xFF4CAF50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _isProcessing
          ? const CircularProgressIndicator(color: Colors.white)
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.color_lens, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  '分离颜色通道',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
    );
  }

  // 保存所有通道按钮
  Widget _buildSaveAllButton() {
    return ElevatedButton(
      onPressed: _saveAllChannels,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: const Color(0xFFFF9800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.save_alt, color: Colors.white),
          SizedBox(width: 8),
          Text(
            '保存所有通道图片',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // 图片预览
  Widget _buildImagePreview(String title, String imagePath) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 标题
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF1565C0),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // 图片
          ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            child: Image.file(
              File(imagePath),
              fit: BoxFit.contain,
              height: 300,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 300,
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(
                      Icons.image_not_supported,
                      color: Colors.grey,
                      size: 50,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
