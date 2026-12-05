import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart' as cs;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/category.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/api_service.dart';
import '../../services/recently_viewed_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_ext.dart';
import '../../theme/tokens.dart';
import '../../providers/locale_provider.dart';
import '../../utils/greeting.dart';
import '../../widgets/product_card.dart';
import '../../widgets/product_card_skeleton.dart';
import '../notifications_screen.dart';
import '../cart/cart_screen.dart';
import '../account/rewards_screen.dart';
import '../products/categories_screen.dart';
import '../products/products_screen.dart';
import '../products/product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AppBanner> _banners      = [];
  List<AppBanner> _offerBanners = [];
  List<Category>  _categories   = [];
  List<Product>   _featured     = [];
  List<Product>   _newArrivals  = [];
  List<Product>   _offers       = [];
  List<Product>   _recent       = [];
  bool _loading = true;
  bool _error   = false;

  @override
  void initState() { super.initState(); _load(); }

  bool get _isEmpty =>
      _banners.isEmpty && _categories.isEmpty && _featured.isEmpty &&
      _newArrivals.isEmpty && _offers.isEmpty;

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    try {
      // Hard cap so the screen can never sit on skeletons indefinitely.
      final res  = await ApiService.instance.get('/home')
          .timeout(const Duration(seconds: 25));
      final data = res as Map;

      _banners      = ((data['banners']      as List?) ?? []).map((e) => AppBanner.fromJson(e as Map<String, dynamic>)).toList();
      _categories   = ((data['categories']   as List?) ?? []).map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
      _featured     = ((data['featured']     as List?) ?? []).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      _newArrivals  = ((data['newArrivals']  as List?) ?? []).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      _offers       = ((data['offers']       as List?) ?? []).map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      _offerBanners = ((data['offerBanners'] as List?) ?? []).map((e) => AppBanner.fromJson(e as Map<String, dynamic>)).toList();
      _recent       = await RecentlyViewedService.list();
    } catch (_) {
      _error = true; // show a retry state instead of endless skeletons
    }
    if (mounted) setState(() => _loading = false);
  }

  // Extract unique brand names from all product lists
  List<String> get _brands {
    final set = <String>{};
    for (final list in [_featured, _newArrivals, _offers]) {
      for (final p in list) {
        if (p.brandName != null && p.brandName!.isNotEmpty) set.add(p.brandName!);
      }
    }
    return set.toList();
  }

  @override
  Widget build(BuildContext context) {
    final user      = context.watch<AuthProvider>().user;
    final cartCount = context.watch<CartProvider>().count;
    final s         = context.watch<LocaleProvider>().s;

    return Scaffold(
      backgroundColor: context.bg,
      floatingActionButton: _WhatsAppFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      body: _loading
        ? Column(children: [
            _Header(name: user?.name, cartCount: cartCount, points: user?.loyaltyPoints),
            const Expanded(child: HomeBodySkeleton()),
          ])
        : (_error && _isEmpty)
        ? Column(children: [
            _Header(name: user?.name, cartCount: cartCount, points: user?.loyaltyPoints),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wifi_off_rounded, size: 56, color: AppColors.grayLight),
                    const SizedBox(height: 16),
                    Text(s.loadPageError,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Cairo', color: context.text)),
                    const SizedBox(height: 6),
                    Text(s.checkInternet,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, fontFamily: 'Cairo', color: context.muted)),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(s.retry, style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange, foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ])
        : RefreshIndicator(
            color: AppColors.orange,
            onRefresh: _load,
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _Header(name: user?.name, cartCount: cartCount, points: user?.loyaltyPoints)),
              SliverToBoxAdapter(child: const _MarqueeBar()),
              SliverPadding(
                padding: const EdgeInsets.only(top: 16, bottom: 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([

                    // 1) Hero carousel — the store's own ads. It stands where
                    //    the delivery/authentic/secure strip used to: that strip
                    //    repeated what every shop claims, while this is the one
                    //    slot the admin can actually say something in.
                    if (_banners.isNotEmpty) ...[
                      _HeroCarousel(banners: _banners),
                      const SizedBox(height: 20),
                    ],

                    // 3) Categories
                    _SectionHeader(
                      title: s.sectionCategories,
                      onSeeAll: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
                    ),
                    const SizedBox(height: 10),
                    _CategoryStories(categories: _categories),
                    const SizedBox(height: 24),

                    // 4) New arrivals — straight after the categories, the
                    //    same order the website uses, so what is new is the
                    //    first thing a returning customer meets.
                    if (_newArrivals.isNotEmpty) ...[
                      _SectionHeader(title: s.sectionNewArrivals),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: ProductCard.heightFor(155),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: _newArrivals.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => SizedBox(width: 155,
                            child: ProductCard(
                              product: _newArrivals[i],
                              badgeLabel: s.newBadge,
                              badgeColor: AppColors.blue,
                            )),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // 5) Flash Sale + Offers
                    if (_offers.isNotEmpty || _offerBanners.isNotEmpty) ...[
                      _FlashSaleSection(banners: _offerBanners, offers: _offers),
                      const SizedBox(height: 24),
                    ],

                    // 6) Recently viewed
                    if (_recent.isNotEmpty) ...[
                      _SectionHeader(title: s.sectionRecentlyViewed),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: ProductCard.heightFor(155),
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: _recent.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => SizedBox(width: 155,
                            child: ProductCard(product: _recent[i])),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // 7) Loyalty mid-feed card
                    if (user != null && user.loyaltyPoints > 0) ...[
                      _LoyaltyFeedCard(user: user),
                      const SizedBox(height: 24),
                    ],

                    // 8) Bestsellers grid (🔥 badge)
                    if (_featured.isNotEmpty) ...[
                      _SectionHeader(
                        title: s.sectionBestseller,
                        onSeeAll: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProductsScreen())),
                      ),
                      const SizedBox(height: 10),
                      _ProductGrid(
                        products: _featured.take(4).toList(),
                        badgeLabel: s.badgeTrending,
                        badgeColor: const Color(0xFFEF4444),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // 9) Brands carousel
                    if (_brands.length >= 3) ...[
                      _SectionHeader(title: s.availableBrands),
                      const SizedBox(height: 10),
                      _BrandsCarousel(brands: _brands),
                      const SizedBox(height: 24),
                    ],

                    // 10) Promo CTA
                    _PromoCta(),
                    const SizedBox(height: 22),

                    // 11) Trust badges
                    _TrustBadges(),
                    const SizedBox(height: 16),
                  ]),
                ),
              ),
            ]),
          ),
    );
  }
}

