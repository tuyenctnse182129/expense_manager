# Walkthrough - Nâng cấp & Hoàn thiện Momoji

Đã trực tiếp triển khai và hoàn thành toàn bộ các yêu cầu nâng cấp giao diện, sửa lỗi và tối ưu hóa trải nghiệm người dùng trong Momoji:

---

## 1. Báo cáo chi tiết từng hạng mục

| Hạng mục yêu cầu | Trạng thái | File đã sửa | Chi tiết triển khai & Kết quả kiểm thử |
| :--- | :--- | :--- | :--- |
| **1. Trang Note (Đồ cần mua & Việc cần làm)** | **Đã triển khai** & **Đã kiểm thử** | `note_page.dart` | - Nút **“Hủy” có màu `#654032`**, nút “Di chuyển” màu `#fc8f8a`.<br>- Tích checkbox hoàn thành hiển thị SnackBar **“Đã đánh dấu hoàn thành”** sau khi lưu thành công.<br>- Vuốt item từ phải sang trái (`Dismissible`) hiển thị hộp thoại xác nhận xóa với nút **“Xác nhận” màu `#fc8f8a`**. |
| **2. Trang Note (Các khoản tiền khác)** | **Đã triển khai** & **Đã kiểm thử** | `note_page.dart` | - Phân nhóm thành **TIỀN VÀO** (LƯƠNG, PHỤ CẤP) và **TIỀN RA** (TIẾT KIỆM, PHÁT SINH) viết in hoa.<br>- Mỗi khoản tiền hiển thị trên card trắng bo góc, số tiền nổi bật căn phải (`+... đ` màu xanh, `-... đ` màu đỏ).<br>- Nhấn vào item để mở form chỉnh sửa.<br>- Vuốt từ phải sang trái để xóa với hộp thoại xác nhận nút **“Xác nhận” màu `#fc8f8a`**. |
| **3. Trang Việc & Sắm (`EventTodosTab`)** | **Đã triển khai** & **Đã kiểm thử** | `event_todos_tab.dart` | - Tag độ ưu tiên nằm trên 1 hàng ngang, không overflow.<br>- Thêm button **“Đã mua”** (cho Đồ cần mua) và **“Đã làm”** (cho Việc cần làm) mở bottom sheet danh sách đã hoàn thành.<br>- Tích checkbox hiển thị SnackBar **“Đã đánh dấu hoàn thành”**.<br>- Vuốt item từ phải sang trái để xóa có hộp thoại xác nhận nút **“Xác nhận” màu `#fc8f8a`**.<br>- Không có tính năng chọn nhiều / di chuyển chu kỳ. |
| **4. Trang Cài đặt (Lịch sử ngân sách)** | **Đã triển khai** & **Đã kiểm thử** | `settings_page.dart` | - Bọc nội dung dialog bằng `Consumer` giúp Riverpod reactive tức thì ngay từ **1 lần nhấn** đầu tiên, xử lý chuyển chu kỳ mượt mà. |
| **5. Trang Thêm chi tiêu trong Sự kiện** | **Đã triển khai** & **Đã kiểm thử** | `add_edit_event_expense_page.dart` | - Với sự kiện 1 thành viên (`participants.length <= 1`), ẩn hoàn toàn khối chọn **“Chi tiêu của ai?”**, tự động gán cho thành viên duy nhất làm khoản chi cá nhân. |

---

## 2. Kết quả kiểm định (Verification)

1. **Định dạng code (`dart format .`)**: 100% file chuẩn định dạng.
2. **Phân tích tĩnh (`flutter analyze`)**: **No issues found!** (0 lỗi, 0 cảnh báo).
3. **Chạy Tests (`flutter test`)**: **10/10 tests passed!**
