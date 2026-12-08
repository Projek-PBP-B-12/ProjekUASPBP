import 'package:flutter/material.dart';

import '../../app_routes.dart';
import '../../models/user_profile.dart';
import '../../domain/repository_failure.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/editorial_card.dart';
import '../../widgets/info_callout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/titik_text_field.dart';
import '../lokasi_tersimpan.dart';

/// Edit profile screen aligned with Django `ProfileSerializer` (`PATCH /api/profile/`).
class EditProfilScreen extends StatefulWidget {
  const EditProfilScreen({super.key, this.state, this.onOpenLocations});

  final AppState? state;
  final VoidCallback? onOpenLocations;

  @override
  State<EditProfilScreen> createState() => _EditProfilScreenState();
}

class _EditProfilScreenState extends State<EditProfilScreen> {
  static const Set<String> _knownFieldKeys = <String>{
    'email',
    'whatsapp_number',
    'line_id',
    'default_location',
  };

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();
  final TextEditingController _lineIdController = TextEditingController();

  String? _selectedLocationId;
  String? _lastKnownDefaultLocationId;
  int _locationSyncVersion = 0;
  bool _initialized = false;
  bool _isSaving = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = <String, String>{};

  AppState _readState(BuildContext context) =>
      widget.state ?? AppStateScope.read(context);

