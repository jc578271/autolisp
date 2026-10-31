# Roadmap: H566 AutoLISP KCS Tool

## Overview

Phạm vi khởi tạo chỉ gồm một lỗi đã được người dùng báo: thao tác nối nét thấp đi được một đoạn rồi nối sang điểm phía bên kia thay vì đi lên theo mặt đường. Sáu yêu cầu v1 tạo thành một giai đoạn kết quả duy nhất: sửa đúng nguyên nhân gốc trong luồng nối nét thấp, giữ an toàn bản vẽ và để lại kiểm tra hồi quy tối thiểu. Không có giai đoạn hạ tầng, refactor hay tính năng mới.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 1: Sửa lỗi nối nét thấp theo chuỗi nguồn** - Nét kết quả bám chuỗi nguồn liên thông, không nối tắt; nguồn, layer và Undo được bảo toàn; có kiểm tra hồi quy tối thiểu.

## Phase Details

### Phase 1: Sửa lỗi nối nét thấp theo chuỗi nguồn
**Goal:** Người dùng chạy nối nét thấp trên ca lỗi đã báo và nhận nét mới bám đúng chuỗi nguồn liên thông — không nối tắt qua khoảng hở — trong khi entity nguồn, layer hiện hành và nhóm Undo được giữ nguyên, kèm kiểm tra hồi quy tối thiểu.
**Mode:** mvp
**Depends on**: Nothing (first phase)
**Requirements**: LOW-01, LOW-02, SAFE-01, SAFE-02, SAFE-03, TEST-01
**Success Criteria** (what must be TRUE):
  1. Trên ca đường đi lên đã báo, nối nét thấp đi theo chuỗi nguồn của mặt đường và tạo nét kết quả bám mặt đường, không rẽ sang điểm phía bên kia.
  2. Nét kết quả không chứa đoạn nối giữa các phần nguồn không liên thông; việc nhận giao/tiếp xúc dựa trên hình học nguồn và dung sai có cơ sở, không tăng dung sai tùy ý.
  3. Sau khi chạy — kể cả khi không tìm được đường tiếp tục hợp lệ — entity nguồn còn nguyên và layer hiện hành của người dùng không thay đổi.
  4. Toàn bộ nét mới của một lần chạy được hoàn tác bằng đúng một lệnh `U`, không tác động sang nhóm Undo khác.
  5. Người bảo trì chạy được kiểm tra hồi quy tối thiểu cho ca đường đi lên và ca nguồn rời nhau, với ghi chú rõ phần đã chạy tự động và phần còn cần xác nhận trên bản vẽ AutoCAD thực tế.
**Plans**: TBD (quick task của lỗi này được theo dõi riêng tại `.planning/quick/`, không phải plan của giai đoạn)

## Current Status

- **Initialization approval**: Approved — người dùng đã duyệt roadmap ngày 2026-10-31.
- **Implementation**: Not started. Chưa có phase plan, chưa sửa source, chưa chạy kiểm tra.
- **Evidence limits**: `screenshots/1.png` và log người dùng chỉ là bằng chứng ban đầu; không phải tái hiện thành công và không phải xác minh hình học hay kết quả kiểm tra.
- **Next engineering action**: sau khi roadmap được duyệt, tiếp tục `/gsd-quick --research` để điều tra nguyên nhân gốc và sửa lỗi này.

## Progress

**Execution Order:**
Chỉ có một giai đoạn: 1.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Sửa lỗi nối nét thấp theo chuỗi nguồn | 0/TBD | Not started | - |
