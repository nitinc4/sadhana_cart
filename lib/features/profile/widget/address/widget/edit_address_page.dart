import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/features/profile/widget/address/service/address_service.dart';
import 'package:sadhana_cart/features/profile/widget/address/service/pincode_service.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

import '../../../../../core/helper/geolocation_helper.dart';

class AddressTypeOption {
  final String title;
  final IconData icon;
  final Color color;

  const AddressTypeOption(this.title, this.icon, this.color);
}

const List<AddressTypeOption> addressTypeOptions = [
  AddressTypeOption("Home", Icons.home_rounded, Color(0xFF1E88E5)),
  AddressTypeOption("Work", Icons.work_rounded, Color(0xFF1565C0)),
  AddressTypeOption("Other", Icons.location_on_rounded, Color(0xFF42A5F5)),
];

class EditAddressPage extends ConsumerStatefulWidget {
  final AddressModel address;
  const EditAddressPage({super.key, required this.address});

  @override
  ConsumerState<EditAddressPage> createState() => _EditAddressPageState();
}

class _EditAddressPageState extends ConsumerState<EditAddressPage> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final streetAddress1Controller = TextEditingController();
  final streetAddress2Controller = TextEditingController();
  final cityController = TextEditingController();
  final stateController = TextEditingController();
  final zipCodeController = TextEditingController();
  final phoneNumberController = TextEditingController();
  final countryController = TextEditingController(text: "India");

  bool isAddress2Visible = false;
  bool isPincodeLoading = false;

  final List<String> countryList = const [
    "India",
    "United States",
    "United Kingdom",
    "Canada",
    "Australia",
  ];

  @override
  void initState() {
    super.initState();

    nameController.text = widget.address.name ?? "";
    streetAddress1Controller.text = widget.address.streetName;
    cityController.text = widget.address.city;
    stateController.text = widget.address.state;
    zipCodeController.text = widget.address.pinCode.toString();
    phoneNumberController.text = widget.address.phoneNumber.toString();

    _setupPincodeListener();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.address.title != null) {
        ref.read(userAddressTitleProvider.notifier).state = widget.address.title!;
      }

      // address.icon stored in Firestore is an int (codePoint). Save it to provider.
      if (widget.address.icon != null) {
        try {
          final int codePoint = widget.address.icon as int;
          ref.read(userAdderssIconProvider.notifier).state = codePoint;
        } catch (e) {
          ref.read(userAdderssIconProvider.notifier).state = Icons.home.codePoint;
        }
      }
    });
  }

  void _setupPincodeListener() {
    zipCodeController.addListener(_onPincodeChanged);
  }

  Future<void> _onPincodeChanged() async {
    final pincode = zipCodeController.text.trim();
    if (pincode.length == 6 && pincode.replaceAll(RegExp(r'[^0-9]'), '').length == 6) {
      setState(() => isPincodeLoading = true);
      try {
        final pincodeData = await PincodeService.fetchPincodeDetails(pincode);
        if (pincodeData != null && mounted) {
          setState(() {
            stateController.text = pincodeData.state;
            cityController.text = pincodeData.district.isNotEmpty ? pincodeData.district : pincodeData.region;
            isPincodeLoading = false;
          });
          log('EditAddressPage: Auto-filled state and district from pincode');
        } else {
          setState(() => isPincodeLoading = false);
        }
      } catch (e) {
        log('EditAddressPage: Error fetching pincode details: $e');
        setState(() => isPincodeLoading = false);
      }
    }
  }

  @override
  void dispose() {
    zipCodeController.removeListener(_onPincodeChanged);
    nameController.dispose();
    streetAddress1Controller.dispose();
    streetAddress2Controller.dispose();
    cityController.dispose();
    stateController.dispose();
    zipCodeController.dispose();
    phoneNumberController.dispose();
    countryController.dispose();
    super.dispose();
  }

  OutlineInputBorder _blueOutlineBorder(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: color,
        width: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryBlue = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final scaffoldBg = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Edit Address",
          style: theme.appBarTheme.titleTextStyle ?? TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: onPrimary),
        ),
        backgroundColor: primaryBlue,
        elevation: 0,
        iconTheme: IconThemeData(color: onPrimary),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final deletingLoader = ref.watch(addressDeleteLoader);
              return IconButton(
                tooltip: "Delete address",
                icon: deletingLoader
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: Loader(size: 16),
                      )
                    : const Icon(Icons.delete_outline),
                onPressed: deletingLoader
                    ? null
                    : () async {
                        final bool isSuccess = await AddressService.deleteAddress(
                          context: context,
                          id: widget.address.id ?? "",
                          ref: ref,
                        );
                        if (isSuccess && context.mounted) {
                          navigateBack(context: context);
                        }
                      },
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Consumer(
            builder: (context, ref, child) {
              // provider stores codePoint (int)
              final int iconCodePoint = ref.watch(userAdderssIconProvider);
              final title = ref.watch(userAddressTitleProvider);
              final loader = ref.watch(loadingProvider);

              return Form(
                key: formKey,
                child: DefaultTextStyle.merge(
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface) ?? TextStyle(color: theme.colorScheme.onSurface),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Address type",
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 8),

                      Wrap(
                        spacing: 8,
                        children: addressTypeOptions.map((option) {
                          final isSelected = option.title == title;
                          return GestureDetector(
                            onTap: () {
                              ref.read(userAddressTitleProvider.notifier).state = option.title;
                              // store only codePoint
                              ref.read(userAdderssIconProvider.notifier).state = option.icon.codePoint;
                            },
                            child: Container(
                              width: 95,
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                              decoration: BoxDecoration(
                                color: isSelected ? option.color.withOpacity(0.10) : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: isSelected ? option.color : theme.dividerColor, width: isSelected ? 1.5 : 1),
                              ),
                              child: Column(
                                children: [
                                  Icon(option.icon, size: 20, color: isSelected ? option.color : primaryBlue),
                                  const SizedBox(height: 4),
                                  Text(
                                    option.title,
                                    style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500, color: isSelected ? option.color : theme.colorScheme.onSurface.withOpacity(0.8)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      CustomTextFormField(
                        controller: nameController,
                        labelText: "Full Name *",
                        validator: ValidationHelper.validateTextField(text: "Name"),
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),

                      const SizedBox(height: 10),

                      CustomTextFormField(
                        controller: phoneNumberController,
                        labelText: "Phone Number *",
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        validator: ValidationHelper.validateTextField(text: "Phone Number"),
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),

                      const SizedBox(height: 10),

                      CustomTextFormField(
                        controller: streetAddress1Controller,
                        labelText: "Street Address *",
                        validator: ValidationHelper.validateTextField(text: "Street Address"),
                        isShowBorder: true,
                        suffixIcon: IconButton(
                          tooltip: "Use current location",
                          icon: Icon(
                            Icons.my_location,
                            size: 20,
                            color: primaryBlue,
                          ),
                          onPressed: () async {
                            final updated = await GeolocationHelper.getCurrentLocationAndFillAddressDetails();
                            log(updated.toString());
                            if (updated != null && mounted) {
                              setState(() {
                                streetAddress1Controller.text = updated.streetName;
                                cityController.text = updated.city;
                                stateController.text = updated.state;
                                zipCodeController.text = updated.pinCode.toString();
                              });
                            }
                          },
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),

                      const SizedBox(height: 10),

                      if (isAddress2Visible)
                        Column(
                          children: [
                            CustomTextFormField(
                              controller: streetAddress2Controller,
                              labelText: "Apt, suite, etc (optional)",
                              isShowBorder: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            const SizedBox(height: 10),
                          ],
                        )
                      else
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              isAddress2Visible = true;
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.add,
                                  size: 18,
                                  color: primaryBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Add apt, suite, etc",
                                  style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.9), fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ),

                      CustomTextFormField(
                        controller: cityController,
                        labelText: "City *",
                        validator: ValidationHelper.validateTextField(text: "City"),
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),

                      const SizedBox(height: 10),

                      CustomTextFormField(
                        controller: stateController,
                        labelText: "State *",
                        validator: ValidationHelper.validateTextField(text: "State"),
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),

                      const SizedBox(height: 10),

                      InputDecorator(
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: "Country *",
                          labelStyle: theme.textTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w400, color: theme.colorScheme.onSurface.withOpacity(0.85)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          border: _blueOutlineBorder(primaryBlue),
                          enabledBorder: _blueOutlineBorder(primaryBlue),
                          focusedBorder: _blueOutlineBorder(primaryBlue),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: countryController.text,
                            isExpanded: true,
                            icon: Icon(
                              Icons.arrow_drop_down,
                              size: 20,
                              color: primaryBlue,
                            ),
                            style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                countryController.text = value;
                              });
                            },
                            items: countryList
                                .map((c) => DropdownMenuItem<String>(value: c, child: Text(c, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface))))
                                .toList(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      CustomTextFormField(
                        controller: zipCodeController,
                        labelText: "ZIP/Postcode *",
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        validator: ValidationHelper.validateTextField(text: "ZIP/Postcode"),
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        suffixIcon: isPincodeLoading
                            ? Padding(
                                padding: const EdgeInsets.all(8),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      primaryBlue,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: CustomElevatedButton(
                          child: loader ? const Loader() : Text(
                            AppLocalizations.of(context)?.save ?? 'Save',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onPrimary),
                          ),
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;

                            final bool isSuccess = await AddressService.updateAddress(
                              id: widget.address.id ?? "",
                              context: context,
                              name: nameController.text.trim(),
                              streetName: streetAddress1Controller.text.trim(),
                              city: cityController.text.trim(),
                              state: stateController.text.trim(),
                              title: title,
                              pinCode: int.parse(zipCodeController.text.trim()),
                              phoneNumber: int.parse(phoneNumberController.text.trim()),
                              icon: iconCodePoint,
                              ref: ref,
                              lattitude: widget.address.lattitude,
                              longitude: widget.address.longitude,
                            );

                            if (isSuccess && context.mounted) {
                              navigateBack(context: context);
                            }
                          },
                        ),
                      ),

                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
