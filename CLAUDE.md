<!-- gitnexus:start -->
# GitNexus — Code Intelligence

This project is indexed by GitNexus as **autolisp** (222 symbols, 381 relationships, 20 execution flows).

> Index stale? Run `node .gitnexus/run.cjs analyze --index-only` from the project root — it auto-selects an available runner. No `.gitnexus/run.cjs` yet? Bootstrap with `npx`, `bunx`, or `pnpm dlx` — e.g. `bunx gitnexus@latest analyze` (npm 11 npx crash; #1939).

## Always Do

- **MUST run impact before editing.** Use `impact({target: "symbolName", direction: "upstream"})` or `node .gitnexus/run.cjs impact "symbolName" --direction upstream --repo .`; report callers, processes, and risk. Never substitute grep for graph analysis.
- **MUST analyze graph changes before committing.** Use `detect_changes({scope: "all"})` (MCP) or `node .gitnexus/run.cjs detect-changes --scope all --repo .` (CLI fallback). `partial: true` or `truncated: true` is not a clean check — a zero means unseen, not unaffected; re-run it. For regression review: `detect_changes({scope: "compare", base_ref: "main"})` or `node .gitnexus/run.cjs detect-changes --scope compare --base-ref "main" --repo .`.
- MUST warn on HIGH/CRITICAL `risk` pre-edit; never use `riskSharedAxes` to waive a HIGH/CRITICAL `risk` warning. Compare File/symbol: MCP File omits axes; Graph-RAG expands File.
- **MUST treat `risk: UNKNOWN` as unresolved, not as low.** An empty caller set is not evidence the symbol is unused — it can also mean the callers are not resolvable by the index (plain-object property access, dynamic dispatch, cross-language calls). `impact` pairs `UNKNOWN` with a `riskNote` saying so. Confirm with a text search before treating the symbol as safe to change or delete; do not proceed on the strength of a zero.
- **MUST use `query({search_query: "concept"})` for concepts/flows, `context({name: "symbolName"})` for a named symbol, or `impact` for blast radius, on read-only callers, dependencies, imports, or execution flow.** Graph first; text search only for empty/`UNKNOWN`/literals.
- For security review, `explain({target: "fileOrSymbol"})` lists taint findings (source→sink flows; needs `analyze --pdg`).

## Never Do

- NEVER edit a function, class, or method before MCP/CLI impact analysis.
- NEVER ignore HIGH or CRITICAL risk warnings from impact analysis, and never read `UNKNOWN` as an all-clear — it means the walk could not answer, which is the one verdict that requires confirming by other means.
- NEVER rename symbols with find-and-replace — use `rename` which understands the call graph.
- NEVER commit before MCP/CLI graph change analysis.

## Resources

| Resource | Use for |
| --- | --- |
| `gitnexus://repo/autolisp/context` | Codebase overview, check index freshness |
| `gitnexus://repo/autolisp/clusters` | All functional areas |
| `gitnexus://repo/autolisp/processes` | All execution flows |
| `gitnexus://repo/autolisp/process/{name}` | Step-by-step execution trace |

## CLI

| Task | Read this skill file |
| --- | --- |
| Understand architecture / "How does X work?" | `.claude/skills/gitnexus-exploring/SKILL.md` |
| Blast radius / "What breaks if I change X?" | `.claude/skills/gitnexus-impact-analysis/SKILL.md` |
| Trace bugs / "Why is X failing?" | `.claude/skills/gitnexus-debugging/SKILL.md` |
| Rename / extract / split / refactor | `.claude/skills/gitnexus-refactoring/SKILL.md` |
| Tools, resources, schema reference | `.claude/skills/gitnexus-guide/SKILL.md` |
| Index, status, clean, wiki CLI commands | `.claude/skills/gitnexus-cli/SKILL.md` |

<!-- gitnexus:end -->

## Không tạo Git worktree

- Chỉ làm việc trong checkout hiện tại; giữ `use_worktrees=false` và chạy mọi tác vụ ghi tuần tự.
- Không dùng `EnterWorktree`, `Agent`/`Task` với `isolation=worktree`, `git worktree add`, `claude --worktree`/`-w`, hoặc tạo workspace/workstream bằng GSD.
- Không vượt qua chính sách bằng cơ chế khác hoặc thay worktree bằng clone khác.

## Bắt buộc kiểm thử trực tiếp trên AutoCAD

- **Mọi sửa đổi LSP hoặc hành vi của H566 phải được test bằng AutoLISP (`.lsp`) trực tiếp trên AutoCAD desktop với bản vẽ thực trước khi kết luận hoàn tất.** Nếu người dùng chỉ định DWG, lý trình hoặc cọc, phải kiểm tra đúng ca đó.
- **Unit test chỉ viết và chạy bằng AutoLISP (`.lsp`) trực tiếp trên AutoCAD — không viết hoặc chạy unit test bằng Python, PowerShell hay ngôn ngữ khác.** Được phép tạo file test `.lsp` trong thư mục `test/` để verify trực tiếp trên AutoCAD desktop (chạy trên AutoCAD thật, không mock/stub runtime).
- **Không test trực tiếp trên GUI `H566` (hộp thoại DCL).** GUI `H566` chỉ để người dùng thao tác; agent kiểm thử bằng cách nạp `src/hoang_566.lsp` và gọi trực tiếp hàm nghiệp vụ hoặc script unit test `.lsp` trên AutoCAD desktop, sau đó đọc lại đối tượng thực tạo ra trên bản vẽ (phần GUI `H566` để người dùng tự thao tác xác nhận).
- Kiểm tra kết quả thực tế phù hợp với thay đổi: hình học, diện tích, layer, màu, số lượng đối tượng và chạy lại không tạo trùng. Kiểm tra nguồn không đổi, layer hiện hành được khôi phục và nhóm Undo do lần chạy sở hữu được đóng đúng.
- **Không tạo, chạy, duy trì hoặc sửa mock/stub/fake-runtime test cho H566 trong mọi tác vụ. Không dựng hoặc sửa harness/fixture mô phỏng AutoCAD.** Bỏ hoàn toàn mock test khỏi quy trình, không coi đây là tùy chọn kể cả khi chưa kết nối được AutoCAD thật.
- Quy trình kiểm chứng: kiểm tra tĩnh nhanh (cân bằng ngoặc, BOM/CRLF, diff), sau đó chạy unit test `.lsp` trực tiếp trên AutoCAD desktop với bản vẽ thực. AutoCAD Core Console **không thay thế test trực tiếp trên AutoCAD desktop**.
- Trước khi test, xác nhận đúng bản vẽ, đúng phạm vi và AutoCAD đang idle; không sửa/xóa nguồn hoặc kết quả cũ không thuộc lần test, không đóng nhóm Undo của thao tác khác và **không tự lưu DWG**. Chỉ thay đổi bản vẽ trong phạm vi được người dùng cho phép.
- Nếu chưa kết nối được AutoCAD, thiếu bản vẽ tái hiện hoặc chưa được phép thao tác, phải báo rõ **“Chưa xác minh trực tiếp trên AutoCAD”** và nêu trở ngại; không dùng static PASS để báo đã sửa xong.
- Báo kết quả bằng bằng chứng của lần chạy thực: DWG/cọc đã test, hàm/script `.lsp` đã chạy, kết quả đọc lại và phần còn chưa kiểm tra (bao gồm phần GUI `H566` chờ người dùng thao tác nếu có sửa DCL/UI). Không suy diễn hoặc khai báo PASS khi chưa chạy.

## AutoCAD MCP Pro

- Dùng MCP server **`autocad-mcp`** (`autocad-mcp-pro` v1.8.0, chế độ live COM) thay cho server `cad-mcp` natural-language cũ; đọc skill `autocad-mcp-premium` (`.agents/skills/autocad-mcp-premium/SKILL.md` hoặc `.claude/skills/autocad-mcp-premium/SKILL.md`) trước khi thao tác hoặc kiểm chứng bản vẽ.
- Dùng discovery workflow của MCP mới: `drawing_info`, `entity_list`, `cad_batch` gọi trực tiếp; tìm công cụ khác bằng `search_tools`, xem schema bằng `describe_tool`, chạy bằng `call_tool`. Ưu tiên công cụ batch/đọc hẹp (`fields`, `compact=true`) và `dry_run=true` trước khi ghi.
- Mọi xác nhận hình học phải đo lại từ đối tượng thực trên CAD (không suy diễn từ ảnh chụp, label hay số tự nhập); không bỏ qua `active_document_changed`, `stale_revision`, `scan_incomplete`, `check_failed`.
- Giới hạn của `autocad-mcp` v1.8.0 (`LISP_POLICY=read`): `system_run_lisp` chỉ cho phép nhóm đọc (`entget`, `ssget`, `getvar`, `vla-get-*`, ...), từ chối `load`/`defun`/`c:*` và lệnh tương tác `get*`/`entsel`. Dùng `autocad-mcp` để kiểm tra trạng thái, đọc lại đối tượng/hình học và chụp vùng (`view_screenshot`); với bước nạp `src/hoang_566.lsp` hoặc chạy unit test `.lsp` ghi bản vẽ, thực hiện trực tiếp bằng LISP trên AutoCAD desktop (không mở GUI `H566`).
