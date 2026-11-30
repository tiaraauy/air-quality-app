import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/search_history.dart';

/// Deretan chip kaca berisi riwayat pencarian (bisa digeser horizontal).
class HistoryChips extends StatelessWidget {
  const HistoryChips({super.key, required this.items, required this.onTap});

  final List<SearchHistory> items;
  final ValueChanged<SearchHistory> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) =>
            _GlassChip(item: items[i], onTap: () => onTap(items[i])),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.item, required this.onTap});

  final SearchHistory item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(100);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: Colors.white.withValues(alpha: AppTheme.glassFillOpacity),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: Colors.white.withValues(
                alpha: AppTheme.glassBorderOpacity,
              ),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.history_rounded,
                    size: 16,
                    color: AppTheme.accentCyan,
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.caption.copyWith(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                      ),
                    ),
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