  AppState _watchState(BuildContext context) =>
      widget.state ?? AppStateScope.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = _watchState(context);
    if (!_initialized) {
      if (state.hasProfile) {
        final profile = state.profile;
        _emailController.text = profile.email;
        _whatsappController.text = profile.whatsappNumber;
        _lineIdController.text = profile.lineId;
        _selectedLocationId = profile.defaultLocationId;
        _lastKnownDefaultLocationId = profile.defaultLocationId;
      }
      _initialized = true;
      return;
    }
    if (state.hasProfile) {
      final latestDefault = state.profile.defaultLocationId;
      if (latestDefault != _lastKnownDefaultLocationId) {
        final previousKnown = _lastKnownDefaultLocationId;
        _lastKnownDefaultLocationId = latestDefault;
        if (_selectedLocationId == previousKnown) {
          _selectedLocationId = latestDefault;
          _locationSyncVersion += 1;
        }
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _whatsappController.dispose();
    _lineIdController.dispose();
    super.dispose();
  }

  void _clearFieldError(String key) {
    if (_errorMessage == null && !_fieldErrors.containsKey(key)) return;
    setState(() {
      _errorMessage = null;
      _fieldErrors = Map<String, String>.from(_fieldErrors)..remove(key);
    });
  }

  bool get _hasNonFieldError =>
      _errorMessage != null &&
      (_fieldErrors.isEmpty ||
          _fieldErrors.keys.any(
            (String key) => !_knownFieldKeys.contains(key),
          ));

  Future<void> _openLocations() async {
    final cb = widget.onOpenLocations;
    if (cb != null) {
      cb();
      return;
    }
    await openAppPage<void>(
      context,
      '${AppRoutes.locations}?manage=1',
      fallback: (_) => const LokasiTersimpan(tampilkanDrawer: false),
    );
    if (!mounted) return;
    final nextDefault = _readState(context).profile.defaultLocationId;
    if (nextDefault != _selectedLocationId) {
      setState(() {
        _selectedLocationId = nextDefault;
        _locationSyncVersion += 1;
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() {
      _errorMessage = null;
      _fieldErrors = <String, String>{};
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final state = _readState(context);
    try {
      await state.updateProfile(
        email: _emailController.text.trim(),
        whatsappNumber: _whatsappController.text.trim(),
        lineId: _lineIdController.text.trim(),
        defaultLocationId: _selectedLocationId,
      );
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui.')),
        );
      Navigator.of(context).pop(true);
    } on ApiException catch (err) {
      if (!mounted) return;
      final parsedFields = <String, String>{};
      for (final entry in err.fieldErrors.entries) {
        if (entry.value.isNotEmpty) {
          parsedFields[entry.key] = entry.value.first;
        }
      }
      setState(() {
        _fieldErrors = parsedFields;
        _errorMessage = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Gagal memperbarui profil. Periksa koneksi dan isianmu.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _watchState(context);
    final locations = state.locations;
    final hasKnownSelection =
        _selectedLocationId != null &&
        locations.any((loc) => loc.id == _selectedLocationId);
    final canPop = Navigator.of(context).canPop();

    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: canPop ? AppBar() : null,
        body: SafeArea(
          top: !canPop,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: AppSpacing.pagePadding.copyWith(bottom: AppSpacing.xxxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SectionHeader(
                    title: 'Edit profil',
                    subtitle: 'Perbarui email pengingat, kontak berbagi, dan lokasi bawaan peta.',
                  ),
                  if (_hasNonFieldError) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        border: Border.all(
                          color: AppColors.dangerFg.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: AppColors.dangerFg,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppTheme.bodyStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.dangerFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  EditorialCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        TitikTextField(
                          key: const Key('edit-profile-email-field'),
                          label: 'Email pengingat',
                          controller: _emailController,
                          hintText: 'cth. nadia@ui.ac.id',
                          helperText: 'Dipakai untuk pengingat kedaluwarsa, tidak ditampilkan ke publik.',
                          errorText: _fieldErrors['email'],
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _clearFieldError('email'),
                          prefixIcon: const Icon(
                            Icons.mail_outline_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Email pengingat wajib diisi.';
                            }
                            if (!UserProfile.isValidEmail(trimmed)) {
                              return 'Masukkan alamat email yang valid.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TitikTextField(
                          key: const Key('edit-profile-whatsapp-field'),
                          label: 'Nomor WhatsApp',
                          controller: _whatsappController,
                          hintText: 'cth. 6281234567890',
                          helperText: 'Opsional. 8–15 digit diawali angka 1–9, tanpa + atau spasi.',
                          errorText: _fieldErrors['whatsapp_number'],
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _clearFieldError('whatsapp_number'),
                          prefixIcon: const Icon(
                            Icons.chat_outlined,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            if (!UserProfile.isValidWhatsapp(trimmed)) {
                              return 'Gunakan 8–15 digit angka tanpa + atau spasi (cth. 6281234567890).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TitikTextField(
                          key: const Key('edit-profile-line-field'),
                          label: 'ID Line',
                          controller: _lineIdController,
                          hintText: 'cth. nadia_pbp',
                          helperText: 'Opsional, maksimal 100 karakter.',
                          errorText: _fieldErrors['line_id'],
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => _clearFieldError('line_id'),
                          prefixIcon: const Icon(
                            Icons.alternate_email_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.length > 100) {
                              return 'ID Line maksimal 100 karakter.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Lokasi bawaan peta',
                                style: AppTheme.bodyStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _isSaving ? null : _openLocations,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                minimumSize: const Size(0, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.tune_rounded, size: 15),
                              label: const Text('Kelola lokasi'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        KeyedSubtree(
                          key: ValueKey<int>(_locationSyncVersion),
                          child: DropdownButtonFormField<String?>(
                            key: const Key('edit-profile-location-dropdown'),
                            initialValue: _selectedLocationId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            errorText: _fieldErrors['default_location'],
                            prefixIcon: const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          items: <DropdownMenuItem<String?>>[
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'Belum memilih lokasi bawaan',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_selectedLocationId != null &&
                                !hasKnownSelection)
                              DropdownMenuItem<String?>(
                                value: _selectedLocationId,
                                child: Text(
                                  'Lokasi #$_selectedLocationId',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            for (final loc in locations)
                              DropdownMenuItem<String?>(
                                value: loc.id,
                                child: Text(
                                  loc.areaName.isNotEmpty
                                      ? loc.areaName
                                      : 'Lokasi #${loc.id}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                            onChanged: _isSaving
                                ? null
                                : (String? value) {
                                    setState(() => _selectedLocationId = value);
                                    _clearFieldError('default_location');
                                  },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const InfoCallout(
                    title: 'Privasi lokasi & kontak',
                    body: 'Koordinat lokasi bawaan hanya dipakai untuk memusatkan peta dan menghitung jarak. Yang tampil ke pengguna lain tetap area umum.',
                    icon: Icons.location_on_outlined,
                    tone: InfoCalloutTone.tealTint,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          key: const Key('edit-profile-save-btn'),
                          onPressed: _isSaving ? null : _save,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.surface,
                                  ),
                                )
                              : const Text('Simpan perubahan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
