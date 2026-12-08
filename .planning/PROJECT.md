# H566 AutoLISP KCS Tool

## What This Is

H566 là bộ công cụ AutoLISP/DCL chạy trong AutoCAD trên Windows, phục vụ xử lý hình học bản vẽ mặt cắt, đăng ký lý trình và xuất dữ liệu khối lượng. Công cụ được nạp qua `src/hoang_566.lsp` và thao tác qua lệnh công khai `H566`. Đợt công việc này chỉ tập trung sửa lỗi nối nét thấp đã được người dùng báo, không xây dựng lại ứng dụng.

## Core Value

Nét kết quả phải bám đúng đường nguồn liên thông và không tự nối tắt qua khoảng hở không hợp lệ, đồng thời bảo toàn bản vẽ nguồn và khả năng hoàn tác.

## Requirements

### Validated

Các khả năng dưới đây được ghi nhận từ codebase map, tài liệu và log người dùng; không có nghĩa chúng đã được chạy xác minh trong phiên AutoCAD của tác vụ này.

- ✓ Nạp chương trình từ một entry APPLOAD và điều khiển các thao tác qua hộp thoại `H566` — existing.
- ✓ Quét vùng bản vẽ, chọn nguồn theo layer và đọc marker đăng ký bằng XDATA — existing; có log người dùng.
- ✓ Thao tác nối nét thấp/đánh cấp tạo nét mới trên `H566_noinetthap`, báo không xóa nét cũ và gom một nhóm Undo — existing; độ đúng hình học đang có lỗi.
- ✓ Có các luồng xử lý K98, đường bao và xuất dữ liệu CSV/khối lượng — existing, theo codebase map.

### Active

- [ ] Xác định nguyên nhân gốc trong luồng nối nét thấp, bao gồm các caller, đọc đoạn nguồn, chọn nhánh, thứ tự đỉnh và tạo nét kết quả.
- [ ] Sửa trường hợp đường không đi lên theo mặt đường mà nối sang điểm phía bên kia dù không liền nhau; không tạo cầu nối vượt dung sai hợp lệ.
- [ ] Giữ nguyên nét nguồn, layer hiện hành, thao tác hoàn tác cả nhóm bằng một lệnh `U` và chính sách không tự lưu bản vẽ.
- [ ] Để lại kiểm tra hồi quy chạy được cho nhánh đi lên mặt đường và các đoạn không liên thông; phân biệt kết quả kiểm tra tự động với kiểm tra thực tế trong AutoCAD.
- [ ] Sau khi hoàn tất thiết lập GSD, tiếp tục yêu cầu `/gsd-quick --research` cho lỗi này.

### Out of Scope

- Viết lại H566, đổi ngôn ngữ, thay giao diện hoặc thay kiến trúc module — không cần để sửa lỗi hiện tại.
- Bổ sung chức năng K98, DAP, xuất CSV hoặc các thao tác khác — chưa được yêu cầu.
- Tự động lấp khoảng hở tùy ý để ép thành một đường liên tục — có thể làm sai hình học.
- Xóa/sửa nét nguồn, đổi layer hiện hành hoặc tự mở/lưu bản vẽ — trái hợp đồng thao tác hiện có.
- Thiết lập một bộ hạ tầng kiểm thử lớn hoặc thêm dependency trước khi chứng minh cần thiết — ưu tiên kiểm tra hồi quy nhỏ dùng lại cơ chế hiện có.

## Context

