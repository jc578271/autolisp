;; Ownership includes the registered marker's drawing space, not only XY.
(defun cp-dap-owner-p (it cen rows / hit row)
  (foreach row rows
    (if (and (equal (car row) cen 1e-6)
             (cp-reg-same-space (car it) (cp-reg-tdot (cadr row))))
      (setq hit T)))
  hit)

;; Entity boxes may touch a station even when the actual hit is outside it.
(defun cp-dap-point-p (pt cen rad / w1 w2)
  (and (<= (distance (cp-reg-xy pt) cen) rad)
       (or (not *GUI-FROM*)
           (and *GUI-WIN*
                (progn
                  (setq w1 (trans (car *GUI-WIN*) 1 0)
                        w2 (trans (cadr *GUI-WIN*) 1 0))
                  (cp-reg-pt-in pt
                    (min (car w1) (car w2)) (min (cadr w1) (cadr w2))
                    (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))))))

;; cp-dap-tag names one source record on a rejection line: handle, layer and the
;; exact box centre. It is one entity read and never scans, computes geometry or
;; changes the drawing.
(defun cp-dap-tag (it / ed)
  (setq ed (if it (h566-read (car it) '(5 8)) nil))
  (strcat (if ed (cdr (assoc 5 ed)) "?")
          " [" (if ed (cdr (assoc 8 ed)) "?") "]"
          " t\U+00E2m=(" (rtos (bc-mid it 0) 2 3) "," (rtos (bc-mid it 1) 2 3) ")")
)

(defun cp-seg-pairs (items / it sa s out)
  (setq out nil)
  (foreach it items
    (setq sa (cp-curve-segs (car it)))
    (if sa
      (foreach s sa (setq out (cons (cons it s) out)))
    )
  )
  out
)

(defun cp-ray-at (pt ang pairs min-d / dx dy best bd px py rec s a b x1 y1 x2 y2 sx sy den tt uu)
  (if (not (numberp min-d)) (setq min-d 1e-4))
  (setq dx (cos ang) dy (sin ang))
  (setq px (car pt) py (cadr pt) best nil bd nil)
  (foreach rec pairs
    (setq s (cdr rec) a (car s) b (cadr s))
    (setq x1 (car a) y1 (cadr a) x2 (car b) y2 (cadr b))
    (setq sx (- x2 x1) sy (- y2 y1))
    (setq den (- (* dx sy) (* dy sx)))
    (if (> (abs den) 1e-12)
      (progn
        (setq tt (/ (- (* (- x1 px) sy) (* (- y1 py) sx)) den))
        (setq uu (/ (- (* (- x1 px) dy) (* (- y1 py) dx)) den))
        (if (and (> tt min-d) (>= uu -1e-6) (<= uu 1.000001)
                 (or (null bd) (< tt bd)))
          (setq bd tt best (car rec))
        )
      )
    )
  )
  (if best (list best bd) nil)
)

(defun cp-item-dist (it pt / s)
  (setq s (vl-catch-all-apply 'vlax-curve-getClosestPointTo (list (car it) pt)))
  (if (and (not (vl-catch-all-error-p s)) (listp s) (cp-xy s) (cp-xy pt))
    (distance (cp-xy pt) (cp-xy s))
    nil
  )
)

;; ponytail: nearest hit only. A farther curve stays out unless the first boundary fails.
(defun cp-pocket (items pt / pairs k ang hit walls far)
  (if (or (null items) (null pt))
    nil
    (progn
      (setq pairs (cp-seg-pairs items))
      (setq walls nil far 0.0 k 0)
      (while (< k 24)
        (setq ang (* k (/ pi 12.0)))
        (setq hit (cp-ray-at pt ang pairs nil))
        (if hit
          (progn
            (if (> (cadr hit) far) (setq far (cadr hit)))
            (if (not (cp-in-grp (car (car hit)) walls))
              (setq walls (cons (car hit) walls))
            )
          )
        )
        (setq k (1+ k))
      )
      (if walls (list walls far) nil)
    )
  )
)

;; Exact native WCS vertices for LINE/straight polyline diagnostics. An unreadable
;; sample makes the whole read unknown; never substitute core OCS/XY coordinates.
(defun cp-dap-audit-points (en / ed flags a b p pts bad)
  (setq ed (entget en) flags (cdr (assoc 70 ed)))
  (cond
    ;; LINE endpoints are WCS; curve parameters measure length, not vertex indices.
    ((equal (cdr (assoc 0 ed)) "LINE")
      (setq a (cdr (assoc 10 ed)) b (cdr (assoc 11 ed)))
      (if (and (cp-xy a) (numberp (caddr a)) (cp-xy b) (numberp (caddr b)))
        (list a b)))
    ((or (equal (cdr (assoc 0 ed)) "LWPOLYLINE")
         (and (= (cdr (assoc 0 ed)) "POLYLINE")
              (numberp flags) (= 0 (logand flags 118))))
      (setq a (vl-catch-all-apply 'vlax-curve-getStartParam (list en))
            b (vl-catch-all-apply 'vlax-curve-getEndParam (list en)))
      (if (and (numberp a) (numberp b) (<= a b)
               (= a (fix a)) (= b (fix b)))
        (progn
          (while (and (not bad) (<= a b))
            (setq p (vl-catch-all-apply 'vlax-curve-getPointAtParam (list en a)))
            (if (and (not (vl-catch-all-error-p p)) (cp-xy p) (numberp (caddr p)))
              (setq pts (cons p pts))
              (setq bad T))
            (setq a (+ a 1.0)))
          (if (not bad) (reverse pts)))))))
