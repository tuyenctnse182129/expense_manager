import 'package:drift/drift.dart';

// Metric ID, Cách đo, Lưu ý. Keep these IDs independent of catalog order.
const defaultBodyMetricGuides = <(String, String, String)>[
  (
    'metric-weight',
    'Đặt cân trên mặt phẳng cứng, đứng yên giữa mặt cân và chờ số hiển thị ổn định.',
    'Nên cân vào buổi sáng, sau khi đi vệ sinh và trước khi ăn uống.',
  ),
  (
    'metric-chest',
    'Quấn thước quanh phần ngực đầy nhất, thường ngang qua núm vú, giữ thước nằm ngang ở phía trước và sau lưng.',
    'Thở tự nhiên, không hóp ngực hoặc siết thước.',
  ),
  (
    'metric-waist',
    'Xác định điểm giữa bờ xương sườn cuối và đỉnh xương hông, quấn thước quanh vị trí này.',
    'Đo sau khi thở ra tự nhiên, không hóp bụng và không siết thước.',
  ),
  (
    'metric-belly',
    'Quấn thước quanh bụng ngang qua rốn, giữ thước song song với mặt đất.',
    'Không hóp bụng, không nín thở và không siết thước.',
  ),
  (
    'metric-hip',
    'Quấn thước quanh phần mông nhô ra nhiều nhất, đảm bảo thước nằm ngang toàn bộ vòng.',
    'Không kéo chặt thước làm ép mô mềm.',
  ),
  (
    'metric-arm',
    'Xác định điểm giữa vai và khuỷu tay, quấn thước quanh bắp tay tại vị trí này.',
    'Không gồng cơ, không co tay và không siết thước.',
  ),
  (
    'metric-arm-length',
    'Đo từ điểm đầu vai (mỏm cùng vai) dọc theo mặt ngoài cánh tay đến đầu xương khuỷu tay.',
    'Giữ tay ở tư thế tự nhiên, không kéo căng hoặc bẻ cong khi đo.',
  ),
  (
    'metric-thigh',
    'Quấn thước quanh phần đùi có chu vi lớn nhất, thường ở gần phía trên đùi.',
    'Giữ thước vuông góc với trục chân, không siết chặt.',
  ),
  (
    'metric-calf',
    'Quấn thước quanh phần bắp chân có chu vi lớn nhất.',
    'Giữ thước ngang, không nhón chân hoặc gồng cơ.',
  ),
  (
    'metric-leg-length',
    'Đo từ điểm xương hông phía ngoài (mấu chuyển lớn) dọc theo mặt ngoài chân đến mắt cá ngoài.',
    'Nên nhờ người khác hỗ trợ để xác định đúng điểm đầu và cuối.',
  ),
  (
    'metric-foot-length',
    'Đặt bàn chân lên giấy, đánh dấu điểm gót chân và đầu ngón chân dài nhất, sau đó đo khoảng cách giữa hai điểm.',
    'Đo cả hai bàn chân và lấy kích thước bàn chân dài hơn.',
  ),
  (
    'metric-shoe-size',
    'Đo chiều dài bàn chân từ gót đến đầu ngón dài nhất, sau đó đối chiếu bảng size của thương hiệu giày.',
    'Size giày khác nhau tùy thương hiệu và kiểu dáng; ưu tiên bảng size chính thức của hãng.',
  ),
  (
    'metric-sandal-size',
    'Đo chiều dài bàn chân từ gót đến đầu ngón dài nhất, sau đó đối chiếu bảng size của thương hiệu dép.',
    'Chọn dép có chiều dài và chiều rộng phù hợp, tránh để gót hoặc ngón chân vượt quá đế dép.',
  ),
];

Future<void> upgradeBodyMetricGuidesV24(DatabaseConnectionUser db) async {
  // Legacy edits may have created several rows for the same metric. Keep the
  // most recently edited row before enforcing the one-guide rule.
  await db.customStatement('''DELETE FROM body_metric_guides WHERE id NOT IN (
    SELECT id FROM body_metric_guides AS keep WHERE NOT EXISTS (
      SELECT 1 FROM body_metric_guides AS newer
      WHERE newer.metric_id=keep.metric_id AND
        (newer.updated_at>keep.updated_at OR
         (newer.updated_at=keep.updated_at AND newer.id>keep.id))))''');
  await db.customStatement(
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_body_metric_guides_metric ON body_metric_guides(metric_id)',
  );
  await seedBodyMetricGuides(db);
}

Future<void> seedBodyMetricGuides(DatabaseConnectionUser db) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  for (final guide in defaultBodyMetricGuides) {
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metric_guides(id,metric_id,title,content,steps,tips,created_at,updated_at) '
      'SELECT ?,m.id,m.name,\'\',?,?,?,? FROM body_metrics m WHERE m.id=?',
      ['guide-${guide.$1}', guide.$2, guide.$3, now, now, guide.$1],
    );
  }
}
