# Requirements: H566 — Sửa lỗi nối nét thấp

**Defined:** 2026-10-31
**Core Value:** Nét kết quả bám đúng đường nguồn liên thông, không nối tắt qua khoảng hở không hợp lệ và không làm mất dữ liệu bản vẽ.

## v1 Requirements

### Nối nét thấp

- [ ] **LOW-01**: Người dùng nối được đường theo chuỗi nguồn của mặt đường, bao gồm đoạn đi lên trong tình huống đã báo, thay vì bị bỏ qua nhánh đúng để nối sang phía bên kia.
- [ ] **LOW-02**: Nét kết quả không chứa đoạn nối tắt giữa các phần nguồn không liên thông; việc nhận giao/tiếp xúc phải dựa trên hình học nguồn và dung sai có cơ sở, không tăng dung sai tùy ý để che lỗi.

### An toàn bản vẽ

- [ ] **SAFE-01**: Người dùng giữ nguyên các entity nguồn sau khi chạy nối nét thấp, kể cả khi không tìm được đường tiếp tục hợp lệ.
- [ ] **SAFE-02**: Layer hiện hành của người dùng không thay đổi sau thao tác hoặc khi xử lý lỗi.
- [ ] **SAFE-03**: Người dùng hoàn tác toàn bộ nét mới của một lần chạy bằng một lệnh `U`, không tác động sang nhóm Undo không thuộc lần chạy đó.

### Kiểm chứng

- [ ] **TEST-01**: Người bảo trì có thể chạy một kiểm tra hồi quy tối thiểu có ca đường đi lên và ca nguồn rời nhau; ghi rõ phần nào đã chạy tự động và phần nào còn cần xác nhận trên bản vẽ AutoCAD thực tế.

## v2 Requirements

Chưa xác định yêu cầu cho đợt sau; không đưa thêm tính năng suy đoán vào roadmap hiện tại.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Viết lại ứng dụng hoặc đổi kiến trúc/ngôn ngữ | Không cần để xử lý lỗi nối nét thấp |
| Thêm chức năng K98, DAP hoặc CSV | Người dùng chưa yêu cầu |
| Tự bắc cầu qua nguồn rời hoặc tăng dung sai mù quáng | Làm sai hình học, không phải sửa nguyên nhân |
| Tự mở/lưu DWG hoặc sửa/xóa nguồn | Phải giữ hợp đồng an toàn của công cụ |
| Dựng framework kiểm thử lớn hoặc thêm dependency không cần thiết | Ưu tiên cơ chế hiện có và kiểm tra hồi quy nhỏ |

## Traceability

Bảng được điền khi tạo roadmap; quick task vẫn được theo dõi riêng trong `.planning/quick/`.

| Requirement | Phase | Status |
|-------------|-------|--------|
| LOW-01 | Chưa phân giai đoạn | Pending |
| LOW-02 | Chưa phân giai đoạn | Pending |
| SAFE-01 | Chưa phân giai đoạn | Pending |
| SAFE-02 | Chưa phân giai đoạn | Pending |
| SAFE-03 | Chưa phân giai đoạn | Pending |
| TEST-01 | Chưa phân giai đoạn | Pending |

**Coverage:**
- v1 requirements: 6 total
- Mapped to phases: 0 — chờ tạo roadmap
- Unmapped: 6 — chờ tạo roadmap

---
*Requirements defined: 2026-10-31*
*Last updated: 2026-10-31 after user confirmation of all six low-line bug-fix requirements*
