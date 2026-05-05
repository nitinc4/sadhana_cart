enum PaymentEnum { cash, online, offline }

extension PaymentEnumExtension on PaymentEnum {
  String get label {
    switch (this) {
      case PaymentEnum.cash:
        return "Cash";
      case PaymentEnum.online:
        return "Online";
      case PaymentEnum.offline:
        return "Offline";
    }
  }
}
