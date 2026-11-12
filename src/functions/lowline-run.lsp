

;; tb-low-bands separates only axis gaps wider than the joining tolerance.
;; No station/radius heuristic: a spanning stroke keeps every possible contact
;; together. Input indices preserve duplicate strokes and the original tie order.
(defun tb-low-bands (items tol axis / indexed i it p lo hi sorted groups acc gmax rec)
  (setq indexed nil i 0)
  (foreach it items
    (if (cadr it)
      (progn
        (setq lo (nth axis (car (cadr it))) hi lo)
        (foreach p (cdr (cadr it))
          (setq lo (min lo (nth axis p)) hi (max hi (nth axis p))))
        (setq indexed (cons (list i lo hi it) indexed))))
    (setq i (1+ i)))
  (setq sorted (vl-sort indexed (function (lambda (a b)
    (if (= (cadr a) (cadr b)) (< (car a) (car b)) (< (cadr a) (cadr b)))))))
  (setq groups nil acc nil)
  (foreach rec sorted
    (if (and acc (> (cadr rec) (+ gmax tol)))
      (progn
        (setq groups (cons (mapcar 'cadddr (vl-sort acc
          (function (lambda (a b) (< (car a) (car b)))))) groups))
        (setq acc nil)))
    (setq gmax (if acc (max gmax (caddr rec)) (caddr rec)))
    (setq acc (cons rec acc)))
  (if acc
    (setq groups (cons (mapcar 'cadddr (vl-sort acc
      (function (lambda (a b) (< (car a) (car b)))))) groups)))
  (reverse groups)
)

;; tb-low-paths connects open chains with the same per-contact CCW rule.
;; Disjoint X/Y bands never interact, so avoid global pair/graph scans across
;; separate cross-sections. Within each band retain the original input order.
(defun tb-low-paths (items tol / col row path out)
  (foreach col (tb-low-bands items tol 0)
    (foreach row (tb-low-bands col tol 1)
      (foreach path (tb-low-one row tol) (setq out (cons path out)))))
  (reverse out)
)

;; tb-end-link-p proves a direct source edge, not a merely-near contact.
(defun tb-end-link-p (raw a q eps / hit r)
  (while (and raw (not hit))
    (setq r (car raw) raw (cdr raw))
    (if (or (and (tb-hit-p (car r) a eps) (tb-hit-p (cadr r) q eps))
            (and (tb-hit-p (cadr r) a eps) (tb-hit-p (car r) q eps)))
      (setq hit T)))
  hit
)

