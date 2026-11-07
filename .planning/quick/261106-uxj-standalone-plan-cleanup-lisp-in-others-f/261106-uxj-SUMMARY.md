---
quick_id: 261106-uxj
status: incomplete
date: 2026-11-07
committed: false
---

# Standalone BDGON — implementation and real desktop evidence

## Delivered

- `others/binhdo-gon.lsp`: independent APPLOAD entry and command `BDGON`, modes Net/Khoa/Lytrinh/Phu, ModelSpace scope, exact layer choices, protected selections, preview, default-No approval and owned Undo.
- `others/check-binhdo-gon.ps1`: source-format checker only, not an AutoCAD simulator.
- No H566/source-loader edits, commits, staging, reference edits or drawing saves.
- Latest user decisions: all ModelSpace; no centerline/outermost requirement; keep either nearby matching same-layer source. Initial approval was limited to two deletion/Undo tests. The user subsequently said **“chạy luôn cho tôi”**, explicitly authorizing the actual cleanup recorded below.

## Authorized actual cleanup — 2026-11-07

The same DWG was rechecked idle with 17,714 ModelSpace entities, CLAYER `Texttinhtoan`, UNDOCTL 53 and metre units before execution. The loaded standalone public `BDGON` command was run with the previously previewed exact layers and final Yes approvals, now authorized by the user's request.

- **Phu:** 7,006 objects erased; 10,708 remained.
- **Lytrinh:** 1,378 objects erased; 9,330 remained.
- **Net:** the attempted public command did not complete or publish a new Net result; its readback still showed the prior Lytrinh result. Execution stopped rather than claiming success or repeating a possibly unsafe erasure. **No Net deletions were applied.**
- Final actual deletion count: **8,384**. All approved deleted handles were absent. A fresh native comparison against the full pre-run `entget` snapshot found every surviving source unchanged, exactly 8,384 missing sources and 9,330 current entities. Thus no unapproved source was changed or erased.
- The original frozen dependent xref layer was unchanged; CLAYER remained `Texttinhtoan`, UNDOCTL remained 53 with no open group, and AutoCAD was idle. Neither group was undone, and no save command was sent. Each successful group owns its Undo mark.
- Screenshot capture after execution failed with Windows `CopyFromScreen: The handle is invalid`; no claim of final visual inspection is made. Native object/count/state readback above was obtained successfully.

The earlier test-only results below remain historical evidence, not the current final entity count. Net, ambiguous structures/ticks and local locked-layer positive cases remain incomplete; no full-cleanup completion claim is made.

## Subsequent authorized station/text cleanup — 2026-11-07

The user subsequently requested **“xóa bớt cọc thừa, và text thừa”**. A new live baseline on the same AutoCAD desktop DWG contained **5,316** ModelSpace entities, CLAYER `0`, UNDOCTL 53, DBMOD 0 and metre units. Intervening reductions from the earlier 9,330 baseline were not attributed to this run. A prior separately authorized literal-`???` deletion erased 1,472 MTEXT from a then-current 7,178-entity baseline, leaving 5,706; other intervening drawing changes were not performed by this session.

Native AutoLISP text decoding, not the earlier incomplete external regex, found 375 ordinary exact-hundred labels, 345 redundant `H:` exact-hundred labels, 107 non-hundred labels, one special `H: 47+334.77` label and 387 numeric elevation annotations on `DP-BD-TenCoc`. All 345 redundant `H:` labels had a surviving same-chainage ordinary label within 5 m. The special last-station label was retained. `AeccTickLine` was inspected as a local, attribute-free block containing only a single one-metre tick line; no xref/block definition was edited.

The approved exact-handle selection erased **2,697** objects, all on `DP-BD-TenCoc`, in one owned native Undo group:

