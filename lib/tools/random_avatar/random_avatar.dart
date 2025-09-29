import 'dart:math' hide log;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_scanner/media_scanner.dart';
import 'dart:developer';

// 导入工具和组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';
import 'widgets/avatar_display.dart';
import 'widgets/avatar_controls.dart';
import 'widgets/save_avatar_section.dart';

class RandomAvatar extends StatefulWidget {
  const RandomAvatar({super.key});

  @override
  State<RandomAvatar> createState() => _RandomAvatarState();
}

class _RandomAvatarState extends State<RandomAvatar> {
  // 头像配置
  String? _avatarPath;
  Color _backgroundColor = Colors.blue;
  Color _foregroundColor = Colors.white;
  int _complexity = 3; // 1-5 复杂度
  String _avatarStyle = 'geometric'; // geometric, pixel, abstract
  int _seed = Random().nextInt(1000000);
  bool _isGenerating = false;

  // 渐变色选项
  final List<List<Color>> _gradientOptions = [
    [const Color(0xFF56ab2f), const Color(0xFFa8e6cf)], // 绿色渐变
    [const Color(0xFF4facfe), const Color(0xFF00f2fe)], // 蓝色渐变
    [const Color(0xFFf83600), const Color(0xFFf9d423)], // 橙色渐变
    [const Color(0xFFa18cd1), const Color(0xFFfbc2eb)], // 紫色渐变
    [const Color(0xFFff758c), const Color(0xFFff7eb3)], // 粉色渐变
  ];

  // 当前选择的渐变
  List<Color> _currentGradient = [
    const Color(0xFF56ab2f),
    const Color(0xFFa8e6cf),
  ];

