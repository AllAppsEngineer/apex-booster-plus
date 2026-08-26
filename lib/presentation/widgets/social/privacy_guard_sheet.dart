import 'package:flutter/material.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/theme/apex_theme_colors.dart';

Future<bool> showPrivacyGuardSheet(
  BuildContext context,
  AppLanguage lang,
) async {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final colors =
      Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: isDark ? const Color(0xFF111111) : colors.surfaceContainerHigh,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => _PrivacyGuardContent(lang: lang),
  );
  return result ?? false;
}

class _PrivacyGuardContent extends StatelessWidget {
  final AppLanguage lang;
  const _PrivacyGuardContent({required this.lang});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(lang);
    final navBottom = MediaQuery.of(context).viewPadding.bottom;
    final bottomGap = (navBottom > 0 ? navBottom : 48.0) + 32.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return SafeArea(
      top: false,
      child: Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF3A3A3A) : colors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.privacyGuardTitle,
            style: TextStyle(
              color: isDark ? Colors.white : colors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.privacyGuardBody,
            style: TextStyle(
                color: isDark ? const Color(0xFFA1A1AA) : colors.textSecondary,
                fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            s.privacyGuardNoAutoPost,
            // Reassurance text directly on the sheet's own (Light) surface —
            // official apexGreen fails 4.5:1 there; migrated to
            // greenOnContainerLight. Dark unchanged.
            style: TextStyle(
              color: isDark ? const Color(0xFF22C55E) : colors.greenOnContainerLight,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        isDark ? const Color(0xFFA1A1AA) : colors.textSecondary,
                    side: BorderSide(
                        color: isDark ? const Color(0xFF2A2A2A) : colors.divider),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(s.privacyGuardCancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
                    foregroundColor: Colors.black,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    s.privacyGuardConfirm,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
