class CountryItem {
  final int? id;
  final String code;
  final String name;
  final String flag;

  const CountryItem({
    this.id,
    required this.code,
    required this.name,
    required this.flag,
  });

  factory CountryItem.fromRow(Map<String, dynamic> row) => CountryItem(
    id: row['id'] as int,
    code: row['code'] as String,
    name: row['name'] as String,
    flag: row['flag'] as String,
  );
}

class CountryData {
  CountryData._();

  static const List<CountryItem> countries = [
    CountryItem(code: 'VN', name: 'Việt Nam', flag: '🇻🇳'),
    CountryItem(code: 'JP', name: 'Nhật Bản', flag: '🇯🇵'),
    CountryItem(code: 'KR', name: 'Hàn Quốc', flag: '🇰🇷'),
    CountryItem(code: 'CN', name: 'Trung Quốc', flag: '🇨🇳'),
    CountryItem(code: 'US', name: 'Mỹ (Hoa Kỳ)', flag: '🇺🇸'),
    CountryItem(code: 'GB', name: 'Anh', flag: '🇬🇧'),
    CountryItem(code: 'FR', name: 'Pháp', flag: '🇫🇷'),
    CountryItem(code: 'DE', name: 'Đức', flag: '🇩🇪'),
    CountryItem(code: 'RU', name: 'Nga', flag: '🇷🇺'),
    CountryItem(code: 'CA', name: 'Canada', flag: '🇨🇦'),
    CountryItem(code: 'AU', name: 'Úc (Australia)', flag: '🇦🇺'),
    CountryItem(code: 'IN', name: 'Ấn Độ', flag: '🇮🇳'),
    CountryItem(code: 'IT', name: 'Ý (Italy)', flag: '🇮🇹'),
    CountryItem(code: 'ES', name: 'Tây Ban Nha', flag: '🇪🇸'),
    CountryItem(code: 'BR', name: 'Brazil', flag: '🇧🇷'),
    CountryItem(code: 'TH', name: 'Thái Lan', flag: '🇹🇭'),
    CountryItem(code: 'SG', name: 'Singapore', flag: '🇸🇬'),
    CountryItem(code: 'TW', name: 'Đài Loan', flag: '🇹🇼'),
    CountryItem(code: 'NL', name: 'Hà Lan', flag: '🇳🇱'),
    CountryItem(code: 'SE', name: 'Thụy Điển', flag: '🇸🇪'),
    CountryItem(code: 'CH', name: 'Thụy Sĩ', flag: '🇨🇭'),
    CountryItem(code: 'NO', name: 'Na Uy', flag: '🇳🇴'),
    CountryItem(code: 'FI', name: 'Phần Lan', flag: '🇫🇮'),
    CountryItem(code: 'DK', name: 'Đan Mạch', flag: '🇩🇰'),
    CountryItem(code: 'PL', name: 'Ba Lan', flag: '🇵🇱'),
    CountryItem(code: 'GR', name: 'Hy Lạp', flag: '🇬🇷'),
    CountryItem(code: 'ID', name: 'Indonesia', flag: '🇮🇩'),
    CountryItem(code: 'MY', name: 'Malaysia', flag: '🇲🇾'),
    CountryItem(code: 'PH', name: 'Philippines', flag: '🇵🇭'),
    CountryItem(code: 'OTHER', name: 'Khác', flag: '🌐'),
  ];

  static CountryItem? getByCode(String? code) {
    if (code == null || code.isEmpty) return null;
    try {
      return countries.firstWhere(
        (c) => c.code.toUpperCase() == code.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }
}
