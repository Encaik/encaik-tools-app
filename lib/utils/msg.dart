import 'package:flutter/material.dart';

class Msg {
  /// 显示提示消息
  static showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
