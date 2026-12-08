import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/donor_contact.dart';
import '../domain/repository_failure.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'editorial_card.dart';
import 'info_callout.dart';

/// Opens the donor contact modal sheet for `GET /api/contacts/<user_id>/`.
Future<void> showDonorContactSheet(
  BuildContext context, {
  required int userId,
  String? foodName,
  AppState? state,
}) {
  final resolvedState = state ?? AppStateScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      return DonorContactSheet(
        userId: userId,
        foodName: foodName,
        state: resolvedState,
      );
    },
  );
}

/// Modal bottom sheet displaying donor WhatsApp & Line ID while protecting email & location.
class DonorContactSheet extends StatefulWidget {
  const DonorContactSheet({
    super.key,
    required this.userId,
    this.foodName,
    this.state,
  });

  final int userId;
  final String? foodName;
  final AppState? state;

  @override
  State<DonorContactSheet> createState() => _DonorContactSheetState();
}

class _DonorContactSheetState extends State<DonorContactSheet> {
  Future<DonorContact>? _contactFuture;
  bool _openingWhatsApp = false;
  String? _statusMessage;

  AppState get _resolvedState => widget.state ?? AppStateScope.read(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _contactFuture ??= _resolvedState.getDonorContact(widget.userId);
  }

  void _retry() {
    setState(() {
      _statusMessage = null;
      _contactFuture = _resolvedState.getDonorContact(widget.userId);
    });
  }

  Future<void> _openWhatsApp(Uri uri) async {
    if (_openingWhatsApp) return;
    setState(() {
      _openingWhatsApp = true;
      _statusMessage = null;
    });

    bool opened;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }

    if (!mounted) return;
    setState(() {
      _openingWhatsApp = false;
      if (!opened) {
        _statusMessage =
            'WhatsApp tidak bisa dibuka. Salin nomor untuk menghubungi donor.';
      }
    });
  }

  Future<void> _copyValue(String label, String value) async {
    var message = '$label disalin.';
    try {
      await Clipboard.setData(ClipboardData(text: value));
    } on PlatformException {
      message = '$label tidak bisa disalin. Salin secara manual.';
    } on MissingPluginException {
      message = '$label tidak bisa disalin. Salin secara manual.';
    }
    if (!mounted) return;
    setState(() => _statusMessage = message);
  }

  @override
  Widget build(BuildContext context) {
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
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: SingleChildScrollView(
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
                        'Kontak Donor',
                        style: AppTheme.editorialStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup',
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FutureBuilder<DonorContact>(
                  future: _contactFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.teal,
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      final err = snapshot.error;
                      final message = err is ApiException
                          ? err.message
                          : 'Kontak donor gagal dimuat.';
                      return EditorialCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              message,
                              style: AppTheme.bodyStyle(
                                fontSize: 13,
                                color: AppColors.dangerFg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            OutlinedButton.icon(
                              onPressed: _retry,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                      );
                    }
                    return _buildContactBody(snapshot.requireData);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactBody(DonorContact contact) {
    final handle = contact.username.startsWith('@')
        ? contact.username
        : '@${contact.username}';
    final cleanFood = widget.foodName?.trim() ?? '';
    final headerSubtitle = cleanFood.isNotEmpty
        ? '$handle · $cleanFood'
        : handle;
    final cleanWa = contact.whatsappNumber.trim();
    final cleanLine = contact.lineId.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          headerSubtitle,
          style: AppTheme.bodyStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.teal,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const InfoCallout(
          title: 'Privasi terjaga',
          body: 'Email dan alamat persis donor tidak ditampilkan.',
          icon: Icons.shield_outlined,
          tone: InfoCalloutTone.tealTint,
        ),
        if (cleanWa.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          _ContactRowCard(
            label: 'WhatsApp',
            value: cleanWa,
            linkUri: contact.whatsappUri,
            copyKey: const Key('donor-copy-whatsapp-btn'),
            onCopy: () => _copyValue('WhatsApp', cleanWa),
            onOpenLink: _openingWhatsApp || contact.whatsappUri == null
                ? null
                : () => _openWhatsApp(contact.whatsappUri!),
          ),
        ],
        if (cleanLine.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          _ContactRowCard(
            label: 'ID Line',
            value: cleanLine,
            copyKey: const Key('donor-copy-line-btn'),
            onCopy: () => _copyValue('ID Line', cleanLine),
          ),
        ],
        if (!contact.hasAnyContact) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          EditorialCard(
            child: Text(
              'Donor belum menambahkan WhatsApp atau ID Line.',
              style: AppTheme.bodyStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
        if (_statusMessage != null) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _statusMessage!,
            style: AppTheme.bodyStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.teal,
            ),
          ),
        ],
      ],
    );
  }
}

class _ContactRowCard extends StatelessWidget {
  const _ContactRowCard({
    required this.label,
    required this.value,
    required this.copyKey,
    required this.onCopy,
    this.linkUri,
    this.onOpenLink,
  });

  final String label;
  final String value;
  final Key copyKey;
  final VoidCallback onCopy;
  final Uri? linkUri;
  final VoidCallback? onOpenLink;

  @override
  Widget build(BuildContext context) {
    return EditorialCard(
      showShadow: false,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: AppTheme.bodyStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  value,
                  style: AppTheme.bodyStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (linkUri != null) ...<Widget>[
                  const SizedBox(height: 2),
                  TextButton(
                    onPressed: onOpenLink,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 24),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.centerLeft,
                    ),
                    child: Text(
                      linkUri.toString(),
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton(
            key: copyKey,
            onPressed: onCopy,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            ),
            child: const Text('Salin'),
          ),
        ],
      ),
    );
  }
}
