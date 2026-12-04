import 'json_helpers.dart';

/// A repair business (from GET /shops and GET /shops/my-shops).
class Shop {
  final String id;
  final String name;
  final String address;
  final String phone;
  final String specialization;
  final String openingHours;
  final String ownerName;
  final List<String> supportedDevices;

  const Shop({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.specialization,
    required this.openingHours,
    required this.ownerName,
    required this.supportedDevices,
  });

  factory Shop.fromJson(Map<String, dynamic> j) {
    final devices = pick(j, ['supported_devices']);
    final list = <String>[];
    if (devices is List) {
      for (final d in devices) {
        final t = d.toString().trim();
        if (t.isNotEmpty) list.add(t);
      }
    } else if (devices is String) {
      final cleaned = devices.replaceAll(RegExp(r'[\[\]"]'), '');
      for (final p in cleaned.split(RegExp(r'[,;|]'))) {
        final t = p.trim();
        if (t.isNotEmpty) list.add(t);
      }
    }
    return Shop(
      id: str(j, ['shop_id', 'id']),
      name: str(j, ['shop_name', 'name'], 'Repair shop'),
      address: str(j, ['address']),
      phone: str(j, ['contact_phone', 'phone']),
      specialization: str(j, ['specialization']),
      openingHours: str(j, ['opening_hours']),
      ownerName: str(j, ['owner_name']),
      supportedDevices: list,
    );
  }

  /// Text shown under the shop name (devices, or the specialization).
  String get devicesText =>
      supportedDevices.isNotEmpty ? supportedDevices.join(' • ') : specialization;

  /// Used by the filter chips on the Find Repair Shops screen.
  bool supports(String filter) {
    final text = '${supportedDevices.join(' ')} $specialization'.toLowerCase();
    switch (filter) {
      case 'Phones':
        return text.contains('phone') || text.contains('mobile');
      case 'Laptops':
        return text.contains('laptop') || text.contains('computer');
      case 'Tablets':
        return text.contains('tablet') || text.contains('ipad');
      default:
        return true;
    }
  }
}
