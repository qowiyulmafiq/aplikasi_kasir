enum PrinterConnectionType { bluetooth, usb }

class PrinterDevice {
  final String name;
  final String address;
  final PrinterConnectionType type;
  final int? vendorId;
  final int? productId;

  const PrinterDevice({
    required this.name,
    required this.address,
    required this.type,
    this.vendorId,
    this.productId,
  });

  String get storageKey => '${type.name}:$address';

  @override
  bool operator ==(Object other) {
    return other is PrinterDevice &&
        other.type == type &&
        other.address == address &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(type, address, name);

  @override
  String toString() => '${type.name}:$name ($address)';
}

class PrinterException implements Exception {
  final String message;

  const PrinterException(this.message);

  @override
  String toString() => message;
}
