# AutoLISP KCS Tool

`hoang_566.lsp` vẫn là điểm APPLOAD duy nhất, nạp **46 module** theo manifest
`*H566-MODULES*`. `hoang_566.dcl` phải nằm cạnh file entry. Các đầu vào layer
dùng lại hộp chọn layer đã có. `Bo K95` (đường bao DAP) bắt buộc cấu hình `Taluy`
để chọn cạnh xuất phát; các layer nguồn khác chỉ tham gia đồ thị duyệt.
Không còn thư mục `commands/` hay bản sao toàn bộ chương trình.

## Hợp đồng lệnh: chỉ H566

Nguồn mới chỉ định nghĩa một lệnh công khai: `c:H566`. Mọi thao tác vẫn đi qua
hộp thoại H566 và gọi triển khai riêng thật, không phải alias hay stub:

- Bảy nhánh `gui-op`: `h566-op-giuak98`, `h566-op-bienk98`,
  `h566-op-danhcap`, `h566-op-dongtk`, `h566-op-cpdg`, `h566-op-bok98`,
  `h566-op-bolopdap`.
- Hai thân hàm không được GUI gọi, BOCAT và CPDGX, vẫn được bảo toàn dưới tên
  riêng `h566-op-bocat` và `h566-op-cpdgx`.
- Không còn khai báo/gọi lệnh `c:` cũ ngoài `c:H566`; không đổi khóa nút,
  chuỗi callback, danh sách thao tác được phép hoặc thân nghiệp vụ.

