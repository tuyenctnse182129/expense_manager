# Kế hoạch Hoàn thiện Note, Việc & Sắm, Lịch sử ngân sách và Chi tiêu sự kiện — Momoji

Tài liệu này mô tả chi tiết kế hoạch thực hiện các yêu cầu nâng cấp và sửa lỗi:
1. **Trang Note**: Nút "Hủy" màu `#654032`, thông báo thành công khi hoàn thành item, khôi phục bố cục "Các khoản tiền khác" theo đúng nhóm **TIỀN VÀO** (Lương, Phụ cấp) và **TIỀN RA** (Tiết kiệm, Phát sinh) dạng card trắng, hỗ trợ chỉnh sửa khi tap và vuốt để xóa với hộp thoại xác nhận (`#fc8f8a`).
2. **Trang Việc & Sắm**: Đồng bộ giao diện item, tag ưu tiên hàng ngang, vuốt để xóa có xác nhận, không có long press chọn nhiều/di chuyển chu kỳ.
3. **Trang Cài đặt — Lịch sử ngân sách**: Dùng `Consumer` bên trong `showDialog` để đảm bảo thao tác chuyển chu kỳ phản hồi chính xác ngay trong 1 lần nhấn.
4. **Trang Thêm chi tiêu sự kiện**: Ẩn hoàn toàn trường "Chi tiêu của ai?" khi sự kiện chỉ có 1 thành viên duy nhất.

---

## User Review Required

> [!IMPORTANT]
> - **Các khoản tiền khác**: Hiển thị thành 2 nhóm `TIỀN VÀO` và `TIỀN RA` với card trắng, hiển thị dấu `+` / `-` màu xanh/đỏ, hỗ trợ tap để sửa và vuốt trái để xóa có hộp thoại xác nhận.
> - **Lịch sử ngân sách**: Khắc phục lỗi 2 lần nhấn bằng cách bọc nội dung dialog bằng `Consumer`.
> - **Sự kiện 1 thành viên**: Ẩn hoàn toàn trường chọn người chi tiêu khi số lượng thành viên `<= 1`.

---

## Proposed Changes

### 1. Trang Note (`note_page.dart`)
- **Nút Hủy**: Đổi màu thành `#654032`.
- **Thông báo hoàn thành**: Hiển thị SnackBar "Đã đánh dấu hoàn thành" sau khi tích checkbox thành công.
- **Các khoản tiền khác**:
  - Giao diện 2 nhóm **TIỀN VÀO** và **TIỀN RA** với danh mục cố định:
    - Tiền vào: Lương, Phụ cấp
    - Tiền ra: Tiết kiệm, Phát sinh
  - Mỗi item là một card trắng bo góc, hiển thị tiêu đề, phụ đề, thời gian và số tiền (`+... đ` màu xanh, `-... đ` màu đỏ).
  - Hỗ trợ tap để mở form chỉnh sửa (`_showEditOtherMoneyDialog`) và **vuốt sang trái** (`Dismissible`) để xóa với hộp thoại xác nhận (`#fc8f8a`).

### 2. Trang Việc & Sắm (`event_todos_tab.dart`)
- Đồng bộ tag ưu tiên (hàng ngang), hiển thị thời gian, checkbox hoàn thành có SnackBar thông báo.
- Hỗ trợ **vuốt sang trái** (`Dismissible`) để xóa item với hộp thoại xác nhận (`#fc8f8a`). Không hỗ trợ long press / di chuyển chu kỳ.

### 3. Trang Cài đặt (`settings_page.dart`)
- Trong `_showBudgetHistoryDialog`, bọc nội dung dialog bằng `Consumer` để riverpod providers reactive ngay từ lần nhấn đầu tiên (khắc phục lỗi 2 lần nhấn).

### 4. Trang Thêm chi tiêu sự kiện (`add_edit_event_expense_page.dart`)
- Nếu `participants.length <= 1`, ẩn hoàn toàn khối chọn "Chi tiêu của ai?" (không hiển thị dropdown chọn người chi trả), tự động gán cho thành viên duy nhất.

---

## Verification Plan

### Automated Tests
- Chạy `flutter analyze`
- Chạy `flutter test`

### Manual Verification
- Kiểm tra Note: vuốt xóa khoản tiền khác (có hộp thoại xác nhận màu `#fc8f8a`), chỉnh sửa khoản tiền, kiểm tra thông báo khi tích hoàn thành, nút Hủy màu `#654032`.
- Kiểm tra Việc & Sắm: vuốt xóa item với xác nhận.
- Kiểm tra Lịch sử ngân sách: nhấn 1 lần chuyển chu kỳ thành công.
- Kiểm tra sự kiện 1 thành viên: không thấy trường "Chi tiêu của ai?".