// ═══════════════════════════════════════════════
// HEADER
// ═══════════════════════════════════════════════
class _Header extends StatelessWidget {
  const _Header({this.name, required this.cartCount, this.points});
  final String? name;
  final int cartCount;
  final int? points;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        // Flat brand surface. The diagonal gradient made the header the
        // loudest thing on a page whose job is to show products.
        color: AppColors.blue,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppShape.lg)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.lg),
          child: Column(children: [
            Row(children: [
              // Avatar + greeting
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: AppShape.rMd,
                ),
                alignment: Alignment.center,
                child: name != null && name!.isNotEmpty
                    ? Text(name![0].toUpperCase(), style: AppType.title.on(Colors.white))
                    : const Icon(Icons.person_outline_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Builder(builder: (_) {
                    final g = Greeting.now(context.read<LocaleProvider>().s);
                    return Text(g.text,
                      style: AppType.micro.on(Colors.white.withValues(alpha: 0.72)));
                  }),
                  const SizedBox(height: 2),
                  Row(children: [
                    Flexible(
                      child: Text(name ?? context.watch<LocaleProvider>().s.greetingHello,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.subtitle.on(Colors.white)),
                    ),
                    if (points != null && points! > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: AppShape.pill,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star_rounded, size: 12, color: AppColors.amber),
                          const SizedBox(width: 3),
                          Text('$points', style: AppType.micro.on(Colors.white)),
                        ]),
                      ),
                    ],
                  ]),
                ]),
              ),
              // Notification bell (with pulse when there's a count)
              _PulsingBell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              ),
              const SizedBox(width: 8),
              _HeaderIcon(
                icon: Icons.language_rounded,
                onTap: () => LocaleProvider.showPicker(context),
              ),
              const SizedBox(width: 8),
              _HeaderIcon(
                icon: Icons.shopping_cart_outlined,
                badge: cartCount > 0 ? '$cartCount' : null,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen())),
              ),
            ]),
            const SizedBox(height: 14),
            // Search bar
            GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProductsScreen())),
              child: Container(
                height: AppSize.tap,
                padding: const EdgeInsetsDirectional.fromSTEB(AppSpace.md, 0, AppSpace.sm, 0),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: AppShape.rMd,
                ),
                child: Row(children: [
                  Icon(Icons.search, color: Colors.white.withValues(alpha: 0.8), size: 20),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(child: Text(
                    context.watch<LocaleProvider>().s.searchHint,
                    style: AppType.body.on(Colors.white.withValues(alpha: 0.72)),
                  )),
                  Icon(Icons.tune_rounded, color: Colors.white.withValues(alpha: 0.8), size: 20),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.icon, this.badge, required this.onTap});
  final IconData icon;
  final String? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        if (badge != null)
          Positioned(top: -5, right: -5, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            constraints: const BoxConstraints(minWidth: 16),
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.blueDark, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(badge!, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800, fontFamily: 'Cairo')),
          )),
      ]),
    );
  }
}

