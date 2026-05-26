import 'package:flutter/material.dart';

enum AppSnackBarType { success, error, info, warning }

class AppSnackBarMessage {
  final String message;
  final AppSnackBarType type;
  final int id;

  AppSnackBarMessage({required this.message, required this.type})
    : id = DateTime.now().microsecondsSinceEpoch;
}

class AppSnackBar {
  const AppSnackBar._();

  static void success(BuildContext context, String message) {
    show(context, message: message, type: AppSnackBarType.success);
  }

  static void error(BuildContext context, String message) {
    show(context, message: message, type: AppSnackBarType.error);
  }

  static void info(BuildContext context, String message) {
    show(context, message: message, type: AppSnackBarType.info);
  }

  static void warning(BuildContext context, String message) {
    show(context, message: message, type: AppSnackBarType.warning);
  }

  static void fromMessage(
    BuildContext context,
    AppSnackBarMessage? snackBarMessage,
  ) {
    if (snackBarMessage == null) return;

    show(context, message: snackBarMessage.message, type: snackBarMessage.type);
  }

  static void show(
    BuildContext context, {
    required String message,
    required AppSnackBarType type,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final style = _styleFor(context, type);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(style.icon, color: style.foregroundColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: style.foregroundColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          elevation: 0,
          backgroundColor: style.backgroundColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
  }

  static _SnackBarStyle _styleFor(BuildContext context, AppSnackBarType type) {
    return switch (type) {
      AppSnackBarType.success => _SnackBarStyle(
        icon: Icons.check_circle_outline,
        backgroundColor: Colors.green.shade100,
        foregroundColor: Colors.green.shade900,
      ),
      AppSnackBarType.error => _SnackBarStyle(
        icon: Icons.error_outline,
        backgroundColor: Colors.red.shade100,
        foregroundColor: Colors.red.shade900,
      ),
      AppSnackBarType.info => _SnackBarStyle(
        icon: Icons.info_outline,
        backgroundColor: Colors.blue.shade100,
        foregroundColor: Colors.blue.shade900,
      ),
      AppSnackBarType.warning => _SnackBarStyle(
        icon: Icons.warning_amber_outlined,
        backgroundColor: Colors.amber.shade100,
        foregroundColor: Colors.amber.shade900,
      ),
    };
  }
}

class _SnackBarStyle {
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _SnackBarStyle({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });
}
