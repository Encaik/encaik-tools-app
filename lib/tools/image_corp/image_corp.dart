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

// 导入子组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';
import 'widgets/image_display_card.dart';
import 'widgets/crop_action_buttons.dart';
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

  /// 选择图片
  Future<void> _pickImage() async {
    try {
      // 使用file_picker选择图片
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        allowCompression: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _imagePath = file.path;
          });
        }
      }
    } catch (e) {
      log('选择图片失败: $e');
      if (mounted) {
        Msg.showSnackBar(context, '选择图片失败: $e');
      }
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

  /// 将图片裁切为圆形
  Future<void> _cropImageToCircle() async {
    if (_imagePath == null) {
      Msg.showSnackBar(context, '请先选择一张图片');
      return;
    }

    try {
      // 显示加载对话框
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // 读取图片数据
      final Uint8List imageBytes = await _readImageBytes(_imagePath!);

      // 解码图片
      final img.Image? originalImage = img.decodeImage(imageBytes);
      if (originalImage == null) {
        throw Exception('无法解码图片');
      }

      // 获取图片的最小边长作为圆形直径
      final int size = originalImage.width < originalImage.height
          ? originalImage.width
          : originalImage.height;

      // 创建正方形图片（居中裁切）
      final img.Image squareImage = img.copyResizeCropSquare(
        originalImage,
        size: size,
      );

      // 创建圆形遮罩
      final img.Image circleImage = img.Image(
        width: size,
        height: size,
        numChannels: 4, // 明确指定支持RGBA（包含透明度通道）
      );

      // 计算圆心和半径
      final int centerX = size ~/ 2;
      final int centerY = size ~/ 2;
      final int radius = size ~/ 2;

      // 遍历每个像素，创建圆形遮罩
      for (int y = 0; y < size; y++) {
        for (int x = 0; x < size; x++) {
          final int dx = x - centerX;
          final int dy = y - centerY;
          final int distanceSquared = dx * dx + dy * dy;

          if (distanceSquared <= radius * radius) {
            // 在圆形内的像素，保持原色
            final img.Pixel pixel = squareImage.getPixel(x, y);
            circleImage.setPixel(
              x,
              y,
              img.ColorRgba8(
                pixel.r.toInt(),
                pixel.g.toInt(),
                pixel.b.toInt(),
                pixel.a.toInt(), // 保留原图透明度
              ),
            );
          } else {
            // 在圆形外的像素，设为透明
            circleImage.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
          }
        }
      }

      // 保存裁切后的图片
      final String fileName =
          'cropped_circle_${DateTime.now().millisecondsSinceEpoch}.png';
      final String filePath = await _saveImageBytes(
        img.encodePng(circleImage, filter: img.PngFilter.none),
        fileName,
      );

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      setState(() {
        _croppedImagePath = filePath;
      });
      if (mounted) {
        Msg.showSnackBar(context, '图片裁切完成！');
      }
    } catch (e) {
      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
      log('裁切图片失败: $e');
      if (mounted) {
        Msg.showSnackBar(context, '裁切图片失败: $e');
      }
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
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 80.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // 原始图片显示区域
            if (_imagePath != null) ...[
              ImageDisplayCard(
                imagePath: _imagePath,
                title: '原始图片',
                icon: Icons.image,
                gradientColors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                isCircular: false,
                imageSize: 200,
              ),

              // 操作按钮区域
              CropActionButtons(
                onCrop: _cropImageToCircle,
                onRemove: _removeImage,
              ),
            ],

            // 裁切后的图片显示区域
            if (_croppedImagePath != null) ...[
              ImageDisplayCard(
                imagePath: _croppedImagePath,
                title: '裁切完成',
                icon: Icons.check_circle,
                gradientColors: const [Color(0xFF4facfe), Color(0xFF00f2fe)],
                isCircular: true,
                imageSize: 200,
              ),

              // 保存按钮区域
              SaveImageSection(
                onSave: _saveCroppedImage,
                saveFormat: _saveFormat,
              ),
            ],

            // 如果没有选择图片，显示选择按钮
            if (_imagePath == null) ...[
              PickImageSection(onPickImage: _pickImage),
            ],
          ],
        ),
      ),
    );
  }
}