// ── Pulsing bell with animation ──────────────────────────────────────────────
class _PulsingBell extends StatefulWidget {
  const _PulsingBell({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_PulsingBell> createState() => _PulsingBellState();
}

class _PulsingBellState extends State<_PulsingBell> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 18),
        ),
        // Pulsing dot
        Positioned(
          top: 5, right: 5,
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.blueDark, width: 1.5),

              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════
// MARQUEE BAR
// ═══════════════════════════════════════════════
class _MarqueeBar extends StatefulWidget {
  const _MarqueeBar();

  @override
  State<_MarqueeBar> createState() => _MarqueeBarState();
}

class _MarqueeBarState extends State<_MarqueeBar> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  static const _style = TextStyle(
    color: Colors.white, fontSize: 11,
    fontFamily: 'Cairo', fontWeight: FontWeight.w700,
  );

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final text = context.watch<LocaleProvider>().s.marqueeText;
    return Container(
      height: 32,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(color: AppColors.orange),
      child: LayoutBuilder(builder: (ctx, _) {
        final tp = TextPainter(
          text: TextSpan(text: text, style: _style),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: double.infinity);
        final tw = tp.width;

        return AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final dx = (_ctrl.value * tw) % tw;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: -dx, top: 0, bottom: 0,
                child: Align(
                  alignment: Alignment.center,
                  child: Text(text + text, style: _style, softWrap: false, maxLines: 1),
                ),
              ),
            ]);
          },
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════
// HERO CAROUSEL
// ═══════════════════════════════════════════════
class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.banners});
  final List<AppBanner> banners;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      cs.CarouselSlider(
        options: cs.CarouselOptions(
          height: 210,
          autoPlay: widget.banners.length > 1,
          autoPlayInterval: const Duration(seconds: 5),
          // One full-width card per page. Peeking, scaled neighbours made
          // three differently-shaped ads look like a misaligned stack.
          viewportFraction: 1,
          onPageChanged: (i, _) => setState(() => _idx = i),
        ),
        items: widget.banners.map((b) => _HeroBannerCard(banner: b)).toList(),
      ),
      if (widget.banners.length > 1) ...[
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(widget.banners.length, (i) {
          final active = i == _idx;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 22 : 7, height: 7,
            decoration: BoxDecoration(
              color: active ? AppColors.orange : AppColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        })),
      ],
    ]);
  }
}

