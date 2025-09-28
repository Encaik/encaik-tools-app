import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';

// 导入子组件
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
  String _saveFormat = 'PNG'; // 默认保存格式
  String? _imagePath;
  String? _croppedImagePath;

  /// 显示提示消息
  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// 选择图片
  Future<void> _pickImage() async {
    try {
      // 使用file_picker选择图片
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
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
      _showSnackBar('选择图片失败: $e');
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
      _showSnackBar('请先选择一张图片');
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
      final img.Image circleImage = img.Image(width: size, height: size);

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
            circleImage.setPixel(x, y, pixel);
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
        img.encodePng(circleImage),
        fileName,
      );

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      setState(() {
        _croppedImagePath = filePath;
      });

      _showSnackBar('图片裁切完成！');
    } catch (e) {
      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
      log('裁切图片失败: $e');
      _showSnackBar('裁切图片失败: $e');
    }
  }

  Future<void> _saveCroppedImage() async {
    if (_croppedImagePath == null) {
      _showSnackBar('请先裁切图片');
      return;
    }

    try {
      // 1. 先检查权限状态
      PermissionStatus status = await _getPermissionStatus();

      // 2. 如果未授权，先请求系统权限
      if (!status.isGranted) {
        status = await _requestPermission();

        // 3. 请求后仍未授权，才显示引导对话框
        if (!status.isGranted) {
          if (mounted) {
            await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('需要存储权限'),
                content: const Text('保存图片需要允许访问存储权限。\n请在设置中开启权限后重试。'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      openAppSettings(); // 打开应用设置
                    },
                    child: const Text('去设置'),
                  ),
                ],
              ),
            );
          }
          return; // 权限未获取，终止流程
        }
      }

      // 权限已获取，继续保存流程
      final String? selectedFormat = await _showSaveFormatDialog();
      if (selectedFormat == null) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // 读取并处理图片（省略部分代码，与之前相同）
      final Uint8List imageBytes = await _readImageBytes(_croppedImagePath!);
      final img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('无法解码裁切后的图片');
      }

      Uint8List encodedBytes;
      if (selectedFormat == 'PNG') {
        encodedBytes = img.encodePng(image);
      } else {
        // JPG处理逻辑（省略）
        encodedBytes = img.encodeJpg(image, quality: 95);
      }

      // 保存图片到合适的目录
      final Directory saveDir = await _getSaveDirectory();
      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String extension = selectedFormat.toLowerCase();
      final String fileName = 'circular_image_$timestamp.$extension';
      final String savePath = '${saveDir.path}/$fileName';

      final File saveFile = File(savePath);
      await saveFile.writeAsBytes(encodedBytes);

      // Android媒体库扫描
      if (Platform.isAndroid) {
        await _scanMediaFile(savePath);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }

      _showSnackBar('图片已保存: $fileName\n路径: ${saveDir.path}');
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
      }
      log('保存图片失败: $e');
      _showSnackBar('保存图片失败: ${e.toString()}');
    }
  }

  // 通知系统扫描新文件，使其在相册中可见（Android）
  Future<void> _scanMediaFile(String path) async {
    if (Platform.isAndroid) {
      try {
        await MethodChannel(
          'com.example.channel/media_scanner',
        ).invokeMethod('scanFile', {'path': path, 'mimeType': 'image/*'});
      } on PlatformException catch (e) {
        log('扫描媒体文件失败: ${e.message}');
      }
    }
  }

  // 获取当前权限状态
  Future<PermissionStatus> _getPermissionStatus() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+
        return await Permission.photos.status;
      } else {
        // Android 12及以下
        return await Permission.storage.status;
      }
    } else if (Platform.isIOS) {
      final iosInfo = await DeviceInfoPlugin().iosInfo;
      if (iosInfo.systemVersion.startsWith(
        RegExp(r'14\.|15\.|16\.|17\.|18\.'),
      )) {
        return await Permission.photosAddOnly.status;
      } else {
        return await Permission.photos.status;
      }
    }
    return PermissionStatus.granted;
  }

  // 请求权限（直接调用系统权限弹窗）
  Future<PermissionStatus> _requestPermission() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        // Android 13+
        return await Permission.photos.request();
      } else {
        // Android 12及以下
        return await Permission.storage.request();
      }
    } else if (Platform.isIOS) {
      final iosInfo = await DeviceInfoPlugin().iosInfo;
      if (iosInfo.systemVersion.startsWith(
        RegExp(r'14\.|15\.|16\.|17\.|18\.'),
      )) {
        return await Permission.photosAddOnly.request();
      } else {
        return await Permission.photos.request();
      }
    }
    return PermissionStatus.granted;
  }

  // 获取合适的保存目录
  Future<Directory> _getSaveDirectory() async {
    if (Platform.isAndroid) {
      // 对于Android，使用公共图片目录
      final Directory? externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        return Directory('${externalDir.path}/Pictures');
      }
    } else if (Platform.isIOS) {
      // 对于iOS，使用文档目录
      return await getApplicationDocumentsDirectory();
    } else if (Platform.isWindows) {
      // 对于Windows，尝试使用图片文件夹
      final String picturesPath =
          Platform.environment['USERPROFILE']?.replaceAll('\\', '/') ?? '';
      return Directory('$picturesPath/Pictures');
    } else if (Platform.isMacOS) {
      // 对于macOS，使用图片文件夹
      final String? homePath = Platform.environment['HOME'];
      return Directory('$homePath/Pictures');
    }

    // 默认使用应用文档目录
    return await getApplicationDocumentsDirectory();
  }

  /// 显示保存格式选择对话框
  Future<String?> _showSaveFormatDialog() async {
    String selectedFormat = _saveFormat; // 临时保存当前选择的格式

    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('选择保存格式'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                title: const Text('PNG (支持透明度)'),
                value: 'PNG',
                groupValue: selectedFormat,
                onChanged: (value) {
                  setState(() {
                    selectedFormat = value!;
                  });
                },
              ),
              RadioListTile<String>(
                title: const Text('JPG (较小文件)'),
                value: 'JPG',
                groupValue: selectedFormat,
                onChanged: (value) {
                  setState(() {
                    selectedFormat = value!;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                // 更新全局状态
                this.setState(() {
                  _saveFormat = selectedFormat;
                });
                Navigator.of(context).pop(selectedFormat);
              },
              child: const Text('确定'),
            ),
          ],
        ),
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
        padding: const EdgeInsets.all(20.0),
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
