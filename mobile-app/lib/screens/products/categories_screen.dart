import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_provider.dart';
import '../../models/category.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_ext.dart';
import '../../theme/tokens.dart';
import 'products_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Category> _categories = [];
  bool _loading = true;

  static const _fallbackIcons = [
    Icons.brush_rounded, Icons.spa_rounded, Icons.content_cut_rounded,
    Icons.local_florist_rounded, Icons.back_hand_rounded, Icons.self_improvement_rounded,
    Icons.auto_awesome_rounded, Icons.card_giftcard_rounded,
    Icons.shopping_bag_rounded, Icons.work_outline_rounded,
  ];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final res = await ApiService.instance.get('/categories');
      _categories = ((res as Map)['categories'] as List).map((e) => Category.fromJson(e)).toList();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  /// Shown when a category has no image of its own.
  Widget _iconPlate(BuildContext context, int i) => ColoredBox(
        color: context.plate,
        child: Center(
          child: Icon(_fallbackIcons[i % _fallbackIcons.length],
              size: 34, color: context.muted),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocaleProvider>();
    return Scaffold(
      backgroundColor: AppColors.grayBg,
      appBar: AppBar(title: Text(loc.s.categoriesTitle)),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: AppColors.orange))
        : RefreshIndicator(
            color: AppColors.orange,
            onRefresh: _load,
            child: GridView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (_, i) {
                final c = _categories[i];
                final label = c.nameFor(loc.code);
                return Semantics(
                  button: true,
                  label: label,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ProductsScreen(categorySlug: c.slug, categoryName: label))),
                    borderRadius: AppShape.rMd,
                    child: Ink(
                      decoration: BoxDecoration(
                        color: context.card,
                        borderRadius: AppShape.rMd,
                        border: Border.all(color: context.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The category's own image is the whole point of
                          // the tile, so it gets the space the pastel
                          // gradient and its decorative blob used to take.
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppShape.md)),
                              child: c.image != null
                                  ? CachedNetworkImage(imageUrl: c.image!, fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => _iconPlate(context, i))
                                  : _iconPlate(context, i),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpace.md),
                            child: Row(children: [
                              Expanded(child: Text(label,
                                style: AppType.subtitle.on(context.text),
                                maxLines: 2, overflow: TextOverflow.ellipsis,
                              )),
                              Icon(
                                Directionality.of(context) == TextDirection.rtl
                                    ? Icons.chevron_left_rounded
                                    : Icons.chevron_right_rounded,
                                size: 20, color: context.muted),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}
