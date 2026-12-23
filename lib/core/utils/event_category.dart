import 'package:flutter/material.dart';

class EventCategoryDm2 {
  final String key;
  final String dm1Key;
  final String label;
  final String emoji;
  final IconData icon;

  const EventCategoryDm2({
    required this.key,
    required this.dm1Key,
    required this.label,
    required this.emoji,
    required this.icon,
  });
}

class EventCategory {
  final String key;
  final String label;
  final String emoji;
  final IconData icon;
  final Color color;

  const EventCategory({
    required this.key,
    required this.label,
    required this.emoji,
    required this.icon,
    required this.color,
  });

  static const List<EventCategory> values = [
    EventCategory(
      key: 'study',
      label: 'Học tập',
      emoji: '🎓',
      icon: Icons.school,
      color: Color(0xFF80CBC4), // Soft Teal
    ),
    EventCategory(
      key: 'travel',
      label: 'Du lịch',
      emoji: '✈️',
      icon: Icons.flight_takeoff,
      color: Color(0xFF80DEEA), // Soft Sky Blue
    ),
    EventCategory(
      key: 'birthday',
      label: 'Sinh nhật',
      emoji: '🎂',
      icon: Icons.cake,
      color: Color(0xFFF48FB1), // Soft Pink
    ),
    EventCategory(
      key: 'tet',
      label: 'Tết Nguyên Đán',
      emoji: '🧧',
      icon: Icons.card_giftcard,
      color: Color(0xFFFF8A80), // Soft Coral Red
    ),
    EventCategory(
      key: 'festival',
      label: 'Lễ hội',
      emoji: '🎄',
      icon: Icons.park,
      color: Color(0xFFA5D6A7), // Soft Green
    ),
    EventCategory(
      key: 'wedding',
      label: 'Cưới hỏi',
      emoji: '💒',
      icon: Icons.favorite,
      color: Color(0xFFCE93D8), // Soft Lavender
    ),
    EventCategory(
      key: 'party',
      label: 'Tiệc & tụ họp',
      emoji: '🎉',
      icon: Icons.celebration,
      color: Color(0xFFFFCC80), // Soft Orange
    ),
    EventCategory(
      key: 'picnic',
      label: 'Dã ngoại',
      emoji: '🏕️',
      icon: Icons.forest,
      color: Color(0xFFB2DFDB), // Soft Mint
    ),
    EventCategory(
      key: 'shopping',
      label: 'Mua sắm chung',
      emoji: '🛍️',
      icon: Icons.shopping_bag,
      color: Color(0xFFB39DDB), // Soft Violet
    ),
    EventCategory(
      key: 'charity',
      label: 'Từ thiện',
      emoji: '💝',
      icon: Icons.volunteer_activism,
      color: Color(0xFFFFAB91), // Soft Peach
    ),
    EventCategory(
      key: 'other',
      label: 'Sự kiện khác',
      emoji: '🎯',
      icon: Icons.event,
      color: Color(0xFFB0BEC5), // Soft Slate
    ),
  ];

  static IconData getIcon(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.icon;
  }

  static String getEmoji(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.emoji;
  }

  static String getLabel(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.label;
  }

  static Color getColor(String? key) {
    final match = values.firstWhere(
      (c) => c.key == key,
      orElse: () => values.last,
    );
    return match.color;
  }

