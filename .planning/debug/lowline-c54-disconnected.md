---
status: resolved
trigger: "nối nét thấp bị lỗi, nó không đi hết lề đất (layer màu xanh) mà đã nhảy qua một đoạn (không nối nhau); dùng gsd fix cho tôi"
created: 2026-11-01
updated: 2026-11-01
---

## Current Focus

hypothesis: CONFIRMED natively. `tb-low-one` split the lề đất 256F607 at the
  perpendicular projection of K98 278FA49 vertex1 (v16) onto it. That synthetic point
  v15 = (439435.5012201966, 2443087.231120508) lies 0.002994614665 m from the shoulder's
  true top A = (439435.5042094354, 2443087.231299863) and 0.049910243248 m from v16.
  v15 merged into A's 0.05 node, replaced A as that node's representative, and the
  0.050000001211 m riser A->v16 collapsed/re-entered from v15. The walk emitted
  B -> v15 -> v16, skipped A, and cut the unsupported 0.04991024278 m diagonal.
test: native old/new kernel on the 22 selected source handles (no entity writes).
expecting: final kernel replaces only the synthetic vertex15 with exact A; sequence B, A, v16.
next_action: none. Scoped fix verified natively; residual right-edge junction recorded below.

## Symptoms

expected: Nối nét thấp follows the connected green earth-shoulder source without shortcuts
  across disconnected segments.
actual: at Cọc 54 (Km 35+539.98) the output leaves the shoulder early and jumps across a
  nonconnected segment; screenshots show the left shoulder and a zoomed near-vertical transition.
errors: none textual.

## Eliminated

- Branch-choice conflict / CCW rule: the true corner A is shared exactly by 256F607 and
  278FA49; the bad vertex is the synthetic projection v15, not a source side face. `tb-best`
  was never reached with A in the graph. Rule unchanged.
- Entity-kind skip: 256F607 is an open 2-vertex LWPOLYLINE, 70=0, all bulges 0.0, not ARC/SPLINE.
- tf1 append-guard bug: that fix only changed the two append guards to 1e-6; topology and
  branch selection were untouched, and the C54 shape was never in its fixture.
- Banding: single-linkage on bounding intervals only shrinks the search space; a connected
  pair always shares a point and stays in one band.
- **Rejected first fix (blind suppression):** gating every interior split with `um = tol/lab`
  fixed the left corner but also suppressed true `tb-xing` crossings near an end. Native
  crossing fixture `(-0.04,0)->(1,0)` + `(0,0.04)->(0,-1)` then lost the lower arm (the
  crossing point is not on the projecting source, unlike a projection foot). Superseded.

## Evidence

- Native full-precision dump: shoulder 256F607 = [A, B]; K98 278FA49 = [A, v16, v17, ...];
  A->v16 = 0.050000001211 m; projection of v16 onto [A,B] = v15 at 0.002994614665 m from A,
  matching the bad output vertex15 to floating precision. Prior output 296C68A has
  vertex14=B, vertex15=v15, vertex16=v16; A is absent.
- Native old kernel on the 22 selected sources reproduces existing 296C68A exactly:
  70 vertices, 2 unsupported edges.
- Native final kernel on the same set: 70 vertices; only vertex15 is replaced by exact A;
  every other vertex unchanged within 1e-6; sequence B, A, v16; synthetic v15 absent.
- Native red-green: old kernel loaded with the final `tb-low-demo` definition returns nil;
  final kernel returns T; all 12 cases pass (9 pre-existing + strengthened C54 corner with
  rightward riser continuation and duplicate face + true near-end crossing + fuzzy contact).
- Native crossing probe: real near-end crossing keeps the lower arm; fuzzy end contact
  unchanged; left corner restored. Right transition unchanged.
- CAD state: all 10 pre/post state fields unchanged (`.states.json`). Two earlier full-pipeline
  runs were computed correctly but their COM post-state reads failed transiently
  (`RPC_E_CALL_REJECTED`); they are not counted. The final harness retried only post-state
  reads until idle; no entity writes, saves, view changes or restores were sent at any point.
- Offline `python -I scripts/check_drawing_inputs.py`: 9/9 pass; `git diff --check` clean;
  changed LSP remains UTF-8, one BOM, CRLF.
- GitNexus: `tb-low-one`, `tb-low-demo`, new helper all `UNKNOWN` (not in the 82-symbol index).
  Text caller closure: `tb-low-paths -> h566-op-danhcap` plus the load-time self-check only;
  no other references. Graph-level processes remain unresolved by the index.

## Resolution

root_cause: Endpoint-projection noding in `tb-low-one` accepted a split at the perpendicular
  foot of K98 v16 on shoulder 256F607. The foot lies 0.002994614665 m from the shoulder's true
  top A, so the synthetic point merged into A's 0.05 node and replaced A as the node
  representative. The walk then emitted the synthetic point and cut the unsupported
  0.04991024278 m diagonal to v16, skipping A. Native-confirmed.
fix: `src/functions/lowline-run.lsp`
  - new helper `tb-end-link-p raw end q 1e-6`: T when q is already the far end of one raw
    source segment at `end`; exact identity only.
  - `tb-low-one`: endpoint-projection splits keep the old interior guard, and are suppressed
    only when the projection lands within `tol` of an end that is already directly source-linked
    to the projecting point. Unrelated contacts keep the old split behavior.
  - true `tb-xing` crossings keep the original `1e-4` interior guard (no suppression).
  - `tb-low-demo`: strengthened C54 corner fixture (rightward riser continuation + duplicate
    face) and a true near-end crossing fixture; 12 cases total.
verification: native, scoped to the reported LEFT C54 corner.
  target_test: pass — old kernel nil vs final kernel T on the final demo; 12/12 self-check.
  full_22: pass — old reproduces 296C68A (70 verts); final differs only vertex15->A (1e-6),
    false v15 absent, sequence B,A,v16.
  crossing: pass — true near-end crossing lower arm retained; blind guard regression absent.
  revert_and_reconfirm: pass — blind guard returns the bug class (crossing lost); narrowed
    predicate restores both the corner and the crossing.
  guardrail_verdict: accepted (scoped)
  note: static/port evidence was not treated as native verification; the native old/new run
    on the opened drawing is the gate that passed.
residual_outside_scope: one pre-existing unsupported edge 34->35 at the RIGHT of the same
  output (perpendicular offset ~0.053 mm, source corner gap 0.36 mm). It is the `tb-add-node`
  single-linkage collapse of the genuine `v0->v1` edge via `v27`, a different site. It is
  unchanged by this fix and is NOT hidden; the session does not claim zero unsupported edges
  or whole-drawing gaplessness. Fixing it needs a separate node-collapse decision.
scope: reported LEFT C54 corner only. No GUI output entity regenerated; the existing output
  is stale until the user reruns H566. No interactive visual UAT was claimed.
files_changed:
  - src/functions/lowline-run.lsp (tb-end-link-p; tb-low-one projection gate + crossing guard;
    tb-low-demo fixtures)
provenance:
  - temp/red-green-result.txt
  - temp/pipeline-final-checked-result.txt, temp/.states.json
  - temp/accept-left.py
  - temp/contact-probes-corrected-result.txt
  - scripts/check_drawing_inputs.py (9/9)
