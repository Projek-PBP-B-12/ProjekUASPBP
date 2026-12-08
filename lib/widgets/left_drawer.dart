// Flutter Imports
import 'package:flutter/material.dart';

// Screen Imports
import 'package:projekuaspbp/screens/beranda.dart';

import '../screens/makananku/makananku.dart';
import '../screens/makananku/tambah_makanan.dart';

import 'package:projekuaspbp/screens/papan_berbagi.dart';
import 'package:projekuaspbp/screens/peta_berbagi.dart';
import 'package:projekuaspbp/screens/lokasi_tersimpan.dart';
import 'package:projekuaspbp/screens/notifikasi.dart';

import '../theme/app_theme.dart';

import 'package:projekuaspbp/screens/profil.dart';

import '../theme/app_colors.dart';
import '../state/app_state.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';

// Widget Imports
//--

class DrawerItem {
  final String title;
  final IconData icon;
  final Widget page;

  const DrawerItem({
    required this.title,
    required this.icon,
    required this.page,
    this.requiresLogin = true,
    this.requiresServer = false,
  });

  final bool requiresLogin;
  final bool requiresServer;
}

class LeftDrawer extends StatelessWidget {
  LeftDrawer({super.key});

  final drawerItems = [
    const DrawerItem(
      title: 'Beranda',
      icon: Icons.home_outlined,
      page: Beranda(),
      requiresLogin: false,
    ),
    DrawerItem(
      title: 'Makananku',
      icon: Icons.kitchen_outlined,
      page: MakanankuScreen(),
      requiresServer: true,
    ),
    DrawerItem(
      title: 'Tambah Makanan',
      icon: Icons.add_circle_outline,
      page: TambahMakananScreen(),
      requiresServer: true,
    ),
    DrawerItem(
      title: 'Papan Berbagi',
      icon: Icons.volunteer_activism_outlined,
      page: PapanBerbagi(),
      requiresServer: true,
    ),
    DrawerItem(
      title: 'Peta Berbagi',
      icon: Icons.map_outlined,
      page: PetaBerbagi(),
    ),
    DrawerItem(
      title: 'Lokasi Tersimpan',
      icon: Icons.bookmark_outline,
      page: LokasiTersimpan(),
    ),
    DrawerItem(
      title: 'Notifikasi',
      icon: Icons.notifications_outlined,
      page: Notifikasi(),
      requiresServer: true,
    ),
    DrawerItem(title: 'Profil', icon: Icons.person_outline, page: Profil()),
  ];

  void _open(BuildContext context, DrawerItem item) {
    final navigator = Navigator.of(context);
    final state = AppStateScope.maybeRead(context);
    Navigator.pop(context);
    if (item.page is Beranda) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }

    Widget destination(BuildContext context) {
      final session = AppStateScope.maybeOf(context);
      if (item.requiresLogin && session?.isAuthenticated != true) {
        return const Beranda();
      }
      if (item.requiresServer && session?.apiConfig.isLocalDemo == true) {
        return Scaffold(
          appBar: AppBar(title: Text(item.title)),
          drawer: LeftDrawer(),
          body: const Center(
            child: Text('Fitur ini tersedia di mode Server Live.'),
          ),
        );
      }
      return item.page;
    }

    Widget auth(BuildContext context, {required bool register}) {
      void openDestination() => navigator.pushReplacement<void, void>(
        MaterialPageRoute<void>(builder: destination),
      );
      void switchForm() => navigator.pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (context) => auth(context, register: !register),
        ),
      );
      return register
          ? RegisterScreen(
              onRegisterSuccess: openDestination,
              onGoToLogin: switchForm,
            )
          : LoginScreen(
              onLoginSuccess: openDestination,
              onGoToRegister: switchForm,
            );
    }

    navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: item.requiresLogin && state?.isAuthenticated != true
            ? (context) => auth(context, register: false)
            : destination,
      ),
      (route) => route.isFirst,
    );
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
