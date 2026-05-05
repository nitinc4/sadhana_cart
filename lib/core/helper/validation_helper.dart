import 'package:flutter/material.dart';

class ValidationHelper {
  /// ✅ Required Text Field
  /// Keeps old parameter name: text
  static FormFieldValidator<String> validateTextField({
    required String text,
  }) {
    return (value) {
      if (value == null || value.trim().isEmpty) {
        return "$text is required";
      }
      return null;
    };
  }

  /// ✅ Email Validation
  static FormFieldValidator<String> emailValidate() {
    final emailRegex =
    RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    return (value) {
      if (value == null || value.trim().isEmpty) {
        return "Please enter an email";
      }

      if (!emailRegex.hasMatch(value.trim())) {
        return "Please enter a valid email";
      }

      return null;
    };
  }

  /// ✅ Password Validation (Keeps old 'number' parameter)
  static FormFieldValidator<String> passwordValidate({
    int number = 8,
  }) {
    return (value) {
      if (value == null || value.trim().isEmpty) {
        return "Please enter a password";
      }

      if (value.length < number) {
        return "Password must be at least $number characters";
      }

      return null;
    };
  }

  /// ✅ Strong Password (Optional advanced)
  static FormFieldValidator<String> strongPasswordValidate() {
    return (value) {
      if (value == null || value.isEmpty) {
        return "Password is required";
      }

      if (value.length < 8) {
        return "Minimum 8 characters required";
      }

      if (!RegExp(r'[A-Z]').hasMatch(value)) {
        return "Must contain at least one uppercase letter";
      }

      if (!RegExp(r'[a-z]').hasMatch(value)) {
        return "Must contain at least one lowercase letter";
      }

      if (!RegExp(r'[0-9]').hasMatch(value)) {
        return "Must contain at least one number";
      }

      if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
        return "Must contain at least one special character";
      }

      return null;
    };
  }

  /// ✅ Confirm Password
  static FormFieldValidator<String> confirmPasswordValidate({
    required TextEditingController passwordController,
  }) {
    return (value) {
      if (value == null || value.isEmpty) {
        return "Confirm password is required";
      }

      if (value != passwordController.text) {
        return "Passwords do not match";
      }

      return null;
    };
  }

  /// ✅ Mobile Number Validation (India)
  static FormFieldValidator<String> validateMobileNumber() {
    return (value) {
      if (value == null || value.trim().isEmpty) {
        return "Please enter a mobile number";
      }

      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
        return "Please enter a valid 10-digit mobile number";
      }

      return null;
    };
  }
}
