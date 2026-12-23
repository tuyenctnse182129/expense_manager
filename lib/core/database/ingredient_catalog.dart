import 'package:drift/drift.dart';

/// Stable IDs derive from the position in this fixed catalog, never from names.
Future<void> seedIngredientCatalog(DatabaseConnectionUser db) async {
  const catalog = <String>[
    '''🥩 THỊT
🐷 Heo|Ba rọi;Sườn;Bắp, chân giò;Xương;Thịt xay;Thịt đùi;Nạc dăm;Nạc vai;Cốt lết;Thăn;Da, mỡ;Lòng heo (tim, gan, cật, bao tử, phèo);Khác
🐮 Bò|Ba chỉ bò;Sườn;Bắp bò;Nạm bò;Gầu bò;Thăn bò;Đùi bò;Gân bò;Đuôi bò;Xương bò;Thịt bò xay;Khác
🐔 Gà|Nguyên con;Đùi, má đùi;Cánh;Chân;Ức;Xương;Cổ, đầu;Lòng gà (tim, gan, mề);Phao câu;Khác
🦆 Vịt|Nguyên con;Đùi;Cánh;Ức;Chân;Cổ, đầu;Lòng vịt (tim, gan, mề);Khác
🐑 Thịt cừu, dê|Thịt đùi;Sườn;Thăn;Ba chỉ;Xương;Khác
🐇 Thịt khác|Thịt thỏ;Thịt chim;Thịt ếch;Khác''',
    '''🐟 CÁ, HẢI SẢN
🐠 Cá nước ngọt|Cá lóc;Cá basa;Cá tra;Cá diêu hồng;Cá rô;Cá trê;Cá chép;Cá kèo;Cá chạch;Cá rô phi;Khác
🐟 Cá biển|Cá hồi;Cá thu;Cá ngừ;Cá nục;Cá cam;Cá bớp;Cá saba;Cá chim;Cá mó;Khác
🦐 Tôm|Tôm sú;Tôm thẻ;Tôm bạc;Tôm càng xanh;Tôm đất;Tôm nõn;Tôm khô;Khác
🦑 Mực|Mực ống;Mực lá;Mực nang;Mực trứng;Râu mực;Mực khô;Khác
🦀 Cua, ghẹ|Cua biển;Cua đồng;Ghẹ;Thịt cua;Khác
🐚 Nghêu, sò, ốc, hến|Nghêu;Sò lông;Sò huyết;Sò điệp;Ốc bươu;Ốc móng tay;Ốc hương;Hến;Hàu;Khác
🐙 Hải sản khác|Bạch tuộc;Lươn;Ếch;Hải sâm;Khác''',
    '''🥚 TRỨNG
🐔 Trứng gà|Trứng gà ta;Trứng gà công nghiệp;Trứng gà so;Trứng gà non;Khác
🦆 Trứng vịt|Trứng vịt thường;Trứng vịt muối;Trứng vịt lộn;Khác
🐦 Trứng cút|Trứng cút thường;Trứng cút lộn;Khác
🥚 Trứng khác|Trứng ngỗng;Trứng chim;Khác''',
    '''🥬 RAU
🥗 Rau ăn sống|Xà lách;Rau diếp cá;Rau càng cua;Rau má;Tía tô;Húng lủi;Khác
🥬 Rau cải, rau muống|Cải ngọt;Cải xanh;Cải thìa;Cải thảo;Cải bó xôi;Rau muống;Khác
🌿 Rau dền, mồng tơi và rau lá|Rau dền;Mồng tơi;Rau lang;Rau ngót;Rau đay;Rau nhút;Khác
🌱 Rau gia vị|Hành lá;Ngò rí;Ngò gai;Rau răm;Thì là;Húng quế;Kinh giới;Lá lốt;Sả;Khác''',
    '''🥕 CỦ, QUẢ
🥔 Củ|Khoai tây;Khoai lang;Khoai môn;Cà rốt;Củ cải trắng;Củ cải đỏ;Hành tây;Tỏi;Gừng;Riềng;Nghệ;Củ dền;Khác
🎃 Quả dùng nấu ăn|Bí đỏ;Bí xanh;Bí đao;Bầu;Mướp;Dưa leo;Cà chua;Cà tím;Khổ qua;Đậu bắp;Khác
🌽 Rau củ dạng thân, hạt|Bắp;Bắp non;Măng tươi;Măng tây;Cần tây;Giá đỗ;Khác''',
    '''🍄 NẤM
🍄 Nấm tươi|Nấm kim châm;Nấm đùi gà;Nấm bào ngư;Nấm rơm;Nấm mỡ;Nấm hương tươi;Nấm đông cô tươi;Khác
🍄 Nấm khô|Nấm đông cô khô;Mộc nhĩ;Nấm hương khô;Nấm tuyết;Khác''',
    '''🍎 TRÁI CÂY
🍊 Cam, quýt, bưởi|Cam;Quýt;Bưởi;Chanh;Tắc;Khác
🍌 Chuối|Chuối già;Chuối sứ;Chuối cau;Chuối xanh;Khác
🍇 Nho|Nho xanh;Nho đỏ;Nho đen;Khác
🍎 Táo, lê|Táo xanh;Táo đỏ;Lê;Khác
🥭 Trái cây nhiệt đới|Xoài;Dứa;Đu đủ;Thanh long;Dưa hấu;Ổi;Cóc;Me;Chanh dây;Khác
🍓 Trái cây khác|Dâu tây;Kiwi;Bơ;Mít;Sầu riêng;Khác''',
    '''🧄 GIA VỊ TƯƠI, KHÔ
🌶️ Gia vị cay|Ớt tươi;Ớt khô;Ớt bột;Tiêu đen;Tiêu trắng;Sa tế;Khác
🧅 Gia vị củ|Tỏi;Hành tím;Hành tây;Gừng;Riềng;Nghệ;Sả;Khác
🌿 Gia vị khô|Hoa hồi;Quế;Thảo quả;Đinh hương;Ngũ vị hương;Bột nghệ;Bột tỏi;Bột hành;Khác
🍃 Lá gia vị|Lá chanh;Lá dứa;Lá chuối;Lá nguyệt quế;Khác''',
    '''🧂 DẦU ĂN, NƯỚC CHẤM, GIA VỊ
🫒 Dầu ăn|Dầu đậu nành;Dầu hướng dương;Dầu mè;Dầu oliu;Dầu đậu phộng;Khác
🐟 Nước mắm|Nước mắm cá cơm;Nước mắm nhĩ;Nước mắm chay;Khác
🥢 Nước tương|Nước tương thường;Nước tương đậm đặc;Nước tương Nhật;Khác
🧂 Gia vị cơ bản|Muối;Đường trắng;Đường nâu;Đường phèn;Hạt nêm;Bột ngọt;Bột canh;Khác
🥫 Nước chấm, nước sốt|Tương ớt;Tương cà;Tương đen;Dầu hào;Mayonnaise;Giấm;Sốt cà chua;Sốt mayonnaise;Khác
🍲 Gia vị nêm sẵn|Gia vị kho;Gia vị nướng;Gia vị chiên xào;Gia vị lẩu;Gia vị nấu canh;Gia vị cà ri;Gia vị ướp thịt;Khác''',
    '''🌾 GẠO, BỘT, ĐỒ KHÔ
🍚 Gạo, nếp|Gạo trắng;Gạo thơm;Gạo lứt;Gạo nếp;Gạo tẻ;Gạo ST;Khác
🌾 Bột|Bột mì;Bột gạo;Bột nếp;Bột năng;Bột bắp;Bột chiên giòn;Bột chiên xù;Bột bánh xèo;Bột cacao;Khác
🫘 Đậu, hạt|Đậu xanh;Đậu đỏ;Đậu đen;Đậu nành;Đậu phộng;Đậu Hà Lan;Mè trắng;Mè đen;Khác
🍜 Mì, bún, miến khô|Bún khô;Miến dong;Miến đậu xanh;Phở khô;Hủ tiếu khô;Mì trứng;Nui;Mì Ý;Khác
🥥 Nguyên liệu khô khác|Rong biển;Nước cốt dừa;Dừa khô;Bánh tráng;Bánh đa;Mộc nhĩ;Tôm khô;Cá khô;Mực khô;Khác''',
    '''🌱 THỰC PHẨM CHAY
🥢 Đậu phụ|Đậu hũ trắng;Đậu hũ non;Đậu hũ chiên;Đậu hũ trứng;Khác
🍄 Đồ chay chế biến|Chả chay;Sườn non chay;Bò lát chay;Gà chay;Xúc xích chay;Khác
🫘 Nguyên liệu chay khô|Tàu hũ ky;Mì căn;Chao;Nấm khô;Rong biển;Khác''',
    '''🧀 SỮA, BƠ, PHÔ MAI
🥛 Sữa|Sữa tươi;Sữa đặc;Sữa hạt;Sữa đậu nành;Khác
🧈 Bơ, kem|Bơ lạt;Bơ mặn;Kem tươi;Kem béo;Khác
🧀 Phô mai|Phô mai lát;Phô mai mozzarella;Phô mai parmesan;Phô mai cream cheese;Khác
🍶 Sữa chua|Sữa chua không đường;Sữa chua có đường;Sữa chua Hy Lạp;Khác''',
    '''❄️ THỰC PHẨM ĐÔNG LẠNH
🍡 Viên đông lạnh|Cá viên;Bò viên;Tôm viên;Mực viên;Thanh cua;Khác
🥟 Đồ đông chế biến|Chả giò;Há cảo;Sủi cảo;Hoành thánh;Xíu mại;Khác
🌭 Thịt chế biến|Xúc xích;Lạp xưởng;Chả lụa;Chả bò;Giò thủ;Khác''',
  ];
  final now = DateTime.now().millisecondsSinceEpoch;
  for (var i = 0; i < catalog.length; i++) {
    final lines = catalog[i].split('\n');
    final rootId = 'catalog-$i';
    await _insert(db, rootId, null, 1, lines.first, i, now);
    for (var j = 1; j < lines.length; j++) {
      final parts = lines[j].split('|');
      final childId = '$rootId-$j';
      await _insert(db, childId, rootId, 2, parts.first, j - 1, now);
      final leaves = parts.last.split(';');
      for (var k = 0; k < leaves.length; k++) {
        await _insert(db, '$childId-$k', childId, 3, leaves[k], k, now);
      }
    }
  }
}

Future<void> _insert(
  DatabaseConnectionUser db,
  String id,
  String? parent,
  int level,
  String label,
  int order,
  int now,
) async {
  final separator = label.indexOf(' ');
  final icon = level == 3 ? '•' : label.substring(0, separator);
  final name = level == 3 ? label : label.substring(separator + 1);
  await db.customStatement(
    'INSERT OR IGNORE INTO ingredient_categories(id,parent_id,level,name,icon,sort_order,is_active,created_at,updated_at) VALUES(?,?,?,?,?,?,1,?,?)',
    [id, parent, level, name, icon, order, now, now],
  );
}
