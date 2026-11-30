import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';

/// Search bar kaca + dropdown saran kota.
///
/// Dinamai `GlassSearchBar` agar tidak bentrok dengan widget `SearchBar`
/// bawaan Material. Widget ini TIDAK memanggil API sendiri: ia hanya
/// menerima fungsi [fetchSuggestions] dari HomeScreen (logika terpisah dari UI).
class GlassSearchBar extends StatefulWidget {
  const GlassSearchBar({
    super.key,
    required this.onSubmitted,
    required this.onSuggestionSelected,
    required this.fetchSuggestions,
  });

  /// Dipanggil saat user menekan enter / tombol cari.
  final ValueChanged<String> onSubmitted;

  /// Dipanggil saat user memilih salah satu saran.
  final ValueChanged<CitySuggestion> onSuggestionSelected;

  final Future<List<CitySuggestion>> Function(String keyword) fetchSuggestions;

  @override
  State<GlassSearchBar> createState() => _GlassSearchBarState();
}

class _GlassSearchBarState extends State<GlassSearchBar> {
  static const _debounce = Duration(milliseconds: 400);
  int _requestId = 0;

  /// Debounce: tunggu user berhenti mengetik 400 ms sebelum memanggil API,
  /// supaya tidak mengirim request di setiap huruf.
  Future<Iterable<CitySuggestion>> _options(TextEditingValue value) async {
    final keyword = value.text.trim();
    final id = ++_requestId;
    if (keyword.length < 2) return const [];

    await Future<void>.delayed(_debounce);
    if (id != _requestId) return const []; // sudah ada ketikan yang lebih baru

    try {
      final results = await widget.fetchSuggestions(keyword);
      return id == _requestId ? results.take(6) : const [];
    } catch (_) {
      return const []; // saran bersifat opsional, abaikan error-nya
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => RawAutocomplete<CitySuggestion>(
        optionsBuilder: _options,
        displayStringForOption: (s) => s.name,
        onSelected: (s) {
          FocusScope.of(context).unfocus();
          widget.onSuggestionSelected(s);
        },
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
            _GlassField(
              controller: controller,
              focusNode: focusNode,
              onSubmitted: (text) {
                focusNode.unfocus();
                if (text.trim().isNotEmpty) widget.onSubmitted(text.trim());
              },
            ),
        optionsViewBuilder: (context, onSelected, options) => _SuggestionList(
          width: constraints.maxWidth,
          options: options.toList(),
          onSelected: onSelected,
        ),
      ),
    );
  }
}

class _GlassField extends StatelessWidget {
  const _GlassField({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusL);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppTheme.glassBlur,
          sigmaY: AppTheme.glassBlur,
        ),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          onSubmitted: onSubmitted,
          style: AppTheme.subtitle.copyWith(color: AppTheme.textPrimary),
          cursorColor: AppTheme.accentCyan,
          decoration: InputDecoration(
            hintText: 'Cari kota, mis. jakarta',
            hintStyle: AppTheme.subtitle.copyWith(color: AppTheme.textMuted),
            filled: true,
            fillColor: Colors.white.withValues(
              alpha: AppTheme.glassFillOpacity,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppTheme.textSecondary,
            ),
            suffixIcon: IconButton(
              tooltip: 'Cari kota',
              icon: const Icon(
                Icons.arrow_forward_rounded,
                color: AppTheme.accentCyan,
              ),
              onPressed: () => onSubmitted(controller.text),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 18,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(
                color: Colors.white.withValues(
                  alpha: AppTheme.glassBorderOpacity,
                ),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppTheme.accentCyan),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionList extends StatelessWidget {
  const _SuggestionList({
    required this.width,
    required this.options,
    required this.onSelected,
  });

  final double width;
  final List<CitySuggestion> options;
  final ValueChanged<CitySuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusM);
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Material(
          color: Colors.transparent,
          child: SizedBox(
            width: width,
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  decoration: BoxDecoration(
                    // Sedikit lebih pekat dari kartu biasa supaya teks saran
                    // tetap terbaca di atas konten di belakangnya.
                    color: AppTheme.navyLight.withValues(alpha: 0.85),
                    borderRadius: radius,
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: AppTheme.glassBorderOpacity,
                      ),
                    ),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    itemBuilder: (context, i) {
                      final s = options[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: AppTheme.accentCyan,
                          size: 20,
                        ),
                        title: Text(
                          s.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body.copyWith(
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        trailing: s.aqi == null
                            ? null
                            : Text('AQI ${s.aqi}', style: AppTheme.caption),
                        onTap: () => onSelected(s),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
