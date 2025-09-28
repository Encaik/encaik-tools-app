import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

import 'dart:html' as html;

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
      if (kIsWeb) {
        // Web平台：使用HTML文件输入
        final html.InputElement input = html.InputElement(type: 'file')
          ..accept = 'image/*';
        input.click();

        input.onChange.listen((event) {
          final files = input.files;
          if (files != null && files.isNotEmpty) {
            final file = files[0];
            final reader = html.FileReader();
            reader.onLoad.listen((event) {
              final result = reader.result as String;
              setState(() {
                _imagePath = result;
              });
            });
            reader.readAsDataUrl(file);
          }
        });
      } else {
        // 桌面/移动平台：使用file_picker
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
      }
    } catch (e) {
      log('选择图片失败: $e');
      _showSnackBar('选择图片失败: $e');
    }
  }

  /// 跨平台读取图片数据
  Future<Uint8List> _readImageBytes(String imagePath) async {
    if (kIsWeb) {
      // Web平台：从blob URL读取
      final request = await html.HttpRequest.request(
        imagePath,
        method: 'GET',
        responseType: 'arraybuffer',
      );
      return Uint8List.view(request.response);
    } else {
      // 桌面/移动平台：从文件读取
      final File imageFile = File(imagePath);
      return await imageFile.readAsBytes();
    }
  }

  /// 跨平台保存图片数据
  Future<String> _saveImageBytes(Uint8List bytes, String fileName) async {
    if (kIsWeb) {
      // Web平台：创建blob URL
      final blob = html.Blob([bytes], 'image/png');
      return html.Url.createObjectUrl(blob);
    } else {
      // 桌面/移动平台：保存到临时目录
      final Directory tempDir = Directory.systemTemp;
      final String filePath = '${tempDir.path}/$fileName';
      final File file = File(filePath);
      await file.writeAsBytes(bytes);
      return filePath;
    }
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

      // 跨平台读取图片数据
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

      // 跨平台保存裁切后的图片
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

  /// 保存裁切后的图片
  Future<void> _saveCroppedImage() async {
    if (_croppedImagePath == null) {
      _showSnackBar('请先裁切图片');
      return;
    }

    try {
      // 显示保存格式选择对话框
      final String? selectedFormat = await _showSaveFormatDialog();
      if (selectedFormat == null) return;

      // 显示加载对话框
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // 跨平台读取裁切后的图片
      final Uint8List imageBytes = await _readImageBytes(_croppedImagePath!);

      // 解码图片
      final img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('无法解码裁切后的图片');
      }

      // 根据格式编码图片
      Uint8List encodedBytes;
      if (selectedFormat == 'PNG') {
        encodedBytes = img.encodePng(image);
      } else {
        // JPG格式不支持透明度，需要添加白色背景
        final img.Image jpgImage = img.Image(
          width: image.width,
          height: image.height,
        );
        for (int y = 0; y < image.height; y++) {
          for (int x = 0; x < image.width; x++) {
            final img.Pixel pixel = image.getPixel(x, y);
            if (pixel.a == 0) {
              // 透明像素设为白色
              jpgImage.setPixel(x, y, img.ColorRgb8(255, 255, 255));
            } else {
              jpgImage.setPixel(x, y, pixel);
            }
          }
        }
        encodedBytes = img.encodeJpg(jpgImage, quality: 95);
      }

      // 跨平台保存图片
      if (kIsWeb) {
        // Web平台：触发下载
        final String timestamp = DateTime.now().millisecondsSinceEpoch
            .toString();
        final String extension = selectedFormat.toLowerCase();
        final String fileName = 'circular_image_$timestamp.$extension';

        final blob = html.Blob([encodedBytes], 'image/$extension');
        final url = html.Url.createObjectUrl(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        // 触发下载后立即移除元素
        anchor.remove();
        html.Url.revokeObjectUrl(url);

        _showSnackBar('图片已开始下载: $fileName');
      } else {
        // 桌面/移动平台：保存到桌面
        final Directory desktopDir = Directory(
          '${Platform.environment['USERPROFILE']}\\Desktop',
        );
        final String timestamp = DateTime.now().millisecondsSinceEpoch
            .toString();
        final String extension = selectedFormat.toLowerCase();
        final String fileName = 'circular_image_$timestamp.$extension';
        final String savePath = '${desktopDir.path}\\$fileName';

        // 保存文件
        final File saveFile = File(savePath);
        await saveFile.writeAsBytes(encodedBytes);

        _showSnackBar('图片已保存到桌面: $fileName');
      }

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
      log('保存图片失败: $e');
      _showSnackBar('保存图片失败: $e');
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '图片圆形裁切工具',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // 原始图片显示区域
            if (_imagePath != null) ...[
              Container(
                margin: const EdgeInsets.symmetric(vertical: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // 原始图片标题
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.image,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '原始图片',
                                style: TextStyle(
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
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: kIsWeb
                            ? Image.network(
                                _imagePath!,
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                File(_imagePath!),
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),

              // 操作按钮区域
              Container(
                margin: const EdgeInsets.symmetric(vertical: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200, width: 1),
                ),
                child: Column(
                  children: [
                    const Text(
                      '操作选项',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Column(
                      children: [
                        // 裁切按钮
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF667eea).withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _cropImageToCircle,
                            icon: const Icon(Icons.crop, size: 22),
                            label: const Text(
                              '裁切为圆形',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // 移除按钮
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFff6b6b), Color(0xFFee5a52)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFff6b6b).withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _imagePath = null;
                                _croppedImagePath = null;
                              });
                            },
                            icon: const Icon(Icons.delete, size: 22),
                            label: const Text(
                              '移除图片',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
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
                  ],
                ),
              ),
            ],

            // 裁切后的图片显示区域
            if (_croppedImagePath != null) ...[
              Container(
                margin: const EdgeInsets.symmetric(vertical: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // 裁切后图片标题
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '裁切完成',
                                style: TextStyle(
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
                    // 圆形图片容器
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: kIsWeb
                            ? Image.network(
                                _croppedImagePath!,
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                File(_croppedImagePath!),
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 保存按钮区域
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          // 保存按钮
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF56ab2f), Color(0xFFa8e6cf)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF56ab2f,
                                  ).withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _saveCroppedImage,
                              icon: const Icon(Icons.save, size: 22),
                              label: const Text(
                                '保存图片',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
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
                          const SizedBox(height: 12),
                          // 保存格式提示
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.blue.shade200,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: Colors.blue.shade600,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '当前保存格式: $_saveFormat',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 如果没有选择图片，显示选择按钮
            if (_imagePath == null) ...[
              Container(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    // 图标和提示
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 2,
                          style: BorderStyle.solid,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.image_outlined,
                              size: 60,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            '开始您的图片裁切之旅',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '选择一张图片，我们将为您裁切为完美的圆形',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w400,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    // 选择图片按钮
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF667eea).withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.add_photo_alternate, size: 24),
                        label: const Text(
                          '选择图片',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
