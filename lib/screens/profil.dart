import 'package:flutter/material.dart';

import '../app_routes.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../widgets/editorial_card.dart';
import '../widgets/info_callout.dart';
import '../widgets/left_drawer.dart';
import '../widgets/main_app_bar.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import 'landing_page.dart';
import 'lokasi_tersimpan.dart';
import 'profile/delete_account_sheet.dart';
import 'profile/edit_profil_screen.dart';
import 'profile/server_settings_sheet.dart';

/// User profile, neighborhood settings, server mode, and account deletion screen.
class Profil extends StatefulWidget {
  const Profil({
    super.key,
    this.callbacks = const TitikRouteCallbacks(),
    this.showDrawer = true,
  });

  final TitikRouteCallbacks callbacks;
  final bool showDrawer;

  @override
  State<Profil> createState() => _ProfilState();
}

class _ProfilState extends State<Profil> {
  AppState? _ownedState;
  bool _isLoggingOut = false;

  @override
  void dispose() {
    _ownedState?.dispose();
    super.dispose();
  }

  Widget _wrapRoute(AppState state, bool isStandalone, Widget child) {
    return isStandalone ? AppStateScope(state: state, child: child) : child;
  }

  void _openLogin(BuildContext context, AppState state, bool isStandalone) {
    final cb = widget.callbacks.onOpenLogin;
    if (cb != null) {
      cb();
      return;
    }
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext routeContext) => _wrapRoute(
          state,
          isStandalone,
          _buildLoginScreen(routeContext, state, isStandalone),
        ),
      ),
    );
  }

  LoginScreen _buildLoginScreen(
    BuildContext routeContext,
    AppState state,
    bool isStandalone,
  ) {
    return LoginScreen(
      onLoginSuccess: () => Navigator.of(routeContext).pop(true),
      onGoToRegister: () {
        Navigator.of(routeContext).pushReplacement<bool, bool>(
          MaterialPageRoute<bool>(
            builder: (BuildContext nextContext) => _wrapRoute(
              state,
              isStandalone,
              _buildRegisterScreen(nextContext, state, isStandalone),
            ),
          ),
        );
      },
    );
  }

  void _openRegister(BuildContext context, AppState state, bool isStandalone) {
    final cb = widget.callbacks.onOpenRegister;
    if (cb != null) {
      cb();
      return;
    }
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext routeContext) => _wrapRoute(
          state,
          isStandalone,
          _buildRegisterScreen(routeContext, state, isStandalone),
        ),
      ),
    );
  }

  RegisterScreen _buildRegisterScreen(
    BuildContext routeContext,
    AppState state,
    bool isStandalone,
  ) {
    return RegisterScreen(
      onRegisterSuccess: () => Navigator.of(routeContext).pop(true),
      onGoToLogin: () {
        Navigator.of(routeContext).pushReplacement<bool, bool>(
          MaterialPageRoute<bool>(
            builder: (BuildContext nextContext) => _wrapRoute(
              state,
              isStandalone,
              _buildLoginScreen(nextContext, state, isStandalone),
            ),
          ),
        );
      },
    );
  }

  void _openOnboarding(
    BuildContext context,
    AppState state,
    bool isStandalone,
  ) {
    final cb = widget.callbacks.onOpenOnboarding;
    if (cb != null) {
      cb();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) => _wrapRoute(
          state,
          isStandalone,
          LandingPage(
            onRegister: () {
              Navigator.of(routeContext).pushReplacement<bool, void>(
                MaterialPageRoute<bool>(
                  builder: (BuildContext nextContext) => _wrapRoute(
                    state,
                    isStandalone,
                    _buildRegisterScreen(nextContext, state, isStandalone),
                  ),
                ),
              );
            },
            onLogin: () {
              Navigator.of(routeContext).pushReplacement<bool, void>(
                MaterialPageRoute<bool>(
                  builder: (BuildContext nextContext) => _wrapRoute(
                    state,
                    isStandalone,
                    _buildLoginScreen(nextContext, state, isStandalone),
                  ),
                ),
              );
            },
            onPreview: () => Navigator.of(routeContext).pop(),
          ),
        ),
      ),
    );
  }

  void _openEditProfile(
    BuildContext context,
    AppState state,
    bool isStandalone,
  ) {
    final cb = widget.callbacks.onOpenEditProfile;
    if (cb != null) {
      cb();
      return;
    }
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _wrapRoute(
          state,
          isStandalone,
          EditProfilScreen(
            state: state,
            onOpenLocations: () => _openLocations(context),
          ),
        ),
      ),
    );
  }

  void _openLocations(BuildContext context) {
    final cb = widget.callbacks.onOpenLocations;
    if (cb != null) {
      cb();
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const LokasiTersimpan()),
    );
  }

  Future<void> _handleRefresh(AppState state) async {
    try {
      await state.refreshProfile();
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              err.isUnauthorized
                  ? 'Sesi berakhir. Silakan masuk kembali.'
                  : err.message,
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal memuat ulang profil. Periksa koneksimu.'),
          ),
        );
    }
  }

  Future<void> _handleLogout(AppState state) async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await state.logout();
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Berhasil keluar dari akun.')),
        );
      widget.callbacks.onOpenLogin?.call();
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  Future<void> _handleDeleteAccount(AppState state) async {
    final deleted = await showDeleteAccountSheet(context, state: state);
    if (deleted == true && mounted) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Akun berhasil dihapus permanen.')),
        );
      final doneCallback =
          widget.callbacks.onDeleteAccountDone ?? widget.callbacks.onOpenLogin;
      doneCallback?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final inherited = AppStateScope.maybeOf(context);
    if (inherited != null) {
      return _buildScaffold(context, inherited, isStandalone: false);
    }

    final localState = _ownedState ??= AppState();
    return AppStateScope(
      state: localState,
      child: ListenableBuilder(
        listenable: localState,
        builder: (BuildContext scopedContext, _) {
          return _buildScaffold(scopedContext, localState, isStandalone: true);
        },
      ),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    AppState state, {
    required bool isStandalone,
  }) {
    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: const MainAppBar(title: 'Profil'),
        drawer: widget.showDrawer ? LeftDrawer() : null,
        body: SafeArea(
          top: false,
          child: state.isAuthenticated
              ? _buildAuthenticatedBody(context, state, isStandalone)
              : _buildGuestBody(context, state, isStandalone),
        ),
      ),
    );
  }

  Widget _buildGuestBody(
    BuildContext context,
    AppState state,
    bool isStandalone,
  ) {
    final isLocalDemo = state.apiConfig.isLocalDemo;

    return ListView(
      padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
      children: <Widget>[
        const SectionHeader(
          title: 'Profil',
          subtitle: 'Masuk atau daftar untuk mengelola identitas, kontak berbagi, dan lokasi bawaan.',
        ),
        const SizedBox(height: AppSpacing.lg),
        EditorialCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.olive,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.person_outline_rounded,
                      size: 30,
                      color: AppColors.oliveDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Belum masuk ke akun',
                          style: AppTheme.editorialStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Masuk agar kontak WhatsApp/ID Line dan lokasi bawaanmu tersinkronisasi.',
                          style: AppTheme.bodyStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge(
                  label: isLocalDemo ? 'Demo Lokal' : 'Server Live',
                  variant: isLocalDemo
                      ? StatusBadgeVariant.owner
                      : StatusBadgeVariant.info,
                  icon: isLocalDemo
                      ? Icons.offline_bolt_outlined
                      : Icons.cloud_done_outlined,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('profile-guest-login-btn'),
                onPressed: () => _openLogin(context, state, isStandalone),
                child: const Text('Masuk'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                key: const Key('profile-guest-register-btn'),
                onPressed: () => _openRegister(context, state, isStandalone),
                child: const Text('Daftar'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        EditorialCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _ProfileMenuTile(
                key: const Key('profile-server-settings-btn'),
                icon: isLocalDemo
                    ? Icons.offline_bolt_outlined
                    : Icons.dns_outlined,
                title:
                    'Pengaturan Server & Mode (${isLocalDemo ? 'Demo Lokal' : 'Backend Live'})',
                subtitle: isLocalDemo
                    ? 'Mode offline parity aktif'
                    : state.apiConfig.normalizedBaseUrl,
                onTap: () => showServerSettingsSheet(context, state: state),
              ),
              const Divider(height: 1),
              _ProfileMenuTile(
                key: const Key('profile-onboarding-btn'),
                icon: Icons.auto_stories_outlined,
                title: 'Lihat Onboarding',
                subtitle: 'Tinjau ulang panduan singkat TitikLapar',
                onTap: () => _openOnboarding(context, state, isStandalone),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const InfoCallout(
          title: 'Privasi akun & kontak',
          body: 'Email hanya dipakai untuk pengingat kedaluwarsa (H-7, H-3, H-1) dan tidak ditampilkan ke pengguna lain. Hanya WhatsApp atau ID Line yang dibagikan saat koordinasi pengambilan.',
          icon: Icons.shield_outlined,
          tone: InfoCalloutTone.tealTint,
        ),
      ],
    );
  }

  Widget _buildAuthenticatedBody(
    BuildContext context,
    AppState state,
    bool isStandalone,
  ) {
    if (state.isLoadingProfile && !state.hasProfile) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.teal),
      );
    }

    final profile = state.hasProfile
        ? state.profile
        : UserProfile(
            userId: state.userId ?? 0,
            username: state.username ?? '',
          );
    final isLocalDemo = state.apiConfig.isLocalDemo;
    final defaultLocationLabel =
        state.defaultLocation?.areaName ??
        (profile.defaultLocationId != null
            ? 'Lokasi #${profile.defaultLocationId}'
            : 'Belum memilih lokasi bawaan');

    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: () => _handleRefresh(state),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
        children: <Widget>[
          const SectionHeader(
            title: 'Profil',
            subtitle: 'Identitas, kontak berbagi, lokasi bawaan, dan pengaturan server.',
          ),
          const SizedBox(height: AppSpacing.lg),
          EditorialCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.olive,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        profile.initials,
                        style: AppTheme.editorialStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.oliveDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            profile.effectiveDisplayName,
                            style: AppTheme.editorialStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${profile.username}',
                            style: AppTheme.bodyStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    StatusBadge(
                      label: profile.contactLabel,
                      variant: profile.contactLabel == 'Belum diatur'
                          ? StatusBadgeVariant.neutral
                          : StatusBadgeVariant.safe,
                      icon: Icons.chat_outlined,
                    ),
                    StatusBadge(
                      label: profile.hasValidEmail
                          ? 'Email aktif'
                          : 'Email belum valid',
                      variant: profile.hasValidEmail
                          ? StatusBadgeVariant.info
                          : StatusBadgeVariant.warning,
                      icon: Icons.mail_outline_rounded,
                    ),
                    StatusBadge(
                      label: isLocalDemo ? 'Demo Lokal' : 'Server Live',
                      variant: isLocalDemo
                          ? StatusBadgeVariant.owner
                          : StatusBadgeVariant.info,
                      icon: isLocalDemo
                          ? Icons.offline_bolt_outlined
                          : Icons.cloud_done_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          EditorialCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Ringkasan akun',
                  style: AppTheme.editorialStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _AccountSummaryRow(
                  label: 'Nama pengguna',
                  value: '@${profile.username}',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(height: 1),
                ),
                _AccountSummaryRow(
                  label: 'Email',
                  value: profile.email.isNotEmpty
                      ? profile.email
                      : 'Belum diatur',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(height: 1),
                ),
                _AccountSummaryRow(
                  label: 'WhatsApp',
                  value: profile.whatsappNumber.isNotEmpty
                      ? profile.whatsappNumber
                      : 'Belum diatur',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(height: 1),
                ),
                _AccountSummaryRow(
                  label: 'ID Line',
                  value: profile.lineId.isNotEmpty
                      ? profile.lineId
                      : 'Belum diatur',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(height: 1),
                ),
                _AccountSummaryRow(
                  label: 'Lokasi bawaan',
                  value: defaultLocationLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          EditorialCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: SwitchListTile(
              key: const Key('profile-reminders-switch'),
              value: profile.expiryRemindersEnabled,
              onChanged: state.toggleReminders,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              title: Text(
                'Pengingat kedaluwarsa',
                style: AppTheme.bodyStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: Text(
                'Ingatkan saat makanan di kulkas mendekati perkiraan tanggal kedaluwarsa.',
                style: AppTheme.bodyStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          EditorialCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _ProfileMenuTile(
                  key: const Key('profile-edit-btn'),
                  icon: Icons.edit_outlined,
                  title: 'Edit Profil',
                  subtitle: 'Email pengingat, WhatsApp, ID Line, lokasi bawaan',
                  onTap: () => _openEditProfile(context, state, isStandalone),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  key: const Key('profile-locations-btn'),
                  icon: Icons.location_on_outlined,
                  title: 'Kelola Lokasi Tersimpan',
                  subtitle: '${state.locations.length} titik lokasi tersimpan',
                  onTap: () => _openLocations(context),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  key: const Key('profile-server-settings-btn'),
                  icon: isLocalDemo
                      ? Icons.offline_bolt_outlined
                      : Icons.dns_outlined,
                  title:
                      'Pengaturan Server & Mode (${isLocalDemo ? 'Demo Lokal' : 'Backend Live'})',
                  subtitle: isLocalDemo
                      ? 'Mode offline parity aktif'
                      : state.apiConfig.normalizedBaseUrl,
                  onTap: () => showServerSettingsSheet(context, state: state),
                ),
                const Divider(height: 1),
                _ProfileMenuTile(
                  key: const Key('profile-onboarding-btn'),
                  icon: Icons.auto_stories_outlined,
                  title: 'Lihat Onboarding',
                  subtitle: 'Tinjau ulang panduan singkat TitikLapar',
                  onTap: () => _openOnboarding(context, state, isStandalone),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('profile-logout-btn'),
              onPressed: _isLoggingOut ? null : () => _handleLogout(state),
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          EditorialCard(
            backgroundColor: AppColors.dangerBg.withValues(alpha: 0.55),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: AppColors.dangerFg,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Zona Berbahaya',
                        style: AppTheme.bodyStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dangerFg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Menghapus akun akan menghapus permanen seluruh makanan, penawaran berbagi, lokasi tersimpan, dan riwayat notifikasimu.',
                  style: AppTheme.bodyStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  key: const Key('profile-delete-account-btn'),
                  onPressed: _isLoggingOut
                      ? null
                      : () => _handleDeleteAccount(state),
                  icon: const Icon(Icons.delete_forever_outlined, size: 18),
                  label: const Text('Hapus Akun'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.dangerBg,
                    foregroundColor: AppColors.dangerFg,
                    side: BorderSide(
                      color: AppColors.dangerFg.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.olive,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Icon(icon, size: 19, color: AppColors.oliveDark),
      ),
      title: Text(
        title,
        style: AppTheme.bodyStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.bodyStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _AccountSummaryRow extends StatelessWidget {
  const _AccountSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: AppTheme.bodyStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            style: AppTheme.bodyStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
