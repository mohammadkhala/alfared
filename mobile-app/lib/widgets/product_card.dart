import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/products/product_detail_screen.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_ext.dart';
import '../theme/tokens.dart';

/// Product tile used in every grid and carousel in the app.
///
/// The previous version stacked nine competing elements onto a ~165px-wide
/// tile: a gradient discount badge with an orange glow, a decorative heart,
/// a "⚠ 3" chip, a section badge, a stock progress bar, five star icons, an
/// orange all-caps brand line, the price pair and a gradient add button with
/// a second glow. Nothing could lead because everything was loud.
///
/// Now exactly two things are emphasised — the photo and the price — and
/// stock is a single sentence instead of a chip plus a bar. The heart, which
/// used to be a plain Icon that looked tappable and did nothing, is wired to
/// `POST /wishlist/toggle`.
class ProductCard extends StatefulWidget {
  const ProductCard({super.key, required this.product, this.badgeLabel, this.badgeColor});

  /// Width ÷ height of the tile at its natural size.
  ///
  /// Every grid and carousel derives its geometry from this one number.
  /// Previously each call site carried its own guess (0.54 here, a fixed
  /// 315px there, 310px somewhere else), so changing the card's contents
  /// silently clipped whichever site nobody remembered to update.
  static const double aspectRatio = 0.47;

  /// Height a tile needs at [width] — for horizontal carousels, which size
  /// by height rather than by ratio.
  static double heightFor(double width) => width / aspectRatio;
  final Product product;

  /// Optional section tag ("وصل حديثاً"). Rendered quietly, as a label on the
  /// photo rather than another coloured pill competing with the discount.
  final String? badgeLabel;
  final Color? badgeColor;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _adding = false;
  bool _added  = false;
  bool _wished = false;
  bool _wishBusy = false;

  Future<void> _quickAdd() async {
    if (!context.read<AuthProvider>().isLoggedIn) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    setState(() => _adding = true);
    try {
      await context.read<CartProvider>().add(widget.product.id, qty: 1);
      if (!mounted) return;
      setState(() { _adding = false; _added = true; });
      await Future.delayed(const Duration(milliseconds: 1500));
      if (mounted) setState(() => _added = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _adding = false);
      Fluttertoast.showToast(msg: e.toString(), backgroundColor: AppColors.danger, textColor: Colors.white);
    }
  }

  Future<void> _toggleWish() async {
    if (!context.read<AuthProvider>().isLoggedIn) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    if (_wishBusy) return;

    // Optimistic: the heart answers the tap immediately and rolls back if
    // the request fails, so the control never feels dead on a slow network.
    setState(() { _wished = !_wished; _wishBusy = true; });
    try {
      await ApiService.instance.post('/wishlist/toggle', data: {'product_id': widget.product.id});
    } catch (e) {
      if (!mounted) return;
      setState(() => _wished = !_wished);
      Fluttertoast.showToast(msg: e.toString(), backgroundColor: AppColors.danger, textColor: Colors.white);
    } finally {
      if (mounted) setState(() => _wishBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>().code;
    final s = context.watch<LocaleProvider>().s;
    final p = widget.product;

    return Semantics(
      button: true,
      label: p.nameFor(locale),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: p.slug)),
        ),
        borderRadius: AppShape.rMd,
        child: Ink(
          decoration: BoxDecoration(
            color: context.card,
            borderRadius: AppShape.rMd,
            border: Border.all(color: context.line, width: 1),
            boxShadow: AppElevation.low(context.isDark),
          ),
          child: ClipRRect(
            borderRadius: AppShape.rMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The photo absorbs whatever height is left after the facts
                // below, so the tile adapts to a long product name or a
                // low-stock line instead of overflowing its grid cell.
                Expanded(child: _photo(context, p, s)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.sm, AppSpace.md, AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (p.brandName != null) ...[
                        Text(p.brandName!,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppType.micro.on(context.inkSubtle)),
                        const SizedBox(height: AppSpace.xs),
                      ],
                      Text(p.nameFor(locale),
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: AppType.subtitle.on(context.text)),
                      const SizedBox(height: AppSpace.sm),
                      _rating(context, p),
                      const SizedBox(height: AppSpace.sm),
                      _priceRow(context, p),
                      _stockNote(context, p, s),
                      const SizedBox(height: AppSpace.md),
                      _addButton(context, p, s),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Photo ──────────────────────────────────────────────────────────────

  Widget _photo(BuildContext context, Product p, dynamic s) {
    return Stack(children: [
        // A flat neutral plate. Product shots arrive on white backgrounds,
        // so a tinted gradient behind them only muddied the colour.
        Positioned.fill(child: ColoredBox(color: context.plate)),
        Positioned.fill(
          child: Hero(
            tag: 'product-image-${p.id}',
            child: p.image != null
                ? CachedNetworkImage(
                    imageUrl: p.image!,
                    fit: BoxFit.contain,
                    fadeInDuration: const Duration(milliseconds: 200),
                    placeholder: (_, __) => const _ImagePlaceholder(),
                    errorWidget: (_, __, ___) => const _ImagePlaceholder(),
                  )
                : const _ImagePlaceholder(),
          ),
        ),

        if (!p.inStock)
          Positioned.fill(
            child: ColoredBox(
              color: (context.isDark ? Colors.black : Colors.white).withValues(alpha: 0.66),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.gray, borderRadius: AppShape.rSm),
                  child: Text(s.outOfStock, style: AppType.micro.on(Colors.white)),
                ),
              ),
            ),
          ),

        // Discount: flat, no gradient, no glow. It is information, not an ad.
        if (p.isOnSale && p.discountPercent != null)
          PositionedDirectional(
            top: AppSpace.sm, start: AppSpace.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 3),
              decoration: BoxDecoration(color: AppColors.danger, borderRadius: AppShape.rSm),
              child: Text('−${p.discountPercent}%', style: AppType.micro.on(Colors.white)),
            ),
          ),

        // Section tag sits bottom-start so it never collides with the
        // discount badge above it.
        if (widget.badgeLabel != null)
          PositionedDirectional(
            bottom: AppSpace.sm, start: AppSpace.sm,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 3),
              decoration: BoxDecoration(
                color: context.card.withValues(alpha: 0.92),
                borderRadius: AppShape.rSm,
                border: Border.all(color: context.line),
              ),
              child: Text(widget.badgeLabel!,
                style: AppType.micro.on(widget.badgeColor ?? context.text)),
            ),
          ),