  static List<EventCategoryDm2> _getBuiltInDm2Categories(String? dm1Key) {
    switch (dm1Key) {
      case 'study':
        return const [
          EventCategoryDm2(
            key: 'tuition',
            dm1Key: 'study',
            label: 'Học phí',
            emoji: '💵',
            icon: Icons.payments,
          ),
          EventCategoryDm2(
            key: 'materials',
            dm1Key: 'study',
            label: 'Tài liệu',
            emoji: '📚',
            icon: Icons.menu_book,
          ),
          EventCategoryDm2(
            key: 'stationery',
            dm1Key: 'study',
            label: 'Học cụ',
            emoji: '🖌️',
            icon: Icons.brush,
          ),
          EventCategoryDm2(
            key: 'ticket',
            dm1Key: 'study',
            label: 'Vé tham gia',
            emoji: '📜',
            icon: Icons.confirmation_number,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'study',
            label: 'Đồ ăn',
            emoji: '🍝',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'study',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'study',
            label: 'Di chuyển',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'study',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
        ];
      case 'travel':
        return const [
          EventCategoryDm2(
            key: 'stay',
            dm1Key: 'travel',
            label: 'Lưu trú',
            emoji: '🏨',
            icon: Icons.hotel,
          ),
          EventCategoryDm2(
            key: 'flight',
            dm1Key: 'travel',
            label: 'Vé máy bay',
            emoji: '✈️',
            icon: Icons.flight,
          ),
          EventCategoryDm2(
            key: 'bus',
            dm1Key: 'travel',
            label: 'Vé xe khách',
            emoji: '🚌',
            icon: Icons.directions_bus,
          ),
          EventCategoryDm2(
            key: 'train',
            dm1Key: 'travel',
            label: 'Vé tàu hỏa/điện',
            emoji: '🚂',
            icon: Icons.train,
          ),
          EventCategoryDm2(
            key: 'taxi',
            dm1Key: 'travel',
            label: 'Taxi',
            emoji: '🚕',
            icon: Icons.local_taxi,
          ),
          EventCategoryDm2(
            key: 'ship',
            dm1Key: 'travel',
            label: 'Vé tàu thủy',
            emoji: '🚢',
            icon: Icons.directions_boat,
          ),
          EventCategoryDm2(
            key: 'car_rental',
            dm1Key: 'travel',
            label: 'Thuê xe',
            emoji: '🚗',
            icon: Icons.car_rental,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'travel',
            label: 'Đồ ăn',
            emoji: '🍱',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'travel',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
          EventCategoryDm2(
            key: 'sightseeing',
            dm1Key: 'travel',
            label: 'Vé tham quan',
            emoji: '🎟️',
            icon: Icons.confirmation_number,
          ),
          EventCategoryDm2(
            key: 'souvenir',
            dm1Key: 'travel',
            label: 'Quà lưu niệm',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'insurance',
            dm1Key: 'travel',
            label: 'Bảo hiểm',
            emoji: '🛡️',
            icon: Icons.security,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'travel',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
        ];
      case 'birthday':
        return const [
          EventCategoryDm2(
            key: 'cake',
            dm1Key: 'birthday',
            label: 'Bánh kem',
            emoji: '🎂',
            icon: Icons.cake,
          ),
          EventCategoryDm2(
            key: 'decor',
            dm1Key: 'birthday',
            label: 'Trang trí',
            emoji: '🎈',
            icon: Icons.celebration,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'birthday',
            label: 'Đồ ăn tiệc',
            emoji: '🍔',
            icon: Icons.fastfood,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'birthday',
            label: 'Quà tặng',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'entertainment',
            dm1Key: 'birthday',
            label: 'Giải trí',
            emoji: '🎲',
            icon: Icons.sports_esports,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'birthday',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'birthday',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
        ];
      case 'tet':
        return const [
          EventCategoryDm2(
            key: 'lucky_money',
            dm1Key: 'tet',
            label: 'Tiền lì xì',
            emoji: '🧧',
            icon: Icons.volunteer_activism,
          ),
          EventCategoryDm2(
            key: 'offering',
            dm1Key: 'tet',
            label: 'Đồ cúng kiếng',
            emoji: '🍎',
            icon: Icons.eco,
          ),
          EventCategoryDm2(
            key: 'decor',
            dm1Key: 'tet',
            label: 'Decor',
            emoji: '🧹',
            icon: Icons.home,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'tet',
            label: 'Quà tặng',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'tet',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'tet',
            label: 'Đồ ăn',
            emoji: '🍔',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'tet',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
        ];
      case 'festival':
        return const [
          EventCategoryDm2(
            key: 'ticket',
            dm1Key: 'festival',
            label: 'Vé tham dự',
            emoji: '🎟️',
            icon: Icons.confirmation_number,
          ),
          EventCategoryDm2(
            key: 'show_ticket',
            dm1Key: 'festival',
            label: 'Vé biểu diễn',
            emoji: '🎭',
            icon: Icons.theater_comedy,
          ),
          EventCategoryDm2(
            key: 'decor',
            dm1Key: 'festival',
            label: 'Trang trí',
            emoji: '🎈',
            icon: Icons.celebration,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'festival',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'festival',
            label: 'Quà tặng',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'festival',
            label: 'Đồ ăn',
            emoji: '🍔',
            icon: Icons.fastfood,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'festival',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'festival',
            label: 'Di chuyển',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
          EventCategoryDm2(
            key: 'stay',
            dm1Key: 'festival',
            label: 'Lưu trú',
            emoji: '🏨',
            icon: Icons.hotel,
          ),
          EventCategoryDm2(
            key: 'photo',
            dm1Key: 'festival',
            label: 'Chụp ảnh',
            emoji: '📸',
            icon: Icons.camera_alt,
          ),
          EventCategoryDm2(
            key: 'games',
            dm1Key: 'festival',
            label: 'Trò chơi & giải trí',
            emoji: '🎲',
            icon: Icons.sports_esports,
          ),
        ];
      case 'wedding':
        return const [
          EventCategoryDm2(
            key: 'jewelry',
            dm1Key: 'wedding',
            label: 'Nhẫn & Trang sức',
            emoji: '💍',
            icon: Icons.diamond,
          ),
          EventCategoryDm2(
            key: 'venue',
            dm1Key: 'wedding',
            label: 'Địa điểm & Tiệc',
            emoji: '💒',
            icon: Icons.store,
          ),
          EventCategoryDm2(
            key: 'photo',
            dm1Key: 'wedding',
            label: 'Chụp ảnh & Quay phim',
            emoji: '📸',
            icon: Icons.videocam,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'wedding',
            label: 'Trang phục & Trang điểm',
            emoji: '👗',
            icon: Icons.face_retouching_natural,
          ),
          EventCategoryDm2(
            key: 'decor',
            dm1Key: 'wedding',
            label: 'Hoa & Trang trí',
            emoji: '🌸',
            icon: Icons.local_florist,
          ),
          EventCategoryDm2(
            key: 'invitation',
            dm1Key: 'wedding',
            label: 'Thiệp cưới',
            emoji: '💌',
            icon: Icons.mail,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'wedding',
            label: 'Quà & Máp',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'wedding',
            label: 'Xe hoa & Di chuyển',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'wedding',
            label: 'Đồ ăn',
            emoji: '🍔',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'wedding',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
        ];
      case 'party':
        return const [
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'party',
            label: 'Đồ ăn',
            emoji: '🍔',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'party',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'decor_venue',
            dm1Key: 'party',
            label: 'Trang trí & Địa điểm',
            emoji: '🎈',
            icon: Icons.store,
          ),
          EventCategoryDm2(
            key: 'entertainment',
            dm1Key: 'party',
            label: 'Giải trí & Âm thanh',
            emoji: '🎲',
            icon: Icons.speaker,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'party',
            label: 'Quà tặng & Trò chơi',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'party',
            label: 'Di chuyển',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
        ];
      case 'picnic':
        return const [
          EventCategoryDm2(
            key: 'gear',
            dm1Key: 'picnic',
            label: 'Dụng cụ lều bạt',
            emoji: '⛺',
            icon: Icons.cabin,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'picnic',
            label: 'Đồ ăn & BBQ',
            emoji: '🍔',
            icon: Icons.outdoor_grill,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'picnic',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'picnic',
            label: 'Di chuyển & Xe',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
          EventCategoryDm2(
            key: 'ticket',
            dm1Key: 'picnic',
            label: 'Vé vào cổng',
            emoji: '🎟️',
            icon: Icons.confirmation_number,
          ),
          EventCategoryDm2(
            key: 'games',
            dm1Key: 'picnic',
            label: 'Trò chơi & Giải trí',
            emoji: '🎲',
            icon: Icons.sports_esports,
          ),
        ];
      case 'shopping':
        return const [
          EventCategoryDm2(
            key: 'groceries',
            dm1Key: 'shopping',
            label: 'Nhu yếu phẩm',
            emoji: '🛒',
            icon: Icons.shopping_cart,
          ),
          EventCategoryDm2(
            key: 'household',
            dm1Key: 'shopping',
            label: 'Đồ gia dụng',
            emoji: '🛋️',
            icon: Icons.chair,
          ),
          EventCategoryDm2(
            key: 'appliances',
            dm1Key: 'shopping',
            label: 'Thiết bị',
            emoji: '💻',
            icon: Icons.devices,
          ),
          EventCategoryDm2(
            key: 'clothing',
            dm1Key: 'shopping',
            label: 'Trang phục',
            emoji: '👗',
            icon: Icons.checkroom,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'shopping',
            label: 'Quà tặng',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'other',
            dm1Key: 'shopping',
            label: 'Mua sắm khác',
            emoji: '🛍️',
            icon: Icons.shopping_bag,
          ),
        ];
      case 'charity':
        return const [
          EventCategoryDm2(
            key: 'supplies',
            dm1Key: 'charity',
            label: 'Nhu yếu phẩm & Quà',
            emoji: '📦',
            icon: Icons.inventory,
          ),
          EventCategoryDm2(
            key: 'cash_donation',
            dm1Key: 'charity',
            label: 'Tiền ủng hộ',
            emoji: '💵',
            icon: Icons.payments,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'charity',
            label: 'Di chuyển & Vận chuyển',
            emoji: '🚗',
            icon: Icons.local_shipping,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'charity',
            label: 'Ăn uống hậu cần',
            emoji: '🍔',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'logistics',
            dm1Key: 'charity',
            label: 'Chi phí tổ chức',
            emoji: '📋',
            icon: Icons.assignment,
          ),
        ];
      default:
        return const [
          EventCategoryDm2(
            key: 'main',
            dm1Key: 'other',
            label: 'Chi phí chính',
            emoji: '💵',
            icon: Icons.payments,
          ),
          EventCategoryDm2(
            key: 'food',
            dm1Key: 'other',
            label: 'Đồ ăn',
            emoji: '🍔',
            icon: Icons.restaurant,
          ),
          EventCategoryDm2(
            key: 'drink',
            dm1Key: 'other',
            label: 'Đồ uống',
            emoji: '🥤',
            icon: Icons.local_drink,
          ),
          EventCategoryDm2(
            key: 'transport',
            dm1Key: 'other',
            label: 'Di chuyển',
            emoji: '🚗',
            icon: Icons.directions_car,
          ),
          EventCategoryDm2(
            key: 'stay',
            dm1Key: 'other',
            label: 'Lưu trú',
            emoji: '🏨',
            icon: Icons.hotel,
          ),
          EventCategoryDm2(
            key: 'ticket',
            dm1Key: 'other',
            label: 'Vé & Phí',
            emoji: '🎟️',
            icon: Icons.confirmation_number,
          ),
          EventCategoryDm2(
            key: 'gift',
            dm1Key: 'other',
            label: 'Quà tặng',
            emoji: '🎁',
            icon: Icons.card_giftcard,
          ),
          EventCategoryDm2(
            key: 'custom',
            dm1Key: 'other',
            label: 'Khác',
            emoji: '🎯',
            icon: Icons.more_horiz,
          ),
        ];
    }
  }

  static List<EventCategoryDm2> getDm2Categories(
    String? dm1Key, {
    List<EventCategoryDm2> customCategories = const [],
  }) {
    final defaultList = _getBuiltInDm2Categories(dm1Key);
    if (customCategories.isEmpty) return defaultList;
    final customForDm1 = customCategories
        .where((c) => c.dm1Key == dm1Key)
        .toList();
    if (customForDm1.isEmpty) return defaultList;

    final defaultKeys = defaultList.map((c) => c.key).toSet();
    final uniqueCustom = customForDm1
        .where((c) => !defaultKeys.contains(c.key))
        .toList();
    return [...defaultList, ...uniqueCustom];
  }

  static EventCategoryDm2 getDm2Category(
    String? dm1Key,
    String? dm2Key, {
    List<EventCategoryDm2> customCategories = const [],
  }) {
    final list = getDm2Categories(dm1Key, customCategories: customCategories);
    final match = list.firstWhere(
      (c) => c.key == dm2Key,
      orElse: () {
        final customMatch = customCategories
            .where((c) => c.key == dm2Key)
            .firstOrNull;
        if (customMatch != null) return customMatch;
        return list.isNotEmpty
            ? list.first
            : EventCategoryDm2(
                key: dm2Key ?? 'custom',
                dm1Key: dm1Key ?? 'other',
                label: 'Khác',
                emoji: '🎯',
                icon: Icons.more_horiz,
              );
      },
    );
    return match;
  }
}