;; ponytail: pairwise splitting stays inside overlapping XY bands; near-end
;; source-link checks add a linear scan. Use a spatial/adjacency index only if
;; a single dense cross-section itself becomes too large.
(defun tb-low-one (items tol / raw it e p q s o u pt params lab um segs p0 p1
                           reps got ia ib edges used live seed comp walk path ids forked out minpt maxx)
  (setq raw nil)
  (foreach it items
    (setq e (car it) p nil)
    (foreach q (cadr it)
      (if (and p (> (distance (list (car p) (cadr p)) (list (car q) (cadr q))) 1e-8))
        (setq raw (cons (list p q e) raw))
      )
      (setq p q)
    )
  )
  (setq segs nil)
  (foreach s raw
    ;; If a real source edge already reaches this end, its far endpoint must
    ;; not project back just short of the corner and replace it with a shortcut.
    ;; Unrelated contacts and true crossings still need their interior splits.
    (setq lab (distance (car s) (cadr s)))
    (setq um (/ tol lab))
    (setq params (list 0.0 1.0))
    (foreach o raw
      (if (not (eq s o))
        (progn
          (setq u (tb-param (car s) (cadr s) (car o) tol))
          (if (and u (> u 1e-4) (< u (- 1.0 1e-4))
                   (not (or (and (<= u um) (tb-end-link-p raw (car s) (car o) 1e-6))
                            (and (>= u (- 1.0 um)) (tb-end-link-p raw (cadr s) (car o) 1e-6)))))
            (setq params (cons u params)))
          (setq u (tb-param (car s) (cadr s) (cadr o) tol))
          (if (and u (> u 1e-4) (< u (- 1.0 1e-4))
                   (not (or (and (<= u um) (tb-end-link-p raw (car s) (cadr o) 1e-6))
                            (and (>= u (- 1.0 um)) (tb-end-link-p raw (cadr s) (cadr o) 1e-6)))))
            (setq params (cons u params)))
          (setq pt (tb-xing (car s) (cadr s) (car o) (cadr o)))
          (if pt
            (progn
              (setq u (tb-param (car s) (cadr s) pt tol))
              (if (and u (> u 1e-4) (< u (- 1.0 1e-4))) (setq params (cons u params)))
            )
          )
        )
      )
    )
    (setq params (tb-uniq-num params))
    (setq u (car params) params (cdr params))
    (while params
      (setq p0 (if (= u 0.0) (car s) (tb-at (car s) (cadr s) (* u lab) lab)))
      (setq p1 (if (= (car params) 1.0) (cadr s)
                 (tb-at (car s) (cadr s) (* (car params) lab) lab)))
      (if (> (distance (list (car p0) (cadr p0)) (list (car p1) (cadr p1))) 1e-8)
        (setq segs (cons (list p0 p1 (caddr s)) segs))
      )
      (setq u (car params) params (cdr params))
    )
  )
  (setq reps nil edges nil)
  (foreach s segs
    (if (< (distance (car s) (cadr s)) tol)
      (progn
        (setq got (tb-add-node reps (car s) 1e-8))
        (setq reps (car got))
        (setq got (tb-add-node reps (cadr s) 1e-8))
        (setq reps (car got))
      )
    )
  )
  (foreach s segs
    (setq ia (tb-node-at reps (car s) 1e-8))
    (setq got (tb-add-node reps (car s) (if (numberp ia) 1e-8 tol)))
    (setq reps (car got) ia (cdr got))
    (setq ib (tb-node-at reps (cadr s) 1e-8))
    (setq got (tb-add-node reps (cadr s) (if (numberp ib) 1e-8 tol)))
    (setq reps (car got) ib (cdr got))
    (if (/= ia ib)
      (setq edges (cons (list ia ib (car s) (cadr s) (caddr s)) edges))
    )
  )
  ;; No component survives: these bounds describe this selected XY band.
  (if (and *tb-low-diag* (null edges))
    (progn
      (foreach it items
        (foreach p (cadr it)
          (if (or (null minpt) (< (car p) (car minpt))
                  (and (= (car p) (car minpt)) (< (cadr p) (cadr minpt))))
            (setq minpt p))
          (setq maxx (if maxx (max maxx (car p)) (car p)))))
      (if minpt
        (tb-low-refusal (if raw "all-edges-collapsed" "no-nonzero-segments")
                        minpt maxx minpt nil 0))))
  (setq used nil out nil)
  (while (setq live (tb-index-live (length edges) used))
    (setq seed (car live))
    (setq comp (tb-comp edges live seed))
    (setq walk (tb-walk reps edges comp (tb-start reps edges comp) tol))
    (setq path (car walk) ids (cadr walk) forked (caddr walk))
    (if (and path (> (length path) 1))
      (setq out (cons (list path ids) out))
    )
    (setq used (append used comp))
  )
  (reverse out)
)

(defun tb-low-has (pts x y / hit p)
  (setq hit nil)
  (foreach p pts
    (if (and (< (abs (- (car p) x)) 1e-4) (< (abs (- (cadr p) y)) 1e-4))
      (setq hit T)
    )
  )
  hit
)

