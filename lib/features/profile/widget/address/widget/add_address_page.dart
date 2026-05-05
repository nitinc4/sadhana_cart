import 'dart:developer';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/geolocation_helper.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/features/profile/widget/address/service/address_service.dart';
import 'package:sadhana_cart/features/profile/widget/address/service/pincode_service.dart';
import 'package:sadhana_cart/features/profile/widget/address/view%20model/address_notifier.dart';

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

class AddAddressPage extends ConsumerStatefulWidget {
  final AddressModel? address;
  const AddAddressPage({super.key, this.address});

  @override
  ConsumerState<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends ConsumerState<AddAddressPage> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final streetAddress1Controller = TextEditingController();
  final streetAddress2Controller = TextEditingController();
  final cityController = TextEditingController();
  final stateController = TextEditingController();
  final zipCodeController = TextEditingController();
  final phoneNumberController = TextEditingController();
  final countryController = TextEditingController(text: "India");

  double? lattitude;
  double? longitude;
  bool isAddress2Visible = false;
  bool isPincodeLoading = false;
  Timer? _pincodeDebounce;
  bool _pincodeAutoFilled = false; // track if we auto-filled fields from pincode
  bool _pincodeNotFound = false;
  String? _pincodeErrorMessage;

  // Retry lookup on demand (e.g., user taps Retry button)
  Future<void> _retryPincodeLookup() async {
    final pincode = zipCodeController.text.trim();
    if (pincode.length != 6) return;
    if (!mounted) return;
    setState(() {
      _pincodeErrorMessage = null;
      _pincodeNotFound = false;
      isPincodeLoading = true;
    });
    try {
      final pincodeData = await PincodeService.fetchPincodeDetails(pincode);
      if (pincodeData != null && mounted) {
        setState(() {
          stateController.text = pincodeData.state;
          cityController.text = pincodeData.district.isNotEmpty ? pincodeData.district : pincodeData.region;
          countryController.text = 'India';
          _pincodeAutoFilled = true;
          _pincodeNotFound = false;
        });
      } else if (mounted) {
        setState(() {
          _pincodeNotFound = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _pincodeErrorMessage = 'Error fetching pincode details. Please try again.');
    } finally {
      if (mounted) setState(() => isPincodeLoading = false);
    }
  }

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
    if (widget.address != null) {
      nameController.text = widget.address!.name ?? "";
      streetAddress1Controller.text = widget.address!.streetName;
      cityController.text = widget.address!.city;
      stateController.text = widget.address!.state;
      zipCodeController.text = widget.address!.pinCode.toString();
      phoneNumberController.text = widget.address!.phoneNumber.toString();
      lattitude = widget.address!.lattitude;
      longitude = widget.address!.longitude;
      
      // Update riverpod state for title and icon
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(userAddressTitleProvider.notifier).state = widget.address!.title ?? "Home";
        ref.read(userAdderssIconProvider.notifier).state = widget.address!.icon ?? Icons.home_rounded.codePoint;
      });
    } else {
      _fetchAndFillAddress();
    }
    _setupPincodeListener();
  }

  void _setupPincodeListener() {
    zipCodeController.addListener(_onPincodeChanged);
  }

  void _onPincodeChanged() {
    // Debounce pincode input to avoid frequent network calls while user types
    _pincodeDebounce?.cancel();
    final pincode = zipCodeController.text.trim();

    // If pincode becomes shorter than 6 and we previously auto-filled, clear those fields
    if (pincode.length < 6 && _pincodeAutoFilled) {
      // clear only the auto-filled fields so we don't overwrite user input
      if (mounted) {
        setState(() {
          stateController.text = '';
          cityController.text = '';
          // reset country only if it was changed by pincode
          countryController.text = 'India';
          _pincodeAutoFilled = false;
        });
      }
    }

    _pincodeDebounce = Timer(const Duration(milliseconds: 600), () async {
      // Only call lookup when we have exactly 6 numeric digits
      if (pincode.length == 6 && RegExp(r'^\d{6}$').hasMatch(pincode)) {
        if (!mounted) return;
        setState(() => isPincodeLoading = true);
        try {
          final pincodeData = await PincodeService.fetchPincodeDetails(pincode);
          if (pincodeData != null && mounted) {
            setState(() {
              stateController.text = pincodeData.state;
              cityController.text = pincodeData.district.isNotEmpty ? pincodeData.district : pincodeData.region;
              countryController.text = 'India';
              _pincodeAutoFilled = true;
              _pincodeNotFound = false;
              _pincodeErrorMessage = null;
            });
            log('AddAddressPage: Auto-filled state/city/country from pincode');
          } else {
            // No data returned - show inline helper and let user enter manually
            if (mounted) {
              setState(() {
                _pincodeNotFound = true;
                _pincodeErrorMessage = null;
              });
            }
            log('AddAddressPage: Pincode lookup returned no data for $pincode');
          }
        } catch (e) {
          log('AddAddressPage: Error fetching pincode details: $e');
          if (mounted) {
            setState(() {
              _pincodeErrorMessage = 'Error fetching pincode details. Please try again.';
              _pincodeNotFound = false;
            });
          }
        } finally {
          if (mounted) setState(() => isPincodeLoading = false);
        }
      }
    });
  }

  Future<void> _fetchAndFillAddress() async {
    final addressModel =
    await GeolocationHelper.getCurrentLocationAndFillAddressDetails();
    log(addressModel.toString());
    if (addressModel != null && mounted) {
      setState(() {
        streetAddress1Controller.text = addressModel.streetName;
        cityController.text = addressModel.city;
        stateController.text = addressModel.state;
        zipCodeController.text = addressModel.pinCode.toString();
        lattitude = addressModel.lattitude;
        longitude = addressModel.longitude;
      });
    }
  }

  @override
  void dispose() {
    zipCodeController.removeListener(_onPincodeChanged);
    _pincodeDebounce?.cancel();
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

  OutlineInputBorder _blueOutlineBorder() {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(
        color: Color(0xFF1E88E5),
        width: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    final primaryBlue = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.address != null ? "Edit Address" : "Add Address",
          style: Theme.of(context).appBarTheme.titleTextStyle ?? const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        backgroundColor: primaryBlue,
        elevation: 0,
        iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onPrimary),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Consumer(
            builder: (context, ref, child) {
               // provider stores codePoint (int)
              final iconCodePoint = ref.watch(userAdderssIconProvider);
               final title = ref.watch(userAddressTitleProvider);
               final loader = ref.watch(loadingProvider);

               return AbsorbPointer(
                 absorbing: loader,
                 child: Form(
                   key: formKey,
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       Text(
                         "Address type",
                         style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodySmall?.color),
                       ),
                       const SizedBox(height: 8),
                       Row(
                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
                         children: addressTypeOptions.map((option) {
                           final isSelected = option.title == title;
                           return GestureDetector(
                             onTap: () {
                               ref.read(userAddressTitleProvider.notifier).state = option.title;
                               // store icon codePoint only
                               ref.read(userAdderssIconProvider.notifier).state = option.icon.codePoint;
                             },
                             child: Container(
                               width: 95,
                               padding: const EdgeInsets.symmetric(
                                 vertical: 8,
                                 horizontal: 6,
                               ),
                               decoration: BoxDecoration(
                                 color: isSelected
                                     ? Theme.of(context).colorScheme.primary.withOpacity(0.10)
                                     : Theme.of(context).colorScheme.surface,
                                 borderRadius: BorderRadius.circular(8),
                                 border: Border.all(
                                   color: isSelected
                                       ? Theme.of(context).colorScheme.primary
                                       : Theme.of(context).dividerColor,
                                   width: isSelected ? 1.5 : 1,
                                 ),
                               ),
                               child: Column(
                                 children: [
                                   Icon(
                                     option.icon,
                                     size: 20,
                                     color: isSelected
                                         ? Theme.of(context).colorScheme.primary
                                         : Theme.of(context).colorScheme.primary,
                                   ),
                                   const SizedBox(height: 4),
                                   Text(
                                     option.title,
                                     style: TextStyle(
                                       fontSize: 12,
                                       fontWeight: isSelected
                                           ? FontWeight.w600
                                           : FontWeight.w500,
                                       color: isSelected
                                           ? Theme.of(context).colorScheme.primary
                                           : Theme.of(context).textTheme.bodySmall?.color,
                                     ),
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
                         validator: ValidationHelper.validateTextField(
                           text: "Name",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
                       ),
                       const SizedBox(height: 10),

                       CustomTextFormField(
                         controller: phoneNumberController,
                         labelText: "Phone Number *",
                         keyboardType: TextInputType.phone,
                         maxLength: 10,
                         validator: ValidationHelper.validateTextField(
                           text: "Phone Number",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
                       ),
                       const SizedBox(height: 10),

                       CustomTextFormField(
                         controller: streetAddress1Controller,
                         labelText: "Street Address *",
                         validator: ValidationHelper.validateTextField(
                           text: "Street Address",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
                       ),
                       const SizedBox(height: 10),

                       if (isAddress2Visible)
                         Column(
                           children: [
                             CustomTextFormField(
                               controller: streetAddress2Controller,
                               labelText: "Apt, suite, etc (optional)",
                               isShowBorder: true,
                               contentPadding: const EdgeInsets.symmetric(
                                 horizontal: 12,
                                 vertical: 10,
                               ),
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
                                   style: TextStyle(
                                     fontSize: 13,
                                     color: primaryBlue,
                                     fontWeight: FontWeight.w500,
                                   ),
                                 ),
                               ],
                             ),
                           ),
                         ),

                       CustomTextFormField(
                         controller: cityController,
                         labelText: "City *",
                         validator: ValidationHelper.validateTextField(
                           text: "City",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
                       ),
                       const SizedBox(height: 10),

                       CustomTextFormField(
                         controller: stateController,
                         labelText: "State *",
                         validator: ValidationHelper.validateTextField(
                           text: "State",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
                       ),
                       const SizedBox(height: 10),

                       InputDecorator(
                         decoration: InputDecoration(
                           isDense: true,
                           labelText: "Country *",
                           labelStyle: const TextStyle(
                             fontSize: 13,
                             fontWeight: FontWeight.w400,
                           ),
                           contentPadding: const EdgeInsets.symmetric(
                             horizontal: 12,
                             vertical: 4,
                           ),
                           border: _blueOutlineBorder(),
                           enabledBorder: _blueOutlineBorder(),
                           focusedBorder: _blueOutlineBorder(),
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
                             style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, color: Theme.of(context).textTheme.bodyMedium?.color),
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() {
                                  countryController.text = value;
                                });
                              },
                             items: countryList
                                 .map(
                                   (c) => DropdownMenuItem<String>(
                                 value: c,
                                 child: Text(c),
                               ),
                             )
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
                         validator: ValidationHelper.validateTextField(
                           text: "ZIP/Postcode",
                         ),
                         isShowBorder: true,
                         contentPadding: const EdgeInsets.symmetric(
                           horizontal: 12,
                           vertical: 10,
                         ),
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
                       // Inline helper / error messaging for pincode lookup
                       if (_pincodeNotFound)
                         Padding(
                           padding: const EdgeInsets.only(top: 6, bottom: 6),
                           child: Row(
                             children: [
                               Expanded(
                                 child: Text(
                                   'No postal data found for this pincode. Please enter city/state manually.',
                                   style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.orange, fontSize: 12),
                                 ),
                               ),
                               const SizedBox(width: 8),
                               ElevatedButton(
                                 onPressed: isPincodeLoading ? null : _retryPincodeLookup,
                                 child: const Text('Retry', style: TextStyle(fontSize: 12)),
                                 style: ElevatedButton.styleFrom(minimumSize: const Size(64, 32)),
                               ),
                             ],
                           ),
                         ),
                       if (_pincodeErrorMessage != null)
                         Padding(
                           padding: const EdgeInsets.only(top: 6, bottom: 6),
                           child: Text(
                             _pincodeErrorMessage!,
                             style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.red, fontSize: 12),
                           ),
                         ),

                       if (lattitude != null && longitude != null)
                         Container(
                           margin: const EdgeInsets.only(bottom: 10),
                           padding: const EdgeInsets.symmetric(
                             horizontal: 10,
                             vertical: 8,
                           ),
                           decoration: BoxDecoration(
                             color: Theme.of(context).colorScheme.surface,
                             borderRadius: BorderRadius.circular(8),
                             border: Border.all(
                               color: Theme.of(context).dividerColor,
                             ),
                           ),
                           child: Row(
                             children: [
                               Icon(
                                 Icons.my_location,
                                 color: primaryBlue,
                                 size: 18,
                               ),
                               const SizedBox(width: 6),
                               Expanded(
                                 child: Text(
                                   "Current location detected",
                                   style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                                 ),
                               ),
                             ],
                           ),
                         ),

                       SizedBox(
                         width: double.infinity,
                         height: 46,
                         child: CustomElevatedButton(
                           onPressed: () async {
                             final valid =
                                 formKey.currentState?.validate() ?? false;
                             if (!valid) return;

                              final isSuccess = widget.address != null
                                ? await AddressService.updateAddress(
                                    context: context,
                                    id: widget.address!.id!,
                                    name: nameController.text.trim(),
                                    streetName: streetAddress1Controller.text.trim(),
                                    city: cityController.text.trim(),
                                    state: stateController.text.trim(),
                                    title: title,
                                    pinCode: int.parse(zipCodeController.text.trim()),
                                    phoneNumber: int.parse(phoneNumberController.text.trim()),
                                    icon: iconCodePoint,
                                    ref: ref,
                                    lattitude: lattitude ?? 0.0,
                                    longitude: longitude ?? 0.0,
                                  )
                                : await AddressService.addAddress(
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
                                    lattitude: lattitude ?? 0.0,
                                    longitude: longitude ?? 0.0,
                                  );

                              if (isSuccess && context.mounted) {
                                // Refresh provider
                                await ref.read(addressprovider.notifier).updateAddress();

                                if (widget.address != null) {
                                  Navigator.pop(context, true);
                                } else {
                                  final refreshed = ref.read(addressprovider);
                                  final AddressModel? createdAddress = refreshed.addresses.isNotEmpty ? refreshed.addresses.last : null;
                                  Navigator.pop(context, createdAddress);
                                }
                              }
                            },
                            child: loader
                                ? const Loader()
                                : Text(
                              widget.address != null ? 'Update Address' : 'Save Address',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onPrimary),
                            ),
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