- Dự án đã có code và bảy tài liệu tại `.planning/codebase/`; không cần map lại để khởi tạo.
- Các điểm vào cần khảo sát theo map: `src/screens/pld.lsp`, `src/actions/danhcap.lsp`, `src/functions/lowline-run.lsp`, các helper `trim-select.lsp`, `trim-weld.lsp`, `trim-repair.lsp` và mọi caller thực tế của helper sẽ sửa. Đây là điểm bắt đầu điều tra, không phải kết luận nguyên nhân.
- Người dùng báo: nét nối đi được một đoạn rồi nối sang điểm bên kia thay vì đi lên theo mặt đường; hai điểm bị nối không liền nhau.
- Log lần lỗi: đọc 771 marker, ghép một zone, tạo một nét mới từ 25 nét thẳng; không xóa nét cũ, để lại 0 đường kín và bỏ qua 0. Thời gian được log cho `noi-net` là 0.344 giây; log không chứng minh độ đúng hình học.
- Ảnh minh họa hiện có tại `screenshots/1.png` đã được xem khi khởi tạo. Chưa có DWG tối giản hoặc danh sách tọa độ nguồn của ca lỗi; không suy ra độ chính xác hình học hoặc dung sai từ pixel ảnh.
- Repository đã được khởi tạo Git và có commit nền `48e4766`. Một số nhận xét không có Git trong codebase map phản ánh thời điểm trước khi người dùng chạy `git init`.
- README nhắc tới các script kiểm tra chưa có trong checkout; không được báo các kiểm tra đó đã chạy hoặc tự coi lệnh pytest trong cấu hình GSD là test suite của ứng dụng.
- Người dùng đã chốt việc sửa lỗi nối nét thấp làm phạm vi khởi tạo tối thiểu và yêu cầu có bước nghiên cứu trước khi sửa.

## Constraints

- **Runtime**: AutoLISP/DCL và API AutoCAD hiện có trên Windows; phiên bản AutoCAD chưa được xác nhận.
- **Compatibility**: Giữ entry APPLOAD, manifest module và lệnh công khai `H566`; không thêm một lệnh công khai thay thế để né luồng lỗi.
- **Source format**: Giữ UTF-8 với đúng một BOM và CRLF cho các file LSP/DCL được sửa.
- **Geometry**: Tôn trọng kết nối hình học và dung sai có cơ sở; không tăng dung sai mù quáng hoặc tạo cạnh bắc qua khoảng hở để che lỗi.
- **Drawing safety**: Không sửa/xóa nguồn, không tự lưu DWG, giữ layer hiện hành và sở hữu đúng nhóm Undo của lần chạy.
- **Verification**: Unit test chỉ viết và chạy bằng AutoLISP (`.lsp`) trực tiếp trên AutoCAD desktop với bản vẽ thực (được phép tạo file test `.lsp` trong thư mục `test/` để verify trên AutoCAD thật; không test bằng Python hay ngôn ngữ khác; không test trực tiếp trên GUI `H566`, GUI chỉ để người dùng thao tác); không tạo/chạy mock/stub và không đồng nhất kiểm tra tĩnh với kiểm tra bản vẽ thật.
- **Scope**: Sửa đúng nguyên nhân gốc với diff nhỏ nhất đủ đúng; không mở rộng thành đợt refactor toàn bộ công cụ.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Dùng lại codebase map hiện có | Đã hoàn tất mapping, không cần quét lặp lại | ✓ Good |
| Khởi tạo phạm vi tối thiểu chỉ cho lỗi nối nét thấp | Người dùng muốn xử lý lỗi cụ thể bằng quick task | — Pending |
| Hoàn tất điều kiện dự án trước khi chạy quick | Workflow quick đang yêu cầu `.planning/ROADMAP.md`, hiện chưa có | — Pending |
| Nghiên cứu luồng và toàn bộ caller trước khi sửa | Cần phân biệt lỗi chọn nguồn, duyệt nhánh và dựng polyline thay vì vá triệu chứng | — Pending |
| Dùng ảnh và log làm bằng chứng ban đầu, không giả lập dữ liệu DWG | Chưa có tọa độ nguồn để khẳng định tái hiện ca thực tế | — Pending |

## Evolution

Tài liệu này được cập nhật khi chuyển giai đoạn hoặc hoàn thành milestone.

**Sau mỗi giai đoạn:**
1. Chuyển yêu cầu đã kiểm chứng sang Validated; ghi rõ phương pháp kiểm chứng.
2. Đưa yêu cầu không còn phù hợp sang Out of Scope kèm lý do.
3. Ghi nhận yêu cầu mới và các quyết định có ảnh hưởng tới phạm vi.
4. Cập nhật mô tả hiện tại nếu sản phẩm thực tế thay đổi.

**Sau mỗi milestone:**
1. Rà soát toàn bộ tài liệu và Core Value.
2. Kiểm tra lại ranh giới phạm vi và các kết quả xác minh.
3. Cập nhật bối cảnh cho đợt công việc tiếp theo.

---
*Last updated: 2026-10-31 after initialization and user approval of the low-line bug-fix scope*
