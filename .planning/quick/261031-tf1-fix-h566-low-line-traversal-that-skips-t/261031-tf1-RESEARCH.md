# Quick 261031-tf1 — Nối nét thấp: mất đỉnh nguồn 0.05 và đoạn chéo không có nguồn

**Ngày:** 2026-10-31 (bản sửa, có dữ liệu CAD thật) · **Phạm vi:** điều tra read-only · **Confidence:** HIGH cho cơ chế trong mã; MEDIUM cho việc tái dựng toàn bộ đường đi (thiếu 17/25 nguồn)

> Bản trước đề xuất "reachability guard" — **đã rút lại**. `docs/autolisp.md:5-6` quy định rõ quét CCW từ tia ngược và cho phép quay lại đúng cạnh ở nhánh cụt; đổi xếp nhánh là đổi hợp đồng và phá demo `back`. Ngoài ra helper đề xuất gọi `tb-out` với 3 tham số trong khi chữ ký thật là 4 (`trim-repair.lsp:235`) — sẽ lỗi khi nạp.

## Bằng chứng CAD thật (read-only)

- DWG `TN_KM35-KM40_  TKKTPD.dwg`; kết quả handle `2973CD0`, layer `H566_noinetthap`; 9 curve cắt biên kết quả (8 nguồn tiềm năng + kết quả); `modelSpaceCountBefore/After` = 204057 (không đổi), Saved before/after = false, layerBefore/After không đổi. **Không phải đúng 25 nguồn của log gốc.**
- Chuỗi đỉnh kết quả quanh lỗi (đã chuẩn hoá gốc toạ độ):
  chỉ số 23 `(0, 0.630097005)` → 24 `(0, 0.700097005)` → 25 `(2.000000005, 0.790097005)`.
  Đỉnh nối thật `(0, 0.750097005)` **bị bỏ**.
- Nguồn `2790289` (12 đỉnh, layer kết cấu nền): `(0,-0.369902995) (0,-0.069902995) (0,0.530097004) (0,0.630097005) (0,0.700097005) (0,0.750097005)` — bước dọc cuối dài **đúng 0.05**.
- Nguồn `1B1CEA5` (tự nhiên) bắt đầu tại `(0.000000005, 0.750097005)`, rồi `(2.000000005, 0.790097005)`, `(4.25005309, 0.835098067)`.
- Đoạn vẽ ra trong kết quả dài **2.00202398**; cạnh nguồn thật dài **2.00039996** và bắt đầu ở `(0.000000005,0.750097005)`. Đây là **đoạn chéo không trùng nguồn**.

## Nguyên nhân gốc (đã kiểm bằng số trên toạ độ thật)

Cùng một dung sai 0.05 bị dùng cho **hai** khái niệm khác nhau: "hai điểm tiếp xúc" (topology) và "hai đỉnh là cùng một điểm" (output).

1. **`tb-add-node` nuốt cạnh nguồn thật dài 0.05** — `(defun tb-add-node (reps p tol / i)` … `(if (numberp i) (cons reps i)` `[VERIFIED: src/functions/trim-repair.lsp:225-232]`, dùng `tb-hit-p` nghiêm ngặt `<` `[VERIFIED: src/functions/trim-repair.lsp:184-187]`.
   Đo trên toạ độ thật: `distance((0,0.700097005),(0,0.750097005)) = 0.04999999999999993 < 0.05`
   → 2 đỉnh của bước dọc 0.05 vào **cùng một node**; `tb-low-one` chỉ thêm cạnh khi `(/= ia ib)` `[VERIFIED: src/functions/lowline-run.lsp:90-98]` → **cạnh dọc 0.05 bị hủy khỏi đồ thị**. Bước 0.07 phía trên vẫn tách (đo được), đúng như kết quả còn `(0,0.630097005)`,`(0,0.700097005)`.
2. **Append đỉnh dùng lại dung sai 0.05** — `(if (not (tb-hit-p (last path) ph tol)) (setq path (append path (list ph))))` và dòng kế cho `pt` `[VERIFIED: src/functions/trim-repair.lsp:410-415]`. Đây là nơi **đỉnh nguồn thật bị chặn khỏi polyline** nếu nó nằm trong 0.05 của đỉnh trước; và vì path chỉ ghép đỉnh của cạnh, khe 0.05 đó biến thành đoạn nối giữa hai đỉnh không liền nhau. Hai phép đo cùng cặp điểm nằm **hai bên ngưỡng**: `0.04999999999999993 < 0.05` (node) nhưng `distance((0,0.700097005),(0.000000005,0.750097005)) = 0.05000000000000019 ≥ 0.05` (append) — đúng kiểu lỗi biên số thực.

**Rút lại:** câu "mọi cặp đỉnh kết quả là đoạn con nguồn" là **SAI**. Phản ví dụ chính là kết quả thật ở trên: đỉnh đại diện node + append theo dung sai có thể tạo đoạn không có trong nguồn. Đồ thị không bịa cạnh, nhưng **polyline thì có thể**.

**Không phải nguyên nhân:** xếp nhánh CCW và quay lại nhánh cụt giữ nguyên (`trim-repair.lsp:283-300, 384-396`); ca này không đi qua ngã ba, mà đi qua một bước dọc ngắn.

## Sửa tối thiểu (2 số, không đổi xếp nhánh)

Tách "bằng nhau khi xuất đỉnh" khỏi dung sai tiếp xúc 0.05: dùng epsilon nhỏ (1e-6, cùng thang với `tb-uniq-num` và `tb-line-split`) tại `src/functions/trim-repair.lsp:410-415`.

```lisp
(if (not (tb-hit-p (last path) ph 1e-6))
  (setq path (append path (list ph))))
(if (not (tb-hit-p (last path) pt 1e-6))
  (setq path (append path (list pt))))
```

