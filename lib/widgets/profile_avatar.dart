import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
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
        style: TextStyle(fontSize: size * 0.31, fontWeight: FontWeight.w700, color: AppColors.onPrimary),
      ),
    );
  }
}

/// Bottom sheet with the 6 cats and "use my initials". Saves the choice.
Future<void> showAvatarPicker(BuildContext context) {
  return showAppSheet<void>(context, builder: (_) => const _AvatarPicker());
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
    return AppSheet(
      title: context.s.chooseAvatar,
      subtitle: context.s.chooseAvatarSub,
      children: [
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 12,
          childAspectRatio: 0.82,
          children: [
            for (final breed in CatBreed.values)
              _Choice(
                breed: breed,
                selected: breed.key == current,
                onTap: () => _pick(context, breed.key),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SecondaryButton(label: context.s.useInitials, onPressed: current == null ? null : () => _pick(context, null)),
      ],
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
          mainAxisAlignment: MainAxisAlignment.center,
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
                fontSize: AppText.small,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.gold : AppColors.gray700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