  @override
  void initState() {
    super.initState();
    // 使用 addPostFrameCallback 确保在构建完成后再调用
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generateAvatar();
    });
  }

  /// 生成随机头像
  Future<void> _generateAvatar() async {
    if (_isGenerating) return;

    setState(() {
      _isGenerating = true;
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

      // 随机选择渐变色
      final Random random = Random(_seed);
      final int gradientIndex = random.nextInt(_gradientOptions.length);
      _currentGradient = _gradientOptions[gradientIndex];
      _backgroundColor = _currentGradient[0];
      _foregroundColor = Colors.white;

      // 生成头像
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      final Size size = const Size(512, 512);

      // 绘制背景
      final Paint backgroundPaint = Paint()
        ..shader = LinearGradient(
          colors: _currentGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        backgroundPaint,
      );

      // 根据样式生成不同的图案
      switch (_avatarStyle) {
        case 'geometric':
          _drawGeometricAvatar(canvas, size, random);
          break;
        case 'pixel':
          _drawPixelAvatar(canvas, size, random);
          break;
        case 'abstract':
          _drawAbstractAvatar(canvas, size, random);
          break;
      }

      // 转换为图片
      final ui.Picture picture = recorder.endRecording();
      final ui.Image image = await picture.toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData != null) {
        final Uint8List pngBytes = byteData.buffer.asUint8List();

        // 保存到临时文件
        final tempDir = await getTemporaryDirectory();
        final String fileName =
            'avatar_${DateTime.now().millisecondsSinceEpoch}.png';
        final String filePath = '${tempDir.path}/$fileName';

        final File file = File(filePath);
        await file.writeAsBytes(pngBytes);

        setState(() {
          _avatarPath = filePath;
          _isGenerating = false;
        });
      }

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      log('生成头像失败: $e');
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '生成头像失败: $e');
      }
      setState(() {
        _isGenerating = false;
      });
    }
  }

  /// 绘制几何风格头像
  void _drawGeometricAvatar(Canvas canvas, Size size, Random random) {
    final Paint paint = Paint()
      ..color = _foregroundColor.withOpacity(0.7)
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.srcOver;

    final int elements = 5 + random.nextInt(8);
    final List<Offset> existingPositions = [];
    final double centerX = size.width / 2;
    final double centerY = size.height / 2;

    // 确保对称性
    for (int i = 0; i < elements; i++) {
      final double radius = random.nextDouble() * (size.width / 4) + 10;

      // 左侧元素
      Offset newPosition;
      final double angle = random.nextDouble() * pi;
      final double distance = random.nextDouble() * (size.width / 4);
      newPosition = Offset(
        centerX - cos(angle) * distance,
        centerY - sin(angle) * distance,
      );

      existingPositions.add(newPosition);
      final double x1 = newPosition.dx;
      final double y1 = newPosition.dy;

      // 右侧对称元素
      final double x2 = centerX + cos(angle) * distance;
      final double y2 = centerY - sin(angle) * distance;

      // 随机形状
      final int shape = random.nextInt(3);

      switch (shape) {
        case 0: // 圆形
          canvas.drawCircle(Offset(x1, y1), radius, paint);
          canvas.drawCircle(Offset(x2, y2), radius, paint);
          break;
        case 1: // 矩形
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x1, y1),
              width: radius * 2,
              height: radius * 2,
            ),
            paint,
          );
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x2, y2),
              width: radius * 2,
              height: radius * 2,
            ),
            paint,
          );
          break;
        case 2: // 三角形
          final Path path1 = Path()
            ..moveTo(x1, y1 - radius)
            ..lineTo(x1 - radius, y1 + radius)
            ..lineTo(x1 + radius, y1 + radius)
            ..close();

          final Path path2 = Path()
            ..moveTo(x2, y2 - radius)
            ..lineTo(x2 - radius, y2 + radius)
            ..lineTo(x2 + radius, y2 + radius)
            ..close();

          canvas.drawPath(path1, paint);
          canvas.drawPath(path2, paint);
          break;
      }
    }
  }

  /// 绘制像素风格头像
  void _drawPixelAvatar(Canvas canvas, Size size, Random random) {
    final Paint paint = Paint()
      ..color = _foregroundColor
      ..style = PaintingStyle.fill;

    final int gridSize = 8 + _complexity * 2; // 8x8 到 18x18 网格
    final double cellSize = size.width / gridSize;

    // 生成对称的像素网格
    final List<List<bool>> grid = List.generate(
      gridSize,
      (_) => List.generate(gridSize ~/ 2, (_) => random.nextDouble() > 0.5),
    );

    // 绘制像素
    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize ~/ 2; x++) {
        if (grid[y][x]) {
          // 左侧像素
          canvas.drawRect(
            Rect.fromLTWH(x * cellSize, y * cellSize, cellSize, cellSize),
            paint,
          );

          // 右侧对称像素
          canvas.drawRect(
            Rect.fromLTWH(
              size.width - (x + 1) * cellSize,
              y * cellSize,
              cellSize,
              cellSize,
            ),
            paint,
          );
        }
      }
    }
  }

  /// 绘制抽象风格头像
  void _drawAbstractAvatar(Canvas canvas, Size size, Random random) {
    final Paint paint = Paint()
      ..color = _foregroundColor.withOpacity(0.8)
      ..style = PaintingStyle.fill;

    final int elements = _complexity * 15 + 20;
    final double minSize = size.width / 15;
    final double maxSize = size.width / 8;

    // 绘制抽象形状
    for (int i = 0; i < elements; i++) {
      final double x = random.nextDouble() * size.width;
      final double y = random.nextDouble() * size.height;
      final double radius = random.nextDouble() * (maxSize - minSize) + minSize;
      final double opacity = random.nextDouble() * 0.5 + 0.3;
      paint.color = _foregroundColor.withOpacity(opacity);
      10;

      // 随机不透明度
      paint.color = _foregroundColor.withOpacity(
        random.nextDouble() * 0.5 + 0.3,
      );

      // 随机形状
      final int shape = random.nextInt(4);

      switch (shape) {
        case 0: // 圆形
          canvas.drawCircle(Offset(x, y), radius, paint);
          break;
        case 1: // 椭圆
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x, y),
              width: radius * 2,
              height: radius,
            ),
            paint,
          );
          break;
        case 2: // 曲线
          final Path path = Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(
              x + random.nextDouble() * 100 - 50,
              y + random.nextDouble() * 100 - 50,
              x + random.nextDouble() * 100 - 50,
              y + random.nextDouble() * 100 - 50,
            );

          paint.style = PaintingStyle.stroke;
          paint.strokeWidth = random.nextDouble() * 5 + 2;
          canvas.drawPath(path, paint);
          paint.style = PaintingStyle.fill;
          break;
        case 3: // 矩形
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x, y),
              width: radius,
              height: radius * 1.5,
            ),
            paint,
          );
          break;
      }
    }
  }

  /// 更改头像样式
  void _changeAvatarStyle(String style) {
    setState(() {
      _avatarStyle = style;
      _seed = Random().nextInt(1000000);
    });
    _generateAvatar();
  }

  /// 更改复杂度
  void _changeComplexity(int complexity) {
    setState(() {
      _complexity = complexity;
      _seed = Random().nextInt(1000000);
    });
    _generateAvatar();
  }

  /// 重新生成头像
  void _regenerateAvatar() {
    setState(() {
      _seed = Random().nextInt(1000000);
    });
    _generateAvatar();
  }

  /// 保存头像到相册
  Future<void> _saveAvatar() async {
    if (_avatarPath == null) {
      Msg.showSnackBar(context, '请先生成头像');
      return;
    }

    try {
      // 显示加载对话框
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String fileName = 'avatar_$timestamp.png';

      // 获取保存路径
      final String savePath = await _getPublicImagePath(format: 'png');

      // 复制文件
      await File(_avatarPath!).copy(savePath);

      // 通知媒体库更新
      if (Platform.isAndroid) {
        await MediaScanner.loadMedia(path: savePath);
      }

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '头像已保存到相册');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '保存失败: $e');
      }
      log('保存头像失败: $e');
    }
  }

  /// 获取公共图片目录
  Future<String> _getPublicImagePath({required String format}) async {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String fileName = 'avatar_$timestamp.$format';

    if (Platform.isAndroid) {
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

  /// 请求存储权限
  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;

      if (androidInfo.version.sdkInt >= 33) {
        // Android 13及以上使用照片和视频权限
        final status = await Permission.photos.request();
        return status.isGranted;
      } else {
        // Android 12及以下使用存储权限
        final status = await Permission.storage.request();
        return status.isGranted;
      }
    }

    return true; // iOS和桌面平台默认返回true
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: '随机头像生成'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 80.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            // 头像显示区域
            if (_avatarPath != null)
              AvatarDisplay(
                avatarPath: _avatarPath!,
                gradientColors: _currentGradient,
              ),

            const SizedBox(height: 30),

            // 控制区域
            AvatarControls(
              onStyleChanged: _changeAvatarStyle,
              onComplexityChanged: _changeComplexity,
              onRegenerate: _regenerateAvatar,
              currentStyle: _avatarStyle,
              currentComplexity: _complexity,
            ),

            const SizedBox(height: 30),

            // 保存按钮
            if (_avatarPath != null) SaveAvatarSection(onSave: _saveAvatar),
          ],
        ),
      ),
    );
  }
}
