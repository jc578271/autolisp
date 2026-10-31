---
phase: quick-261031-tf1
plan: "01"
subsystem: low-line traversal
tags: [autolisp, low-line, trim, regression, quick]
requires:
  - src/utils/entities.lsp
  - src/functions/trim-weld.lsp
provides:
  - "tb-walk: append-time equality 1e-6, giữ đỉnh nguồn ngắn"
  - "tb-low-demo: boolean tổng hợp, giữ sáu ca gốc và thêm contact/0.0501/disjoint"
affects:
  - src/actions/danhcap.lsp (caller, không đổi)
tech-stack:
  added: []
  patterns:
    - "Tách equality lúc append khỏi dung sai topology 0.05"
key-files:
  created: []
  modified:
    - src/functions/trim-repair.lsp
    - src/functions/lowline-run.lsp
key-decisions:
  - "Chỉ dùng 1e-6 cho việc bỏ đỉnh xuất trùng; giữ tol 0.05 cho tiếp xúc, CCW và chọn nhánh."
  - "Giữ nguyên terminal nodept exact guard, tb-add-node collapse, tb-best, tb-hit-p và source selection."
metrics:
  duration: "~9m (2026-10-31T15:02:42Z → 15:11:26Z)"
  completed: "2026-10-31"
  tasks: 2
  files_changed: 2
  commits: 1
status: complete
actuals:
  tasks: 2
  commits: 1
plan_head_before: 5271db0986189509a689cf45f3de4ee482897bd8
plan_head_after: 57739a5c4c7031a30724ff2c84c3795852e763cc
---

# Quick 261031-tf1: Giữ đỉnh nguồn ngắn trong nối nét thấp

Sửa đúng chỗ mất đỉnh khi xuất path: `tb-walk` dùng equality 1e-6 thay cho dung sai topology 0.05 khi append `ph`/`pt`, nên bước dọc nguồn 0.05 không còn bị thay bằng đoạn chéo sang cuối road; thuật toán chọn nhánh, CCW, terminal nodept và toàn bộ action giữ nguyên.

## Thực hiện

### Task 1 — production + hồi quy (một thay đổi nguyên tử)

- `src/functions/trim-repair.lsp`: hai guard append trong `tb-walk` đổi `tol` → `1e-6`, thêm 2 dòng comment phân biệt equality xuất đỉnh với dung sai topology. Không đổi chữ ký, `tb-hit-p`, `tb-best`, incoming-edge handling, cycle guard, terminal `nodept`, `tb-add-node`, `fuzz=0.05`.
- `src/functions/lowline-run.lsp`: `tb-low-demo` thêm local `ok` khởi tạo `T`, mỗi nhánh thất bại đặt `nil` bằng `progn` và in nguyên diagnostic cũ, trả `ok` ở cuối. Giữ nguyên sáu predicate/diagnostic gốc (fork, tee, join, step, back, lone — back vẫn 5 điểm có `(1.0 -1.0 0.0)`). Thêm ba ca:
  - captured contact: vertical 5 điểm + road 2 điểm đúng literal của bản vẽ; kỳ vọng đúng 1 path, 6 điểm = 4 điểm vertical đầu + 2 điểm road, top hiện diện (`tb-low-has`) và `equal` 1e-6.
  - biến thể 0.0501: đỉnh áp chót đổi thành `2443087.6999970047`; kỳ vọng cùng 6 điểm/thứ tự.
  - nguồn rời: `(-10,0)-(0,0)` và `(5,0)-(15,0)`; kỳ vọng đúng 2 path, mỗi path đúng chuỗi nguồn, không bắc cầu.
- Chỉ load bốn module thuần tính toán (`entities`, `trim-weld`, `trim-repair`, `lowline-run`); không gọi H566 GUI/action, không entmake/entmod/entdel, không đổi biến hệ thống/view/layer, không mở/lưu/đóng DWG.

### Task 2 — kiểm tra byte/diff (không thêm production)

- Scope: đúng hai file nguồn, không file nguồn mới dưới `src/`.
- Byte: UTF-8, đúng một BOM, toàn bộ newline CRLF, không CR/LF lẻ, không newline cuối; dòng cuối giữ `)`.
  - `lowline-run.lsp`: 288 CRLF (base 245; tăng do hồi quy).
  - `trim-repair.lsp`: 450 CRLF (base 448; +2 dòng comment).
- Diff chỉ nằm trong `tb-low-demo` + comment mô tả của nó và hai guard append + comment trong `tb-walk`.

