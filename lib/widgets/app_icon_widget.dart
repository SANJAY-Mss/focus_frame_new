import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import '../core/theme/app_typography.dart';

class AppIconWidget extends StatefulWidget {
  final String packageName;
  final String appName;
  final double size;
  final Color fallbackColor;

  const AppIconWidget({
    super.key,
    required this.packageName,
    required this.appName,
    this.size = 40,
    required this.fallbackColor,
  });

  @override
  State<AppIconWidget> createState() => _AppIconWidgetState();
}

class _AppIconWidgetState extends State<AppIconWidget> {
  Uint8List? _icon;

  @override
  void initState() {
    super.initState();
    _loadIcon();
  }

  Future<void> _loadIcon() async {
    try {
      AppInfo? appInfo = await InstalledApps.getAppInfo(widget.packageName, null);
      if (appInfo != null && appInfo.icon != null) {
        if (mounted) {
          setState(() {
            _icon = appInfo.icon;
          });
        }
      }
    } catch (e) {
      // Ignore errors for system apps or invalid packages
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_icon != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.size * 0.25),
        child: Image.memory(
          _icon!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.fallbackColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(widget.size * 0.25),
      ),
      child: Center(
        child: Text(
          widget.appName.isNotEmpty ? widget.appName.substring(0, 1).toUpperCase() : '?',
          style: AppTypography.h3.copyWith(
            color: widget.fallbackColor,
            fontSize: widget.size * 0.45,
          ),
        ),
      ),
    );
  }
}
