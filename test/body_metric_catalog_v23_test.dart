import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/core/database/body_metric_catalog_v23.dart';

void main() {
  test('catalog migration keeps matching history and removes obsolete and custom data', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement(
      "INSERT INTO body_metric_groups(id,name,icon,is_active,created_at,updated_at) VALUES('custom-group','Custom','?',1,1,1)",
    );
    await db.customStatement(
      "INSERT INTO body_metrics(id,group_id,name,icon,unit,is_active,created_at,updated_at) VALUES('custom-metric','custom-group','Custom','?','cm',1,1,1)",
    );
    await db.customStatement(
      "INSERT INTO measurement_sessions(id,measured_at,created_at,updated_at) VALUES('old-session',1,1,1)",
    );
    await db.customStatement(
      "INSERT INTO measurement_values(id,session_id,metric_id,value,created_at,updated_at) VALUES('keep','old-session','metric-height',170,1,1),('remove','old-session','custom-metric',10,1,1)",
    );
    await upgradeBodyMetricCatalogV23(db);
    await upgradeBodyMetricCatalogV23(db);
    final groups = await db
        .customSelect('SELECT id FROM body_metric_groups')
        .get();
    final subgroups = await db
        .customSelect('SELECT id FROM body_metric_subgroups')
        .get();
    final metrics = await db.customSelect('SELECT id FROM body_metrics').get();
    expect(groups.length, bodyMetricGroups.length);
    expect(subgroups.length, bodyMetricSubgroups.length);
    expect(metrics.length, bodyMetricCatalog.length);
    final values = await db
        .customSelect('SELECT id,metric_id,value FROM measurement_values')
        .get();
    expect(values.map((v) => v.read<String>('id')), ['keep']);
    expect(values.single.read<String>('metric_id'), 'metric-height');
    expect((await db.customSelect('PRAGMA foreign_key_check').get()), isEmpty);
  });
}
