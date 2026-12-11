String vehicleKindLabel(String kind) {
  if (kind == 'motorcycle') return 'Motor';
  if (kind == 'other') return 'Lainnya';
  return 'Mobil';
}

String vehicleFuelLabel(String fuel) {
  if (fuel == 'diesel') return 'Diesel';
  if (fuel == 'electric') return 'Listrik';
  if (fuel == 'hybrid') return 'Hybrid';
  if (fuel == 'other') return 'Lainnya';
  return 'Bensin';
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
      return 'Bahan bakar';
    case 'service':
      return 'Servis';
    case 'oil':
      return 'Oli';
    case 'insurance':
      return 'Asuransi';
    case 'tax':
      return 'Pajak';
    case 'purchase':
      return 'Pembelian';
    case 'accessories':
      return 'Aksesori';
    default:
      return 'Biaya lain';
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
