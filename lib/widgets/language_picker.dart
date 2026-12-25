import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_language.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';

/// Bottom sheet to switch between English and Bahasa Melayu.
/// The change applies at once and is saved on the phone.
Future<void> showLanguagePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) {
      final provider = sheetContext.watch<LanguageProvider>();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sheetContext.s.chooseLanguage,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 10),
              for (final language in AppLanguage.values)
                _LanguageOption(
                  language: language,
                  selected: provider.language == language,
                  onTap: () async {
                    await provider.setLanguage(language);
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                  },
                ),
              const SizedBox(height: 6),
              Text(sheetContext.s.learnStaysMalay,
                  style: const TextStyle(fontSize: 12, color: AppColors.gray600, height: 1.4)),
            ],
          ),
        ),
      );
    },
  );
}

class _LanguageOption extends StatelessWidget {
  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;
  const _LanguageOption({required this.language, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.surfaceHigh : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? AppColors.gold : AppColors.gray300),
            ),
            child: Row(
              children: [
                Text(language == AppLanguage.ms ? 'BM' : 'EN',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.gold)),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(language.nativeName,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
                Icon(selected ? Icons.check_circle : Icons.circle_outlined,
                    size: 20, color: selected ? AppColors.gold : AppColors.gray500),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small "EN / BM" button for screens before log in (Welcome).
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>().language;
    return TextButton.icon(
      onPressed: () => showLanguagePicker(context),
      style: TextButton.styleFrom(foregroundColor: AppColors.ink),
      icon: const Icon(Icons.translate, size: 18),
      label: Text(language == AppLanguage.ms ? 'BM' : 'EN',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
    );
  }
}
