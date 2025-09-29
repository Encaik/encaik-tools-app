import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:image_cropper/image_cropper.dart';

// 导入子组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';
import 'widgets/crop_action_buttons.dart';
import 'widgets/image_display_card.dart';
import 'widgets/save_image_section.dart';
import 'widgets/pick_image_section.dart';

class ImageCorp extends StatefulWidget {
  const ImageCorp({super.key});

  @override
  State<ImageCorp> createState() => _ImageCorpState();
}

class _ImageCorpState extends State<ImageCorp> {
  final String _saveFormat = 'PNG'; // 默认保存格式
  String? _imagePath;
  String? _croppedImagePath;
  bool _isCircleGenerated = false; // 标记是否已生成圆形图片

  /// 手动裁剪图片（支持移动、缩放、选择区域）
  Future<CroppedFile?> _cropImageManually(String imagePath) async {
    return await ImageCropper().cropImage(
      sourcePath: imagePath,
      // 配置裁剪参数
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        // Android配置
        AndroidUiSettings(
          toolbarTitle: '调整图片',
          toolbarColor: Colors.deepPurple,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true, // 锁定正方形比例（确保后续能裁成圆形）
          hideBottomControls: false,
          activeControlsWidgetColor: Colors.deepPurple,
        ),
        // iOS配置
        IOSUiSettings(
          title: '调整图片',
          minimumAspectRatio: 1.0,
          aspectRatioLockEnabled: true, // 锁定比例
        ),
      ],
    );
  }

  /// 选择图片后进入手动裁剪界面
  Future<void> _pickImage() async {
    try {
      // 选择图片
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        allowCompression: false,
      );

      if (result != null &&
          result.files.isNotEmpty &&
          result.files.first.path != null) {
        final String imagePath = result.files.first.path!;
        // 调用手动裁剪工具
        final croppedFile = await _cropImageManually(imagePath);
        if (croppedFile != null) {
          setState(() {
            _imagePath = imagePath; // 保留原图路径
            _croppedImagePath = croppedFile.path; // 手动裁剪后的路径
          });
        }
      }
    } catch (e) {
      log('选择/裁剪图片失败: $e');
      if (mounted) Msg.showSnackBar(context, '操作失败: $e');
    }
  }

  /// 读取图片数据
  Future<Uint8List> _readImageBytes(String imagePath) async {
    final imageFile = File(imagePath);
    return await imageFile.readAsBytes();
  }

  /// 保存图片数据
  Future<String> _saveImageBytes(Uint8List bytes, String fileName) async {
    final Directory tempDir = Directory.systemTemp;
    final String filePath = '${tempDir.path}/$fileName';
    final File file = File(filePath);
    await file.writeAsBytes(bytes);
    return filePath;
  }

  /// 将手动裁剪后的正方形图片转为圆形（保留透明背景）
  Future<void> _convertToCircle() async {
    if (_croppedImagePath == null) {
      Msg.showSnackBar(context, '请先调整图片区域');
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // 读取手动裁剪后的图片
      final Uint8List imageBytes = await _readImageBytes(_croppedImagePath!);
      final img.Image? squareImage = img.decodeImage(imageBytes);
      if (squareImage == null) throw Exception('图片解码失败');

      // 生成圆形图片（基于用户选择的正方形区域）
      final int size = squareImage.width; // 手动裁剪已确保是正方形
      final img.Image circleImage = img.Image(
        width: size,
        height: size,
        numChannels: 4,
      );

      // 绘制圆形遮罩（和原逻辑一致）
      final int radius = size ~/ 2;
      for (int y = 0; y < size; y++) {
        for (int x = 0; x < size; x++) {
          final int dx = x - radius;
          final int dy = y - radius;
          if (dx * dx + dy * dy <= radius * radius) {
            circleImage.setPixel(x, y, squareImage.getPixel(x, y));
          } else {
            circleImage.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
          }
        }
      }

      // 保存最终圆形图片
      final String fileName =
          'final_circle_${DateTime.now().millisecondsSinceEpoch}.png';
      final String filePath = await _saveImageBytes(
        img.encodePng(circleImage),
        fileName,
      );

      if (mounted) Navigator.of(context).pop();
      setState(() {
        _croppedImagePath = filePath;
        _isCircleGenerated = true;
      });
      if (mounted) Msg.showSnackBar(context, '已生成圆形图片');
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      log('生成圆形失败: $e');
      if (mounted) Msg.showSnackBar(context, '处理失败: $e');
    }
  }

  /// 保存图片
  Future<void> _saveCroppedImage() async {
    if (_croppedImagePath == null) {
      Msg.showSnackBar(context, '请先裁切图片');
      return;
    }

    try {
      // 检查权限
      if (!await _checkAndRequestPermissions()) {
        if (mounted) {
          Msg.showSnackBar(context, '需要存储权限才能保存图片');
        }
        return;
      }

      // 选择保存格式
      final String? selectedFormat = await _showSaveFormatDialog();
      if (selectedFormat == null) return;

      // 显示加载框
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );
      }

      // 处理图片（解码、格式转换）
      final Uint8List imageBytes = await _readImageBytes(_croppedImagePath!);
      final img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('无法解码图片');
      }

      Uint8List encodedBytes;
      if (selectedFormat == 'PNG') {
        encodedBytes = img.encodePng(image);
      } else {
        // JPG处理（添加白色背景）
        final img.Image jpgImage = img.Image(
          width: image.width,
          height: image.height,
        );
        for (int y = 0; y < image.height; y++) {
          for (int x = 0; x < image.width; x++) {
            final img.Pixel pixel = image.getPixel(x, y);
            jpgImage.setPixel(
              x,
              y,
              pixel.a == 0 ? img.ColorRgb8(255, 255, 255) : pixel,
            );
          }
        }
        encodedBytes = img.encodeJpg(jpgImage, quality: 95);
      }

      // 获取公共图片目录（相册可识别）
      final String savePath = await _getPublicImagePath(
        format: selectedFormat.toLowerCase(),
      );

      // 保存图片到公共目录
      final File saveFile = File(savePath);
      await saveFile.writeAsBytes(encodedBytes);

      // 通知系统扫描文件（确保相册立即显示）
      await _notifySystem(savePath);

      // 关闭加载框并提示
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        Msg.showSnackBar(context, '图片已保存到相册\n路径: $savePath');
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      log('保存失败: $e');
      if (mounted) {
        Msg.showSnackBar(context, '保存失败: ${e.toString()}');
      }
    }
  }

  // 获取公共图片目录（适配Android 10+分区存储）
  Future<String> _getPublicImagePath({required String format}) async {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String fileName = 'image_$timestamp.$format';

    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 29) {
        // Android 10+（分区存储）
        // 获取公共Pictures目录
        final Directory publicDir = Directory('/storage/emulated/0/Pictures');
        // 公共目录路径：/storage/emulated/0/Pictures/你的应用名
        final String appDir = '${publicDir.path}/Tools';
        final Directory dir = Directory(appDir);
        if (!await dir.exists()) await dir.create(recursive: true);
        return '${dir.path}/$fileName';
      } else {
        // Android 9及以下
        // 直接使用公共Pictures目录
        // 获取公共Pictures目录
        final Directory publicDir = Directory('/storage/emulated/0/Pictures');
        // 公共目录路径：/storage/emulated/0/Pictures/你的应用名
        final String appDir = '${publicDir.path}/Tools';
        final Directory dir = Directory(appDir);
        if (!await dir.exists()) await dir.create(recursive: true);
        return '${dir.path}/$fileName';
      }
    } else if (Platform.isIOS) {
      // iOS保存到相册目录（需权限）
      final Directory tempDir = await getTemporaryDirectory();
      final String tempPath = '${tempDir.path}/$fileName';
      // 后续通过相册API保存到系统相册
      return tempPath;
    }

    // 其他平台（桌面）
    final Directory docDir = await getApplicationDocumentsDirectory();
    return '${docDir.path}/$fileName';
  }

  // 通知系统扫描文件（确保相册识别）
  Future<void> _notifySystem(String path) async {
    if (Platform.isAndroid) {
      // 使用media_scanner插件通知系统
      await MediaScanner.loadMedia(path: path);
    }
  }

  // 权限检查（适配不同系统版本）
  Future<bool> _checkAndRequestPermissions() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+
        return await Permission.photos.isGranted ||
            await Permission.photos.request().isGranted;
      } else if (androidInfo.version.sdkInt >= 29) {
        // Android 10-12
        return await Permission.storage.isGranted ||
            await Permission.storage.request().isGranted;
      } else {
        // Android 9及以下
        return await Permission.storage.isGranted ||
            await Permission.storage.request().isGranted;
      }
    } else if (Platform.isIOS) {
      return await Permission.photosAddOnly.isGranted ||
          await Permission.photosAddOnly.request().isGranted;
    }
    return true;
  }

  Future<String?> _showSaveFormatDialog() {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择格式'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'PNG'),
            child: const Text('PNG'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'JPG'),
            child: const Text('JPG'),
          ),
        ],
      ),
    );
  }

  /// 移除图片
  void _removeImage() {
    setState(() {
      _imagePath = null;
      _croppedImagePath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: '图片裁切'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 80), // 增加底部边距
        child: Column(
          children: <Widget>[
            // 1. 原始图片（可选显示）
            if (_imagePath != null && _croppedImagePath == null) ...[
              ImageDisplayCard(
                imagePath: _imagePath,
                title: '原始图片',
                icon: Icons.image,
                gradientColors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                isCircular: false,
              ),
            ],

            // 2. 手动调整后的区域（正方形）
            if (_croppedImagePath != null && !_isCircleGenerated) ...[
              ImageDisplayCard(
                imagePath: _croppedImagePath,
                title: '调整后的区域',
                icon: Icons.crop,
                gradientColors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                isCircular: false,
              ),
              const SizedBox(height: 20),
              CropActionButtons(
                onCrop: _convertToCircle,
                onRemove: _removeImage,
              ),
              const SizedBox(height: 20),
              // 进入手动裁剪按钮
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
                  onPressed: () => _cropImageManually(_imagePath!).then((file) {
                    if (file != null) {
                      setState(() {
                        _croppedImagePath = file.path;
                      });
                    }
                  }),
                  icon: const Icon(Icons.refresh, size: 22),
                  label: const Text(
                    '重新调整图片区域',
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

            // 3. 最终圆形图片
            if (_croppedImagePath != null && _isCircleGenerated) ...[
              ImageDisplayCard(
                imagePath: _croppedImagePath,
                title: '圆形图片',
                icon: Icons.check_circle,
                gradientColors: const [Color(0xFF4facfe), Color(0xFF00f2fe)],
                isCircular: true,
              ),
              const SizedBox(height: 20),
              SaveImageSection(
                onSave: _saveCroppedImage,
                saveFormat: _saveFormat,
              ),
            ],

            // 4. 初始状态：选择图片
            if (_imagePath == null) ...[
              PickImageSection(onPickImage: _pickImage),
            ],
          ],
        ),
      ),
    );
  }
}
