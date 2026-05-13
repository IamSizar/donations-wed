import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocaleService {
  static const String _storageKey = 'locale_code';
  static const Locale english = Locale('en', 'US');
  static const Locale arabic = Locale('ar', 'SA');
  static const Locale kurdishSorani = Locale('ar', 'IQ');
  static const Locale kurdishBadini = Locale('ar', 'TR');

  static const List<Locale> supportedLocales = [
    english,
    arabic,
    kurdishSorani,
    kurdishBadini,
  ];

  static const List<String> _soraniMonths = [
    'کانوونی دووەم',
    'شوبات',
    'ئازار',
    'نیسان',
    'ئایار',
    'حوزەیران',
    'تەمووز',
    'ئاب',
    'ئەیلوول',
    'تشرینی یەکەم',
    'تشرینی دووەم',
    'کانوونی یەکەم',
  ];

  static const List<String> _badiniMonths = [
    'کانونا دووێ',
    'شوبات',
    'ئادار',
    'نیسان',
    'ئایار',
    'حوزەیران',
    'تەمووز',
    'تەباخ',
    'ئەیلول',
    'تشرینا ئێکێ',
    'تشرینا دووێ',
    'کانونا ئێکێ',
  ];

  static String localeTag(Locale locale) {
    final countryCode = locale.countryCode;
    if (countryCode == null || countryCode.isEmpty) {
      return locale.languageCode;
    }
    return '${locale.languageCode}_$countryCode';
  }

  static String contentVariant(Locale? locale) {
    final tag = locale == null ? '' : localeTag(locale).toLowerCase();
    return switch (tag) {
      'ar_sa' => 'ar',
      'ar_iq' => 'sorani',
      'ar_tr' => 'badini',
      _ => 'en',
    };
  }

  static String contentLocaleTag(Locale? locale) {
    return switch (contentVariant(locale)) {
      'ar' => 'ar_SA',
      'sorani' => 'ar_IQ',
      'badini' => 'ar_TR',
      _ => 'en_US',
    };
  }

  static List<String> localizedVariantOrder(Locale? locale) {
    final variant = contentVariant(locale);
    return switch (variant) {
      'ar' => ['ar', 'en', 'sorani', 'badini'],
      'sorani' => ['sorani', 'badini', 'en', 'ar'],
      'badini' => ['badini', 'sorani', 'en', 'ar'],
      _ => ['en', 'ar', 'sorani', 'badini'],
    };
  }

  static List<String> localizedKeyOrder(String baseKey, Locale? locale) {
    return localizedVariantOrder(locale)
        .map((variant) {
          return switch (variant) {
            'ar' => '${baseKey}_ar',
            'sorani' => '${baseKey}_sorani',
            'badini' => '${baseKey}_badini',
            _ => baseKey,
          };
        })
        .toList(growable: false);
  }

  static Future<Locale> loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = (prefs.getString(_storageKey) ?? '').replaceAll('-', '_');

    if (code == localeTag(kurdishSorani)) {
      return kurdishSorani;
    }
    if (code == localeTag(kurdishBadini)) {
      return kurdishBadini;
    }
    if (code == localeTag(arabic) || code == arabic.languageCode) {
      return arabic;
    }

    return english;
  }

  static Future<void> changeLocale(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, localeTag(locale));
    await Get.updateLocale(locale);
  }

  static String localizedMonthName(int month, Locale? locale) {
    final safeMonth = month.clamp(1, 12);
    return switch (contentVariant(locale)) {
      'sorani' => _soraniMonths[safeMonth - 1],
      'badini' => _badiniMonths[safeMonth - 1],
      _ => DateFormat(
        'MMMM',
        contentLocaleTag(locale),
      ).format(DateTime(2000, safeMonth)),
    };
  }

  static String formatReadableDate(DateTime date, Locale? locale) {
    final local = date.toLocal();
    return switch (contentVariant(locale)) {
      'sorani' || 'badini' =>
        '${local.day.toString().padLeft(2, '0')} ${localizedMonthName(local.month, locale)} ${local.year}',
      _ => DateFormat('dd MMM yyyy', contentLocaleTag(locale)).format(local),
    };
  }
}
