import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/common.dart';

/// 把 B 站网页链接转成 App 深链：
/// https://www.bilibili.com/video/BV1qW4y1a7fU?p=93  →  bilibili://video/BV1qW4y1a7fU?page=93
String? bilibiliAppUrl(String webUrl) {
  final uri = Uri.tryParse(webUrl);
  if (uri == null) return null;
  if (!uri.host.contains('bilibili.com')) return null;
  final seg = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final i = seg.indexWhere((s) => s.toLowerCase() == 'video');
  if (i < 0 || i + 1 >= seg.length) return null;
  final bvid = seg[i + 1];
  if (!bvid.startsWith('BV')) return null;
  // 注意：B 站 App 认的是 page，不是网页的 p（实测 ?p=93 会被忽略）
  final page = uri.queryParameters['p'];
  final query = (page == null || page.isEmpty) ? '' : '?page=$page';
  return 'bilibili://video/$bvid$query';
}

/// 优先用哔哩哔哩 App 打开，装不了/打不开再退回浏览器。
Future<void> openVideo(BuildContext context, String webUrl) async {
  final appUrl = bilibiliAppUrl(webUrl);
  if (appUrl != null) {
    try {
      final ok = await launchUrl(
        Uri.parse(appUrl),
        mode: LaunchMode.externalApplication,
      );
      if (ok) return;
    } catch (_) {
      // 没装 B 站、或厂商拦截，静默退回浏览器
    }
  }
  final web = Uri.tryParse(webUrl);
  if (web == null) {
    if (context.mounted) showToast(context, '没有可用的视频链接');
    return;
  }
  bool ok = false;
  try {
    ok = await launchUrl(web, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showToast(context, '打不开链接，检查是否装了浏览器或哔哩哔哩');
}
