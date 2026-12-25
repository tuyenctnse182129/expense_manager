import 'package:drift/drift.dart';

const bodyMetricGroups = <(String, String, String)>[
  ('body-basic', 'Cơ bản', '⚖️'),
  ('body-upper', 'Thân trên', '👤'),
  ('body-arms', 'Tay', '💪'),
  ('body-legs', 'Chân', '🦵'),
  ('body-clothes', 'Trang phục', '👕'),
];

const bodyMetricSubgroups = <(String, String, String)>[
  ('clothes-hands', 'Đeo tay', '✋'),
  ('clothes-feet', 'Đeo chân', '🦶'),
  ('clothes-shirts', 'Áo', '👕'),
  ('clothes-pants', 'Quần', '👖'),
];

// id, group, subgroup, name, icon, unit. Existing IDs are retained where
// the old metric has the same meaning as the new one.
const bodyMetricCatalog = <(String, String, String?, String, String, String)>[
  ('metric-height', 'body-basic', null, 'Chiều cao', '📏', 'cm'),
  ('metric-weight', 'body-basic', null, 'Cân nặng', '⚖️', 'kg'),
  ('metric-neck', 'body-upper', null, 'Vòng cổ', '🧣', 'cm'),
  ('metric-chest', 'body-upper', null, 'Vòng ngực', '👕', 'cm'),
  ('metric-waist', 'body-upper', null, 'Vòng eo', '📐', 'cm'),
  ('metric-belly', 'body-upper', null, 'Vòng bụng', '🪡', 'cm'),
  ('metric-hip', 'body-upper', null, 'Vòng hông', '📏', 'cm'),
  ('metric-buttock', 'body-upper', null, 'Vòng mông', '🍑', 'cm'),
  ('metric-arm', 'body-arms', null, 'Vòng bắp tay', '💪', 'cm'),
  ('metric-arm-length', 'body-arms', null, 'Chiều dài cánh tay', '💪', 'cm'),
  ('metric-shoulder-elbow', 'body-arms', null, 'Dài vai–khuỷu', '📏', 'cm'),
  ('metric-elbow-wrist', 'body-arms', null, 'Dài khuỷu–cổ tay', '📏', 'cm'),
  ('metric-shoulder-width', 'body-arms', null, 'Rộng vai', '👕', 'cm'),
  ('metric-thigh', 'body-legs', null, 'Vòng đùi', '🦵', 'cm'),
  ('metric-calf', 'body-legs', null, 'Vòng bắp chân', '🦵', 'cm'),
  ('metric-leg-length', 'body-legs', null, 'Chiều dài chân', '📏', 'cm'),
  (
    'metric-left-wrist',
    'body-clothes',
    'clothes-hands',
    'Cổ tay trái',
    '⌚',
    'cm',
  ),
  (
    'metric-right-wrist',
    'body-clothes',
    'clothes-hands',
    'Cổ tay phải',
    '⌚',
    'cm',
  ),
  (
    'metric-left-ring',
    'body-clothes',
    'clothes-hands',
    'Ngón áp út trái',
    '💍',
    'cm',
  ),
  (
    'metric-right-ring',
    'body-clothes',
    'clothes-hands',
    'Ngón áp út phải',
    '💍',
    'cm',
  ),
  (
    'metric-left-index',
    'body-clothes',
    'clothes-hands',
    'Ngón trỏ trái',
    '💍',
    'cm',
  ),
  (
    'metric-right-index',
    'body-clothes',
    'clothes-hands',
    'Ngón trỏ phải',
    '💍',
    'cm',
  ),
  ('metric-ankle', 'body-clothes', 'clothes-feet', 'Vòng cổ chân', '🦶', 'cm'),
  (
    'metric-foot-length',
    'body-clothes',
    'clothes-feet',
    'Chiều dài bàn chân',
    '📏',
    'cm',
  ),
  (
    'metric-shoe-size',
    'body-clothes',
    'clothes-feet',
    'Size giày',
    '👟',
    'size',
  ),
  (
    'metric-sandal-size',
    'body-clothes',
    'clothes-feet',
    'Size dép',
    '👡',
    'size',
  ),
  (
    'metric-heel-size',
    'body-clothes',
    'clothes-feet',
    'Size guốc',
    '👠',
    'size',
  ),
  (
    'metric-shirt-length',
    'body-clothes',
    'clothes-shirts',
    'Dài áo',
    '👕',
    'cm',
  ),
  (
    'metric-short-sleeve-length',
    'body-clothes',
    'clothes-shirts',
    'Dài ngắn tay',
    '👕',
    'cm',
  ),
  (
    'metric-sleeve-opening',
    'body-clothes',
    'clothes-shirts',
    'Cửa tay',
    '👕',
    'cm',
  ),
  (
    'metric-pants-length',
    'body-clothes',
    'clothes-pants',
    'Dài quần',
    '👖',
    'cm',
  ),
  (
    'metric-skirt-length',
    'body-clothes',
    'clothes-pants',
    'Dài váy',
    '👗',
    'cm',
  ),
  (
    'metric-short-skirt',
    'body-clothes',
    'clothes-pants',
    'Dài chân váy ngắn',
    '👗',
    'cm',
  ),
  (
    'metric-medium-skirt',
    'body-clothes',
    'clothes-pants',
    'Dài chân váy trung',
    '👗',
    'cm',
  ),
  (
    'metric-long-skirt',
    'body-clothes',
    'clothes-pants',
    'Dài chân váy dài',
    '👗',
    'cm',
  ),
];

