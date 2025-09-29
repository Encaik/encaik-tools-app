import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_scanner/media_scanner.dart';
import 'dart:developer';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';

// 导入工具和组件
import '../../utils/msg.dart';
import '../../widgets/custom_app_bar.dart';
import 'widgets/card_preview.dart';
import 'widgets/card_editor.dart';
import 'widgets/save_card_section.dart';

class StatusCard extends StatefulWidget {
  const StatusCard({super.key});

  @override
  State<StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<StatusCard> {
  // 卡片数据
  String? _cardImagePath;
  String _mood = '开心'; // 默认心情
  String _location = ''; // 位置
  String _note = ''; // 备注
  DateTime _dateTime = DateTime.now(); // 日期时间
  int _selectedBackgroundIndex = 0; // 选中的背景索引
  final List<int> _selectedStickerIndices = []; // 选中的贴纸索引
  bool _isGenerating = false;

  // 背景选项
  final List<String> _backgroundOptions = [
    // 'assets/backgrounds/bg1.jpg',
    // 'assets/backgrounds/bg2.jpg',
    // 'assets/backgrounds/bg3.jpg',
    // 'assets/backgrounds/bg4.jpg',
    // 'assets/backgrounds/bg5.jpg',
  ];

  // 自定义背景
  final List<String> _customBackgrounds = [];

  // 贴纸选项
  final List<String> _stickerOptions = [
    // 'assets/stickers/sticker1.png',
    // 'assets/stickers/sticker2.png',
    // 'assets/stickers/sticker3.png',
    // 'assets/stickers/sticker4.png',
    // 'assets/stickers/sticker5.png',
    // 'assets/stickers/sticker6.png',
    // 'assets/stickers/sticker7.png',
    // 'assets/stickers/sticker8.png',
  ];

  // 自定义贴纸
  final List<String> _customStickers = [];

  // 心情选项
  final List<String> _moodOptions = [
    '开心',
    '放松',
    '专注',
    '疲惫',
    '兴奋',
    '平静',
    '困倦',
    '充满活力',
  ];

  @override
  void initState() {
    super.initState();
  }

  /// 更新心情
  void _updateMood(String mood) {
    setState(() {
      _mood = mood;
    });
  }

  /// 更新位置
  void _updateLocation(String location) {
    setState(() {
      _location = location;
    });
  }

  /// 更新备注
  void _updateNote(String note) {
    setState(() {
      _note = note;
    });
  }

  /// 更新日期时间
  void _updateDateTime(DateTime dateTime) {
    setState(() {
      _dateTime = dateTime;
    });
  }

  /// 选择背景
  void _selectBackground(int index) {
    setState(() {
      _selectedBackgroundIndex = index;
    });
  }

  /// 添加或移除贴纸
  void _toggleSticker(int index) {
    setState(() {
      if (_selectedStickerIndices.contains(index)) {
        _selectedStickerIndices.remove(index);
      } else {
        _selectedStickerIndices.add(index);
      }
    });
  }

  /// 上传自定义背景
  Future<void> _uploadCustomBackground() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _customBackgrounds.add(file.path!);
            // 自动选择新上传的背景
            _selectedBackgroundIndex =
                _backgroundOptions.length + _customBackgrounds.length - 1;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        Msg.showSnackBar(context, '上传背景失败: $e');
      }
    }
  }

  /// 上传自定义贴纸
  Future<void> _uploadCustomSticker() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _customStickers.add(file.path!);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        Msg.showSnackBar(context, '上传贴纸失败: $e');
      }
    }
  }

  /// 加载图片
  Future<ui.Image?> _loadImage(String path) async {
    try {
      if (path.startsWith('assets/')) {
        // 加载资源图片
        final ByteData data = await rootBundle.load(path);
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo fi = await codec.getNextFrame();
        return fi.image;
      } else {
        // 加载文件图片
        final File file = File(path);
        final Uint8List bytes = await file.readAsBytes();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes);
        final ui.FrameInfo fi = await codec.getNextFrame();
        return fi.image;
      }
    } catch (e) {
      log('加载图片失败: $e');
      return null;
    }
  }

  /// 生成状态卡片
  Future<void> _generateCard() async {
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

      // 卡片尺寸
      const Size cardSize = Size(800, 1200);

      // 创建画布
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final Canvas canvas = Canvas(recorder);

      // 绘制背景色（默认白色背景，以防背景图加载失败）
      final Paint backgroundPaint = Paint()..color = Colors.white;
      canvas.drawRect(
        Rect.fromLTWH(0, 0, cardSize.width, cardSize.height),
        backgroundPaint,
      );

      // 绘制背景图
      String backgroundPath;
      if (_selectedBackgroundIndex < _backgroundOptions.length) {
        // 使用预设背景
        backgroundPath = _backgroundOptions[_selectedBackgroundIndex];
      } else {
        // 使用自定义背景
        int customIndex = _selectedBackgroundIndex - _backgroundOptions.length;
        backgroundPath = _customBackgrounds[customIndex];
      }

      final backgroundImage = await _loadImage(backgroundPath);
      if (backgroundImage != null) {
        canvas.drawImageRect(
          backgroundImage,
          Rect.fromLTWH(
            0,
            0,
            backgroundImage.width.toDouble(),
            backgroundImage.height.toDouble(),
          ),
          Rect.fromLTWH(0, 0, cardSize.width, cardSize.height),
          Paint(),
        );
      }

      // 绘制贴纸
      for (int index in _selectedStickerIndices) {
        String stickerPath;
        if (index < _stickerOptions.length) {
          // 使用预设贴纸
          stickerPath = _stickerOptions[index];
        } else {
          // 使用自定义贴纸
          int customIndex = index - _stickerOptions.length;
          if (customIndex < _customStickers.length) {
            stickerPath = _customStickers[customIndex];
          } else {
            continue; // 跳过无效索引
          }
        }

        final stickerImage = await _loadImage(stickerPath);
        if (stickerImage != null) {
          // 随机位置（为了演示，实际应用中可能需要更精确的定位）
          final double x = (index % 3) * (cardSize.width / 3) + 50;
          final double y = (index ~/ 3) * 100 + 400;

          // 贴纸大小
          const double stickerSize = 150;

          canvas.drawImageRect(
            stickerImage,
            Rect.fromLTWH(
              0,
              0,
              stickerImage.width.toDouble(),
              stickerImage.height.toDouble(),
            ),
            Rect.fromLTWH(x, y, stickerSize, stickerSize),
            Paint(),
          );
        }
      }

      // 绘制日期时间
      final TextPainter datePainter = TextPainter(
        text: TextSpan(
          text: DateFormat('yyyy-MM-dd HH:mm').format(_dateTime),
          style: const TextStyle(
            color: Colors.black,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      datePainter.layout();
      datePainter.paint(canvas, const Offset(50, 50));

      // 绘制心情
      final TextPainter moodPainter = TextPainter(
        text: TextSpan(
          text: '心情: $_mood',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      moodPainter.layout();
      moodPainter.paint(canvas, Offset(50, 50 + datePainter.height + 20));

      // 绘制位置（如果有）
      if (_location.isNotEmpty) {
        final TextPainter locationPainter = TextPainter(
          text: TextSpan(
            text: '位置: $_location',
            style: const TextStyle(
              color: Colors.black,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        );
        locationPainter.layout();
        locationPainter.paint(
          canvas,
          Offset(50, 50 + datePainter.height + moodPainter.height + 40),
        );
      }

      // 绘制备注（如果有）
      if (_note.isNotEmpty) {
        final TextPainter notePainter = TextPainter(
          text: TextSpan(
            text: '备注: $_note',
            style: const TextStyle(
              color: Colors.black,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
          maxLines: 3,
          ellipsis: '...',
        );
        notePainter.layout(maxWidth: cardSize.width - 100);
        notePainter.paint(canvas, Offset(50, cardSize.height - 200));
      }

      // 转换为图片
      final ui.Picture picture = recorder.endRecording();
      final ui.Image image = await picture.toImage(
        cardSize.width.toInt(),
        cardSize.height.toInt(),
      );
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData != null) {
        final Uint8List pngBytes = byteData.buffer.asUint8List();

        // 保存到临时文件
        final tempDir = await getTemporaryDirectory();
        final String fileName =
            'status_card_${DateTime.now().millisecondsSinceEpoch}.png';
        final String filePath = '${tempDir.path}/$fileName';

        final File file = File(filePath);
        await file.writeAsBytes(pngBytes);

        setState(() {
          _cardImagePath = filePath;
          _isGenerating = false;
        });
      }

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      log('生成卡片失败: $e');
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '生成卡片失败: $e');
      }
      setState(() {
        _isGenerating = false;
      });
    }
  }

  /// 保存卡片到相册
  Future<void> _saveCard() async {
    if (_cardImagePath == null) {
      Msg.showSnackBar(context, '请先生成卡片');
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
      final String fileName = 'status_card_$timestamp.png';

      // 获取保存路径
      final String savePath = await _getPublicImagePath(format: 'png');

      // 复制文件
      await File(_cardImagePath!).copy(savePath);

      // 通知媒体库更新
      if (Platform.isAndroid) {
        await MediaScanner.loadMedia(path: savePath);
      }

      // 关闭加载对话框
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '卡片已保存到相册');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        Msg.showSnackBar(context, '保存失败: $e');
      }
      log('保存卡片失败: $e');
    }
  }

  /// 获取公共图片目录
  Future<String> _getPublicImagePath({required String format}) async {
    final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final String fileName = 'status_card_$timestamp.$format';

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
      appBar: const CustomAppBar(title: '状态打卡卡片'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 80.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            // 卡片预览区域
            if (_cardImagePath != null)
              CardPreview(cardImagePath: _cardImagePath!),

            const SizedBox(height: 30),

            // 卡片编辑区域
            CardEditor(
              moodOptions: _moodOptions,
              backgroundOptions: _backgroundOptions,
              customBackgrounds: _customBackgrounds,
              stickerOptions: _stickerOptions,
              customStickers: _customStickers,
              selectedBackgroundIndex: _selectedBackgroundIndex,
              selectedStickerIndices: _selectedStickerIndices,
              currentMood: _mood,
              currentLocation: _location,
              currentNote: _note,
              currentDateTime: _dateTime,
              onMoodChanged: _updateMood,
              onLocationChanged: _updateLocation,
              onNoteChanged: _updateNote,
              onDateTimeChanged: _updateDateTime,
              onBackgroundSelected: _selectBackground,
              onStickerToggled: _toggleSticker,
              onGenerateCard: _generateCard,
              onUploadBackground: _uploadCustomBackground,
              onUploadSticker: _uploadCustomSticker,
            ),

            const SizedBox(height: 30),

            // 保存按钮
            if (_cardImagePath != null) SaveCardSection(onSave: _saveCard),
          ],
        ),
      ),
    );
  }
}