**Cần một phiên AutoCAD MỚI** để kiểm tra tập lệnh công khai. Phiên đã nạp
bản cũ có thể còn các `c:` cũ trong bộ nhớ; APPLOAD lại không chứng minh chúng
đã bị gỡ. Không có bước quét/undefun hay API gỡ lệnh tích hợp. Tài liệu
[AutoCAD về gỡ lệnh](https://help.autodesk.com/cloudhelp/2022/ENU/AutoCAD-AutoLISP-Reference/files/GUID-81CEB01F-8A57-4465-A4F9-CE2E357D692B.htm)
chỉ bảo đảm phạm vi lệnh được ObjectARX công bố, không phải cách gỡ mọi `defun c:`.

## Bản đồ module (đúng thứ tự nạp)

`inputs/` giữ đầu vào/lựa chọn; `screens/` giữ màn hình và điều phối GUI;
`actions/` giữ điểm vào thao tác riêng; `functions/` giữ các nhóm xử lý;
`utils/` giữ đọc entity dùng chung. Số dòng đo trên checkout, tính cả trivia gốc.

| Thứ tự | File | Dòng | Nội dung chính |
|---:|---|---:|---|
| 1 | `utils/entities.lsp` | 186 | Đọc entity/COM dùng chung, `vl-load-com` gốc |
| 2 | `functions/trim-select.lsp` | 397 | Chọn và gom nét để nối |
| 3 | `functions/trim-weld.lsp` | 391 | Nối nét, kiểm tra/demo weld |
| 4 | `functions/trim-repair.lsp` | 407 | Sửa nối, layer và các demo liên quan |
| 5 | `functions/lowline-run.lsp` | 232 | Luồng nối nét thấp |
| 6 | `actions/danhcap.lsp` | 219 | Thao tác Đánh cấp riêng |
| 7 | `functions/k98-side.lsp` | 153 | Phụ trợ biên K98 |
| 8 | `actions/bienk98.lsp` | 248 | Thao tác Biên K98 riêng |
| 9 | `functions/bocat-pack.lsp` | 269 | Gom hộp/cụm bo cắt |
| 10 | `functions/bocat-records.lsp` | 211 | Bản ghi bo cắt |
| 11 | `actions/bocat.lsp` | 177 | Thân thao tác BOCAT được giữ riêng |
| 12 | `functions/kg-chain.lsp` | 316 | Chuỗi nét/hình học KG và demo |
| 13 | `functions/registration-record.lsp` | 105 | Bản ghi đăng ký |
| 14 | `functions/registration-box.lsp` | 377 | Hộp và chỉ mục đăng ký |
| 15 | `functions/registration-one.lsp` | 149 | Giữ nguyên `cp-reg-one` |
| 16 | `actions/giuak98.lsp` | 257 | Thao tác đăng ký lý trình riêng |
| 17 | `inputs/keys.lsp` | 120 | Khóa/cấu hình đầu vào |
| 18 | `inputs/layers.lsp` | 162 | Chọn/map layer |
| 19 | `inputs/region.lsp` | 91 | Chụp vùng làm việc |
| 20 | `screens/main.lsp` | 194 | Vòng `c:H566`, yêu cầu và định tuyến thao tác GUI |
| 21 | `screens/station.lsp` | 189 | Màn hình lý trình |
| 22 | `screens/pld.lsp` | 74 | Màn hình vẽ hình, ba đầu vào layer |
| 23 | `screens/kl.lsp` | 156 | Màn hình khối lượng |
| 24 | `screens/layers.lsp` | 137 | Màn hình layer |
| 25 | `screens/conflict.lsp` | 110 | Hộp thoại xung đột |
| 26 | `screens/snapshot.lsp` | 249 | Snapshot GUI |
| 27 | `functions/quantity-parse.lsp` | 247 | Đọc dữ liệu tính KL |
| 28 | `functions/quantity-shapes.lsp` | 182 | Hình dạng dùng tính KL |
| 29 | `functions/quantity-rows.lsp` | 385 | Lập dòng KL |
| 30 | `functions/quantity-report.lsp` | 259 | Báo cáo khối lượng |
| 31 | `functions/geometry-core.lsp` | 363 | Hình học cơ sở |
| 32 | `functions/geometry-boundary.lsp` | 381 | Hình học biên/seed |
| 33 | `functions/geometry-zoom.lsp` | 270 | Phạm vi nhìn/zoom |
| 34 | `functions/station-roles.lsp` | 251 | Vai trò mặt cắt/lý trình |
| 35 | `functions/k98-class.lsp` | 167 | Phân loại K98 |
| 36 | `functions/station-resolve.lsp` | 360 | Ghép lý trình và dóng TK |
| 37 | `functions/k98-layers.lsp` | 392 | Layer và nguồn K98 |
| 38 | `actions/dongtk.lsp` | 115 | Thao tác vẽ dóng TK riêng |
| 39 | `functions/dap-jobs.lsp` | 118 | Helper DAP dùng chung: sở hữu, tia, pocket, đọc đỉnh |
| 40 | `functions/dap-audit.lsp` | 5 | Module tương thích rỗng giữ đường dẫn manifest cũ |
| 41 | `functions/boundary-records.lsp` | 271 | Bản ghi biên, CPDG/K98 và helper seed/pocket |
| 42 | `functions/dap-topology.lsp` | 122 | Duyệt greedy CCW từ tia ngược, neo layer đầu và đóng điểm mút có nhãn |
| 43 | `functions/dap-trace.lsp` | 273 | Noding nguồn, job/neo, tạo/readback DAP và chẩn đoán cạnh bổ sung |
| 44 | `actions/boundary.lsp` | 492 | `cp-bo-run`, UNDO và ba wrapper CPDG/K98/DAP |
| 45 | `functions/csv-parse.lsp` | 392 | Đọc/chuẩn hóa CSV |
| 46 | `functions/csv-export.lsp` | 412 | Xuất CSV, CPDGX riêng, `gui-snap-once` cuối |

Mốc 200–400 dòng là mục tiêu mềm, không cắt nhỏ hàm stateful để vừa mốc.
Có đúng ba ngoại lệ đo được: `trim-repair.lsp` **407** dòng giữ nhóm
weld/layer/demo và trivia; `actions/boundary.lsp` **492** dòng giữ nguyên
`cp-bo-run` cùng helper/wrapper/trivia; `csv-export.lsp` **412** dòng giữ
exporter, thao tác riêng và snapshot cuối. Các module khác nằm trong
**5–400** dòng. Kiểm tra layout từ chối vượt 400 ở file ngoài ba ngoại lệ này.

Bộ kiểm tra bố cục lịch sử (không có trong checkout này) từng khóa manifest
**46 module**, startup dependencies, preflight loader, encoding và giới hạn
thước. Cây hiện có **528 defun** và **14 startup form**.

## DAP trực tiếp: Bo K95

`Bo K95` giữ danh sách layer nguồn đầy đủ. Bắt buộc chọn đầu vào `Taluy` đã có:
không được rỗng, mọi layer Taluy phải tồn tại và thuộc danh sách `Bo K95`; sai
cấu hình thì từ chối trước khi mở nhóm Undo hoặc tạo layer/kết quả. Chỉ các layer
Taluy được cấu hình chính xác làm cạnh neo **riêng cho từng mặt cắt đã đăng ký**;
không đoán theo tên, lưu ENAME hay tự thêm layer vào nguồn. Mặt phẳng lấy từ nét
Taluy thực trong trạm. `dap-trace.lsp` chỉ đọc đường thẳng đồng phẳng; noding
giao điểm/T-contact và overlap thật, giữ nguyên bản sửa
roundoff và tọa độ nguồn. `dap-topology.lsp` đi trực tiếp: từ tia ngược 180° với
hướng đang đi, quét CCW lấy tia nguồn đầu tiên (trừ cạnh vừa đi ngược lại), dừng
ngay khi về đỉnh đầu. Không peel/backtrack, gom mặt/union hoặc triệt divider để
đổi nhánh. Nét rời bên trong không tự phủ quyết đường đi bằng suy diễn lỗ/miền.

Mỗi thành phần Taluy thử cạnh canonical nhỏ nhất theo X rồi Y trước, xét hai
hướng xuất phát rồi thử cạnh nguồn kế tiếp theo cùng thứ tự trên đồ thị đầy đủ,
không bỏ cạnh khỏi đồ thị duyệt. Chỉ giữ một vòng clockwise khép bằng nguồn đầu
tiên mỗi thành phần, không đảo đỉnh sau khi đi. Trong cùng neo, hướng canonical
nhỏ → lớn thử trước; không chọn theo diện tích. Không phân loại đào/đắp hay ép
đổi nhánh; Taluy là đầu vào bắt buộc để chọn điểm xuất phát, không phải suy đoán role.
Các neo thử lại chỉ nhận vòng khép bằng nguồn, không thêm đoạn đóng để cắt tắt
đoạn dẫn. Đóng điểm mút ở neo canonical ban đầu chỉ là phương án cuối: vòng khép
bằng nguồn trong cùng thành phần được chọn trước; chỉ khi không còn vòng nguồn
nào mới dùng ứng viên canonical đó.

Giữ cả hai phía/các thành phần Taluy hợp lệ. Layer Taluy đầu giữ quy tắc đóng
điểm mút hiện có; các layer Taluy sau chỉ bổ sung vòng **khép hoàn toàn bằng
nguồn**, loại vòng trùng hình học và không thêm đoạn cuối–đầu. Không lấy vòng
độc lập được neo từ layer Bo K95 khác. Đồ thị vẫn giữ toàn bộ layer nguồn và
quy tắc chọn hướng không đổi, không gom mặt hoặc nối qua khoảng hở.

**Chỉ DAP live** được phép thêm đúng **một đoạn thẳng cuối–đầu khi tới điểm mút
thật (bậc 1)**. Không hàn/snap khe trung gian, kéo dài hay sửa nguồn; không đóng
khi chu trình không về đầu, lặp cạnh, vượt giới hạn hoặc nguồn không hỗ trợ. Từ
chối tự cắt/tự chạm và diện tích 0. Đoạn bổ sung KHÔNG có provenance nguồn:
`job[4]` chỉ giữ atom thật; `job[6]` tùy chọn ghi `endpoint-final-to-first`, hai
đầu mút và chiều dài. Sau readback hợp lệ mới in chẩn đoán “không phải nét nguồn”;
vòng đã khép bằng nguồn không có đoạn/metadata bổ sung. Metadata chỉ tạm, muốn
đối chiếu cần giữ log. Không có knob dung sai nối khe.

Kết quả mới trên `H566_K95` ACI 3 vẫn phải kín, đơn, clockwise và qua readback
layer/màu/mặt phẳng/space/đỉnh; chỉ dọn nét mới chứng minh được thuộc lượt chạy.
Giữ nguyên nguồn/kết quả cũ và suppress rerun. CPDG/K98 cùng helper lịch sử không
nhận ngoại lệ đóng điểm mút này. Chi tiết và checkpoint native thủ công nằm trong
`../docs/autolisp.md`; offline PASS không phải native acceptance.

## Ngữ nghĩa khi nạp

- AutoLISP phân giải lời gọi tại thời điểm gọi. Vì thế phải có đủ định nghĩa
  trước mỗi startup invocation, kể cả phụ thuộc bắc cầu/đích gọi được quote;
  không chỉ giữ thứ tự tương đối của 14 form mức 0. Kiểm tra layout có ca âm
  chuyển helper xuống sau demo và kiểm tra đích quote gọi bắc cầu.
- Chuỗi startup gốc: `vl-load-com` → `tb-weld-demo` → `tb-lay-list-demo` →
  `tb-low-demo` → `kg-low-end-demo` → `kg-keep-demo` → `gui-stat-demo` →
  `cp-inside-demo` → `(setq *cp-in-err* nil)` → `cp-gui-demo` → `cp-fix-demo` →
  `cpg-bind-demo` → `cpg-disk-demo` → `gui-snap-once`. Biến toàn cục và guard
  snapshot giữ hành vi cũ.
- Loader kiểm tra **toàn bộ** đường dẫn module trước khi gọi `load` cho bất kỳ
  file nào. Thiếu một module thì không file nào được nạp.
- `load` trả `nil` không phải lỗi. Lỗi nạp thật sẽ dừng các module sau và đặt
  `*H566-LOAD-OK*` về `nil`; các defun/side effect của module đã nạp trước đó
  có thể còn trong phiên. Không có rollback giao dịch và không tự xóa lệnh cũ.
- Nạp lại sẽ tính lại thư mục, kiểm tra lại và nạp lại các module. Defun được
  định nghĩa lại (idempotent). Guard `*H566-GUI-LOADED*` của `gui-snap-once`
  không bị loader đặt lại.

## Triển khai và APPLOAD

1. Sao chép **toàn bộ nội dung bên trong** `autolisp/` vào `C:/h566/`, gồm
   file entry, DCL và cả các thư mục con chứa 46 module. Không copy nguyên
   thư mục `autolisp` thành `C:/h566/autolisp/`; không gom các file module
   ra ngoài thư mục con. Cấu trúc sau khi copy:

   ```text
   C:/h566/
   ├── hoang_566.lsp
   ├── hoang_566.dcl
   ├── utils/
   ├── inputs/
   ├── screens/
   ├── actions/
   └── functions/
   ```

2. Mở **phiên AutoCAD mới** để loại ảnh hưởng lệnh cũ trong bộ nhớ; APPLOAD
   đúng file `C:/h566/hoang_566.lsp`, rồi gõ `H566` để mở GUI. Không đổi tên
   entry và không cần APPLOAD từng module.
3. Có thể dùng thư mục khác thay `C:/h566/`, miễn giữ nguyên cấu trúc trên.
   Với AutoCAD đời cũ, nên dùng đường dẫn ASCII như `C:/h566/`; đường dẫn Unicode
   còn phụ thuộc khả năng đọc đường dẫn của host. Mỗi LSP vẫn có đúng một BOM UTF-8
   và newline CRLF.

### Tương thích AutoCAD đời cũ

- Các literal tiếng Việt trong LSP dùng Unicode escape `\U+XXXX`, không còn phụ
  thuộc việc AutoLISP có đọc source UTF-8 hay không. Giá trị trong môi trường
  Unicode được giữ nguyên; môi trường legacy nhận dạng escape native, không phải
  chuỗi UTF-8 bị đọc sai thành `Chá»n...`. Không đổi Windows locale hoặc font.
- Giữ DCL UTF-8 nguyên bản: Autodesk hỗ trợ UTF-8 DCL từ AutoCAD 2013. Không đổi
  nhãn DCL sang không dấu hoặc thêm một bộ giao diện riêng.
- Tên layer, linetype, TEXT/MTEXT và metadata H566REG được đọc bằng DXF native;
  MTEXT dài ghép đủ các nhóm 3 và nhóm 1. Các API COM hình học, màu và Undo vẫn
  được giữ, không phải mọi COM đều có lỗi Unicode.
- Mốc lỗi thực tế là AutoCAD 2020 trên Windows bản đầy đủ. Kiểm tra tự động tại
  đây dùng AutoCAD 2025 Core Console với `LISPSYS=0` và `1`, **không chứng minh**
  đã chạy GUI/hình học trên mọi bản 2013–2020. Không tuyên bố hỗ trợ bản trước
  2013 hoặc AutoCAD LT đời cũ. Không cần đặt `LISPSYS` trên AutoCAD 2020.
- Sau cập nhật, sao chép đủ bộ nguồn, mở phiên AutoCAD mới và APPLOAD entry như
  cũ. Chọn lại mẫu nếu cài đặt cũ lưu tên layer thành `?`; bản sửa không đoán
  ngược ký tự đã mất. Nghiệm thu đăng ký, thao tác hình học và một lần Undo trên
  **bản sao DWG** trước khi dùng cho bản vẽ chính.

Tham chiếu: [Unicode DCL từ AutoCAD 2013](https://blog.autodesk.io/using-unicode-characters-in-dcl-files/),
[LISPSYS và môi trường legacy](https://help.autodesk.com/cloudhelp/2024/ENU/AutoCAD-Core/files/GUID-1853092D-6E6D-4A06-8956-AD2C3DF203A3.htm).

### Xác định thư mục nguồn

Loader thu thập các vị trí `hoang_566.lsp` hiện có từ đường tìm kiếm hỗ trợ và
lịch sử APPLOAD của profile/sản phẩm hiện tại, chuẩn hóa và khử trùng lặp theo
kiểu Windows. Một thư mục được phát hiện thì dùng thư mục đó; nhiều thư mục khác
nhau được phát hiện cùng lúc sẽ bị **từ chối**, không tự chọn bản cũ.

Nếu cả hai nguồn không tìm thấy thư mục, loader thử cài đặt chuẩn `C:/h566/`.
Khi dùng thư mục khác mà support/history không nhận diện được đường dẫn, hãy đặt
`*H566-LOAD-ROOT*` trước khi APPLOAD; nếu không, loader có thể dùng `C:/h566/`.
Nếu cài đặt chuẩn cũng không tồn tại, đặt biến toàn cục trên dòng lệnh AutoCAD
theo đúng thư mục đã copy:

```lisp
(setq *H566-LOAD-ROOT* "C:/h566")
```

rồi APPLOAD lại `C:/h566/hoang_566.lsp` nếu dùng cài đặt chuẩn. Nếu dùng thư mục
khác, thay cả đường dẫn APPLOAD và giá trị biến tương ứng. Đây là biến người
dùng tự đặt trong phiên; loader không ghi lại vào registry hay cấu hình host.
Việc AutoCAD ghi lịch sử APPLOAD ngay khi nạp là giả định native, chưa được
chứng minh offline.

## Bảo mật khi nạp

`load` các module nằm ngoài `TRUSTEDPATHS` có thể bị AutoCAD hỏi/chặn. Đây là
quyết định chính sách của người dùng trên máy thật. Loader **không** đổi
`SECURELOAD`, `TRUSTEDPATHS` hay bất kỳ đường tìm kiếm nào. Nếu cần, hãy tự
thêm thư mục cài đặt (`C:/h566/` trong ví dụ) và các thư mục con chứa module
vào vị trí tin cậy bằng giao diện AutoCAD; không tắt bảo vệ để chạy cho nhanh.

## Kiểm tra offline

Kiểm tra còn chạy được trong checkout này dùng Python 3 chuẩn thư viện và chỉ
đọc mã nguồn; đây là kiểm tra hợp đồng tĩnh, **không** chạy AutoLISP/AutoCAD:

```bash
python -I -X utf8 scripts/check_drawing_inputs.py
python -I -X utf8 scripts/check_drawing_inputs.py --inputs-only
python -I -X utf8 scripts/check_drawing_inputs.py --live-only
```

`PASS` chỉ xác nhận phần nguồn tĩnh; không thay thế nghiệm thu bản vẽ. Các lệnh
`uv run ... scripts/check_*.py` bên dưới thuộc bộ kiểm tra lịch sử không có
trong checkout này và không được chạy lại cho quick 261101-lf2.

Hồi quy tương thích legacy (Python chuẩn thư viện; mặc định chỉ kiểm tra nguồn):

```bash
python -I scripts/check_layer_lookup_legacy.py
python -I scripts/check_legacy_native_reads.py
python -I scripts/check_legacy_source.py
```

Thêm `--native "C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe"` để chạy
fixture thật trong các Core Console profile riêng, khởi động lại giữa hai chế
độ `LISPSYS=1/0`. Kiểm tra source nạp entry/46 module và đánh giá callback thật,
nhưng không mở được DCL trong Core Console. Kiểm tra reader giữ rõ ranh giới
COM được stub; không coi đó là thử ActiveX trên AutoCAD 2020 thật. Chỉ bản vẽ
fixture tạm được dùng, không kết nối DWG đang mở của người dùng.

Kiểm tra native chọn neo Bo K95 (AutoCAD đang mở và rảnh; chỉ tính toán, không
sửa/lưu bản vẽ):

```powershell
powershell.exe -NoProfile -NonInteractive -File scripts/check_k95_anchor.ps1
```

Ca này chạy AutoLISP thật, kiểm tra đoạn dẫn trước vòng, giữ nguyên vòng bên phải,
đảo thứ tự nguồn và các ca từ chối. `PASS` không thay thế nghiệm thu H5 bằng GUI,
chạy lại không trùng và hoàn tác một `U` trên bản sao bản vẽ.

Kiểm tra bố cục, manifest, loader (với host được stub) và các trường hợp lỗi:

```bash
uv run --no-sync python -X utf8 scripts/check_cpdg_boundary.py --layout-only
```

Đối chiếu tùy chọn với reference chứa loader và manifest 12 module cũ;
reader đọc đúng manifest của reference, không coi loader là monolith:

```bash
uv run --no-sync python -X utf8 scripts/check_cpdg_boundary.py --layout-only \
  --compare-ref 264c89360891c51dc09dbaf0b674cafd71366b9e
uv run --no-sync python -X utf8 scripts/check_kl_export.py --gui-routing-only
```

Proof so từng định nghĩa/raw trivia với allowlist đúng 9+7 vị trí token, giữ
đủ startup và helper loader; có ca âm sửa thân/chuỗi/comment/spacing, thêm
lệnh, trùng/mất định nghĩa, đổi EOF hoặc đảo startup. GUI-focused chạy callback,
`gui-request`, `gui-op` thật và vòng H566, chỉ stub điểm cuối/ranh giới host;
kiểm tra đủ bảy route, hủy góc/vùng rỗng/khóa lạ và lỗi điểm cuối được truyền ra.
Không bỏ assertion, đổi expected hay dùng fallback tên hàm rộng để vượt kiểm tra.

Lưu ý newline: bản trong Git là LF, bản checkout trên Windows là CRLF. Ngoài
16 token được phép, so sánh chỉ chấp nhận đúng chuyển đổi LF → CRLF; không
chuẩn hóa thêm chuỗi/comment/spacing. Reference chỉ dùng theo yêu cầu, không
đóng băng mọi bổ sung sau này vào mốc 483.

`git diff --check` trên working tree ban đầu đạt (exit 0), nhưng đối chiếu với
reference có **exit 2**: “new blank line at EOF” ở `actions/bocat.lsp:177`,
`actions/giuak98.lsp:257`, `functions/dap-audit.lsp:86`, `screens/kl.lsp:156`,
`screens/main.lsp:195`. Đây là trivia gốc nay nằm cuối module mới; proof raw-span
kiểm tra bảo toàn, không xóa chúng để làm sạch cảnh báo.

Năm bộ hồi quy (chạy riêng từng lệnh, không nối chuỗi):

```bash
uv run --no-sync python -X utf8 scripts/check_cpdg_boundary.py
uv run --no-sync python -X utf8 scripts/check_kl_export.py
uv run --no-sync python -X utf8 scripts/check_low_line.py
uv run --no-sync python -X utf8 scripts/check_h566_activex.py
uv run --no-sync python -X utf8 scripts/check_h566_registration_perf.py
```

`case_gui_routing()` tự kiểm tra cấu trúc điểm vào bằng `ast` stdlib trước
khi tạo host: `main()` giữ workload lịch sử, CLI thường chạy suite rồi GUI,
`--gui-routing-only` chạy GUI riêng. Ba mutation âm (đưa GUI vào `main`, bỏ GUI
ở CLI thường, bỏ GUI ở focused CLI) đều bị từ chối. Có thể chạy kiểm tra cấu
trúc độc lập, không chạy host hay đổi collector:

```bash
uv run --no-sync python -X utf8 -c '
import ast
from pathlib import Path
tree = ast.parse(Path("scripts/check_kl_export.py").read_text(encoding="utf-8"))
calls = lambda nodes: [n.func.id for node in nodes for n in ast.walk(node)
    if isinstance(n, ast.Call) and isinstance(n.func, ast.Name)]
main = next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "main")
cli = next(n for n in tree.body if isinstance(n, ast.If)
    and isinstance(n.test, ast.Compare) and isinstance(n.test.left, ast.Name)
    and n.test.left.id == "__name__")
route = next(n for n in ast.walk(cli) if isinstance(n, ast.If)
    and isinstance(n.test, ast.Attribute) and n.test.attr == "gui_routing_only")
assert "case_gui_routing" not in calls(main.body)
assert calls(route.body).count("case_gui_routing") == 1
assert calls(route.orelse) == ["main", "case_gui_routing"]
print("PASS: legacy measurement and full CLI GUI coverage stay separate")'
```

**Task 3 hoàn tất**, code-only commit `8f25c5a`: **2 PASS / 3 FAIL có sẵn**.
Đã chứng minh parity với baseline cho đủ **1139 host**: cùng thứ tự, toàn bộ
CSV và notes giống từng byte, không chuẩn hóa. Đây không phải năm bộ đều
xanh; ba lỗi cũ được giữ nguyên, còn nghiệm thu native vẫn chờ người dùng.

| Lệnh | Exit | Chẩn đoán thực tế |
|---|---:|---|
| `check_kl_export.py` | 0 | PASS, gồm `case_dap_source_extent`, cả hai thứ tự đối tượng và GUI routing |
| `check_low_line.py` | 0 | PASS; real low-line/Đánh cấp, permutation và zone regressions |
| `check_cpdg_boundary.py` | 1 | PASS annotation/source check trước khi FAIL: “the run label must be a local” — giữ đúng lỗi baseline |
| `check_h566_activex.py` | 1 | `AssertionError: native entity reader remains` tại dòng 20 — giữ đúng lỗi baseline |
| `check_h566_registration_perf.py` | 1 | Export-work checks PASS; `fixed_export_checks` dòng 711 FAIL với `(1139, '4c01f4ece3005911c7c37523e092cc23be48aea6aee0968494699c85b57258e8')` — chính xác baseline, vẫn FAIL do oracle cũ 812/33be… |

Oracle registration cũ vẫn là `(812,
33be0418fdcc7ef5d239461b6084fd8372a3ca76fa8920e9ce9a30a0d6c7ad36)`.
Baseline trước Task 1 được tái lập độc lập từ Git `264c893` để khoanh vùng
sai khác, không đặt baseline mới. Kết quả cuối **raw** là `(1139,
4c01f4ece3005911c7c37523e092cc23be48aea6aee0968494699c85b57258e8)`;
**canonical = raw (identity, không áp dụng chuẩn hóa)** và khớp baseline.
Collector, phép loại timing note có sẵn và hai giá trị kỳ vọng không thay đổi.

Lần chạy đầu là `(1140,
9c17edf79fad4de9c7c060989b11cc3c937e3a5bd86ea8966e847f3b401ffbc3)` vì
`case_gui_routing()` mới nằm đầu `kl.main()` và tạo thêm đúng một
`drawing_host`; `export_equivalence_digest()` quan sát tất cả host của
`kl.main()`. Giữ nguyên bản sửa hai dòng đã có trước lượt tiếp tục: lời gọi
GUI mới nằm ở CLI thường **sau** `main()`, không còn trong `main()`.
`--gui-routing-only` vẫn chạy GUI riêng; không lọc host hoặc trừ count.

Sau bản sửa điểm vào, so sánh đầy đủ từng host giữa baseline lấy từ Git
`264c893` (qua manifest 12 module của chính ref đó) và working tree xác định:
**1139 host, cùng thứ tự, toàn bộ CSV giống nhau; chỉ host index 854 (đếm từ 0)
khác notes**. Baseline kết thúc bằng `Chưa chọn góc thứ hai. Không kẻ.`;
bản lỗi giữ ba notes từ GUI/ghi cài đặt/Xóa tất cả thất bại trước đó.
Đây không phải khác tên symbol được phép chuẩn hóa: khi tách test GUI mới,
khối fixture GUI cũ đã bị bỏ khỏi `main()`, nên notes cuối của host dùng
chung thay đổi. Khôi phục nguyên khối fixture lịch sử và mọi assertion cũ,
chỉ đổi endpoint sang tên `h566-op-*` thật. Case GUI mới vẫn độc lập và chạy
thêm ở CLI thường, không thay thế workload lịch sử của benchmark.

Kiểm tra cấu trúc bằng `ast` stdlib và ba mutation âm đạt exit 0: `main()`
không gọi case GUI mới, focused gọi case mới đúng một lần, CLI thường gọi
`main()` rồi case mới. Sau khôi phục fixture cũ, KL thường và focused GUI
đều PASS; layout proof tiếp tục PASS, DCL giữ các widget cũ và có thêm `f_bok95`. So sánh cuối
cho tập host khác nhau **rỗng**, cùng thứ tự, CSV/notes và toàn bộ capture
`repr` giống từng byte. Không chuẩn hóa chuỗi/comment/symbol, trừ count,
đặt expected mới, bỏ assertion hay thêm fallback evaluator để vượt gate.
Commit kiểm thử chỉ chứa mã test; README/SUMMARY và cập nhật STATE được chốt riêng ở bước tài liệu cuối của GSD. Sentinel điều phối không thuộc commit tài liệu.

## Kiểm tra native (còn chờ người dùng, chưa thực hiện)

Không có bằng chứng chạy trong AutoCAD thật. Người dùng cần kiểm tra thủ công
trên **bản sao dùng một lần**, trong **phiên AutoCAD mới chưa nạp bản cũ**:

1. APPLOAD entry từ toàn bộ cây 46 module, bằng đường dẫn tuyệt đối có dấu
   cách/Unicode ngoài Support paths; dùng root override nếu cần, theo chính
   sách bảo mật hiện có. Xác nhận chỉ `H566` là lệnh công khai từ nguồn mới,
   không suy luận từ phiên còn lệnh cũ.
2. Mở H566, kiểm tra hộp thoại tiếng Việt và bảy thao tác qua GUI, hủy chọn
   góc/vùng, trạng thái snapshot; APPLOAD lại và kiểm tra guard snapshot.
3. Cấu hình thứ tự layer trong `Bo K95`, chạy trên bản sao và xác nhận mỗi
   mặt cắt được neo trên layer đầu, vòng kín đi theo các cạnh nguồn theo chiều
   kim đồng hồ; sau đó UNDO và kiểm tra nguồn/kết quả cũ không đổi. Đây là nghiệm
   thu thủ công của đường chạy live. Fixture `case_dap_source_extent` thuộc bộ
   kiểm tra lịch sử không có trong checkout và không còn là bằng chứng cho DAP
   live sau khi helper nguồn-pair bị xóa.

Chỉ người dùng xác nhận mới được kết luận native đạt; không tự duyệt host gate.
Lượt thay đổi Bo K95 này chưa triển khai và chưa chạy AutoCAD, DWG, GUI, MCP,
COM hay Excel; các kết quả Python chỉ là kiểm tra offline.