Future<void> upgradeBodyMetricCatalogV23(DatabaseConnectionUser db) async {
  await db.customStatement(
    '''CREATE TABLE IF NOT EXISTS body_metric_subgroups (
    id TEXT PRIMARY KEY, group_id TEXT NOT NULL REFERENCES body_metric_groups(id) ON DELETE RESTRICT,
    name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1,
    sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
  );
  final columns = await db
      .customSelect('PRAGMA table_info(body_metrics)')
      .get();
  if (!columns.any((r) => r.read<String>('name') == 'subgroup_id')) {
    await db.customStatement(
      'ALTER TABLE body_metrics ADD COLUMN subgroup_id TEXT REFERENCES body_metric_subgroups(id) ON DELETE RESTRICT',
    );
  }
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_body_metrics_subgroup ON body_metrics(subgroup_id,sort_order)',
  );
  final now = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < bodyMetricGroups.length; i++) {
    final g = bodyMetricGroups[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metric_groups(id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,1,?,?,?)',
      [g.$1, g.$2, g.$3, now, now, i],
    );
    await db.customStatement(
      'UPDATE body_metric_groups SET name=?,icon=?,is_active=1,sort_order=? WHERE id=?',
      [g.$2, g.$3, i, g.$1],
    );
  }
  for (var i = 0; i < bodyMetricSubgroups.length; i++) {
    final g = bodyMetricSubgroups[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metric_subgroups(id,group_id,name,icon,is_active,sort_order,created_at,updated_at) VALUES(?,?,?,?,1,?,?,?)',
      [g.$1, 'body-clothes', g.$2, g.$3, i, now, now],
    );
    await db.customStatement(
      'UPDATE body_metric_subgroups SET group_id=?,name=?,icon=?,is_active=1,sort_order=? WHERE id=?',
      ['body-clothes', g.$2, g.$3, i, g.$1],
    );
  }
  for (var i = 0; i < bodyMetricCatalog.length; i++) {
    final m = bodyMetricCatalog[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metrics(id,group_id,subgroup_id,name,icon,unit,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,?,?,?,1,?,?,?)',
      [m.$1, m.$2, m.$3, m.$4, m.$5, m.$6, now, now, i],
    );
    await db.customStatement(
      'UPDATE body_metrics SET group_id=?,subgroup_id=?,name=?,icon=?,is_active=1,sort_order=? WHERE id=?',
      [m.$2, m.$3, m.$4, m.$5, i, m.$1],
    );
  }
  final ids = bodyMetricCatalog.map((m) => m.$1).toList();
  final placeholders = List.filled(ids.length, '?').join(',');
  await db.customStatement(
    'DELETE FROM measurement_values WHERE metric_id NOT IN ($placeholders)',
    ids,
  );
  await db.customStatement(
    'DELETE FROM measurement_preset_items WHERE metric_id NOT IN ($placeholders)',
    ids,
  );
  await db.customStatement(
    'DELETE FROM body_metric_guides WHERE metric_id NOT IN ($placeholders)',
    ids,
  );
  await db.customStatement(
    'DELETE FROM body_metrics WHERE id NOT IN ($placeholders)',
    ids,
  );
  await db.customStatement(
    'DELETE FROM measurement_sessions WHERE id NOT IN (SELECT session_id FROM measurement_values)',
  );
  await db.customStatement(
    'DELETE FROM body_metric_subgroups WHERE id NOT IN (${List.filled(bodyMetricSubgroups.length, '?').join(',')})',
    bodyMetricSubgroups.map((g) => g.$1).toList(),
  );
  await db.customStatement(
    'DELETE FROM body_metric_groups WHERE id NOT IN (${List.filled(bodyMetricGroups.length, '?').join(',')})',
    bodyMetricGroups.map((g) => g.$1).toList(),
  );
}
