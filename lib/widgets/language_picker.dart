import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_language.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'form_layout.dart';

/// Bottom sheet to switch between English and Bahasa Melayu.
/// The change applies at once and is saved on the phone.
Future<void> showLanguagePicker(BuildContext context) {
  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      final provider = sheetContext.watch<LanguageProvider>();
      return AppSheet(
        title: sheetContext.s.chooseLanguage,
        subtitle: sheetContext.s.learnStaysMalay,
        children: [
          for (final language in AppLanguage.values)
            _LanguageOption(
              language: language,
              selected: provider.language == language,
              onTap: () async {
                await provider.setLanguage(language);
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
            ),
          QuietButton(label: sheetContext.s.cancel, onPressed: () => Navigator.of(sheetContext).pop()),
        ],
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
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.green100 : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
                color: selected ? AppColors.gold : AppColors.fieldBorder, width: selected ? 2 : 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(language.nativeName,
                        style: TextStyle(
                            fontSize: AppText.body,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: AppColors.ink)),
                  ),
                  if (selected) const Icon(Icons.check, size: 22, color: AppColors.gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows the current language on screens before log in (Welcome).
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>().language;
    return QuietButton(
      icon: Icons.language,
      label: '${context.s.language}: ${language.nativeName}',
      onPressed: () => showLanguagePicker(context),
    );
  }
}
