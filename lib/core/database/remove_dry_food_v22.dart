import 'package:drift/drift.dart';

/// Removes the retired built-in branch while retaining recipe ingredient text.
Future<void> removeDryFoodBranchV22(DatabaseConnectionUser db) async {
  const rootId = 'legacy-group-dry-food';
  final root = await db
      .customSelect(
        'SELECT name FROM ingredient_categories WHERE id=? AND parent_id IS NULL',
        variables: [Variable.withString(rootId)],
      )
      .getSingleOrNull();
  if (root == null || root.read<String>('name') != 'Bánh và thực phẩm khô')
    return;

  final branch = await db
      .customSelect(
        '''WITH RECURSIVE descendants(id,level) AS (
    SELECT id,level FROM ingredient_categories WHERE id=?
    UNION ALL SELECT c.id,c.level FROM ingredient_categories c
    JOIN descendants d ON c.parent_id=d.id
  ) SELECT id,level FROM descendants''',
        variables: [Variable.withString(rootId)],
      )
      .get();
  final ids = branch.map((row) => row.read<String>('id')).toSet();
  final current = await db.customSelect('''SELECT leaf.id AS dm3_id, leaf.name,
    middle.id AS dm2_id,root.id AS dm1_id
    FROM ingredient_categories leaf
    JOIN ingredient_categories middle ON middle.id=leaf.parent_id
    JOIN ingredient_categories root ON root.id=middle.parent_id
    WHERE leaf.level=3 AND leaf.is_active=1 AND middle.is_active=1
      AND root.is_active=1''').get();
  final byName = <String, List<Map<String, dynamic>>>{};
  for (final row in current) {
    if (ids.contains(row.read<String>('dm1_id'))) continue;
    final name = row.read<String>('name').trim().toLowerCase();
    (byName[name] ??= []).add(row.data);
  }
  final ingredients = await db.customSelect(
    '''SELECT id,name,dm1_id,dm2_id,dm3_id
    FROM recipe_ingredients WHERE dm1_id IS NOT NULL OR dm2_id IS NOT NULL
      OR dm3_id IS NOT NULL''',
  ).get();
  for (final row in ingredients) {
    if (![
      row.data['dm1_id'],
      row.data['dm2_id'],
      row.data['dm3_id'],
    ].any(ids.contains))
      continue;
    final matches = byName[row.read<String>('name').trim().toLowerCase()] ?? [];
    final target = matches.length == 1 ? matches.single : null;
    await db.customStatement(
      'UPDATE recipe_ingredients SET dm1_id=?,dm2_id=?,dm3_id=? WHERE id=?',
      [
        target?['dm1_id'],
        target?['dm2_id'],
        target?['dm3_id'],
        row.read<String>('id'),
      ],
    );
  }
  for (final row
      in branch.toList()..sort(
        (a, b) => b.read<int>('level').compareTo(a.read<int>('level')),
      )) {
    await db.customStatement('DELETE FROM ingredient_categories WHERE id=?', [
      row.read<String>('id'),
    ]);
  }
}
