import 'i18n.dart';

String vehicleKindLabel(String kind) {
  if (kind == 'motorcycle') return tr('Motor');
  if (kind == 'other') return tr('Lainnya');
  return tr('Mobil');
}

String vehicleFuelLabel(String fuel) {
  if (fuel == 'diesel') return tr('Diesel');
  if (fuel == 'electric') return tr('Listrik');
  if (fuel == 'hybrid') return tr('Hybrid');
  if (fuel == 'other') return tr('Lainnya');
  return tr('Bensin');
}

const vehicleExpenseTypes = [
  'fuel',
  'service',
  'oil',
  'insurance',
  'tax',
  'purchase',
  'accessories',
  'other',
];

String vehicleExpenseLabel(String type) {
  switch (type) {
    case 'fuel':
      return tr('Bahan bakar');
    case 'service':
      return tr('Servis');
    case 'oil':
      return tr('Oli');
    case 'insurance':
      return tr('Asuransi');
    case 'tax':
      return tr('Pajak');
    case 'purchase':
      return tr('Pembelian');
    case 'accessories':
      return tr('Aksesori');
    default:
      return tr('Biaya lain');
  }
}

String vehicleExpenseFromCategory(String name) {
  final key = name.toLowerCase();
  if (key.contains('fuel') || key.contains('bbm') || key.contains('bensin')) {
    return 'fuel';
  }
  if (key.contains('service') || key.contains('servis')) return 'service';
  if (key.contains('oli') || key.contains('oil')) return 'oil';
  if (key.contains('asuransi') || key.contains('insurance')) return 'insurance';
  if (key.contains('pajak') || key.contains('tax')) return 'tax';
  return 'other';
}
