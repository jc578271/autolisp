
;; ---------------------------------------------------------------------------
;; K98 bottom output is clipped to same-side K95 interiors; side-mode extends
;; the outer profile ends to the next boundary.
;; APPLOAD this file in a drawing you opened yourself, then run mở rộng đáy k98.
;; The command never opens a drawing and never writes a drawing to disk.
;; One K98 layer list is shared with CPDG. Then a window, or Enter for the whole
;; drawing. Every source entity is one object; the horizontal gap from that
;; object to the station TK X chooses LDXKC, and only an outward end is extended.
;; The source curve stays as it is.
;; ---------------------------------------------------------------------------

;; kb-clusters was removed: joining source objects before classification both
;; destroyed the object count the role rule needs and made off-station K98
;; geometry pay for an all-drawing pairwise scan. Each source entity is one
;; object now.

;; kb-floors returns flat segments with no other flat segment below their
;; middle, or every flat segment when none is uncovered. Segment order follows
;; the input scan (reversed), exactly as kb-bottom consumed it.
(defun kb-floors (segs / hors sa a b dx dy xm ym cover sb x0 x1 yq out)
  (setq hors nil)
  (foreach sa segs
    (setq a (car sa) b (cadr sa))
    (setq dx (- (car b) (car a)) dy (- (cadr b) (cadr a)))
    (if (and (>= (abs dx) (abs dy)) (> (+ (abs dx) (abs dy)) 1e-8))
      (setq hors (cons sa hors))
    )
  )
  (setq out nil)
  (foreach sa hors
    (setq a (car sa) b (cadr sa))
    (setq xm (/ (+ (car a) (car b)) 2.0))
    (setq ym (/ (+ (cadr a) (cadr b)) 2.0))
    (setq cover nil)
    (foreach sb hors
      (if (and (null cover) (not (eq sa sb)))
        (progn
          (setq x0 (min (car (car sb)) (car (cadr sb))))
          (setq x1 (max (car (car sb)) (car (cadr sb))))
          (if (and (>= xm (- x0 1e-8)) (<= xm (+ x1 1e-8)) (> (- x1 x0) 1e-8))
            (progn
              (setq yq (+ (cadr (car sb))
                          (* (/ (- xm (car (car sb))) (- (car (cadr sb)) (car (car sb))))
                             (- (cadr (cadr sb)) (cadr (car sb))))))
              (if (< yq (- ym 1e-4)) (setq cover T))
            )
          )
        )
      )
    )
    (if (null cover) (setq out (cons sa out)))
  )
  (if out out hors)
)

;; kb-bottom returns inner then outer of the edge bottom on this side.
;; side is -1 for the left end and +1 for the right end.
;; The chosen floor is the one farthest toward that side, then the lower one.
(defun kb-bottom (segs side / floors best sa a b score inner outer)
  (setq floors (kb-floors segs))
  (setq best nil)
  (foreach sa floors
    (setq a (car sa) b (cadr sa))
    (if (< (* side (car a)) (* side (car b)))
      (setq outer b inner a)
      (setq outer a inner b))
    (setq score (list (* -1.0 side (car outer)) (cadr outer)))
    (if (or (null best)
            (< (car score) (car (car best)))
            (and (= (car score) (car (car best)))
                 (< (cadr score) (cadr (car best)))))
      (setq best (list score inner outer)))
  )
  (if best (cdr best) nil)
)

;; kb-inpt is a point on the segment, near outer and toward inner, so Extend
;; picks that end and not the far end.
(defun kb-inpt (outer inner / vx vy ln back)
  (setq vx (- (car inner) (car outer)))
  (setq vy (- (cadr inner) (cadr outer)))
  (setq ln (distance (list (car outer) (cadr outer))
                     (list (car inner) (cadr inner))))
  (if (< ln 1e-8)
    outer
    (progn
      (setq back (min 0.5 (* 0.25 ln)))
      (list (+ (car outer) (* (/ back ln) vx))
            (+ (cadr outer) (* (/ back ln) vy))
            (if (and (caddr outer) (numberp (caddr outer))) (caddr outer) 0.0))
    )
  )
)