        PositionedDirectional(top: 0, end: 0, child: _wishButton(context, s)),
    ]);
  }

  /// 44×44 tap target around a 20px icon — the old one was a 30×30 box.
  Widget _wishButton(BuildContext context, dynamic s) {
    return Semantics(
      button: true,
      label: _wished ? s.removeFromWishlist : s.addToWishlist,
      child: InkResponse(
        onTap: _toggleWish,
        radius: AppSize.tap / 2,
        child: SizedBox(
          width: AppSize.tap, height: AppSize.tap,
          child: Center(
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: context.card.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: AppElevation.low(context.isDark),
              ),
              child: Icon(
                _wished ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color: _wished ? AppColors.danger : context.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Facts ──────────────────────────────────────────────────────────────

  /// One star and a number, not five icons. Five stars took a third of the
  /// tile's width to say what "4.5" says in four characters.
  Widget _rating(BuildContext context, Product p) {
    if (p.ratingAvg <= 0) return const SizedBox.shrink();
    return Row(children: [
      const Icon(Icons.star_rounded, size: 14, color: AppColors.amber),
      const SizedBox(width: AppSpace.xs),
      Text(p.ratingAvg.toStringAsFixed(1), style: AppType.micro.on(context.text)),
      if (p.reviewsCount > 0) ...[
        const SizedBox(width: AppSpace.xs),
        Text('(${p.reviewsCount})', style: AppType.micro.on(context.inkSubtle)),
      ],
    ]);
  }

  Widget _priceRow(BuildContext context, Product p) {
    return Row(crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text('${p.price.toStringAsFixed(0)} ₪',
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: AppType.price.on(context.text)),
        ),
        if (p.comparePrice != null) ...[
          const SizedBox(width: AppSpace.sm),
          Text('${p.comparePrice!.toStringAsFixed(0)} ₪',
            style: AppType.caption
                .on(context.inkSubtle)
                .copyWith(decoration: TextDecoration.lineThrough)),
        ],
      ]);
  }

  /// Replaces the "⚠ 3" chip *and* the progress bar with one readable line.
  /// A 3px bar could not say how many were left; this can.
  Widget _stockNote(BuildContext context, Product p, dynamic s) {
    final q = p.stockQuantity;
    if (!p.inStock || q == null || q <= 0 || q > 5) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Text(s.onlyLeft(q), style: AppType.micro.on(AppColors.danger)),
    );
  }

  // ── Action ─────────────────────────────────────────────────────────────

  Widget _addButton(BuildContext context, Product p, dynamic s) {
    if (!p.inStock) {
      return Container(
        height: AppSize.tap,
        decoration: BoxDecoration(color: context.plate, borderRadius: AppShape.rMd),
        alignment: Alignment.center,
        child: Text(s.outOfStock, style: AppType.button.on(context.inkSubtle)),
      );
    }

    final busy = _adding || _added;
    return Semantics(
      button: true,
      enabled: !busy,
      child: Material(
        color: _added ? AppColors.success : context.accent,
        borderRadius: AppShape.rMd,
        child: InkWell(
          onTap: busy ? null : _quickAdd,
          borderRadius: AppShape.rMd,
          child: SizedBox(
            height: AppSize.tap,
            child: Center(
              child: _adding
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(_added ? Icons.check_rounded : Icons.add_shopping_cart_rounded,
                        color: Colors.white, size: 17),
                      const SizedBox(width: AppSpace.sm),
                      Flexible(
                        child: Text(_added ? s.addedToCartShort : s.addToCart,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: AppType.button.on(Colors.white)),
                      ),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Placeholder ──────────────────────────────────────────────────────────────

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.plate,
      child: Center(
        child: Icon(Icons.image_outlined, color: context.inkSubtle, size: 40),
      ),
    );
  }
}