/// One slide in the home carousel — the store's own ad.
///
/// It has to stay readable for whatever the admin uploads: a full-bleed
/// photo, or no photo at all. So the text sits on a dark plate that is the
/// background when there is no image and a scrim when there is, and the
/// whole card is a tap target that follows the slide's link.
class _HeroBannerCard extends StatelessWidget {
  const _HeroBannerCard({required this.banner});
  final AppBanner banner;

  /// Longest badge that still reads as a label inside a pill.
  static const _badgeMax = 22;

  void _open(BuildContext context) {
    final link = banner.link?.trim();
    if (link == null || link.isEmpty) return;

    // An outside link (a campaign page, WhatsApp) leaves the app.
    if (link.startsWith('http') && !link.contains('alfared.ps')) {
      launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
      return;
    }

    final uri  = Uri.parse(link.startsWith('http') ? link : 'https://alfared.ps$link');
    final segs = uri.pathSegments;

    // /product/<slug> → that product. Anything else lands in the catalogue,
    // narrowed by category when the link names one.
    if (segs.length >= 2 && (segs[0] == 'product' || segs[0] == 'products') && segs[1].isNotEmpty) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductDetailScreen(slug: segs[1])));
      return;
    }
    if (segs.length >= 2 && (segs[0] == 'category' || segs[0] == 'categories')) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductsScreen(categorySlug: segs[1])));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProductsScreen(searchQuery: uri.queryParameters['q'])));
  }

  @override
  Widget build(BuildContext context) {
    final locale   = context.watch<LocaleProvider>().code;
    final tappable = (banner.link?.trim().isNotEmpty ?? false);
    // Each slide ships its text in ar/he/en; these fall back to Arabic on
    // their own, so a slide the admin has not translated still renders.
    final title    = banner.titleFor(locale);
    final subtitle = banner.subtitleFor(locale);
    final buttonLb = banner.buttonFor(locale);
    final rawBadge = banner.badgeFor(locale);
    final badge    = rawBadge?.trim().isNotEmpty == true ? rawBadge!.trim() : null;
    final hasText  = badge != null || title != null || subtitle != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      child: Semantics(
        button: tappable,
        label: title,
        child: Material(
          color: AppColors.blue,
          borderRadius: AppShape.rLg,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tappable ? () => _open(context) : null,
            child: Stack(fit: StackFit.expand, children: [
              if (banner.image != null)
                CachedNetworkImage(
                  imageUrl: banner.image!,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),

              // Only scrim what the text actually covers, so the artwork
              // above it stays as the admin uploaded it.
              if (hasText)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: banner.image == null ? 0.35 : 0.78),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.75],
                    ),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // A badge is a word or two. These slides are written for
                    // the website's full-width hero, where the field holds a
                    // whole sentence — in a pill that wide it stops being a
                    // badge, so a long one is shown as a plain kicker line.
                    if (badge != null) ...[
                      badge.length <= _badgeMax
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.sm, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              borderRadius: BorderRadius.circular(AppShape.sm),
                            ),
                            child: Text(badge,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: AppType.micro.on(Colors.white)),
                          )
                        : Text(badge,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: AppType.micro.on(AppColors.orangeLight)),
                      const SizedBox(height: AppSpace.xs),
                    ],
                    if (title != null)
                      Text(title,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: AppType.title.on(Colors.white)),
                    // The website hero gets a paragraph here. One line is
                    // what a phone card can give it without crowding out the
                    // headline and the action.
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpace.xs),
                      Text(subtitle.replaceAll(RegExp(r'\s+'), ' '),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: AppType.micro.on(Colors.white70)),
                    ],
                    if (buttonLb != null && tappable) ...[
                      const SizedBox(height: AppSpace.md),
                      Container(
                        height: 36,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                        decoration: BoxDecoration(
                          color: AppColors.orange,
                          borderRadius: BorderRadius.circular(AppShape.sm),
                        ),
                        child: Text(buttonLb,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppType.button.on(Colors.white)),
                      ),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// SECTION HEADER
// ═══════════════════════════════════════════════
/// Heading above each home section.
///
/// The orange accent bar and the orange "see all" pill both competed with
/// the add-to-cart buttons below for the same colour meaning. The heading
/// now carries hierarchy through type alone, and "see all" is a plain text
/// link with a real 44dp tap target.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onSeeAll});
  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpace.lg, right: AppSpace.lg, top: AppSpace.xs),
      child: Row(children: [
        Expanded(
          child: Text(title,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: AppType.title.on(context.text)),
        ),
        if (onSeeAll != null)
          Semantics(
            button: true,
            child: InkWell(
              onTap: onSeeAll,
              borderRadius: AppShape.rSm,
              child: Container(
                height: AppSize.tap,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
                alignment: Alignment.center,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(context.watch<LocaleProvider>().s.seeAll,
                    style: AppType.micro.on(context.accent)),
                  const SizedBox(width: 2),
                  // Points "forward" in both directions: Arabic/Hebrew read
                  // right-to-left, English left-to-right.
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 18, color: context.accent),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════
// CATEGORY ROW
// ═══════════════════════════════════════════════

/// Horizontal category picker.
///
/// This used to paint each tile with one of ten arbitrary gradient pairs
/// plus a matching coloured glow, and tinted the first label to whatever
/// gradient happened to land at index 0. The colours carried no meaning —
/// "Makeup" was red only because it was first. Now every tile is the same
/// neutral plate so the category image (or its icon) is what differs.
class _CategoryStories extends StatelessWidget {
  const _CategoryStories({required this.categories});
  final List<Category> categories;

  static const _fallbackIcons = [
    Icons.brush_rounded, Icons.spa_rounded, Icons.content_cut_rounded,
    Icons.local_florist_rounded, Icons.back_hand_rounded, Icons.devices_other_rounded,
    Icons.self_improvement_rounded, Icons.child_friendly_rounded,
  ];

  Widget _icon(BuildContext context, int i) => Icon(
        _fallbackIcons[i % _fallbackIcons.length],
        size: 26, color: context.muted);

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>().code;

    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.md),
        itemBuilder: (_, i) {
          final c = categories[i];
          final label = c.nameFor(locale);

          return Semantics(
            button: true,
            label: label,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ProductsScreen(categorySlug: c.slug, categoryName: label))),
              borderRadius: AppShape.rMd,
              child: SizedBox(
                width: 76,
                child: Column(children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: context.plate,
                      borderRadius: AppShape.rMd,
                      border: Border.all(color: context.line),
                    ),
                    clipBehavior: Clip.antiAlias,
                    // The category artwork from the website is the point of
                    // this row; the icon is only what's left when a category
                    // has no image or the image won't load.
                    child: c.image != null
                        ? CachedNetworkImage(
                            imageUrl: c.image!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => _icon(context, i),
                            errorWidget: (_, __, ___) => _icon(context, i),
                          )
                        : _icon(context, i),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Text(label,
                    textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: AppType.micro.on(context.text)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// FLASH SALE SECTION (countdown + offers)
// ═══════════════════════════════════════════════
class _FlashSaleSection extends StatefulWidget {
  const _FlashSaleSection({required this.banners, required this.offers});
  final List<AppBanner> banners;
  final List<Product> offers;

  @override
  State<_FlashSaleSection> createState() => _FlashSaleSectionState();
}

class _FlashSaleSectionState extends State<_FlashSaleSection> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calcRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _remaining = _calcRemaining());
    });
  }

  @override
  void dispose() { _timer.cancel(); super.dispose(); }

  Duration _calcRemaining() {
    final now      = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return midnight.difference(now);
  }

  String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final s  = context.watch<LocaleProvider>().s;
    final h  = _pad(_remaining.inHours);
    final m  = _pad(_remaining.inMinutes.remainder(60));
    final sc = _pad(_remaining.inSeconds.remainder(60));

    return Column(children: [
      // Flash sale banner with countdown
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppColors.orange,
            borderRadius: BorderRadius.circular(AppShape.md),
            boxShadow: AppElevation.low(context.isDark),
          ),
          child: Row(children: [
            const Icon(Icons.bolt_rounded, size: 30, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.flashSaleTitle,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Cairo')),
              Text(s.flashSaleSubtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 11, fontFamily: 'Cairo')),
            ])),
            const SizedBox(width: 12),
            // Countdown timer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(children: [
                Text(s.flashSaleEndsIn,
                  style: const TextStyle(color: Colors.white60, fontSize: 11, fontFamily: 'Cairo')),
                const SizedBox(height: 4),
                Row(children: [
                  _TimeUnit(value: h, label: s.timeUnitHour),
                  const _TimeSep(),
                  _TimeUnit(value: m, label: s.timeUnitMin),
                  const _TimeSep(),
                  _TimeUnit(value: sc, label: s.timeUnitSec),
                ]),
              ]),
            ),
          ]),
        ),
      ),

      if (widget.offers.isNotEmpty) ...[
        const SizedBox(height: 14),
        SizedBox(
          height: ProductCard.heightFor(145),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: widget.offers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: 145,
              child: ProductCard(
                product: widget.offers[i],
                badgeLabel: s.badgeOffer,
                badgeColor: const Color(0xFFC85E10),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

class _TimeUnit extends StatelessWidget {
  const _TimeUnit({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
        width: 28, height: 26,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'Cairo')),
      ),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11, fontFamily: 'Cairo')),
    ]);
  }
}