;; kb-k98-lays is the one K98 layer list, each name once.
(defun kb-k98-lays (/ a out)
  (setq out nil)
  (foreach a (tb-lay-list (gui-lay-get "K98"))
    (if (and (= (type a) 'STR) (/= a "") (not (member a out)))
      (setq out (append out (list a)))
    )
  )
  out
)

;; kb-src-segs is one source entity's straight segments with its own layer.
;; No segment from another entity is joined in: one source object is one bottom.
(defun kb-src-segs (it / ed lay out s)
  (setq ed (h566-read (car it) '(8)))
  (setq lay (if ed (cdr (assoc 8 ed)) nil))
  (setq out nil)
  (foreach s (if (cp-source-visible-p (car it)) (tb-segs (car it)))
    (setq out (cons (list (car s) (cadr s) lay) out))
  )
  (reverse out)
)

;; Decimal drawing coordinates avoid 32-bit integer overflow at survey offsets.
;; DIMZIN may omit zeroes, but does not change the reported numeric value.
(defun kb-side-num (v)
  (rtos v 2 8)
)

;; kb-side-read is one source's ordered segments plus layer, elevation and
;; handle, or nil with *CP-K98-WHY* set for a real failure. Floor-only sources
;; are valid here; the caller decides whether they can carry a side. Read only.
(defun kb-side-read (it / en ed typ normal elev obj segs)
  (setq en (car it)
        ed (if en (h566-read en '(0 5 8 210 38)))
        typ (if ed (cdr (assoc 0 ed)))
        normal (if ed (cdr (assoc 210 ed))))
  (cond
    ((not (member typ '("LWPOLYLINE" "POLYLINE")))
      (setq *CP-K98-WHY* "bien-nguon-khong-phai-polyline"))
    ((tb-closed-p en)
      (setq *CP-K98-WHY* "bien-nguon-dang-dong"))
    ((and normal (not (equal normal '(0.0 0.0 1.0) 1e-9)))
      (setq *CP-K98-WHY* "bien-nguon-khong-cung-mat-phang-XY"))
    (T
      (setq elev
        (cond
          ((= typ "LWPOLYLINE") (if (assoc 38 ed) (cdr (assoc 38 ed)) 0.0))
          (T
            (setq obj (h566-object en))
            (if obj (vl-catch-all-apply 'vla-get-Elevation (list obj))))))
      (if (or (not (numberp elev)) (vl-catch-all-error-p elev))
        (setq *CP-K98-WHY* "bien-khong-doc-duoc-cao-do"))))
  (if (null *CP-K98-WHY*)
    (progn
      (setq segs (kb-src-segs it))
      (if (null segs) (setq *CP-K98-WHY* "bien-khong-tim-thay-day-noi"))))
  (if (null *CP-K98-WHY*)
    (list segs (cdr (assoc 8 ed)) elev (cdr (assoc 5 ed)))
    nil)
)

;; kb-side-floor-p is T for a floor-like edge: the same test kb-floors uses.
(defun kb-side-floor-p (sa / a b dx dy)
  (setq a (car sa) b (cadr sa)
        dx (- (car b) (car a)) dy (- (cadr b) (cadr a)))
  (and (>= (abs dx) (abs dy)) (> (+ (abs dx) (abs dy)) 1e-8))
)

;; kb-side-bearing is T when the source has a floor-like edge and at least one
;; edge that could be a side. An all-floor stroke carries no side at all.
(defun kb-side-bearing (segs / nf n sa)
  (setq nf 0 n 0)
  (foreach sa segs
    (setq n (1+ n))
    (if (kb-side-floor-p sa) (setq nf (1+ nf))))
  (and (> nf 0) (< nf n))
)

;; kb-side-sign is -1 when the source lies entirely left of the calibrated TK,
;; +1 when entirely right, nil when it spans. Same rule as kb-out-sides.
(defun kb-side-sign (it tx / x0 x1)
  (setq x0 (nth 1 it) x1 (nth 3 it))
  (cond
    ((<= x1 (+ tx 1e-6)) -1.0)
    ((>= x0 (- tx 1e-6)) 1.0)
    (T nil))
)

;; kb-side-same is an exact endpoint match between two source points.
(defun kb-side-same (p q)
  (equal (list (car p) (cadr p)) (list (car q) (cadr q)))
)

;; kb-side-out is the outward, floor-adjacent side spec of one source:
;; ((layer elevation) (outer next) ((next outer))). kb-bottom finds the outward
;; end of this source's own floor; the copied edge is the real source segment
;; incident to that end, never a terminal edge near the top. Only the upper end
;; of the two-vertex copy is extended. None or several candidates refuse.
(defun kb-side-out (vs side / segs lay elev hd fb outer hit nxt a b sa why)
  (setq segs (car vs) lay (cadr vs) elev (caddr vs) hd (cadddr vs)
        fb (kb-bottom segs side))
  (setq why (strcat " [en=" (if hd hd "?") " layer=" (if lay lay "?")
                    " side=" (if (< side 0.0) "-1" "+1")
                    (if fb (strcat " floor=(" (kb-side-num (car (cadr fb))) ","
                                             (kb-side-num (cadr (cadr fb))) ")") "")
                    "]"))
  (if (null fb)
    (setq *CP-K98-WHY* (strcat "bien-khong-tim-thay-day-noi" why))
    (progn
      (setq outer (cadr fb) hit 0 nxt nil)
      (foreach sa segs
        (if (and (not (kb-side-floor-p sa))
                 (or (kb-side-same (car sa) outer)
                     (kb-side-same (cadr sa) outer)))
          (progn
            (setq hit (1+ hit) a (car sa) b (cadr sa)
                  nxt (if (kb-side-same a outer) b a))))
      )
      (cond
        ((= hit 0)
         (setq *CP-K98-WHY* (strcat "bien-khong-co-canh-goc-day" why)) nil)
        ((> hit 1)
         (setq *CP-K98-WHY* (strcat "bien-nhieu-canh-goc-day" why)) nil)
        ((<= (cadr nxt) (cadr outer))
         (setq *CP-K98-WHY* (strcat "bien-canh-goc-day-khong-huong-len" why)) nil)
        (T (list (list lay elev) (list outer nxt) (list (list nxt outer)))))))
)

;; Ground is an admission gate only; it never becomes an EXTEND target.
;; Keep entity identities: two coincident profiles are still two candidates.
(defun kb-ground-records (lays cens rad / ss i en ed it vis out seen why)
  ;; cp-window-ssget filters unreadable metadata out. Prove the captured set's
  ;; layer reads first, so an unknown competitor cannot disappear in that filter.
  (if (not (and (= (length lays) 1) (= (type (car lays)) 'STR) (/= (car lays) "")))
    (setq why "tn-phai-chon-dung-mot-layer"))
  (if (and (null why) *GUI-FROM*)
    (if (null *GUI-ZONE*)
      (setq why "tn-khong-co-vung-chon")
      (progn
        (setq i 0)
        (while (and (null why) (< i (sslength *GUI-ZONE*)))
          (setq ed (vl-catch-all-apply 'h566-read (list (ssname *GUI-ZONE* i) '(8))))
          (if (or (vl-catch-all-error-p ed) (null (assoc 8 ed)))
            (setq why "tn-khong-doc-duoc-layer-trong-vung"))
          (setq i (1+ i))))))
  (if (null why)
    (progn
      (setq ss (if *GUI-FROM*
                 (vl-catch-all-apply 'cp-window-ssget (list nil nil nil lays))
                 (vl-catch-all-apply 'ssget (list "X" (list (cons 8 (bc-lay-str lays)))))))
      (if (vl-catch-all-error-p ss) (setq why "tn-khong-quet-duoc-layer" ss nil))
      (setq i 0)
      (while (and ss (null why) (< i (sslength ss)))
        (setq en (ssname ss i) i (1+ i))
        (if (not (member en seen))
          (progn
            (setq seen (cons en seen)
                  ed (vl-catch-all-apply 'h566-read (list en '(8 60))))
            (cond
              ((or (vl-catch-all-error-p ed) (null (assoc 8 ed)) (null (assoc 60 ed)))
                (setq why "tn-khong-doc-duoc-nguon"))
              ((not (bc-lay-has (cdr (assoc 8 ed)) lays))
                (setq why "tn-khong-dung-layer-da-chon"))
              (T
                (setq vis (vl-catch-all-apply 'cp-source-visible-p (list en)))
                (cond
                  ((vl-catch-all-error-p vis) (setq why "tn-khong-doc-duoc-hien-thi"))
                  ((and (null vis) (= 0 (cdr (assoc 60 ed)))
                        (cp-lay-visible-p (cdr (assoc 8 ed)))
                        (not (cp-output-layer-p (cdr (assoc 8 ed)))))
                    (setq why "tn-khong-xac-minh-duoc-hien-thi"))
                  ((and vis (gui-zone-has en))
                    (setq it (vl-catch-all-apply 'bc-ent-box (list en)))
                    (if (or (vl-catch-all-error-p it) (not (listp it)) (/= (length it) 5)
                            (not (vl-every 'numberp (cdr it)))
                            (> (nth 1 it) (nth 3 it)) (> (nth 2 it) (nth 4 it)))
                      (setq why "tn-khong-doc-duoc-hop-nguon")
                      (if (cp-k98-in-circles it cens rad) (setq out (cons it out)))))))))))))
  (if why (list "err" why) (list "ok" (reverse out)))
)

;; Read only straight open geometry in a proven positive WCS-XY plane. The
;; segment reader returns OCS-shaped polyline Z=0; normalize to the proven plane.
;; Native flags have no h566-read adapter; read just those from guarded entget.
(defun kb-ground-read (it / en ed typ flags z verts segs sa p out why result)
  (setq result (vl-catch-all-apply '(lambda ()
  (setq en (car it) ed (h566-read en '(0 210)) typ (cdr (assoc 0 ed)))
  (cond
    ((not (member typ '("LINE" "LWPOLYLINE" "POLYLINE")))
      (setq why "tn-khong-ho-tro-kieu-nguon"))
    ((or (not (gui-zone-has en)) (not (cp-source-visible-p en)))
      (setq why "tn-nguon-an-hoac-ngoai-vung"))
    ((not (numberp (setq z (kb-bottom-plane en))))
      (setq why "tn-khong-xac-dinh-duoc-mat-phang"))
    ((= typ "LINE")
      (setq ed (h566-read en '(10 11)))
      (foreach p (list (cdr (assoc 10 ed)) (cdr (assoc 11 ed)))
        (if (not (and (listp p) (= (length p) 3) (vl-every 'numberp p)
                      (equal (caddr p) z 1e-9)))
          (setq why "tn-line-khong-cung-mat-phang"))))
    (T
      (setq flags (cdr (assoc 70 (entget en))))
      (if (or (not (numberp flags)) (/= 0 (logand flags 127))
              (tb-closed-p en)
              (not (equal (cdr (assoc 210 ed)) '(0.0 0.0 1.0) 1e-9)))
        (setq why "tn-polyline-dong-fit-3d-hoac-khac-XY")
        (progn
          (setq verts (h566-polyverts en))
          ;; tb-segs tolerates tiny bulges; ground must prove exactly straight.
          (if (or (< (length verts) 2)
                  (not (vl-every '(lambda (v) (and (numberp (cadr v)) (= (cadr v) 0.0))) verts)))
            (setq why "tn-polyline-khong-thang"))))))
  (if (null why)
    (progn
      (setq segs (tb-segs en))
      (if (null segs) (setq why "tn-khong-doc-duoc-canh"))
      (foreach sa segs
        (foreach p sa
          (if (not (and (listp p) (= (length p) 3) (vl-every 'numberp p)))
            (setq why "tn-toa-do-khong-hop-le")))
        (setq out (cons (mapcar '(lambda (p) (list (car p) (cadr p) z)) sa) out)))))
  (if why (list "err" why) (list "ok" (reverse out)))
  ) nil))
  (if (vl-catch-all-error-p result) (list "err" "tn-loi-doc-hinh-hoc") result)
)

;; Pure finite Y-at-X within one profile and the actual station/window domain.
;; Exact endpoint evaluation coalesces a shared vertex without widening X gaps.
(defun kb-ground-y (x segs cen rad window / hits why sa a b dx y lo hi reach)
  (foreach sa segs
    (setq a (car sa) b (cadr sa) dx (- (car b) (car a)))
    (if (and (<= (min (car a) (car b)) x) (<= x (max (car a) (car b))))
      (if (<= (abs dx) 1e-12)
        (if (and (<= (abs (- x (car cen))) rad)
                 (or (null window) (<= (caar window) x (caadr window))))
          (progn
            (setq reach (sqrt (max 0.0 (- (* rad rad) (* (- x (car cen)) (- x (car cen))))))
                  lo (max (min (cadr a) (cadr b)) (- (cadr cen) reach))
                  hi (min (max (cadr a) (cadr b)) (+ (cadr cen) reach)))
            (if window (setq lo (max lo (cadar window)) hi (min hi (cadadr window))))
            (if (<= lo hi) (setq why "tn-canh-dung-hoac-suy-bien"))))
        (progn
          (setq y (cond
                    ((= x (car a)) (cadr a))
                    ((= x (car b)) (cadr b))
                    (T (+ (cadr a) (* (/ (- x (car a)) dx) (- (cadr b) (cadr a)))))))
          (if (and (<= (distance (list x y) cen) rad)
                   (or (null window) (bc-in (list x y) window))
                   (not (member y hits)))
            (setq hits (cons y hits)))))))
  (cond
    (why (list "err" why))
    ((null hits) (list "err" "tn-khong-phu-X-trong-vung"))
    ((cdr hits) (list "err" "tn-nhieu-cao-do-cung-X"))
    (T (list "ok" (car hits))))
)

;; Above/equal is a normal negative. Ground errors stay local to this side,
;; including the shared bucket helper's diagnostic, never poisoning K98 sources.
(defun kb-side-ground-check (spec source cen rad records rows / *CP-K98-WHY* top x z sp rsp it seen buckets readback hit count y why window w1 w2)
  (setq top (cadr (cadr spec)) x (car top) z (cadr (car spec))
        sp (ltq-space-of (car source)) count 0)
  (if (or (null sp) (not (numberp z))) (setq why "tn-khong-doc-duoc-khong-gian-bien"))
  (if *GUI-FROM*
    (if (null *GUI-WIN*)
      (setq why "tn-khong-co-cua-so")
      (progn
        (setq w1 (trans (car *GUI-WIN*) 1 0) w2 (trans (cadr *GUI-WIN*) 1 0)
              window (list (list (min (car w1) (car w2)) (min (cadr w1) (cadr w2)))
                           (list (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))))))
  (foreach it records
    (if (and (null why) (not (member (car it) seen))
             (<= (nth 1 it) x (nth 3 it)) (cpg-disk it cen rad))
      (progn
        (setq seen (cons (car it) seen) rsp (ltq-space-of (car it)))
        (if (or (null rsp) (equal rsp sp))
          (progn
            (setq readback (kb-ground-read it))
            ;; Exclude another plane only AFTER proving the whole curve planar;
            ;; a sloping LINE's first endpoint alone is not a plane proof.
            (if (or (equal (car readback) "err")
                    (equal (caddr (caar (cadr readback))) z 1e-9))
              (progn
                (setq buckets (cp-k98-buckets (list it) (mapcar 'car rows) rad rows))
                (cond
                  ((or *CP-K98-WHY* (null buckets)) (setq why "tn-so-huu-tram-khong-xac-dinh"))
                  ;; A uniquely owned other station is irrelevant, even when its
                  ;; geometry/space is unreadable. Do not borrow it or veto here.
                  ((equal (caar buckets) cen 1e-6)
                    (cond
                      ((null rsp) (setq why "tn-khong-doc-duoc-khong-gian-nguon"))
                      ((equal (car readback) "err") (setq why (cadr readback)))
                      (T
                        (setq hit (kb-ground-y x (cadr readback) cen rad window))
                        (cond
                          ((equal (car hit) "ok")
                            (if (cp-dap-point-p (list x (cadr hit) z) cen rad)
                              (setq count (1+ count) y (cadr hit))))
                          ((not (equal (cadr hit) "tn-khong-phu-X-trong-vung"))
                            (setq why (cadr hit)))))))))))))))
  (cond
    (why (list "err" why))
    ((= count 0) (list "err" "tn-khong-co-nguon-cung-X-tram-mat-phang"))
    ((> count 1) (list "err" "tn-nhieu-nguon-cung-X"))
    (T (list "ok" (< (cadr top) y) y)))
)

;; Explicit regression only, never invoked while APPLOAD loads this module.
(defun kb-ground-demo (/ cases row hit ok below above)
  (setq ok T cases
    '(("below" 0.0 (((-2.0 10.0) (2.0 10.0))) 9.0 T 10.0)
      ("above" 0.0 (((-2.0 10.0) (2.0 10.0))) 11.0 nil 10.0)
      ("equal" 0.0 (((-2.0 10.0) (2.0 10.0))) 10.0 nil 10.0)
      ("tiny-below" 0.0 (((-2.0 10.0) (2.0 10.0))) 9.999999999999998 T 10.0)
      ("sloped" 0.5 (((-2.0 8.0) (2.0 12.0))) 10.0 T 10.5)
      ("reversed" 0.5 (((2.0 12.0) (-2.0 8.0))) 10.0 T 10.5)
      ("shared-vertex" 0.0 (((-2.0 8.0) (0.0 10.0)) ((0.0 10.0) (2.0 11.0))) 9.0 T 10.0)
      ("gap" 0.0 (((-2.0 10.0) (-0.0000000000001 10.0)) ((0.0000000000001 10.0) (2.0 10.0))) nil nil nil)
      ("no-extrapolation" 3.0 (((-2.0 10.0) (2.0 10.0))) nil nil nil)
      ("vertical" 0.0 (((0.0 -20.0) (0.0 40.0))) nil nil nil)
      ("degenerate" 0.0 (((0.0 10.0) (0.0 10.0))) nil nil nil)
      ("ambiguous" 0.0 (((-2.0 9.0) (2.0 9.0)) ((-2.0 11.0) (2.0 11.0))) nil nil nil)
      ("other-circle" 0.0 (((-2.0 10.0) (2.0 10.0)) ((-2.0 40.0) (2.0 40.0))) 9.0 T 10.0)))
  (foreach row cases
    (setq hit (kb-ground-y (nth 1 row) (nth 2 row) '(0.0 10.0) 10.0 nil))
    (if (not (if (nth 5 row)
               (and (equal (car hit) "ok") (= (cadr hit) (nth 5 row))
                    (eq (< (nth 3 row) (cadr hit)) (nth 4 row)))
               (equal (car hit) "err")))
      (progn (setq ok nil) (princ (strcat "\nkb-ground-demo failed: " (car row))))))
  ;; The window removes a competing height before counting; a vertical interval
  ;; crossing it refuses even when both endpoints lie outside the domain.
  (foreach row '((("ok" 10.0) (((-2.0 10.0) (2.0 10.0)) ((-2.0 11.0) (2.0 11.0))))
                 (("err" "tn-canh-dung-hoac-suy-bien") (((0.0 -20.0) (0.0 40.0)))))
    (if (not (equal (car row) (kb-ground-y 0.0 (cadr row) '(0.0 10.0) 10.0 '((-1.0 9.5) (1.0 10.5)))))
      (progn (setq ok nil) (princ "\nkb-ground-demo failed: window"))))
  (setq below (kb-ground-y -1.0 '(((-2.0 10.0) (2.0 10.0))) '(0.0 10.0) 10.0 nil)
        above (kb-ground-y 1.0 '(((-2.0 10.0) (2.0 10.0))) '(0.0 10.0) 10.0 nil))
  (if (not (and (< 9.0 (cadr below)) (not (< 11.0 (cadr above)))
                (not (< 11.0 (cadr below))) (< 9.0 (cadr above))))
    (progn (setq ok nil) (princ "\nkb-ground-demo failed: independent-sides")))
  ok
)

;; kb-side-copy-check returns 0 for unchanged, 1 for a positive upward extension,
;; and nil for any invalid readback. Only the last vertex may move.
(defun kb-side-copy-check (en spec / ed expected pts lay elev normal i good high adj end dx dy mx my len2 along cross)
  (setq ed (h566-read en '(0 8 210 38 62 420))
        expected (cadr spec)
        lay (cdr (assoc 8 ed))
        elev (if (assoc 38 ed) (cdr (assoc 38 ed)) 0.0)
        normal (cdr (assoc 210 ed))
        pts (if ed (kg-chain (tb-segs en)))
        good (and ed pts (= (cdr (assoc 0 ed)) "LWPOLYLINE")
                  ;; One fixed result layer and visible ACI, never a source layer
                  ;; or an inherited TrueColor.
                  (= (type lay) 'STR)
                  (= (strcase lay) "H566_BIENK98")
                  (equal (cdr (assoc 62 ed)) 6)
                  (null (assoc 420 ed))
                  (equal elev (cadr (car spec)) 1e-9)
                  (or (null normal) (equal normal '(0.0 0.0 1.0) 1e-9))
                  (not (tb-closed-p en))
                  (= (length pts) (length expected))))
  (if good
    (progn
      (setq i 0)
      (while (and good (< i (1- (length expected))))
        (if (not (equal (list (car (nth i pts)) (cadr (nth i pts)))
                        (list (car (nth i expected)) (cadr (nth i expected)))
                        1e-8))
          (setq good nil))
        (setq i (1+ i)))
      (if good
        (progn
          (setq high (car (reverse expected)) adj (cadr (reverse expected))
                end (car (reverse pts))
                dx (- (car high) (car adj)) dy (- (cadr high) (cadr adj))
                mx (- (car end) (car high)) my (- (cadr end) (cadr high)))
          (if (equal end high 1e-8)
            0
            (progn
              (setq len2 (+ (* dx dx) (* dy dy))
                    along (/ (+ (* mx dx) (* my dy)) len2)
                    cross (- (* mx dy) (* my dx)))
              (if (and (> my 1e-8) (> along 0.0)
                       (<= (abs cross) (* 1e-6 (sqrt len2))))
                1)))))))
)

;; A floor-only source is an internal lift only when every endpoint meets a
;; real vertex of one side-bearing profile on the same layer and in the same
;; space, and every segment is covered by a lower floor or exactly duplicates
;; an edge of that profile. A coincident bottom stroke is not another outer U.
;; Exact XYZ contacts: matching extents or a shared gap prove nothing.
(defun kb-lift-p (it segs sources / lift row ps attached sa sb a b ha hb floors)
  (setq lift nil)
  ;; ponytail: per-station pairwise scan; index endpoints if large buckets warrant it.
  (foreach row sources
    (setq ps (cadr row))
    (if (and (null lift) (not (equal (car it) (car (car row))))
             (equal (caddr (car segs)) (caddr (car ps)))
             (cp-reg-same-space (car it) (car (car row)))
             (kb-side-bearing ps))
      (progn
        (setq attached T)
        (foreach sa segs
          (setq a (car sa) b (cadr sa) ha nil hb nil)
          (foreach sb ps
            (if (or (equal a (car sb)) (equal a (cadr sb))) (setq ha T))
            (if (or (equal b (car sb)) (equal b (cadr sb))) (setq hb T)))
          (if (not (and ha hb)) (setq attached nil)))
        (if attached
          (progn
            (setq floors (kb-floors (append ps segs)) lift T)
            (foreach sa segs
              (if (and (member sa floors)
                       (not (vl-some '(lambda (sb) (cp-dap-trace-edge-eq sa sb)) ps)))
                (setq lift nil)))))
      )
    )
  )
  lift
)

;; kb-out-sides returns each classed LDXKC source's own segments and outward side,
;; then the station centre, the calibrated TK X and the source record. The two
;; leading fields keep the shared role contract; the bottom caller needs the
;; station context to admit K95 fill. Validate every member first. Skip floorless
;; strokes and proven internal lifts, not independent sources sharing a layer,
;; side or gap. Standalone flat bottoms and tim-crossing TC objects still
;; participate in the unchanged role rule.
(defun kb-out-sides (items cens rad rows / out b sources row elig ldx it tx x0 x1 segs has sa)
  (setq out nil *CP-K98-WHY* nil)
  (foreach b (cp-k98-buckets items cens rad rows)
    ;; A later station must never clear a refusal and leave partial sides behind.
    (if (null *CP-K98-WHY*)
      (progn
        (setq sources nil elig nil ldx nil tx (cadr b))
        (foreach it (cddr b)
          (if (and (null *CP-K98-WHY*) (cp-k98-ok it))
            (progn
              (setq segs (kb-src-segs it) has nil)
              (foreach sa segs
                (if (kb-side-floor-p sa) (setq has T)))
              (if has (setq sources (append sources (list (list it segs))))))
          )
        )
        (if (null *CP-K98-WHY*)
          (foreach row sources
            (if (or (kb-side-bearing (cadr row))
                    (not (kb-lift-p (car row) (cadr row) sources)))
              (setq elig (append elig (list (car row)))))))
        (if (and (null *CP-K98-WHY*) elig)
          (foreach it (cp-k98-class elig tx)
            (if (= (car it) "566_CPDG_LDXKC")
              (setq ldx (append ldx (list it)))))
        )
        (if (null *CP-K98-WHY*)
          (foreach it ldx
            (setq x0 (nth 1 (cdr it)) x1 (nth 3 (cdr it)))
            (cond
              ((<= x1 (+ tx 1e-6))
               (setq out (cons (list (kb-src-segs (cdr it)) -1.0 (car b) tx (cdr it)) out)))
              ((>= x0 (- tx 1e-6))
               (setq out (cons (list (kb-src-segs (cdr it)) 1.0 (car b) tx (cdr it)) out)))
              (T (setq *CP-K98-WHY* "ldxkc-khong-huong-ra-ngoai"))))
        )
      )
    )
  )
  (if *CP-K98-WHY* nil (reverse out))
)

;; kb-bottom-plane returns one straight bottom's source elevation on the XY
;; plane, or nil when the plane or the elevation cannot be proven. Read only.
(defun kb-bottom-plane (en / ed typ normal elev obj p)
  (setq ed (if en (h566-read en '(0 38 210)))
        typ (if ed (cdr (assoc 0 ed)))
        normal (if ed (cdr (assoc 210 ed)))
        elev (if ed (cdr (assoc 38 ed))))
  (cond
    ((not (member typ '("LINE" "LWPOLYLINE" "POLYLINE"))) nil)
    ((and normal (not (equal normal '(0.0 0.0 1.0) 1e-9))) nil)
    ((= typ "LINE")
      (setq p (cdr (assoc 10 (h566-read en '(10)))))
      (if (and p (numberp (caddr p))) (caddr p)))
    ((and (= typ "POLYLINE") (setq obj (h566-object en)))
      (setq elev (vl-catch-all-apply 'vla-get-Elevation (list obj)))
      (if (and (not (vl-catch-all-error-p elev)) (numberp elev)) elev))
    (T (if (numberp elev) elev)))
)

;; kb-k95-rings recognizes the same Bo K95 fill the DAP button does, once, from
;; the pre-run sources. Rows are (centre OwnerID z points). A failed or ambiguous
;; recognition returns no row plus its reason; nothing falls back to unrestricted
;; fill. DAP diagnostics stay local, so a job failure cannot erase a K98 refusal.
(defun kb-k95-rings (rrows / *CP-DAP-WHY* *CP-K98-WHY* cens lays cwin gather inrecs jobs job out osp z reason bad)
  (setq *CP-K98-WHY* nil
        cens (mapcar 'car rrows)
        lays (tb-lay-list (gui-lay-get "Bo K95")))
  (if (null lays)
    (setq reason "khong-co-layer-bo-k95")
    (progn
      (setq cwin (cp-cens-box cens *CPDG-RAD*)
            gather (bc-gather cwin nil))
      (setq inrecs (cp-k98-only-in-circles (cadr gather) cens *CPDG-RAD*))
      (setq jobs (cp-dap-trace-jobs inrecs lays cens *CPDG-RAD* rrows))
      (if *CP-K98-WHY*
        (setq reason *CP-K98-WHY*)
        (progn
          (foreach job jobs
            (if (null bad)
              (progn
                (setq osp (ltq-space-of (car (nth 2 job)))
                      z (nth 5 job))
                (if (or (null osp) (not (numberp z))
                        (null (nth 1 job)) (null (nth 3 job)))
                  (setq bad T)
                  (setq out (append out (list (list (nth 3 job) osp z (nth 1 job))))))
              )
            )
          )
          (if bad (setq out nil reason "khong-doc-duoc-so-huu-vong-k95"))
        )
      )
    )
  )
  (if (and (null out) (null reason)) (setq reason "khong-co-vong-k95-cung-tram"))
  (list out reason)
)

;; kb-bottom-data keeps the source's space and plane on a new two-point part.
;; The caller already owns Undo and has checked the fixed destination layer.
(defun kb-bottom-data (ed pts z)
  (append
    (list (cons 0 "LWPOLYLINE") (cons 100 "AcDbEntity")
          (cons 8 "H566_dayk98") (cons 62 6))
    (tb-keep ed 67) (tb-keep ed 410)
    (list (cons 100 "AcDbPolyline") (cons 90 (length pts))
          (cons 70 0) (cons 38 z) (cons 210 '(0.0 0.0 1.0)))
    (mapcar '(lambda (p) (cons 10 (list (car p) (cadr p)))) pts))
)

;; kb-bottom-made validates one emitted bottom part against the planned
;; endpoints, layer, colour, plane, elevation and drawing space.
(defun kb-bottom-made (en p1 p2 z sp / ed pts lay normal elev)
  (setq ed (h566-read en '(0 8 38 62 420 210))
        pts (if ed (kg-chain (tb-segs en)))
        lay (if ed (cdr (assoc 8 ed)))
        normal (if ed (cdr (assoc 210 ed)))
        elev (if ed (cdr (assoc 38 ed))))
  (and ed pts (= (length pts) 2)
       (equal (cdr (assoc 0 ed)) "LWPOLYLINE")
       (= (type lay) 'STR) (equal (strcase lay) "H566_DAYK98")
       (numberp (cdr (assoc 62 ed))) (= (cdr (assoc 62 ed)) 6)
       (null (assoc 420 ed))
       (numberp elev) (equal elev z 1e-9)
       (or (null normal) (equal normal '(0.0 0.0 1.0) 1e-9))
       (not (tb-closed-p en))
       (equal (ltq-space-of en) sp)
       (equal (list (car (car pts)) (cadr (car pts))) (list (car p1) (cadr p1)) 1e-8)
       (equal (list (car (cadr pts)) (cadr (cadr pts))) (list (car p2) (cadr p2)) 1e-8))
)

;; kb-bottom-k95-row is T when one recognized K95 row belongs to this station,
;; drawing space and plane. nil metadata refuses, never mixes owners.
(defun kb-bottom-k95-row (row cen sp z)
  (and (listp row) (nth 3 row) (> (length (nth 3 row)) 2)
       (equal (car row) cen 1e-6)
       sp (equal (cadr row) sp)
       (numberp z) (numberp (caddr row)) (equal (caddr row) z 1e-9))
)

;; Bound the outward candidate by every station/space/plane-owned K95 vertex;
;; unrelated obstacles do not cap the ray, and the clipper still admits interiors.
(defun kb-bottom-k95-ray (inner outer cen tx side sp z rings / dx dy len2 far row p t0 good)
  (if (and (listp inner) (listp outer) (listp cen) (listp rings)
           (numberp (car inner)) (numberp (cadr inner)) (numberp (caddr inner))
           (numberp (car outer)) (numberp (cadr outer)) (numberp (caddr outer))
           (numberp (car cen)) (numberp (cadr cen))
           (numberp tx) (numberp side) (or (= side -1.0) (= side 1.0))
           sp (numberp z)
           (equal (caddr inner) z 1e-9) (equal (caddr outer) z 1e-9))
    (progn
      (setq dx (- (car outer) (car inner))
            dy (- (cadr outer) (cadr inner))
            len2 (+ (* dx dx) (* dy dy)))
      (if (and (> len2 1e-18) (> (* side dx) 0.0))
        (progn
          (setq far nil good T)
          (foreach row rings
            (if (kb-bottom-k95-row row cen sp z)
              (if (listp (cadddr row))
                (foreach p (cadddr row)
                  (if (and good (listp p) (numberp (car p)) (numberp (cadr p)))
                    (progn
                      (setq t0 (/ (+ (* (- (car p) (car outer)) dx)
                                     (* (- (cadr p) (cadr outer)) dy)) len2))
                      (if (and (> t0 0.0) (or (null far) (> t0 far)))
                        (setq far t0)))
                    (setq good nil)))
                (setq good nil))))
          (if (and good far (> far 0.0))
            (list (+ (car outer) (* far dx))
                  (+ (cadr outer) (* far dy)) z))))))
)

;; kb-bottom-k95-param is the exact position of p along a->b.
(defun kb-bottom-k95-param (a b p dx dy len2)
  (/ (+ (* (- (car p) (car a)) dx) (* (- (cadr p) (cadr a)) dy)) len2)
)

;; kb-bottom-k95-parts clips one finite outward candidate a->b to the admitted
;; K95 rings. Rows are (centre OwnerID z points). Only positive intervals whose
;; midpoint is strictly inside an admitted ring and outward of the calibrated
;; TK axis survive; separate parts never bridge a rejected interval, a gap, a
;; concave notch or a boundary contact, and no tolerance is widened.
(defun kb-bottom-k95-parts (a b cen tx side sp z rings / dx dy len2 cuts tt prev p1 p2 mid row segs sa p out acc hit)
  (setq dx (- (car b) (car a)) dy (- (cadr b) (cadr a))
        len2 (+ (* dx dx) (* dy dy)))
  (if (and (numberp tx) (numberp side) sp (numberp z)
           (> len2 1e-18))
    (progn
      (setq cuts (list 0.0 1.0))
      ;; A candidate crossing the TK axis is split there, not assigned a side
      ;; by a ring centre or its bounding box.
      (if (> (abs dx) 1e-18)
        (progn
          (setq tt (/ (- tx (car a)) dx))
          (if (and (> tt 0.0) (< tt 1.0))
            (setq cuts (append cuts (list tt))))))
      (foreach row rings
        (if (kb-bottom-k95-row row cen sp z)
          (progn
            (setq segs (tb-pts-segs (append (cadddr row) (list (car (cadddr row))))))
            (foreach sa segs
              ;; Collinear and endpoint contacts are exact vertices.
              (foreach p (list (car sa) (cadr sa))
                (if (cp-dap-trace-on-segment p a b)
                  (setq cuts (append cuts
                    (list (kb-bottom-k95-param a b p dx dy len2))))))
              ;; Only finite segment intersections count; extended lines do not.
              (if (and (not (equal (car sa) (cadr sa)))
                       (setq p (inters (list (car a) (cadr a)) (list (car b) (cadr b))
                                       (list (car (car sa)) (cadr (car sa)))
                                       (list (car (cadr sa)) (cadr (cadr sa))) T)))
                (setq cuts (append cuts
                  (list (kb-bottom-k95-param a b p dx dy len2))))))
          )
        )
      )
      (setq cuts (vl-sort cuts (function (lambda (x y) (< x y))))
            prev (car cuts) cuts (cdr cuts) acc nil)
      (foreach tt cuts
        (if (not (equal tt prev))
          (progn
            (setq p1 (list (+ (car a) (* prev dx)) (+ (cadr a) (* prev dy)) z)
                  p2 (list (+ (car a) (* tt dx)) (+ (cadr a) (* tt dy)) z)
                  mid (list (/ (+ (car p1) (car p2)) 2.0)
                             (/ (+ (cadr p1) (cadr p2)) 2.0) z)
                  hit nil)
            (if (and (> (distance p1 p2) 1e-9)
                     (> (* side (- (car mid) tx)) 0.0))
              (foreach row rings
                (if (and (null hit) (kb-bottom-k95-row row cen sp z)
                         (cp-inside mid (tb-pts-segs
                                          (append (cadddr row)
                                                  (list (car (cadddr row)))))))
                  (setq hit T))))
            (if hit
              (if (and acc (equal (cadr (car acc)) p1))
                (setq acc (cons (list (car (car acc)) p2) (cdr acc)))
                (setq acc (cons (list p1 p2) acc))))
            (setq prev tt)
          )
        )
      )
      (reverse acc)
    )
  )
)
