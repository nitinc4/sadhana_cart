import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20services/customer/customer_service.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/enums/gender_enum.dart';
import 'package:sadhana_cart/core/helper/file_picker_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/helper/extension_helper.dart';
import 'package:image_cropper/image_cropper.dart';

class EditProfileSettings extends ConsumerStatefulWidget {
  final String name;
  final int contactNo;
  final String profileImage;
  final String gender;
  final String email;
  final DateTime? createdAt;

  const EditProfileSettings({
    super.key,
    required this.name,
    required this.contactNo,
    required this.profileImage,
    required this.gender,
    required this.email,
    this.createdAt,
  });

  @override
  ConsumerState<EditProfileSettings> createState() =>
      _EditProfileSettingsState();
}

class _EditProfileSettingsState extends ConsumerState<EditProfileSettings> {
  late final TextEditingController userNameController;
  late final TextEditingController phoneController;
  late final TextEditingController emailController;

  @override
  void initState() {
    super.initState();
    userNameController = TextEditingController(text: widget.name);
    phoneController = TextEditingController(text: widget.contactNo.toString());
    emailController = TextEditingController(text: widget.email);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(genderProvider.notifier).state = widget.gender;
    });
  }

  @override
  void dispose() {
    userNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loader = ref.watch(loadingProvider);
    final File? image = ref.watch(profileImageProvider);
    final String? gender = ref.watch(genderProvider);

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.editProfile)),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20),
        child: CustomElevatedButton(
          child: loader
              ? const Loader()
              : Text(AppLocalizations.of(context)!.save, style: customElevatedButtonTextStyle),
          onPressed: () async {
            if (loader) return;

            final phone = int.tryParse(phoneController.text);

            if (userNameController.text.trim().isEmpty) {
              _toast(context, 'Name cannot be empty');
              return;
            }

            if (phone == null || phoneController.text.length != 10) {
              _toast(context, 'Enter valid 10 digit phone');
              return;
            }

            final success = await CustomerService.updateCustomerProfile(
              context: context,
              ref: ref,
              name: userNameController.text.trim(),
              contactNo: phone,
              email: emailController.text.trim(),
              profileImage: image,
              gender: gender ?? GenderEnum.none.label,
            );

            if (success && mounted) Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),

            CircleAvatar(
              radius: 60,
              backgroundImage: _getImage(image),
              child: Align(
                alignment: Alignment.bottomRight,
                child: IconButton(
                  icon: const Icon(Icons.camera_alt),
                  onPressed: () async {
                    final picked = await FilePickerHelper.pickImage();
                    if (picked != null) {
                      final theme = Theme.of(context);
                      final croppedFile = await ImageCropper().cropImage(
                        sourcePath: picked.path,
                        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
                        uiSettings: [
                          AndroidUiSettings(
                            toolbarTitle: 'Crop Profile Picture',
                            toolbarColor: theme.colorScheme.primary,
                            toolbarWidgetColor: theme.colorScheme.onPrimary,
                            initAspectRatio: CropAspectRatioPreset.square,
                            lockAspectRatio: true,
                            hideBottomControls: true,
                          ),
                          IOSUiSettings(
                            title: 'Crop Profile Picture',
                            aspectRatioLockEnabled: true,
                            resetAspectRatioEnabled: false,
                            aspectRatioPickerButtonHidden: true,
                          ),
                        ],
                      );
                      
                      if (croppedFile != null) {
                        ref.read(profileImageProvider.notifier).state = File(croppedFile.path);
                      }
                    }
                  },
                ),
              ),
            ),

            const SizedBox(height: 30),

            CustomTextFormField(
              controller: userNameController,
              labelText: AppLocalizations.of(context)!.nameLabel,
            ),
            const SizedBox(height: 16),

            // Email (Read only)
            CustomTextFormField(
              controller: emailController,
              labelText: 'Email',
            ),
            const SizedBox(height: 16),

            CustomTextFormField(
              controller: phoneController,
              keyboardType: TextInputType.number,
              maxLength: 10,
              labelText: 'Phone number',
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: GenderEnum.values.map((e) => e.label).contains(gender) ? gender : GenderEnum.none.label,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: GenderEnum.values
                  .map(
                    (e) => DropdownMenuItem(
                  value: e.label,
                  child: Text(e.label),
                ),
              )
                  .toList(),
              onChanged: (val) =>
              ref.read(genderProvider.notifier).state = val,
            ),

            const SizedBox(height: 20),

            if (widget.createdAt != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Member since ${_formatDate(widget.createdAt!)}",
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  ImageProvider _getImage(File? image) {
    if (image != null) return FileImage(image);
    if (widget.profileImage.isNotEmpty) {
      return ExtensionHelper.getImageProvider(widget.profileImage);
    }
    return const AssetImage(AppImages.noProfile);
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  String _formatDate(DateTime date) {
    const months = [
      "Jan","Feb","Mar","Apr","May","Jun",
      "Jul","Aug","Sep","Oct","Nov","Dec"
    ];
    return "${months[date.month - 1]} ${date.year}";
  }
}
