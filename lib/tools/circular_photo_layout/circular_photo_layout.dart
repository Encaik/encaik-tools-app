import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_scanner/media_scanner.dart';

// 导入工具和组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';
import 'widgets/photo_upload_section.dart';
import 'widgets/a4_preview_canvas.dart';
import 'widgets/layout_action_buttons.dart';

// A4纸尺寸常量 (mm)
const double a4WidthMm = 210;
const double a4HeightMm = 297;
// 圆形照片直径 (mm)
const double photoDiameterMm = 62;

class CircularPhotoLayout extends StatefulWidget {
  const CircularPhotoLayout({super.key});

  @override
  State<CircularPhotoLayout> createState() => _CircularPhotoLayoutState();
}

class _CircularPhotoLayoutState extends State<CircularPhotoLayout> {
  final List<String> _photoPaths = [];
  String? _previewImagePath;
  bool _isPreviewMode = false;

  /// 选择并添加图片
  Future<void> _addPhotos() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
        allowCompression: false,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          for (var file in result.files) {
            if (file.path != null) {
              _photoPaths.add(file.path!);
            }
          }
        });
      }
    } catch (e) {
      log('选择图片失败: $e');
      if (mounted) {
        Msg.showSnackBar(context, '选择图片失败: $e');
      }
    }
  }

  /// 移除图片
  void _removePhoto(int index) {
    setState(() {
      _photoPaths.removeAt(index);
    });
  }

  /// 清空所有图片
  void _clearAllPhotos() {
    setState(() {
      _photoPaths.clear();
      _previewImagePath = null;
    });
  }

  /// 生成A4预览图
  Future<void> _generatePreview() async {
    if (_photoPaths.isEmpty) {
      Msg.showSnackBar(context, '请先添加图片');
      return;
    }

    try {
      // 显示加载对话框
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // A4比例为 210:297，我们使用较高分辨率生成图片
      const int a4WidthPx = 2480; // 300dpi下A4宽度像素
      const int a4HeightPx = 3508; // 300dpi下A4高度像素

      // 创建A4尺寸的白色背景图片
      final a4Image = img.Image(
        width: a4WidthPx,
        height: a4HeightPx,
        numChannels: 4,
        backgroundColor: img.ColorRgba8(255, 255, 255, 255),
      );

      // 计算照片在像素中的直径 (保持比例)
      final double scale = a4WidthPx / a4WidthMm;
      final int photoDiameterPx = (photoDiameterMm * scale).toInt();

      // 计算A4纸上可排列的照片数量
      // 横向可放的数量
      final int photosPerRow = (a4WidthMm ~/ (photoDiameterMm + 5)); // 加5mm间距
      // 纵向可放的数量
      final int photosPerColumn =
          (a4HeightMm ~/ (photoDiameterMm + 5)); // 加5mm间距

      // 计算间距（居中排列）
      final double horizontalSpacing =
          (a4WidthMm - (photosPerRow * photoDiameterMm)) / (photosPerRow + 1);
      final double verticalSpacing =
          (a4HeightMm - (photosPerColumn * photoDiameterMm)) /
          (photosPerColumn + 1);

      // 计算像素间距
      final int horizontalSpacingPx = (horizontalSpacing * scale).toInt();
      final int verticalSpacingPx = (verticalSpacing * scale).toInt();

      // 放置照片
      int currentPhotoIndex = 0;
      for (int row = 0; row < photosPerColumn; row++) {
        for (int col = 0; col < photosPerRow; col++) {
          if (currentPhotoIndex >= _photoPaths.length) break;

          // 计算位置
          final int x =
              horizontalSpacingPx +
              col * (photoDiameterPx + horizontalSpacingPx);
          final int y =
              verticalSpacingPx + row * (photoDiameterPx + verticalSpacingPx);

          // 读取并处理照片
          final photoBytes = await File(
            _photoPaths[currentPhotoIndex],
          ).readAsBytes();
          final photoImage = img.decodeImage(photoBytes);

          if (photoImage != null) {
            // 调整照片大小为圆形直径
            img.Image resizedPhoto;
            if (photoImage.width > photoImage.height) {
              // 宽度大于高度，按高度缩放后裁剪宽度
              final scaled = img.copyResize(
                photoImage,
                height: photoDiameterPx,
              );
              final startX = (scaled.width - photoDiameterPx) ~/ 2;
              resizedPhoto = img.copyCrop(
                scaled,
                x: startX,
                y: 0,
                width: photoDiameterPx,
                height: photoDiameterPx,
              );
            } else {
              // 高度大于等于宽度，按宽度缩放后裁剪高度
              final scaled = img.copyResize(photoImage, width: photoDiameterPx);
              final startY = (scaled.height - photoDiameterPx) ~/ 2;
              resizedPhoto = img.copyCrop(
                scaled,
                x: 0,
                y: startY,
                width: photoDiameterPx,
                height: photoDiameterPx,
              );
            }

            // 处理为圆形
            final circularPhoto = _makeCircular(resizedPhoto);

            // 将圆形照片绘制到A4画布上
            img.compositeImage(
              a4Image,
              circularPhoto,
              dstX: x,
              dstY: y,
              blend: img.BlendMode.direct,
            );
          }

          currentPhotoIndex++;
        }
        if (currentPhotoIndex >= _photoPaths.length) break;
      }

      // 保存预览图
      final String fileName =
          'a4_photo_layout_${DateTime.now().millisecondsSinceEpoch}.png';
      final tempDir = await getTemporaryDirectory();
      final String previewPath = '${tempDir.path}/$fileName';

      await File(previewPath).writeAsBytes(img.encodePng(a4Image));

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }

      setState(() {
        _previewImagePath = previewPath;
        _isPreviewMode = true;
      });

      if (mounted) {
        Msg.showSnackBar(context, '预览图生成成功');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
      }
      log('生成预览失败: $e');
      if (mounted) {
        Msg.showSnackBar(context, '生成预览失败: $e');
      }
    }
  }

  /// 将图片处理为圆形
  img.Image _makeCircular(img.Image image) {
    final circleImage = img.Image(
      width: image.width,
      height: image.height,
      numChannels: 4,
    );

    final centerX = image.width ~/ 2;
    final centerY = image.height ~/ 2;
    final radius = image.width ~/ 2;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final dx = x - centerX;
        final dy = y - centerY;
        final distanceSquared = dx * dx + dy * dy;

        if (distanceSquared <= radius * radius) {
          // 圆形内的像素，保持原色
          final pixel = image.getPixel(x, y);
          circleImage.setPixel(
            x,
            y,
            img.ColorRgba8(
              pixel.r.toInt(),
              pixel.g.toInt(),
              pixel.b.toInt(),
              pixel.a.toInt(),
            ),
          );
        } else {
          // 圆形外的像素，设为透明
          circleImage.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
        }
      }
    }

    return circleImage;
  }

  /// 保存A4布局图片
  Future<void> _saveLayout() async {
    if (_previewImagePath == null) {
      Msg.showSnackBar(context, '请先生成预览图');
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

      // 显示加载框
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );
      }

      // 读取预览图
      final Uint8List imageBytes = await File(_previewImagePath!).readAsBytes();
      final img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('无法解码图片');
      }

      // 获取保存路径
      final String savePath = await _getPublicImagePath(format: 'png');

      // 保存图片
      final File saveFile = File(savePath);
      await saveFile.writeAsBytes(img.encodePng(image));

      // 通知系统扫描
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

  // 获取公共图片目录
  Future<String> _getPublicImagePath({required String format}) async {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String fileName = 'a4_photo_layout_$timestamp.$format';

    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      // 统一使用公共Pictures目录
      final Directory publicDir = Directory('/storage/emulated/0/Pictures');
      final String appDir = '${publicDir.path}/Tools';
      final Directory dir = Directory(appDir);
      if (!await dir.exists()) await dir.create(recursive: true);
      return '${dir.path}/$fileName';
    } else if (Platform.isIOS) {
      final Directory tempDir = await getTemporaryDirectory();
      return '${tempDir.path}/$fileName';
    }

    // 桌面平台
    final Directory docDir = await getApplicationDocumentsDirectory();
    return '${docDir.path}/$fileName';
  }

  // 通知系统扫描文件
  Future<void> _notifySystem(String path) async {
    if (Platform.isAndroid) {
      await MediaScanner.loadMedia(path: path);
    }
  }

  // 权限检查
  Future<bool> _checkAndRequestPermissions() async {
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        return await Permission.photos.isGranted ||
            await Permission.photos.request().isGranted;
      } else {
        return await Permission.storage.isGranted ||
            await Permission.storage.request().isGranted;
      }
    } else if (Platform.isIOS) {
      return await Permission.photosAddOnly.isGranted ||
          await Permission.photosAddOnly.request().isGranted;
    }
    return true;
  }

  /// 返回编辑模式
  void _returnToEditMode() {
    setState(() {
      _isPreviewMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: '圆形照片A4排版'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 80.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // 预览模式
            if (_isPreviewMode && _previewImagePath != null) ...[
              A4PreviewCanvas(
                imagePath: _previewImagePath!,
                onReturn: _returnToEditMode,
              ),

              const SizedBox(height: 20),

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
                      color: const Color(0xFF56ab2f).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _saveLayout,
                  icon: const Icon(Icons.save, size: 22),
                  label: const Text(
                    '保存A4排版',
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
            ]
            // 编辑模式
            else ...[
              // 已添加的照片
              if (_photoPaths.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    '已添加的照片',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),

                // 照片网格
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1,
                  ),
                  itemCount: _photoPaths.length,
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        ClipOval(
                          child: Image.file(
                            File(_photoPaths[index]),
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => _removePhoto(index),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 20),

                // 操作按钮
                LayoutActionButtons(
                  onAdd: _addPhotos,
                  onGenerate: _generatePreview,
                  onClear: _clearAllPhotos,
                ),
              ]
              // 未添加照片时显示上传区域
              else ...[
                PhotoUploadSection(
                  onAddPhotos: _addPhotos,
                  photoDiameter: photoDiameterMm,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
