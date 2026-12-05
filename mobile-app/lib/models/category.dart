import '../utils/image_helper.dart';

class Category {
  final int    id;
  final String name;
  final String? nameEn;
  final String? nameHe;
  final String slug;
  final String? image;
  final String? icon;

  Category({
    required this.id,
    required this.name,
    this.nameEn,
    this.nameHe,
    required this.slug,
    this.image,
    this.icon,
  });

  String nameFor(String locale) {
    if (locale == 'en') return (nameEn?.isNotEmpty == true) ? nameEn! : name;
    if (locale == 'he') return (nameHe?.isNotEmpty == true) ? nameHe! : name;
    return name;
  }

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id:     j['id']      as int,
    name:   j['name']    as String? ?? '',
    nameEn: j['name_en'] as String?,
    nameHe: j['name_he'] as String?,
    slug:   j['slug']    as String? ?? '',
    image:  ImageHelper.cleanUrl(j['image'] as String?),
    icon:   j['icon']    as String?,
  );
}

class AppBanner {
  final int    id;
  final String? title;
  final String? subtitle;
  final String? image;
  final String? link;
  final String? badge;
  final String? button;

  // The home endpoint sends every slide string three times: the bare key is
  // Arabic, `_en`/`_he` are the translations the admin already fills in for
  // the website. They can be absent (the `banners` table has no translation
  // columns) so every reader falls back to Arabic.
  final String? titleEn,    titleHe;
  final String? subtitleEn, subtitleHe;
  final String? badgeEn,    badgeHe;
  final String? buttonEn,   buttonHe;

  AppBanner({
    required this.id,
    this.title,
    this.subtitle,
    this.image,
    this.link,
    this.badge,
    this.button,
    this.titleEn,    this.titleHe,
    this.subtitleEn, this.subtitleHe,
    this.badgeEn,    this.badgeHe,
    this.buttonEn,   this.buttonHe,
  });

  static String? _pick(String locale, String? ar, String? en, String? he) {
    final t = switch (locale) { 'en' => en, 'he' => he, _ => null };
    return (t != null && t.trim().isNotEmpty) ? t : ar;
  }

  String? titleFor(String locale)    => _pick(locale, title,    titleEn,    titleHe);
  String? subtitleFor(String locale) => _pick(locale, subtitle, subtitleEn, subtitleHe);
  String? badgeFor(String locale)    => _pick(locale, badge,    badgeEn,    badgeHe);
  String? buttonFor(String locale)   => _pick(locale, button,   buttonEn,   buttonHe);

  factory AppBanner.fromJson(Map<String, dynamic> j) => AppBanner(
    id:       j['id'] as int,
    title:    j['title']    as String?,
    subtitle: j['subtitle'] as String?,
    image:    ImageHelper.cleanUrl(j['image'] as String?),
    link:     j['link']     as String?,
    badge:    j['badge']    as String?,
    button:   j['button']   as String?,
    titleEn:    j['title_en']    as String?,
    titleHe:    j['title_he']    as String?,
    subtitleEn: j['subtitle_en'] as String?,
    subtitleHe: j['subtitle_he'] as String?,
    badgeEn:    j['badge_en']    as String?,
    badgeHe:    j['badge_he']    as String?,
    buttonEn:   j['button_en']   as String?,
    buttonHe:   j['button_he']   as String?,
  );
}
