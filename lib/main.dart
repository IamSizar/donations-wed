import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/api/device_token_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/core/push_notification_service.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:flutter_application_1/localization/app_translations.dart';
import 'package:flutter_application_1/localization/locale_service.dart';
import 'package:flutter_application_1/modules/auth/screens/login.dart';
import 'package:flutter_application_1/modules/auth/screens/register.dart';
import 'package:flutter_application_1/modules/auth/screens/role_selection.dart';
import 'package:flutter_application_1/modules/auth/screens/verification.dart';
import 'package:flutter_application_1/modules/auth/screens/welcome.dart';
import 'package:flutter_application_1/modules/dashboard/screens/dashboard_screen.dart';
import 'package:flutter_application_1/modules/notifications/bindings/notifications_binding.dart';
import 'package:flutter_application_1/modules/notifications/screens/notifications_screen.dart';
import 'package:flutter_application_1/modules/proposal/screens/news_activities_screen.dart';
import 'package:flutter_application_1/modules/proposal/screens/partners_screen.dart';
import 'package:flutter_application_1/modules/splash/screens/splash_screen.dart';
import 'package:flutter_application_1/routes/app_routes.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_application_1/firebase_options.dart';

void _openPushTargetFromData(Map<String, dynamic> data) {
  final type = (data['type'] ?? data['notification_type'] ?? '')
      .toString()
      .trim()
      .toLowerCase();

  switch (type) {
    case 'partner':
      Get.to(() => const PartnersScreen());
      break;
    case 'media_post':
    case 'news':
    case 'activity':
      Get.to(() => const NewsActivitiesScreen());
      break;
    default:
      Get.toNamed(AppRoutes.notifications);
      break;
  }
}

void _openPushTarget(RemoteMessage message) {
  _openPushTargetFromData(message.data);
}

Future<void> _ensureFirebaseInitialized() async {
  if (Firebase.apps.isNotEmpty) {
    return;
  }

  try {
    await Firebase.initializeApp();
  } on FirebaseException catch (error) {
    if (error.code == 'duplicate-app') {
      return;
    }

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

Future<void> _bootstrapPushServices() async {
  try {
    await PushNotificationService.initialize(
      onNotificationTap: _openPushTargetFromData,
    );
  } catch (error) {
    debugPrint('Local push bootstrap failed: $error');
  }

  try {
    await FirebaseMessaging.instance.requestPermission();
  } catch (error) {
    debugPrint('Push permission request failed: $error');
  }

  try {
    final token = await FirebaseMessaging.instance.getToken();
    debugPrint('Token: $token');
  } catch (error) {
    debugPrint('FCM token fetch failed: $error');
  }

  try {
    await DeviceTokenApi.start();
  } catch (error) {
    debugPrint('Device token bootstrap failed: $error');
  }
}

Future<void> _handleInitialPushNavigation() async {
  try {
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openPushTarget(initialMessage);
    });
  } catch (error) {
    debugPrint('Initial push open failed: $error');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([_ensureFirebaseInitialized(), initializeAppState()]);

  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('Message: ${message.notification?.title}');
    _openPushTarget(message);
  });

  runApp(const HumanitarianApp());
  unawaited(_bootstrapPushServices());
  unawaited(_handleInitialPushNavigation());
}

class HumanitarianApp extends StatelessWidget {
  const HumanitarianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, themeMode, _) => GetMaterialApp(
        title: 'Humanitarian Platform',
        debugShowCheckedModeBanner: false,
        translations: AppTranslations(),
        locale: appLocale,
        fallbackLocale: AppLocaleService.english,
        supportedLocales: AppLocaleService.supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppThemeConfig.buildTheme(Brightness.light),
        darkTheme: AppThemeConfig.buildTheme(Brightness.dark),
        themeMode: themeMode,
        builder: (context, child) {
          final locale =
              Get.locale ?? Localizations.maybeLocaleOf(context) ?? appLocale;
          final themed = AppThemeConfig.applyLocaleFont(
            Theme.of(context),
            locale,
          );
          return Theme(
            data: themed,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              onPanDown: (_) {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        initialRoute: AppRoutes.splash,
        getPages: [
          GetPage(name: AppRoutes.splash, page: () => const SplashScreen()),
          GetPage(
            name: AppRoutes.welcome,
            page: () => const WelcomeScreen(),
            transition: Transition.fadeIn,
            transitionDuration: const Duration(milliseconds: 320),
          ),
          GetPage(name: AppRoutes.authLogin, page: () => const LoginPage()),
          GetPage(
            name: AppRoutes.authRegister,
            page: () => const RegisterPage(),
          ),
          GetPage(
            name: AppRoutes.authVerify,
            page: () => const VerificationPage(),
          ),
          GetPage(
            name: AppRoutes.roleSelection,
            page: () => const RoleSelectionPage(),
            transition: Transition.fadeIn,
            transitionDuration: const Duration(milliseconds: 320),
          ),
          GetPage(name: AppRoutes.home, page: () => const DashboardScreen()),
          GetPage(
            name: AppRoutes.notifications,
            page: () => const NotificationsScreen(),
            binding: NotificationsBinding(),
          ),
        ],
      ),
    );
  }
}
