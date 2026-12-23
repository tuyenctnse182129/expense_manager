import 'package:drift/drift.dart';

/// Retires only built-in catalog IDs left by the pre-v20 seed.
/// An edited row has updated_at != created_at and is treated as user data.
Future<void> cleanupLegacyCatalogV21(DatabaseConnectionUser db) async {
  final oldRecipes = await db.customSelect('''SELECT id,created_at,updated_at
    FROM recipe_categories WHERE id LIKE 'cat-%' OR id IN
    ('meal','cake','drink','dessert') OR id LIKE 'meal-%' OR
    id LIKE 'cake-%' OR id LIKE 'drink-%' OR id LIKE 'dessert-%' ''').get();
  for (final row in oldRecipes) {
    if (row.read<int>('created_at') != row.read<int>('updated_at')) continue;
    await db.customStatement(
      'UPDATE recipe_categories SET is_active=0 WHERE id=?',
      [row.read<String>('id')],
    );
  }
  // Delete leaves before roots; DB guards prevent deleting referenced rows.
  for (var pass = 0; pass < 3; pass++) {
    for (final row in oldRecipes) {
      if (row.read<int>('created_at') != row.read<int>('updated_at')) continue;
      final id = row.read<String>('id');
      await db.customStatement(
        '''DELETE FROM recipe_categories WHERE id=?
        AND NOT EXISTS(SELECT 1 FROM recipes WHERE category_id=?)
        AND NOT EXISTS(SELECT 1 FROM recipe_categories WHERE parent_id=?)''',
        [id, id, id],
      );
    }
  }

  const oldIngredientIds = <String>{
    'chicken',
    'pork',
    'beef',
    'fish',
    'shrimp',
    'egg',
    'milk',
    'butter',
    'rice',
    'corn',
    'ing-rice',
    'ing-egg',
    'ing-milk',
    'ing-onion',
    'ing-garlic',
    'ing-tomato',
    'ing-chicken',
    'ing-pork',
    'ing-fish',
    'ing-salt',
  };
  const oldGroupIds = <String>{
    'flour',
    'sweetener',
    'dairy',
    'eggs',
    'meat',
    'seafood',
    'vegetables',
    'fruits',
    'seasonings',
    'nuts',
    'canned',
    'fats',
    'cheese',
    'dry-food',
    'other',
    'grp-vegetable',
    'grp-meat',
    'grp-seafood',
    'grp-pantry',
  };
  for (final id in oldIngredientIds) {
    final legacyId = 'legacy-ingredient-$id';
    await db.customStatement(
      '''UPDATE ingredient_categories SET is_active=0
      WHERE id=? AND created_at=updated_at AND NOT EXISTS
      (SELECT 1 FROM ingredient_categories WHERE parent_id=? AND is_active=1)''',
      [legacyId, legacyId],
    );
    await db.customStatement(
      '''DELETE FROM ingredient_categories WHERE id=?
      AND created_at=updated_at AND NOT EXISTS
      (SELECT 1 FROM ingredient_categories WHERE parent_id=?) AND NOT EXISTS
      (SELECT 1 FROM recipe_ingredients WHERE dm1_id=? OR dm2_id=? OR dm3_id=?)''',
      [legacyId, legacyId, legacyId, legacyId, legacyId],
    );
  }
  for (final id in {...oldGroupIds, 'ungrouped'}) {
    final legacyId = id == 'ungrouped'
        ? 'legacy-ungrouped'
        : 'legacy-group-$id';
    await db.customStatement(
      '''UPDATE ingredient_categories SET is_active=0
      WHERE id=? AND created_at=updated_at AND NOT EXISTS
      (SELECT 1 FROM ingredient_categories WHERE parent_id=? AND is_active=1)''',
      [legacyId, legacyId],
    );
    await db.customStatement(
      '''DELETE FROM ingredient_categories WHERE id=?
      AND created_at=updated_at AND NOT EXISTS
      (SELECT 1 FROM ingredient_categories WHERE parent_id=?) AND NOT EXISTS
      (SELECT 1 FROM recipe_ingredients WHERE dm1_id=? OR dm2_id=? OR dm3_id=?)''',
      [legacyId, legacyId, legacyId, legacyId, legacyId],
    );
  }
  const oldUnitIds = <String>{
    'unit-g',
    'unit-kg',
    'unit-ml',
    'unit-l',
    'unit-tsp',
    'unit-tbsp',
    'unit-piece',
    'mg',
    'g',
    'kg',
    'ml',
    'liter',
    'piece',
    'fruit',
    'tuber',
    'slice',
    'piece-cut',
    'clove',
    'sprig',
    'bunch',
    'pack',
    'box',
    'can',
    'bottle',
  };
  const aliases = <String, String>{
    'Kilôgam': 'Kilogram',
    'Mililít': 'Mililit',
    'Thìa cà phê': 'Thìa cà phê (tsp)',
    'Thìa canh': 'Thìa canh (tbsp)',
  };
  for (final id in oldUnitIds) {
    final old = await db
        .customSelect(
          'SELECT id,name,created_at,updated_at FROM measurement_units WHERE id=?',
          variables: [Variable.withString(id)],
        )
        .getSingleOrNull();
    if (old == null ||
        old.read<int>('created_at') != old.read<int>('updated_at')) {
      continue;
    }
    final name = old.read<String>('name');
    final canonical = await db
        .customSelect(
          'SELECT id FROM measurement_units WHERE name=? AND is_active=1 ORDER BY rowid LIMIT 1',
          variables: [Variable.withString(aliases[name] ?? name)],
        )
        .getSingleOrNull();
    if (canonical == null || canonical.read<String>('id') == id) continue;
    final targetId = canonical.read<String>('id');
    await db.customStatement(
      'UPDATE recipe_ingredients SET unit_id=? WHERE unit_id=?',
      [targetId, id],
    );
    await db.customStatement('DELETE FROM measurement_units WHERE id=?', [id]);
  }
}