- Giữ nguyên `ph`/`pt` **chính xác của cạnh nguồn**; chỉ bỏ qua đỉnh trùng thật (≤1e-6).
- Không đổi `tb-low-paths`, `tb-best`, `tb-low-p`, không đổi chữ ký, không đổi hành vi CCW/quay lại nhánh cụt.
- Caller của `tb-walk`: chỉ `lowline-run.lsp:116`; demo `tb-low-demo`. Mô hình: **6/6 demo gốc vẫn PASS** với epsilon này (fork, tee, join, step, back, lone).
- Với dữ liệu thật, đỉnh `(0,0.700097005)` → `(0.000000005,0.750097005)` → `(2.000000005,0.790097005)` được khôi phục; đoạn 0.05 vẽ ra trùng bước dọc nguồn (lệch 5e-9), không còn chéo.

**Tùy chọn, chỉ khi DWG xác nhận cần giữ cả cạnh trong đồ thị:** khi `(= ia ib)` mà đoạn là cạnh nguồn thật (dài > 1e-8), cấp node mới cho `(cadr s)` thay vì bỏ cạnh (`lowline-run.lsp:90-98`). Thay đổi này không ảnh hưởng 6 demo (mọi đoạn demo đều > 0.05) nhưng đổi topology node — chỉ làm sau khi có fixture; **không bắt buộc** để hết triệu chứng vì append đã khôi phục đỉnh.

## Đã chạy / giới hạn

- **Đã chạy (MODEL, Python `-I`, port trung thành, không phải AutoLISP):** 6/6 demo gốc PASS trước và sau fix; đo trực tiếp các giá trị 0.04999999999999993 / 0.05000000000000019; `tb_add_node` gộp cặp 0.05 nhưng tách cặp 0.07; ca 4 nguồn tổng hợp (nhánh phẳng + dốc lên) trước đây chỉ là minh hoạ — **không còn dùng làm căn cứ**.
- **Giới hạn thật:** snapshot chỉ có 8 nguồn; chạy mô hình trên 8 nguồn này cho đường đi khác kết quả thật (đi qua `268232D` tại `(2,-0.0299)`), nên **không tái dựng được trọn 25 nguồn**. Cơ chế 0.05 ở trên được xác nhận bằng số trên đúng toạ độ, không phải bằng việc tái dựng toàn path.
- **Chưa chạy:** AutoLISP/AutoCAD; chưa có bằng chứng fix chạy trong bản vẽ thật.

## Kiểm tra hồi quy đề xuất (thêm vào `tb-low-demo`, giữ 6 ca cũ)

1. **Bước dọc ngắn hợp lệ + chạm đỉnh:** nguồn A `((0,0.63) (0,0.70) (0,0.75))`, nguồn B `((0,0.75) (2,0.79) (4.25,0.835))`, tol 0.05.
   Assert: đúng 1 path; **có** đỉnh `y=0.75`; không có cặp đỉnh liên tiếp nào dài > 0.05 mà không trùng một cạnh nguồn (kiểm bằng khoảng cách điểm–đoạn ≤ 1e-6); không có đỉnh lặp.
2. **Nguồn rời, không bắc cầu:** `(-10,0)-(0,0)` và `(5,0)-(15,0)`.
   Assert: 2 path, mỗi path chỉ chứa đỉnh của chính nó; không có đoạn nối giữa hai nhóm.
3. **Tolerance biên:** thêm cặp dài đúng 0.05 và 0.0501 để khoá hành vi (0.05 phải còn đỉnh; 0.0501 phải tách) — đây chính là ca đã hỏng.
4. Giữ nguyên `back` (5 điểm, có `(1,-1)`) — hành vi quay lại nhánh cụt là hợp đồng, không sửa.

Pattern: demo chạy lúc load dưới `vl-catch-all-apply` (`lowline-run.lsp:193-195`); thêm ca trước khối gọi. Đây là self-check khi load, **không phải UAT AutoCAD**.

## Pitfalls

- `tb-hit-p` là `<` nghiêm ngặt; các giá trị quanh 0.05 rơi hai bên ngưỡng do số thực — đừng "nới" tol để che.
- Không đổi `(angle dir '(0.0 0.0))` (tia ngược) và không đổi thứ tự quét CCW.
- AutoLISP dynamic scope: khai báo mọi local sau `/`; không `let/let*`, `when/unless`, `setf`.
- Encoding `src/functions/trim-repair.lsp`: BOM `ef bb bf` + 448 dòng CRLF, dòng cuối **không** có newline — giữ nguyên.
- Không copy snapshot CAD vào repo; chỉ dùng toạ độ tối thiểu nêu trên.

## Dữ liệu còn thiếu

17/25 nguồn của lần chạy gốc (hoặc DWG tối giản quanh nút `x=0, y=0.63..0.75`) để xác nhận toàn bộ path và để quyết định có cần tùy chọn giữ cạnh trong `tb-add-node` hay không.

## Assumptions

| # | Claim | Risk if wrong |
|---|-------|---------------|
| A1 | Kết quả `2973CD0` do đúng phiên bản mã hiện tại tạo ra | Nếu khác phiên bản, vẫn còn nguyên cơ chế 0.05 nhưng path cụ thể có thể khác |
| A2 | 8 nguồn chụp đủ để giải thích nút lỗi (dù không đủ tái dựng toàn path) | Nếu thiếu nguồn tạo nhánh tại nút, cần fixture bổ sung |
| A3 | Đơn vị bản vẽ khiến 0.05 là bước thật nhỏ (bước dọc 0.05 trong nguồn) | Nếu 0.05 là dung sai sai thiết kế, phải bàn lại hợp đồng weld |