class _TimeSep extends StatelessWidget {
  const _TimeSep();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8, left: 2, right: 2),
      child: Text(':', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
    );
  }
}

// ═══════════════════════════════════════════════
// LOYALTY MID-FEED CARD
// ═══════════════════════════════════════════════
class _LoyaltyFeedCard extends StatelessWidget {
  const _LoyaltyFeedCard({required this.user});
  final dynamic user; // AppUser

  @override
  Widget build(BuildContext context) {
    final s        = context.watch<LocaleProvider>().s;
    final pts      = user.loyaltyPoints as int;
    final progress = (user.tierProgress as double).clamp(0.0, 1.0);
    final tier     = user.tierLabel  as String;
    final emoji    = user.tierEmoji  as String;
    final nextTier = user.nextTierLabel as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.blue,
          borderRadius: BorderRadius.circular(AppShape.md),
          boxShadow: AppElevation.low(context.isDark),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.loyaltyCardTitle,
                style: const TextStyle(color: Colors.white70, fontSize: 11, fontFamily: 'Cairo')),
              Row(children: [
                Text('$pts', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, fontFamily: 'Cairo')),
                const SizedBox(width: 6),
                Text('${s.loyaltyPointUnit}  •  $tier', style: const TextStyle(color: Colors.white60, fontSize: 11, fontFamily: 'Cairo')),
              ]),
            ])),
            // Value chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('= ${(pts / 20).toStringAsFixed(0)} ₪',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, fontFamily: 'Cairo')),
            ),
          ]),
          const SizedBox(height: 14),
          // Progress bar toward next tier
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.orange),
            ),
          ),
          if (nextTier != null) ...[
            const SizedBox(height: 6),
            Text(s.loyaltyProgress((progress * 100).round(), nextTier),
              style: const TextStyle(color: Colors.white60, fontSize: 11, fontFamily: 'Cairo')),
          ],
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// PRODUCT GRID
// ═══════════════════════════════════════════════
class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.products, this.badgeLabel, this.badgeColor});
  final List<Product> products;
  final String? badgeLabel;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: AppSpace.md, mainAxisSpacing: AppSpace.md,
          childAspectRatio: ProductCard.aspectRatio,
        ),
        itemBuilder: (_, i) => ProductCard(
          product: products[i],
          badgeLabel: badgeLabel,
          badgeColor: badgeColor,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// BRANDS CAROUSEL
// ═══════════════════════════════════════════════
class _BrandsCarousel extends StatelessWidget {
  const _BrandsCarousel({required this.brands});
  final List<String> brands;

  static const _colors = [
    Color(0xFFEEF2FF), Color(0xFFECFDF5), Color(0xFFFFF3E8),
    Color(0xFFFDF4FF), Color(0xFFF0FDF4), Color(0xFFFEF3C7),
  ];

  static const _textColors = [
    Color(0xFF4338CA), Color(0xFF065F46), Color(0xFF92400E),
    Color(0xFF7E22CE), Color(0xFF14532D), Color(0xFF92400E),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: brands.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final bg    = _colors[i % _colors.length];
          final color = _textColors[i % _textColors.length];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: Text(
              brands[i],
              style: TextStyle(
                fontFamily: 'Cairo', fontWeight: FontWeight.w800,
                fontSize: 12, color: color,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// PROMO CTA
// ═══════════════════════════════════════════════
class _PromoCta extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.blue,
          borderRadius: BorderRadius.circular(AppShape.md),
          boxShadow: AppElevation.low(context.isDark),
        ),
        child: Stack(children: [
          Positioned(top: -20, right: -20, child: Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
          )),
          Positioned(bottom: -30, left: -10, child: Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
          )),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.workspace_premium_rounded, size: 28, color: Colors.white),
            const SizedBox(height: 8),
            Text(s.promoCta1, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, fontFamily: 'Cairo')),
            const SizedBox(height: 4),
            Text(s.promoCta2, style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'Cairo', height: 1.6)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(12)),
              child: Text(s.promoCtaBtn,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontFamily: 'Cairo', fontSize: 13)),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// TRUST BADGES
