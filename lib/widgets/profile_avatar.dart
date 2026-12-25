import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/student_profile.dart';
import '../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/error_messages.dart';
import 'cat_avatar.dart';
import 'design_a.dart';
import 'form_fields.dart';

/// The student's avatar: their own photo, the chosen cat, or their initials.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.photo, this.size = 52});

  final StudentProfile? profile;

  /// The photo from [ProfileProvider.photo], if there is one.
  final Uint8List? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (photo != null) {
      return ClipOval(
        child: Image.memory(photo!, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true),
      );
    }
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

/// Lets the student choose a picture from the gallery. Null = cancelled.
/// Android's own photo picker is used, so no permission is needed.
Future<Uint8List?> pickPhotoFromGallery() async {
  final file = await ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, requestFullMetadata: false);
  return file?.readAsBytes();
}

/// Bottom sheet with "use my own photo", the 6 cats and "use my initials".
/// [pickPhoto] is replaced in tests only.
Future<void> showAvatarPicker(BuildContext context, {Future<Uint8List?> Function() pickPhoto = pickPhotoFromGallery}) {
  return showAppSheet<void>(context, builder: (_) => _AvatarPicker(pickPhoto: pickPhoto));
}

class _AvatarPicker extends StatefulWidget {
  const _AvatarPicker({required this.pickPhoto});

  final Future<Uint8List?> Function() pickPhoto;

  @override
  State<_AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<_AvatarPicker> {
  bool _isSaving = false;
  bool _isUploading = false;
  String? _error;

  /// Runs [action], then closes the sheet. An error stays in the sheet.
  Future<void> _run(Future<void> Function() action) async {
    if (_isSaving) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await action();
      showAppSnackBarOn(messenger, S.current.avatarSaved);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = _isUploading = false);
    }
  }

  Future<void> _usePhoto() async {
    if (_isSaving) return;
    final provider = context.read<ProfileProvider>();
    final Uint8List? bytes;
    try {
      bytes = await widget.pickPhoto();
    } catch (_) {
      if (mounted) setState(() => _error = S.current.errPhoto);
      return;
    }
    if (bytes == null || !mounted) return;
    setState(() => _isUploading = true);
    await _run(() => provider.setPhoto(bytes!));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    final hasPhoto = provider.profile?.photoPath != null;
    final current = provider.profile?.avatarKey;
    return AppSheet(
      title: context.s.chooseAvatar,
      subtitle: context.s.chooseAvatarSub,
      children: [
        if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 16)],
        if (provider.photo != null) ...[
          Center(child: ProfileAvatar(profile: provider.profile, photo: provider.photo, size: 96)),
          const SizedBox(height: 14),
        ],
        PrimaryButton(
          label: _isUploading
              ? context.s.savingPhoto
              : hasPhoto
                  ? context.s.changePhoto
                  : context.s.useOwnPhoto,
          onPressed: _isSaving ? null : _usePhoto,
        ),
        if (hasPhoto) QuietButton(label: context.s.removePhoto, onPressed: _isSaving ? null : () => _run(provider.removePhoto)),
        const SizedBox(height: 8),
        Text(context.s.photoPrivate, textAlign: TextAlign.center, style: mutedText),
        const SizedBox(height: 18),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            // Room for the cat and one line of text at any text size.
            mainAxisExtent: 92 + MediaQuery.textScalerOf(context).scale(AppText.small) * 1.5,
          ),
          children: [
            for (final breed in CatBreed.values)
              _Choice(
                breed: breed,
                selected: !hasPhoto && breed.key == current,
                onTap: () => _run(() => provider.setAvatar(breed.key)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SecondaryButton(
          label: context.s.useInitials,
          onPressed: _isSaving || (current == null && !hasPhoto) ? null : () => _run(() => provider.setAvatar(null)),
        ),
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
