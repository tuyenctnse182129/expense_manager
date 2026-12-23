import 'package:drift/drift.dart';

/// IDs are positional and must never be renumbered after release.
Future<void> upgradeRecipeCatalogV20(DatabaseConnectionUser db) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  const groups = <String>[
    '🍛 Món ăn|🍜 Món canh;🍤 Món chiên;🍖 Món kho;🍢 Món nướng;🫕 Món lẩu;🍳 Món xào;🥘 Món hấp;🍲 Món hầm;🥗 Món trộn;🥩 Món luộc;🥬 Món cuốn;🍱 Món áp chảo',
    '🍱 Món chính|🍚 Món cơm;🍙 Cơm cuộn;🍛 Món Việt;🍣 Món Nhật;🍜 Món Hàn;🥟 Món Trung Hoa;🍝 Món Âu;🌮 Món Mexico;🍲 Món Thái;🥥 Món Đông Nam Á;🍗 Món ăn gia đình',
    '🍜 Món nước|🍜 Phở;🍲 Bún;🍝 Mì;🍜 Hủ tiếu;🥢 Miến;🍲 Bánh canh;🍜 Ramen;🍜 Udon;🍲 Nui nước;🍚 Cháo',
    '🍲 Món súp|🦀 Súp cua;🍄 Súp nấm;🐔 Súp gà;🦐 Súp hải sản;🌽 Súp bắp;🎃 Súp bí đỏ;🥕 Súp rau củ;🥛 Súp kem;🥚 Súp trứng;🍲 Súp khác',
    '🥗 Món khai vị|🥗 Salad;🥬 Gỏi;🥕 Nộm;🍤 Chả giò;🥬 Gỏi cuốn;🥢 Nem;🥒 Dưa muối;🍢 Xiên que;🧆 Đồ ăn nhẹ khai vị',
    '🍰 Bánh|🧁 Bánh cupcake;🍞 Bánh sandwich;🥖 Bánh mì;🥧 Bánh nướng;🍳 Bánh chiên;🥟 Bánh hấp;🍰 Bánh kem;🍪 Bánh quy;🥞 Pancake;🧇 Waffle;🥐 Bánh sừng bò;🍮 Bánh tart;🧀 Cheesecake;🍫 Brownie;🥮 Bánh truyền thống;🍕 Pizza',
    '🍿 Ăn vặt|🥔 Khoai chiên;🍟 Đồ chiên ăn vặt;🍡 Xiên que;🌽 Bắp xào;🥜 Các loại hạt;🍘 Bánh tráng;🌭 Xúc xích;🦑 Mực khô;🍤 Cá viên, bò viên;🍗 Gà rán;🍿 Bắp rang;🥨 Snack;🍢 Đồ ăn đường phố',
    '🍧 Tráng miệng|🍨 Chè;🍮 Pudding, flan;🍦 Kem;🍓 Trái cây;🥭 Trái cây dầm;🍧 Đá bào;🥥 Rau câu;🥛 Sữa chua;🍮 Tàu hũ;🍫 Chocolate;🍡 Bánh ngọt tráng miệng;🍯 Món tráng miệng khác',
    '🍹 Đồ uống|☕ Cà phê;🍵 Matcha;🍒 Trà trái cây;🧋 Trà sữa;🥑 Sinh tố;🍊 Nước ép;🍋 Nước chanh;🥥 Nước dừa;🥛 Sữa;🍫 Cacao;🧊 Đá xay;🥤 Soda;🍹 Mocktail;🌿 Trà thảo mộc;🍯 Nước detox;🍵 Trà nóng',
    '🍚 Món ăn sáng|🍳 Trứng;🥖 Bánh mì;🍜 Phở;🍲 Bún;🍚 Xôi;🥣 Cháo;🥞 Bánh ăn sáng;🥪 Sandwich;🍝 Mì;🍱 Cơm',
  ];
  (String, String) split(String value) {
    final at = value.indexOf(' ');
    return (value.substring(0, at), value.substring(at + 1));
  }

  for (var i = 0; i < groups.length; i++) {
    final parts = groups[i].split('|');
    final parent = split(parts[0]);
    final parentId = 'v20-dish-$i';
    await db.customStatement(
      'INSERT OR IGNORE INTO recipe_categories(id,parent_id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,NULL,?,?,1,?,?,?)',
      [parentId, parent.$2, parent.$1, now, now, i],
    );
    final children = parts[1].split(';');
    for (var j = 0; j < children.length; j++) {
      final child = split(children[j]);
      await db.customStatement(
        'INSERT OR IGNORE INTO recipe_categories(id,parent_id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,?,1,?,?,?)',
        ['$parentId-$j', parentId, child.$2, child.$1, now, now, j],
      );
    }
  }
  const parentMap = {
    'meal': 'v20-dish-0',
    'cake': 'v20-dish-5',
    'dessert': 'v20-dish-7',
    'drink': 'v20-dish-8',
    'cat-main': 'v20-dish-1',
    'cat-dessert': 'v20-dish-7',
    'cat-drink': 'v20-dish-8',
  };
  const childMap = {
    'meal-soup': 'v20-dish-0-0',
    'meal-fried': 'v20-dish-0-1',
    'meal-braise': 'v20-dish-0-2',
    'meal-roast': 'v20-dish-0-3',
    'meal-hotpot': 'v20-dish-0-4',
    'meal-stir': 'v20-dish-0-5',
    'meal-steam': 'v20-dish-0-6',
    'meal-boil': 'v20-dish-0-9',
    'meal-salad': 'v20-dish-0-8',
    'cake-baked': 'v20-dish-5-3',
    'cake-steamed': 'v20-dish-5-5',
    'cake-fried': 'v20-dish-5-4',
    'cake-cookie': 'v20-dish-5-7',
    'cake-bread': 'v20-dish-5-2',
    'cake-cream': 'v20-dish-5-6',
    'cake-tart': 'v20-dish-5-11',
    'drink-tea': 'v20-dish-8-2',
    'drink-milk': 'v20-dish-8-3',
    'drink-coffee': 'v20-dish-8-0',
    'drink-smoothie': 'v20-dish-8-4',
    'drink-juice': 'v20-dish-8-5',
    'drink-blended': 'v20-dish-8-10',
    'drink-hot': 'v20-dish-8-15',
    'dessert-sweet-soup': 'v20-dish-7-0',
    'dessert-yogurt': 'v20-dish-7-7',
    'dessert-pudding': 'v20-dish-7-1',
    'dessert-icecream': 'v20-dish-7-2',
    'dessert-agar': 'v20-dish-7-6',
    'dessert-fruit': 'v20-dish-7-3',
    'cat-soup': 'v20-dish-0-0',
    'cat-vietnamese': 'v20-dish-1-2',
    'cat-western': 'v20-dish-1-6',
  };
  final originalIds = <String>{};
  for (final id in {
    ...parentMap.keys,
    ...childMap.keys,
    'cake-cold',
    'cake-mousse',
    'dessert-jelly',
    'cat-asian',
  }) {
    final row = await db
        .customSelect(
          'SELECT created_at,updated_at FROM recipe_categories WHERE id=?',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    if (row != null &&
        row.read<int>('created_at') == row.read<int>('updated_at')) {
      originalIds.add(id);
    }
  }
  for (final mapping in {...parentMap, ...childMap}.entries) {
    if (!originalIds.contains(mapping.key)) continue;
    await db.customStatement(
      'UPDATE recipes SET category_id=? WHERE category_id=?',
      [mapping.value, mapping.key],
    );
  }
  // Only old built-in IDs are candidates. Preserve any referenced or user-created row.
  const oldChildren = [
    'cake-cold',
    'cake-baked',
    'cake-steamed',
    'cake-fried',
    'cake-cookie',
    'cake-bread',
    'cake-mousse',
    'cake-cream',
    'cake-tart',
    'meal-soup',
    'meal-stir',
    'meal-fried',
    'meal-braise',
    'meal-steam',
    'meal-roast',
    'meal-boil',
    'meal-salad',
    'meal-hotpot',
    'drink-tea',
    'drink-milk',
    'drink-coffee',
    'drink-smoothie',
    'drink-juice',
    'drink-blended',
    'drink-hot',
    'dessert-sweet-soup',
    'dessert-yogurt',
    'dessert-pudding',
    'dessert-jelly',
    'dessert-icecream',
    'dessert-agar',
    'dessert-fruit',
    'cat-soup',
    'cat-vietnamese',
    'cat-asian',
    'cat-western',
  ];
  for (final oldId in oldChildren) {
    if (!originalIds.contains(oldId)) continue;
    await db.customStatement(
      'DELETE FROM recipe_categories WHERE id=? AND NOT EXISTS(SELECT 1 FROM recipes WHERE category_id=?)',
      [oldId, oldId],
    );
  }
  for (final mapping in parentMap.entries) {
    if (!originalIds.contains(mapping.key)) continue;
    await db.customStatement(
      'UPDATE recipe_categories SET parent_id=? WHERE parent_id=?',
      [mapping.value, mapping.key],
    );
  }
  for (final oldId in parentMap.keys) {
    if (!originalIds.contains(oldId)) continue;
    await db.customStatement(
      'DELETE FROM recipe_categories WHERE id=? AND NOT EXISTS(SELECT 1 FROM recipes WHERE category_id=?) AND NOT EXISTS(SELECT 1 FROM recipe_categories WHERE parent_id=?)',
      [oldId, oldId, oldId],
    );
  }
  await db.customStatement(
    '''CREATE TABLE IF NOT EXISTS measurement_unit_groups(
    id TEXT PRIMARY KEY, name TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
  );
  const unitGroups = <String>[
    'Đơn vị đếm|Cái;Quả;Trái;Con;Tép;Nhánh;Củ;Bó;Cây;Bắp;Miếng;Lát;Khúc;Viên;Gói;Túi;Hộp;Chai;Lon;Hũ;Vỉ;Thanh;Cuộn;Bịch;Khay',
    'Đơn vị khối lượng|Miligam;Gam;Lạng;Kilogram',
    'Đơn vị thể tích|Mililit;Lít;Thìa cà phê (tsp);Thìa canh (tbsp);Cốc;Chén;Muỗng',
  ];
  const groupIds = ['count', 'weight', 'volume'];
  for (var i = 0; i < unitGroups.length; i++) {
    final parts = unitGroups[i].split('|');
    final groupId = groupIds[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO measurement_unit_groups(id,name,sort_order,created_at,updated_at) VALUES(?,?,?,?,?)',
      [groupId, parts[0], i, now, now],
    );
    final units = parts[1].split(';');
    for (var j = 0; j < units.length; j++) {
      final name = units[j];
      final existing = await db
          .customSelect(
            'SELECT id FROM measurement_units WHERE lower(name)=lower(?) LIMIT 1',
            variables: [Variable.withString(name)],
          )
          .getSingleOrNull();
      if (existing != null) {
        await db.customStatement(
          "UPDATE measurement_units SET category=?,sort_order=? WHERE id=? AND category='other'",
          [groupId, j, existing.read<String>('id')],
        );
      } else {
        await db.customStatement(
          'INSERT OR IGNORE INTO measurement_units(id,name,abbreviation,is_active,created_at,updated_at,category,sort_order) VALUES(?,?,?,1,?,?,?,?)',
          ['v20-unit-$i-$j', name, name, now, now, groupId, j],
        );
      }
    }
  }
  await db.customStatement(
    'INSERT OR IGNORE INTO measurement_unit_groups(id,name,sort_order,created_at,updated_at) VALUES(?,?,?,?,?)',
    ['other', 'Khác', 3, now, now],
  );
  await db.customStatement(
    '''INSERT OR IGNORE INTO measurement_unit_groups
    (id,name,sort_order,created_at,updated_at)
    SELECT DISTINCT category,category,999,?,? FROM measurement_units
    WHERE category IS NOT NULL AND category<>'' ''',
    [now, now],
  );

  // Preserve legacy ingredient references in the same hierarchy used by the editor.
  await db.customStatement(
    '''INSERT OR IGNORE INTO ingredient_categories
    (id,parent_id,level,name,icon,sort_order,is_active,created_at,updated_at)
    SELECT 'legacy-ungrouped',NULL,1,'Khác','📦',999,1,?,?
    WHERE EXISTS (SELECT 1 FROM ingredients i WHERE i.group_id IS NULL AND
      (EXISTS(SELECT 1 FROM recipe_ingredients ri WHERE ri.ingredient_id=i.id)
       OR i.id NOT IN ('ing-rice','ing-egg','ing-milk','ing-onion','ing-garlic',
        'ing-tomato','ing-chicken','ing-pork','ing-fish','ing-salt')))''',
    [now, now],
  );
  await db.customStatement('''INSERT OR IGNORE INTO ingredient_categories
    (id,parent_id,level,name,icon,sort_order,is_active,created_at,updated_at)
    SELECT 'legacy-group-'||g.id,NULL,1,g.name,g.icon,g.sort_order,g.is_active,g.created_at,g.updated_at
    FROM ingredient_groups g WHERE EXISTS
      (SELECT 1 FROM ingredients i WHERE i.group_id=g.id AND
        (EXISTS(SELECT 1 FROM recipe_ingredients ri WHERE ri.ingredient_id=i.id)
         OR i.id NOT IN ('chicken','pork','beef','fish','shrimp','egg','milk',
           'butter','rice','corn','ing-rice','ing-egg','ing-milk','ing-onion',
           'ing-garlic','ing-tomato','ing-chicken','ing-pork','ing-fish','ing-salt')))
      OR g.id NOT IN ('flour','sweetener','dairy','eggs','meat','seafood','vegetables',
        'fruits','seasonings','nuts','canned','fats','cheese','dry-food','other',
        'grp-vegetable','grp-meat','grp-seafood','grp-pantry')''');
  await db.customStatement('''INSERT OR IGNORE INTO ingredient_categories
    (id,parent_id,level,name,icon,sort_order,is_active,created_at,updated_at)
    SELECT 'legacy-ingredient-'||i.id,
      CASE WHEN i.group_id IS NULL THEN 'legacy-ungrouped' ELSE 'legacy-group-'||i.group_id END,
      2,i.name,i.icon,i.sort_order,i.is_active,i.created_at,i.updated_at
    FROM ingredients i WHERE EXISTS
      (SELECT 1 FROM recipe_ingredients ri WHERE ri.ingredient_id=i.id)
      OR i.id NOT IN ('chicken','pork','beef','fish','shrimp','egg','milk','butter','rice','corn',
        'ing-rice','ing-egg','ing-milk','ing-onion','ing-garlic','ing-tomato',
        'ing-chicken','ing-pork','ing-fish','ing-salt')''');
  await db.customStatement('''UPDATE recipe_ingredients SET
    dm2_id='legacy-ingredient-'||ingredient_id,
    dm1_id=(SELECT CASE WHEN i.group_id IS NULL THEN 'legacy-ungrouped'
      ELSE 'legacy-group-'||i.group_id END FROM ingredients i WHERE i.id=ingredient_id)
    WHERE ingredient_id IS NOT NULL AND dm2_id IS NULL''');
}