| Category | Erased |
|---|---:|
| Non-hundred station labels | 107 |
| Redundant `H:` labels with surviving ordinary labels | 345 |
| Subsidiary numeric elevation text | 387 |
| Tick inserts away from every retained station label | 1,482 |
| Coincident tick inserts with a retained same-position/same-axis representative | 376 |
| **Total** | **2,697** |

The retained set contains **375 exact-hundred labels plus `H: 47+334.77`, and 376 tick inserts**. Native preflight rechecked candidate identities, actual ModelSpace membership, full source data, tick/witness associations and the original layer state. For removed orphan ticks, the smallest observed bounding-box gap to any retained label was about 12.499 m; native preflight required greater than 10 m. Coincident ticks used a 1e-6 m position check and same-axis orientation, retaining the longer representative.

Actual native erasure/readback succeeded: **2,619 entities remained**, exactly 2,697 approved entities were absent, and every surviving original entity's complete `entget` including XDATA matched the pre-run snapshot. Retained labels/ticks and all layer-table data were unchanged; CLAYER remained `0`, UNDOCTL returned to 53 and AutoCAD was idle. Independent COM readback counted **839 texts and 1,858 tick inserts erased**, with no missing text outside the station layer. The station layer now contains 376 MTEXT, 376 tick references and the original 23 WIPEOUTs. No DWG save was issued. DBMOD became 17 after a view-only zoom and the deletion.

Native desktop screenshots were successfully captured and inspected before/after at Km30: the dense 20 m station/elevation annotations disappeared and hundred-station labels and road geometry remained. Evidence for this run is local to `C:/Users/ngleh/AppData/Local/Temp/bdg-coc-clean-I4GhRW/` (`candidates.txt`, `preflight-v3.txt`, `final-native.txt`, `before-km30.png`, `after-km30.png`). These are real-desktop control/readback artifacts, not an AutoCAD mock or reusable test fixture. No `others/` or `src/` runtime source was changed for this drawing operation; no commit was made. Actual Undo of this retained final result was not exercised.

Important unpatched tool limitation: some station MTEXT have an `ACAD_REACTORS` DXF 102 group with an earlier 330 reference before the actual ModelSpace owner. The existing `bdg-owner` first-330 reader misclassifies these. Actual COM `OwnerID` matched ModelSpace for the questioned records; this run used the verified ModelSpace enumeration/snapshot for ownership rather than relaxing protection or changing the standalone source. An overlong inline read-only driver was stopped without erasing anything; the successful preflight/erase used short `load` calls to balanced BOM/CRLF temporary native control files. A command-window confirmation created during UI inspection was answered No; no foreign command was cancelled and no `UNDO END` was sent. A native REDRAW cleared the implicit read-only command group before the owned erasure; UNDOCTL was 53 when deletion began.

Net, generic local locked-layer deletion, the owner-reader limitation and the earlier outstanding cases remain incomplete. This drawing cleanup is verified, not a claim that every standalone BDGON mode or Google Maps export is complete.

## Drawing and baseline

Actual AutoCAD 2025 desktop, connected through Windows COM:

`D:/cty566/HuuNghi-ChiLang/HCL-DP-RS-PLA-Km30+087-Km32+000-DR-D-BINHDOTUYENCHINH V1.dwg`

ModelSpace count 17,714; INSUNITS 6 (metres); CLAYER `Texttinhtoan`; UNDOCTL 53 (no open group); DBMOD 29. Active document identity and idle state were rechecked. Native full-ModelSpace `entget` snapshots, not mock data, were compared before/after runs.

## Actual runs

