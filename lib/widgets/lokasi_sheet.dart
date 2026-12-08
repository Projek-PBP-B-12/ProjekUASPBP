import 'package:flutter/material.dart';

import '../models/saved_location.dart';
import '../services/api_client.dart';
import '../services/nominatim_service.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'titik_text_field.dart';

/// Bottom sheet untuk menambah atau mengubah lokasi tersimpan beserta pencarian Nominatim.
class FormLokasiSheet extends StatefulWidget {
  const FormLokasiSheet({
    super.key,
    this.lokasiAwal,
    required this.onLokasiDipakai,
  });

  final SavedLocation? lokasiAwal;
  final ValueChanged<String> onLokasiDipakai;

  @override
  State<FormLokasiSheet> createState() => _FormLokasiSheetState();
}

class _FormLokasiSheetState extends State<FormLokasiSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controllerCari = TextEditingController();
  late final _controllerNamaArea = TextEditingController(
    text: widget.lokasiAwal?.areaName ?? '',
  );
  late final _controllerLat = TextEditingController(
    text: widget.lokasiAwal?.latitude.toStringAsFixed(6) ?? '',
  );
  late final _controllerLon = TextEditingController(
    text: widget.lokasiAwal?.longitude.toStringAsFixed(6) ?? '',
  );

  bool _jadikanBawaan = false;
  bool _sedangMencari = false;
  bool _sedangMenyimpan = false;
  bool _sudahInisialisasi = false;

  String? _galatCari;
  String? _galatForm;
  String? _infoKandidat;
  List<GeocodingCandidate> _kandidat = const [];

  bool get _isEdit => widget.lokasiAwal != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sudahInisialisasi) return;
    _sudahInisialisasi = true;
    final state = AppStateScope.read(context);
    _jadikanBawaan = _isEdit
        ? widget.lokasiAwal!.id == state.profile.defaultLocationId
        : state.locations.isEmpty || state.defaultLocation == null;
  }

  @override
  void dispose() {
    _controllerCari.dispose();
    _controllerNamaArea.dispose();
    _controllerLat.dispose();
    _controllerLon.dispose();
    super.dispose();
  }

  Future<void> _cariArea() async {
    final kataKunci = _controllerCari.text.trim();
    if (kataKunci.length < 3) {
      setState(() {
        _galatCari = 'Kata kunci pencarian minimal 3 karakter.';
        _kandidat = const [];
      });
      return;
    }

    setState(() {
      _sedangMencari = true;
      _galatCari = null;
      _infoKandidat = null;
    });

    try {
      final hasil = await AppStateScope.read(context).searchAddress(kataKunci);
      if (!mounted) return;
      setState(() {
        _kandidat = hasil;
        if (hasil.isEmpty) {
          _galatCari =
              'Area tidak ditemukan. Coba kata kunci lain atau isi koordinat manual.';
        }
      });
    } on GeocodingException catch (err) {
      if (!mounted) return;
      setState(() {
        _galatCari = err.message;
        _kandidat = const [];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _galatCari = 'Gagal mencari lokasi. Coba lagi sebentar.');
    } finally {
      if (mounted) setState(() => _sedangMencari = false);
    }
  }

  void _terapkanKandidat(GeocodingCandidate kandidat) {
    setState(() {
      _controllerNamaArea.text = kandidat.areaName;
      _controllerLat.text = kandidat.latitude.toStringAsFixed(6);
      _controllerLon.text = kandidat.longitude.toStringAsFixed(6);
      _infoKandidat =
          'Kolom diisi dari hasil "${kandidat.areaName}". Periksa lalu ketuk Simpan lokasi.';
      _galatForm = null;
    });
  }

  String? _validasiKoordinat(
    String? nilai, {
    required String label,
    required double min,
    required double max,
  }) {
    final bersih = nilai?.trim().replaceAll(',', '.') ?? '';
    if (bersih.isEmpty) return '$label wajib diisi.';
    final angka = double.tryParse(bersih);
    if (angka == null || !angka.isFinite) {
      return '$label harus berupa angka valid.';
    }
    if (angka < min || angka > max) {
      return '$label harus antara ${min.toInt()} dan ${max.toInt()}.';
    }
    final indeksTitik = bersih.indexOf('.');
    if (indeksTitik != -1 && bersih.substring(indeksTitik + 1).length > 6) {
      return '$label maksimal 6 angka di belakang koma.';
    }
    return null;
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final namaArea = _controllerNamaArea.text.trim();
    final lat = double.parse(_controllerLat.text.trim().replaceAll(',', '.'));
    final lon = double.parse(_controllerLon.text.trim().replaceAll(',', '.'));

    setState(() {
      _sedangMenyimpan = true;
      _galatForm = null;
    });

    final state = AppStateScope.read(context);
    try {
      if (_isEdit) {
        await state.updateLocation(
          widget.lokasiAwal!.id,
          areaName: namaArea,
          latitude: lat,
          longitude: lon,
          makeDefault: _jadikanBawaan,
        );
      } else {
        await state.createLocation(
          areaName: namaArea,
          latitude: lat,
          longitude: lon,
          makeDefault: _jadikanBawaan,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (err) {
      if (_isEdit && (err.isConflict || err.code == 'LOCATION_IN_USE')) {
        widget.onLokasiDipakai(widget.lokasiAwal!.id);
      }
      if (mounted) setState(() => _galatForm = err.message);
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final jarakBawah = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xl + jarakBawah,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit Lokasi' : 'Tambah Lokasi Baru',
                        style: AppTheme.editorialStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Cari area via OpenStreetMap atau masukkan koordinat secara manual.',
                  style: AppTheme.bodyStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Pencarian Lokasi (Nominatim)',
                  style: AppTheme.bodyStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controllerCari,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _cariArea(),
                        style: AppTheme.bodyStyle(fontSize: 14.5),
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Kukusan, Beji, Margonda',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton.tonal(
                      onPressed: _sedangMencari ? null : _cariArea,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      child: _sedangMencari
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Cari Area'),
                    ),
                  ],
                ),
                if (_galatCari != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _galatCari!,
                    style: AppTheme.bodyStyle(
                      fontSize: 12.5,
                      color: AppColors.dangerFg,
                    ),
                  ),
                ],
                if (_kandidat.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Material(
                    color: AppColors.canvas,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _kandidat.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (_, indeks) {
                          final item = _kandidat[indeks];
                          return ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.place_outlined,
                              color: AppColors.teal,
                              size: 18,
                            ),
                            title: Text(
                              item.areaName,
                              style: AppTheme.bodyStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              item.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.bodyStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            onTap: () => _terapkanKandidat(item),
                          );
                        },
                      ),
                    ),
                  ),
                ],
                if (_infoKandidat != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.tealTint,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Text(
                      _infoKandidat!,
                      style: AppTheme.bodyStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.tealDark,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                TitikTextField(
                  label: 'Nama area',
                  controller: _controllerNamaArea,
                  hintText: 'Contoh: Kos Kukusan atau Rumah Beji',
                  helperText: 'Wajib diisi, maksimal 100 karakter.',
                  textInputAction: TextInputAction.next,
                  validator: (nilai) {
                    final bersih = nilai?.trim() ?? '';
                    if (bersih.isEmpty) return 'Nama area wajib diisi.';
                    if (bersih.length > 100) {
                      return 'Nama area maksimal 100 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TitikTextField(
                        label: 'Latitude',
                        controller: _controllerLat,
                        hintText: '-6.361234',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) => _validasiKoordinat(
                          v,
                          label: 'Latitude',
                          min: -90,
                          max: 90,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TitikTextField(
                        label: 'Longitude',
                        controller: _controllerLon,
                        hintText: '106.821234',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        textInputAction: TextInputAction.done,
                        validator: (v) => _validasiKoordinat(
                          v,
                          label: 'Longitude',
                          min: -180,
                          max: 180,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                CheckboxListTile(
                  value: _jadikanBawaan,
                  onChanged: (val) =>
                      setState(() => _jadikanBawaan = val ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.teal,
                  title: Text(
                    'Jadikan lokasi bawaan peta',
                    style: AppTheme.bodyStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_galatForm != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Text(
                      _galatForm!,
                      style: AppTheme.bodyStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.dangerFg,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _sedangMenyimpan ? null : _simpan,
                    icon: _sedangMenyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.surface,
                            ),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Simpan lokasi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}