import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/air_quality.dart';

/// Search bar putih membulat + dropdown saran kota.
///
/// Dinamai `AppSearchBar` agar tidak bentrok dengan widget `SearchBar`
/// bawaan Material. Widget ini TIDAK memanggil API sendiri: ia hanya
/// menerima fungsi [fetchSuggestions] dari HomeScreen (logika terpisah dari UI).
class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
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
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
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
            _Field(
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

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(100);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppTheme.softShadow,
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        onSubmitted: onSubmitted,
        style: AppTheme.subtitle.copyWith(fontWeight: FontWeight.w600),
        cursorColor: AppTheme.primary,
        decoration: InputDecoration(
          hintText: 'Cari kota, mis. bandung',
          hintStyle: AppTheme.subtitle.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
          filled: true,
          fillColor: AppTheme.surface,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Icon(Icons.search_rounded, color: AppTheme.textMuted),
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.all(6),
            child: IconButton.filled(
              tooltip: 'Cari kota',
              style: IconButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              onPressed: () => onSubmitted(controller.text),
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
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
          color: AppTheme.surface,
          elevation: 8,
          shadowColor: const Color(0x331E2A35),
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: width,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 6),
              shrinkWrap: true,
              itemCount: options.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppTheme.border,
              ),
              itemBuilder: (context, i) {
                final s = options[i];
                return ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.location_on_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                  title: Text(
                    s.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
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
    );
  }
}
