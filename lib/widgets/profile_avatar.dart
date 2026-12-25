import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../utils/error_messages.dart';
import 'cat_avatar.dart';
import 'form_fields.dart';

/// The student's avatar: the chosen cat, or their initials when none is set.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.size = 52});

  final StudentProfile? profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final breed = CatBreed.fromKey(profile?.avatarKey);
    if (breed != null) return CatAvatar(breed: breed, size: size);
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        profile?.initials ?? '?',
        style: TextStyle(fontSize: size * 0.31, fontWeight: FontWeight.w800, color: AppColors.onPrimary),
      ),
    );
  }
}

/// Bottom sheet with the 6 cats and "use my initials". Saves the choice.
Future<void> showAvatarPicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    // Let the sheet grow to fit all six cats (fix 25/12/2026: the default
    // height cut off "Use my initials" with a bottom overflow).
    isScrollControlled: true,
    builder: (_) => const _AvatarPicker(),
  );
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker();

  Future<void> _pick(BuildContext context, String? key) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ProfileProvider>().setAvatar(key);
      navigator.pop();
      showAppSnackBarOn(messenger, S.current.avatarSaved);
    } catch (e) {
      showAppSnackBarOn(messenger, friendlyErrorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<ProfileProvider>().profile?.avatarKey;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.s.chooseAvatar,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 4),
            Text(context.s.chooseAvatarSub, style: const TextStyle(fontSize: 13, color: AppColors.gray600)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 0.9,
              children: [
                for (final breed in CatBreed.values)
                  _Choice(
                    breed: breed,
                    selected: breed.key == current,
                    onTap: () => _pick(context, breed.key),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: current == null ? null : () => _pick(context, null),
                icon: const Icon(Icons.text_fields_rounded, size: 18),
                label: Text(context.s.useInitials),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.breed, required this.selected, required this.onTap});

  final CatBreed breed;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: breed.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? AppColors.gold : Colors.transparent, width: 3),
              ),
              child: ExcludeSemantics(child: CatAvatar(breed: breed, size: 72)),
            ),
            const SizedBox(height: 6),
            Text(
              breed.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.gold : AppColors.gray700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
