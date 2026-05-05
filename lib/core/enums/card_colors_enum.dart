import 'package:flutter/material.dart';

enum CardColorsEnum {
  blue,
  red,
  green,
  purple,
  grey,
}

extension CardColorsEnumX on CardColorsEnum {
  String get label {
    switch (this) {
      case CardColorsEnum.blue:
        return 'blue';
      case CardColorsEnum.red:
        return 'red';
      case CardColorsEnum.green:
        return 'green';
      case CardColorsEnum.purple:
        return 'purple';
      case CardColorsEnum.grey:
        return 'grey';
    }
  }

  Color get color {
    switch (this) {
      case CardColorsEnum.blue:
        return Colors.blue;
      case CardColorsEnum.red:
        return Colors.red;
      case CardColorsEnum.green:
        return Colors.green;
      case CardColorsEnum.purple:
        return Colors.purple;
      case CardColorsEnum.grey:
        return Colors.grey;
    }
  }
}
