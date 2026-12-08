import 'package:flutter/material.dart';

import '../../domain/repository_failure.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme.dart';
import '../../widgets/titik_text_field.dart';

/// Opens the permanent account deletion confirmation bottom sheet (`DELETE /api/profile/`).
Future<bool?> showDeleteAccountSheet(BuildContext context, {AppState? state}) {
  final resolvedState = state ?? AppStateScope.read(context);
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      return DeleteAccountSheet(state: resolvedState);
    },
  );
}

/// Bottom sheet verifying password and explicit confirmation before permanent deletion.
class DeleteAccountSheet extends StatefulWidget {
  const DeleteAccountSheet({super.key, this.state});

  final AppState? state;

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _confirmChecked = false;
  bool _isDeleting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = <String, String>{};

  AppState get _resolvedState => widget.state ?? AppStateScope.read(context);

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  bool get _hasBannerError =>
      _errorMessage != null &&
      (_fieldErrors.isEmpty ||
          _fieldErrors.keys.any((String key) => key != 'password'));

  Future<void> _submitDelete() async {
    if (_isDeleting) return;
    setState(() {
      _errorMessage = null;
      _fieldErrors = <String, String>{};
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_confirmChecked) {
      setState(() {
        _errorMessage =
            'Centang kotak konfirmasi penghapusan permanen terlebih dahulu.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isDeleting = true);
    try {
      await _resolvedState.deleteAccount(
        password: _passwordController.text,
        confirm: true,
      );
      if (!mounted) return;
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
        () => _errorMessage = 'Gagal menghapus akun. Silakan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Theme(
      data: AppTheme.light,
      child: Material(
        color: AppColors.canvas,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl + bottomInset,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Hapus Akun Permanen',
                          style: AppTheme.editorialStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dangerFg,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isDeleting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        tooltip: 'Tutup',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Masukkan kata sandimu untuk mengonfirmasi penghapusan akun ini.',
                    style: AppTheme.bodyStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (_hasBannerError) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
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
                      child: Text(
                        _errorMessage!,
                        style: AppTheme.bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.dangerFg,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  TitikTextField(
                    key: const Key('delete-account-password-field'),
                    label: 'Kata sandi saat ini',
                    controller: _passwordController,
                    hintText: 'Masukkan kata sandi',
                    errorText: _fieldErrors['password'],
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_errorMessage != null ||
                          _fieldErrors.containsKey('password')) {
                        setState(() {
                          _errorMessage = null;
                          _fieldErrors = Map<String, String>.from(_fieldErrors)
                            ..remove('password');
                        });
                      }
                    },
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      tooltip: _obscurePassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Kata sandi wajib diisi untuk konfirmasi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CheckboxListTile(
                    key: const Key('delete-account-confirm-checkbox'),
                    value: _confirmChecked,
                    onChanged: _isDeleting
                        ? null
                        : (bool? val) {
                            setState(() {
                              _confirmChecked = val ?? false;
                              _errorMessage = null;
                            });
                          },
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.dangerFg,
                    title: Text(
                      'Saya memahami bahwa akun, profil, makanan, penawaran, lokasi, dan notifikasi saya akan dihapus permanen.',
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isDeleting
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          key: const Key('delete-account-submit-btn'),
                          onPressed: _isDeleting ? null : _submitDelete,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.dangerFg,
                            foregroundColor: AppColors.surface,
                          ),
                          child: _isDeleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.surface,
                                  ),
                                )
                              : const Text('Hapus Akun Permanen'),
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