// ═══════════════════════════════════════════════
class _TrustBadges extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<LocaleProvider>().s;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: AppShape.rMd,
        border: Border.all(color: context.line),
      ),
      child: Column(children: [
        Text(s.whyUs, style: AppType.subtitle.on(context.text)),
        const SizedBox(height: AppSpace.lg),
        Row(children: [
          Expanded(child: _Badge(icon: Icons.inventory_2_outlined, title: '+5,000', sub: s.unitProduct)),
          Expanded(child: _Badge(icon: Icons.groups_outlined,      title: '+10K',   sub: s.unitCustomer)),
          Expanded(child: _Badge(icon: Icons.star_outline_rounded, title: '4.9/5',  sub: s.unitRating)),
        ]),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.title, required this.sub});
  final IconData icon;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    // The number is the point, so it gets the weight; the icon is a quiet
    // marker rather than a coloured tile with an emoji in it.
    return Column(children: [
      Icon(icon, size: 22, color: context.muted),
      const SizedBox(height: AppSpace.sm),
      Text(title, style: AppType.subtitle.on(context.text)),
      Text(sub, style: AppType.micro.on(context.muted)),
    ]);
  }
}

// ═══════════════════════════════════════════════
// WHATSAPP FAB
// ═══════════════════════════════════════════════
class _WhatsAppFab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final url = Uri.parse('https://wa.me/970598191312');
        await launchUrl(url, mode: LaunchMode.externalApplication);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF25D366),
          // Genuinely pill-shaped, so it uses the pill token rather than a
          // number that happens to exceed half the height.
          borderRadius: AppShape.pill,
          boxShadow: AppElevation.low(context.isDark),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.chat_rounded, size: 18, color: Colors.white),
          const SizedBox(width: 6),
          Text(context.watch<LocaleProvider>().s.whatsapp, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, fontFamily: 'Cairo')),
        ]),
      ),
    );
  }
}