| Case | Actual result |
|---|---|
| Public `BDGON`, Phu, All, `ranh thoat nuoc`, No | 74 proposals; all ModelSpace source data, current layer, Undo state and existing locked dependent layer unchanged. |
| Public `BDGON`, Phu, All, eight exact drainage/slope layers, No | 7,006 proposals; full source snapshot unchanged. No broad `XR_Taluy` prefix match. |
| Public `BDGON`, Lytrinh, All, `DP-BD-TenCoc`, radius 1 m, No | 1,378 proposals: 1,377 MTEXT labels and one unambiguous AeccTickLine. Full source snapshot unchanged. |
| Public `BDGON`, Khoa, `XR_KS 30-34\u007clayer_vbd` | Zero candidates; frozen dependent layer and source unchanged. This is NOT positive local-lock deletion coverage. |
| Phu, selected existing polyline `8BF7D`, layer `ranh thoat nuoc`, Yes | Exactly that handle disappeared; count 17,713; every other source matched baseline; current layer and Undo state restored. One native `U` restored the handle and full 17,714-entity baseline. |
| Lytrinh, selected existing MTEXT `76A26` (`8+040.00`), Yes | Exactly that handle disappeared; count 17,713. Retained `76A25` (`8+000.00`) was unchanged. One `U` restored `76A26` and every baseline source. |
| Invalid-mode refusal | Native error/cleanup path reported the actual reason; full source baseline, CLAYER and Undo state unchanged. |
| Net, existing pair `74760` / `74761` | Actual native closest-point/tangent full-extent checks and no-intersection readback passed both directions; subset preview proposed one deletion; No retained both. |
| Final bounded public `BDGON`, Net, All, `timmoi`, gap 1 m, No | Three deletion proposals; two resource-limited comparisons were retained; full source baseline unchanged. No Net deletion was authorized/tested. |

Eight Phu layers in the 7,006-object preview: `XR_Taluy HN-CL$0$ta luy`, `XR_Taluy HN-CL$0$Taluy`, `XR_Taluy HN-CL$0$Talus`, `Talus`, `ranh chan muoc`, `ranh thoat nuoc`, `RANH VAI DUONG`, `Ranh Thu Nuoc`. Generic/mixed structures, blocks and unsupported types were not bulk-erased.

## Important limitation and observed failure

An earlier 250,000-sample Net configuration caused an AutoCAD native access violation (`0xc0000005`, unwind skipped) during whole-layer comparison. Source was read back unchanged. The exact native fault location was not established; replacing a large native sort alone did not establish successful whole-layer completion. Do NOT describe that as a proven root-cause fix or restore the high limit silently.

The delivered version merges ordered distance samples without a giant native `vl-sort` and caps each curve at **12,000 samples**. Oversized curves are kept and counted as resource-limited, never truncated and accepted. At the default 1 m gap, sampling uses at most 0.25 m spacing and includes vertices; long routes can therefore be skipped. The final bounded whole-layer Net preview completed and preserved sources. This is conservative screening, not a mathematical proof between samples.

Khoa deletes selected eligible local-layer contents, not layer definitions. Nested/frozen dependent xref content is deliberately untouched. Unknown station formats and ambiguous tick associations remain. No missing 100 m labels are created. This tool is not a Google Maps/KML exporter.

## Static verification

Final LSP: 54,225 bytes; exactly one UTF-8 BOM; CRLF; balanced forms with strings/comments respected; no trailing whitespace. Node static checks passed. `git diff --check` passed before the final metadata write. The PowerShell checker itself was not executed after its execution was denied in the isolated agent; no execution-policy bypass was used.

GitNexus file/symbol impacts were requested before source integration/edits: target-not-found, risk UNKNOWN for the new unindexed namespace. Targeted source searches found no H566 callers. No LOW risk claim and no commit were made.

## Remaining verification

**Chưa xác minh trực tiếp trên AutoCAD** for positive deletion on a local locked layer, Net deletion/Undo, long/resource-limited Net curves, and cancellation after a partially completed erasure. No suitable existing local locked entity was available; no fixture/geometry was manufactured. Broad cleanup, all ambiguous facilities and manual protected-asset cases were not independently accepted.

After both authorized deletion tests and their Undo, the complete native source snapshot matched baseline, count was 17,714, CLAYER was `Texttinhtoan`, UNDOCTL was 53, the original locked dependent layer was unchanged, and DBMOD remained 29. No drawing save was sent.