;; tb-low-demo checks forks, noding, joins, a dead-end return, a lone line,
;; captured short risers/corners, near-end crossings/contacts, and disconnected
;; sources. Returns T only when every case passes.
(defun tb-low-demo (/ p pts ok v r vb e a b)
  (setq ok T)
  (setq p (tb-low-paths
            (list
              (list 'hi (list '(0.0 0.0 0.0) '(2.0 0.0 0.0) '(4.0 0.0 0.0)))
              (list 'lo (list '(2.0 0.0 0.0) '(2.0 -1.0 0.0) '(4.0 -1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (tb-low-has pts 0.0 0.0) (tb-low-has pts 4.0 -1.0) (not (tb-low-has pts 4.0 0.0)))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo fork failed")))
  (setq p (tb-low-paths
            (list
              (list 'lo (list '(2.0 0.0 0.0) '(2.0 -1.0 0.0) '(4.0 -1.0 0.0)))
              (list 'hi (list '(0.0 0.0 0.0) '(4.0 0.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (tb-low-has pts 0.0 0.0) (tb-low-has pts 2.0 -1.0) (not (tb-low-has pts 4.0 0.0)))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo tee failed")))
  (setq p (tb-low-paths
            (list
              (list 'a (list '(1.0 0.0 0.0) '(0.0 0.0 0.0)))
              (list 'b (list '(1.0 0.0 0.0) '(2.0 1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (= (length pts) 3) (tb-low-has pts 0.0 0.0) (tb-low-has pts 2.0 1.0))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo join failed")))
  (setq p (tb-low-paths
            (list
              (list 'chord (list '(-1.0 0.0 0.0) '(0.0 0.0 0.0) '(4.0 -1.0 0.0) '(5.0 -1.0 0.0)))
              (list 'step (list '(0.0 0.0 0.0) '(0.0 -0.6 0.0) '(2.0 -0.6 0.0)
                                '(2.0 -1.0 0.0) '(4.0 -1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (tb-low-has pts -1.0 0.0) (tb-low-has pts 0.0 -0.6)
           (tb-low-has pts 2.0 -0.6) (tb-low-has pts 5.0 -1.0))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo step failed")))
  (setq p (tb-low-paths
            (list
              (list 'main (list '(0.0 0.0 0.0) '(2.0 0.0 0.0) '(4.0 0.0 0.0)))
              (list 'back (list '(2.0 0.0 0.0) '(1.0 -1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (= (length pts) 5) (tb-low-has pts 1.0 -1.0)
           (tb-low-has pts 4.0 0.0))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo back failed")))
  (setq p (tb-low-paths (list (list 'a (list '(0.0 0.0 0.0) '(1.0 0.0 0.0)))) 0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts (tb-low-has pts 0.0 0.0) (tb-low-has pts 1.0 0.0))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo lone failed")))
  ;; Captured on the reported drawing: a 0.05 riser meets a road vertex.
  ;; Append equality must keep the riser top, not cut diagonally to the road end.
  (setq v (list '(439641.2541563572 2443086.6300970046 0.0)
                '(439641.2541563572 2443087.5300970045 0.0)
                '(439641.2541563572 2443087.6300970046 0.0)
                '(439641.2541563572 2443087.7000970049 0.0)
                '(439641.2541563572 2443087.7500970047 0.0)))
  (setq r (list '(439641.25415636215 2443087.7500970047 0.0)
                '(439643.25415636215 2443087.7900970047 0.0)))
  (setq p (tb-low-paths (list (list 'vert v) (list 'road r)) 0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (setq e (list (car v) (cadr v) (caddr v) (nth 3 v) (car r) (cadr r)))
  (if (and pts (tb-low-has pts (car (nth 4 v)) (cadr (nth 4 v)))
           (equal pts e 1e-6))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo contact failed")))
  ;; The same chain with a 0.0501 last riser keeps the same six vertices.
  (setq vb (list (car v) (cadr v) (caddr v)
                 '(439641.2541563572 2443087.6999970047 0.0) (nth 4 v)))
  (setq p (tb-low-paths (list (list 'vert vb) (list 'road r)) 0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (setq e (list (car vb) (cadr vb) (caddr vb) (nth 3 vb) (nth 4 vb) (cadr r)))
  (if (and pts (tb-low-has pts (car (nth 4 vb)) (cadr (nth 4 vb)))
           (equal pts e 1e-6))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo contact-0501 failed")))
  ;; Captured at Cọc 54: the K98 riser starts on the shoulder's true top and
  ;; its next vertex lies 0.04991 m from the shoulder. Projecting that vertex
  ;; used to split the shoulder 3 mm below the corner, replace the corner with
  ;; the synthetic point, and cut the gap. Keep the true source corner.
  (setq v (list '(439435.504209435428493 2443087.231299863196909 0.0)
                '(439434.754209447710309 2443087.186299862805754 0.0)))
  ;; Extend right so the test traverses the riser, not just its max-X top.
  (setq r (list '(439435.504209435428493 2443087.231299863196909 0.0)
                '(439435.504209435428493 2443087.181299861986190 0.0)
                '(439435.504209435428493 2443087.111299862153828 0.0)
                '(439436.504209435428493 2443087.111299862153828 0.0)))
  (setq p (tb-low-paths (list (list 'shoulder v) (list 'k98 r)
                             (list 'face (cdr r))) 0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (and pts
           (equal pts (cons (cadr v) r) 1e-9)
           (not (tb-low-has pts 439435.501220196544 2443087.231120508630)))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo corner failed")))
  ;; A true crossing near both source ends must still connect the lower arm.
  (setq p (tb-low-paths
            (list
              (list 'road (list '(-0.04 0.0 0.0) '(1.0 0.0 0.0)))
              (list 'cross (list '(0.0 0.04 0.0) '(0.0 -1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (equal pts (list '(0.0 -1.0 0.0) '(0.0 0.0 0.0) '(1.0 0.0 0.0)) 1e-6)
    T
    (progn (setq ok nil) (princ "\ntb-low-demo near-end-cross failed")))
  ;; A merely-near endpoint is not proof of an existing source link.
  (setq p (tb-low-paths
            (list
              (list 'road (list '(0.0 0.0 0.0) '(1.0 0.0 0.0)))
              (list 'near (list '(0.04 0.04 0.0) '(0.04 1.0 0.0))))
            0.05))
  (setq pts (if (= (length p) 1) (car (car p)) nil))
  (if (equal pts (list '(0.04 0.0 0.0) '(1.0 0.0 0.0)) 1e-6)
    T
    (progn (setq ok nil) (princ "\ntb-low-demo near-end-contact failed")))
  ;; Disjoint sources stay separate paths; no vertex bridges the gap.
  (setq p (tb-low-paths
            (list
              (list 'left (list '(-10.0 0.0 0.0) '(0.0 0.0 0.0)))
              (list 'right (list '(5.0 0.0 0.0) '(15.0 0.0 0.0))))
            0.05))
  (setq a (if (= (length p) 2) (car (car p)) nil))
  (setq b (if (= (length p) 2) (car (cadr p)) nil))
  (if (and a b
           (equal a (list '(-10.0 0.0 0.0) '(0.0 0.0 0.0)) 1e-6)
           (equal b (list '(5.0 0.0 0.0) '(15.0 0.0 0.0)) 1e-6))
    T
    (progn (setq ok nil) (princ "\ntb-low-demo disjoint failed")))
  ok
)

(if (vl-catch-all-error-p (vl-catch-all-apply 'tb-low-demo nil))
  (princ "\ntb-low-demo failed")
)

;; tb-lay-col is the layer color. A missing layer is white.
(defun tb-lay-col (lay / rec col)
  (setq rec (if lay (tblsearch "LAYER" lay) nil))
  (setq col (if rec (cdr (assoc 62 rec)) 7))
  (if (not (numberp col)) (setq col 7))
  (setq col (abs col))
  (if (= col 0) 7 col)
)

;; tb-path-poly draws an open LWPOLYLINE on the explicit destination layer.
;; Color sits in the header; tb-poly-data keeps 62 after AcDbPolyline and fails.
(defun tb-path-poly (ed pts col layer / lay elev)
  (if (< (length pts) 2)
    nil
    (progn
      (setq lay (tb-h566-lay layer))
      (setq elev (if ed (cdr (assoc 38 ed)) nil))
      (if (not (numberp col)) (setq col 7))
      (entmake
        (append
          (list (cons 0 "LWPOLYLINE")
                (cons 100 "AcDbEntity")
                (cons 8 lay)
                (cons 62 col)
                (cons 100 "AcDbPolyline")
                (cons 90 (length pts))
                (cons 70 0))
          (if elev (list (cons 38 elev)) nil)
          (apply 'append
            (mapcar (function (lambda (p)
                                (list (cons 10 (list (car p) (cadr p))) (cons 42 0.0))))
                    pts))))
    )
  )
)

;; Compatibility: existing callers keep the low-line destination and arity.
(defun tb-red-poly (ed pts col)
  (tb-path-poly ed pts col "H566_duonghientrang")
)

;; Temporary native timing: no host mutation; MILLISECS may wrap signed 32-bit.
(defun h566-perf (label tick / now elapsed)
  (setq now (getvar "MILLISECS"))
  (if (numberp now)
    (progn
      ;; A singleton list is an already accumulated duration, not a start tick.
      (setq elapsed (if (numberp tick) (- (* 1.0 now) (* 1.0 tick)) (car tick)))
      (if (and elapsed (< elapsed 0.0)) (setq elapsed (+ elapsed 4294967296.0)))
      (if label
        (princ (strcat "\n[H566 time] " label
          (if elapsed (strcat ": " (rtos (/ elapsed 1000.0) 2 3) "s") ""))))))
  ;; nil label accumulates nested work silently, using the same wrap rule.
  (if label now (if (numberp elapsed) elapsed 0.0))
)