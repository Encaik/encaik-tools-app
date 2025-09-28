package com.example.encaik_tools

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.MediaScannerConnection
import android.content.Context
import android.os.Bundle

class MainActivity : FlutterActivity() {
    // 通道名必须与Dart代码中完全一致
    private val CHANNEL = "com.example.channel/media_scanner"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // 注册MethodChannel并处理回调
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "scanFile") {
                // 获取Dart传递的参数
                val path = call.argument<String>("path")
                val mimeType = call.argument<String>("mimeType")

                if (path.isNullOrEmpty() || mimeType.isNullOrEmpty()) {
                    result.error("参数错误", "路径或MIME类型为空", null)
                    return@setMethodCallHandler
                }

                // 调用Android原生的媒体扫描
                MediaScannerConnection.scanFile(
                    context,  // 上下文
                    arrayOf(path),  // 文件路径数组
                    arrayOf(mimeType)  // MIME类型数组
                ) { _, uri ->
                    if (uri != null) {
                        result.success("文件已扫描: $uri")  // 成功回调
                    } else {
                        result.error("扫描失败", "无法扫描文件", null)  // 失败回调
                    }
                }
            } else {
                result.notImplemented()  // 方法未实现
            }
        }
    }
}
