import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:get/get.dart';

enum AppFeedbackTone { success, error, info, warning }

class AppFeedback {
  static void success(
    String title,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    show(
      title,
      message,
      tone: AppFeedbackTone.success,
      duration: duration,
    );
  }

  static void error(
    String title,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    show(title, message, tone: AppFeedbackTone.error, duration: duration);
  }

  static void info(
    String title,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    show(title, message, tone: AppFeedbackTone.info, duration: duration);
  }

  static void warning(
    String title,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    show(title, message, tone: AppFeedbackTone.warning, duration: duration);
  }

  static void show(
    String title,
    String message, {
    AppFeedbackTone tone = AppFeedbackTone.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final cleanTitle = title.trim();
    final cleanMessage = message.trim();
    if (cleanTitle.isEmpty && cleanMessage.isEmpty) {
      return;
    }

    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }

    final palette = _AppFeedbackPalette.fromTone(tone);

    Get.showSnackbar(
      GetSnackBar(
        snackStyle: SnackStyle.FLOATING,
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.transparent,
        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        padding: EdgeInsets.zero,
        borderRadius: 0,
        boxShadows: const [],
        duration: duration,
        animationDuration: const Duration(milliseconds: 260),
        forwardAnimationCurve: Curves.easeOutCubic,
        reverseAnimationCurve: Curves.easeInCubic,
        overlayColor: Colors.transparent,
        isDismissible: true,
        titleText: const SizedBox.shrink(),
        messageText: _AppFeedbackCard(
          title: cleanTitle,
          message: cleanMessage,
          palette: palette,
        ),
      ),
    );
  }
}

class _AppFeedbackCard extends StatelessWidget {
  const _AppFeedbackCard({
    required this.title,
    required this.message,
    required this.palette,
  });

  final String title;
  final String message;
  final _AppFeedbackPalette palette;

  @override
  Widget build(BuildContext context) {
    final isDark = AppThemeConfig.isDark(context);
    final surface = isDark
        ? const Color(0xFF132033).withValues(alpha: 0.96)
        : Colors.white.withValues(alpha: 0.96);
    final border = palette.accent.withValues(alpha: isDark ? 0.34 : 0.22);
    final messageColor = isDark
        ? Colors.white.withValues(alpha: 0.82)
        : const Color(0xFF475569);

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: palette.accent.withValues(alpha: isDark ? 0.18 : 0.14),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 6,
              height: 88,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.accent, palette.softAccent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  bottomLeft: Radius.circular(22),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        palette.icon,
                        color: palette.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppThemeConfig.text(context),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (message.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: messageColor,
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppFeedbackPalette {
  const _AppFeedbackPalette({
    required this.accent,
    required this.softAccent,
    required this.icon,
  });

  final Color accent;
  final Color softAccent;
  final IconData icon;

  factory _AppFeedbackPalette.fromTone(AppFeedbackTone tone) {
    return switch (tone) {
      AppFeedbackTone.success => const _AppFeedbackPalette(
        accent: Color(0xFF0F9D58),
        softAccent: Color(0xFF34D399),
        icon: Icons.check_circle_rounded,
      ),
      AppFeedbackTone.error => const _AppFeedbackPalette(
        accent: Color(0xFFDC2626),
        softAccent: Color(0xFFF87171),
        icon: Icons.error_rounded,
      ),
      AppFeedbackTone.warning => const _AppFeedbackPalette(
        accent: Color(0xFFD97706),
        softAccent: Color(0xFFFBBF24),
        icon: Icons.warning_amber_rounded,
      ),
      AppFeedbackTone.info => const _AppFeedbackPalette(
        accent: Color(0xFF2563EB),
        softAccent: Color(0xFF38BDF8),
        icon: Icons.info_rounded,
      ),
    };
  }
}