## Bằng chứng native (AutoCAD 2025, bản vẽ đang mở, thuần tính toán)

- RED (production base `tol`): `NATIVE-DEMO=FAIL; CAD-STATE=UNCHANGED`.
  - Probe trực tiếp fixture captured: `paths=1 n=5 top=NIL` — đúng ca mất đỉnh/nối chéo, không phải lỗi load hay sáu ca gốc.
- GREEN (sau sửa): `NATIVE-DEMO=PASS; CAD-STATE=UNCHANGED`.
  - Probe chi tiết: contact `paths=1 n=6 top=T eq=T`; 0.0501 `paths=1 n=6 top=T eq=T`; disjoint `paths=2 lefteq=T righteq=T`.
- Trước/sau mỗi lần chạy: document name, `ModelSpace.Count` (204057), `Saved=false`, `CLAYER` không đổi; `CMDACTIVE=0` sau khi chạy.

## Deviations from Plan

**1. [Rule 1 - Bug] `ok` chưa khởi tạo T**
- Phát hiện: lần GREEN đầu trả FAIL dù probe cho thấy cả ba ca mới đạt.
- Nguyên nhân: local `ok` mặc định `nil`, chưa có `(setq ok T)`.
- Sửa: thêm `(setq ok T)` ngay đầu thân `tb-low-demo` (cùng chỗ khai báo local). Commit chứa bản đã sửa.

**2. [Rule 3 - Blocking] Gate Task 2 giả định blob base dùng CRLF**
- Môi trường có `core.autocrlf` nên `git show base:path` trả LF, trong khi working tree là CRLF; phép so dòng cuối của gate gốc không thể đạt.
- Sửa: chuẩn hoá base LF→CRLF trước khi so dòng cuối; giữ nguyên mọi bất biến BOM/CRLF/EOF/scope. Không nới lỏng kiểm tra.

**3. Sự cố vận hành khi probe (đã khắc phục, không đổi bản vẽ)**
- Một probe inline thiếu một dấu ngoặc đóng làm AutoCAD chờ nhập; đã giải phóng bằng cách gửi đúng `)` vào prompt read-only sau khi xác nhận cửa sổ đích, rồi tiếp tục bằng probe file cân bằng.
- Không có lệnh vẽ/ghi/xóa entity, không đổi `ModelSpace.Count`, `Saved`, `CLAYER`; AutoCAD vẫn idle sau khôi phục.

## Known Stubs

Không có stub. Không thêm dependency, lệnh công khai, module hay guard suy đoán.

## Giới hạn / chưa nghiệm thu

- **Chưa chạy UAT trực quan toàn bộ 25 nguồn của bản vẽ gốc.** Kết quả native chỉ là kiểm tra thuần tính toán trên fixture captured và các ca tổng hợp.
- **Chưa exercise Undo một-U** trong phiên đang mở. Mã action `h566-op-danhcap` sở hữu nhóm UNDO không bị sửa; nghiệm thu thao tác thực tế cần người dùng/orchestrator xác nhận.
- Không mở/lưu DWG; không chép snapshot hình học vào repo.
- `.planning/STATE.md` đang có thay đổi do tiến trình khác (không phải executor này); đã để nguyên, không stage/commit.

## Commits

| Hash | Nội dung |
|------|----------|
| `57739a5` | `fix(261031-tf1): preserve short source vertices in low-line output` (2 files, +55/−10) |

Execution base: `5271db0986189509a689cf45f3de4ee482897bd8` (parent của commit).

## Xác nhận độc lập của orchestrator

- Đã load lại hai module đã commit và chạy native trong AutoCAD: `((DEMO-PASS . T) (TOP-PRESERVED . T) (PATH-COUNT . 1) (VERTEX-COUNT . 6))`; `CAD-STATE=UNCHANGED`.
- Đã kiểm độc lập phạm vi hai file cùng BOM/CRLF/EOF: PASS.
- Bộ kiểm tra tạm ban đầu có lỗi regex `unterminated subpattern` trước khi gọi AutoCAD; đã sửa guard kiểm tra tạm và chạy lại thành công. Đây không phải lỗi test ứng dụng hoặc sửa đổi bổ sung trong source.

## Self-Check: PASSED

- SUMMARY, hai file nguồn và commit `57739a5` đều tồn tại; commit là ancestor của HEAD.
- Commit không có file bị xóa (`--diff-filter=D` rỗng).
- Nội dung commit chứa `1e-6` ở guard `ph`, `(setq ok T)` và diagnostic `contact failed`.
