import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class DrawerItem {
  const DrawerItem(this.title, this.icon, this.path);

  final String title;
  final IconData icon;
  final String path;
}

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  static const _items = [
    DrawerItem('Beranda', Icons.home_outlined, AppRoutes.home),
    DrawerItem('Makananku', Icons.kitchen_outlined, AppRoutes.inventory),
    DrawerItem('Tambah Makanan', Icons.add_circle_outline, AppRoutes.addFood),
    DrawerItem(
      'Papan Berbagi',
      Icons.volunteer_activism_outlined,
      AppRoutes.sharing,
    ),
    DrawerItem('Peta Berbagi', Icons.map_outlined, AppRoutes.map),
    DrawerItem('Lokasi Tersimpan', Icons.bookmark_outline, AppRoutes.locations),
    DrawerItem(
      'Notifikasi',
      Icons.notifications_outlined,
      AppRoutes.notifications,
    ),
    DrawerItem('Profil', Icons.person_outline, AppRoutes.profile),
  ];

  List<DrawerItem> get drawerItems => _items;

  void _open(BuildContext context, DrawerItem item) {
    final router = GoRouter.maybeOf(context);
    Scaffold.of(context).closeDrawer();
    router?.go(item.path);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          children: [
            const _DrawerPhotoHeader(),
            const SizedBox(height: 12),
            for (final item in drawerItems)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                horizontalTitleGap: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                iconColor: AppColors.tealDark,
                textColor: AppColors.textPrimary,
                leading: Icon(item.icon),
                title: Text(item.title),
                onTap: () => _open(context, item),
              ),
          ],
        ),
      ),
    );
  }
}

class _DrawerPhotoHeader extends StatelessWidget {
  const _DrawerPhotoHeader();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: AppColors.tealHero,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                // Photo by Maria Lin Kim on Unsplash (8RaUEd8zD-U).
                'assets/drawer-header.jpg',
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0xAA1D3530),
                      AppColors.tealHero,
                    ],
                    stops: [0.26, 0.68, 1],
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 184),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 66, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TitikLapar',
                      style: AppTheme.editorialStyle(
                        color: AppColors.surface,
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Selamatkan makanan sebelum terlupakan.',
                      style: text.bodySmall?.copyWith(color: AppColors.canvas),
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
