(defun cp-grp-at (items pt / pkt)
  (setq pkt (cp-pocket items pt))
  (if pkt (car pkt) nil)
)

;; ponytail: use every candidate in the scanned zone before choosing the nearest walls.
(defun cp-hit-lays (pt glay tlay live / it ed lay ltab flags color items grp)
  (setq items nil)
  (foreach it live
    (setq ed (h566-read (car it) '(0 8 60)))
    (setq lay (if ed (cdr (assoc 8 ed)) nil))
    (setq ltab (if lay (tblsearch "LAYER" lay) nil))
    (setq flags (if ltab (cdr (assoc 70 ltab)) nil))
    (setq color (if ltab (cdr (assoc 62 ltab)) nil))
    (if (and lay (/= lay "") (numberp flags) (= 0 (logand 5 flags))
             (or (null color) (> color 0))
             (or (null (assoc 60 ed)) (= 0 (cdr (assoc 60 ed))))
             (member (cdr (assoc 0 ed)) (list "LINE" "ARC" "SPLINE" "LWPOLYLINE" "POLYLINE"))
             (not (bc-lay-has lay (list glay tlay "566_CPDG" "566_CPDG_OFF"))))
      (setq items (cons it items))
    )
  )
  (setq grp (cp-grp-at items pt))
  (if grp (cp-ent-lays grp) nil)
)

;; ponytail: a local search sees only top and bottom. The scanned zone must keep the right wall.
(defun cp-source-demo (/ top bot left right outer all near it pt small local full)
  (setq top (list (list (list 10.0 1.0) (list 14.0 1.0))))
  (setq bot (list (list (list 10.0 0.0) (list 14.0 0.0))))
  (setq left (list (list (list 10.0 0.0) (list 10.0 1.0))))
  (setq right (list (list (list 14.0 0.0) (list 14.0 1.0))))
  (setq outer (list (list (list 14.2 0.0) (list 14.2 1.0))))
  (setq all (list (list top 10.0 1.0 14.0 1.0)
                  (list bot 10.0 0.0 14.0 0.0)
                  (list left 10.0 0.0 10.0 1.0)
                  (list right 14.0 0.0 14.0 1.0)
                  (list outer 14.2 0.0 14.2 1.0)))
  (setq pt (list 12.0 0.5) small (list (list 11.0 -0.5) (list 13.0 1.5)) near nil)
  (foreach it all
    (if (bc-meet it small) (setq near (cons it near)))
  )
  (setq local (cp-pocket near pt) full (cp-pocket all pt))
  (and local full
       (= (length (car local)) 2)
       (not (cp-in-grp right (car local)))
       (= (length (car full)) 4)
       (cp-in-grp right (car full))
       (cp-in-grp left (car full))
       (not (cp-in-grp outer (car full))))
)

;; cp-wall-drop keeps only visible curve records that may act as BOUNDARY walls.
;; It reads already gathered records and never gathers, edits or deletes geometry.
(defun cp-wall-drop (recs tlay / out it ed lay ltab flags color)
  (setq out nil)
  (foreach it recs
    (setq ed (if it (h566-read (car it) '(0 8 60)) nil))
    (setq lay (if ed (cdr (assoc 8 ed)) nil))
    (setq ltab (if lay (tblsearch "LAYER" lay) nil))
    (setq flags (if ltab (cdr (assoc 70 ltab)) nil))
    (setq color (if ltab (cdr (assoc 62 ltab)) nil))
    (if (and ed lay (/= lay "")
             (numberp flags) (= 0 (logand 5 flags))
             (or (null color) (> color 0))
             (or (null (assoc 60 ed)) (= 0 (cdr (assoc 60 ed))))
             (member (cdr (assoc 0 ed)) (list "LINE" "ARC" "SPLINE" "LWPOLYLINE" "POLYLINE"))
             (not (bc-lay-has lay (list tlay "566_CPDG" "566_CPDG_LDXKC"
                                        "566_CPDG_TC" "566_CPDG_OFF"
                                        "566_K98_LDXKC" "566_K98_TC"
                                        "566_LOPDAP"))))
      (setq out (cons it out))
    )
  )
  (reverse out)
)

;; cp-out-recs is the pre-run snapshot of the requested result layers.
(defun cp-out-recs (recs lays / out it ed)
  (setq out nil)
  (foreach it recs
    (setq ed (if it (h566-read (car it) '(8)) nil))
    (if (and ed (bc-lay-has (cdr (assoc 8 ed)) lays))
      (setq out (cons it out))
    )
  )
  (reverse out)
)

;; cp-out-buckets assigns pre-run results to their registered station with the
;; one nearest-circle rule and keeps each record's own layer. Unreadable layer
;; or ambiguous ownership refuses instead of licensing a free region.
(defun cp-out-buckets (recs cens rad rows / b out r ed lay)
  (setq out nil)
  (foreach b (cp-k98-buckets recs cens rad rows)
    (foreach r (cddr b)
      (setq ed (h566-read (car r) '(8))
            lay (if ed (cdr (assoc 8 ed)) nil))
      (if lay
        (setq out (cons (list (car b) lay r) out))
        (setq *CP-K98-WHY* "khong-doc-duoc-layer-ket-qua"))
    )
  )
  (if *CP-K98-WHY* nil (reverse out))
)

;; cp-out-at is T when pt is inside or on a pre-run result of the same role,
;; station owner and drawing space. Actual closed-outline segments decide it,
;; so a concave box alone never suppresses. An unreadable outline or an unknown
;; space is not evidence of a free region.
(defun cp-out-at (rows pt role owner it gap / hit row sp1 sp2 segs)
  (setq hit nil)
  (foreach row rows
    (if (and (null hit) (equal (cadr row) role) (equal (car row) owner 1e-6))
      (progn
        (setq sp1 (ltq-space-of (car it))
              sp2 (ltq-space-of (car (caddr row))))
        (if (or (null sp1) (null sp2) (equal sp1 sp2))
          (progn
            (setq segs (cp-curve-segs (car (caddr row))))
            (if (or (null segs) (cp-inside pt segs) (cp-hit pt segs gap))
              (setq hit T)
            )
          )
        )
      )
    )
  )
  hit
)

;; cp-k98-taken is T when this K98 seed already lies in the same role's CPDG
;; outline or an earlier result of this station/space.
(defun cp-k98-taken (rows seed job it)
  (or (cp-out-at rows seed (nth 4 job) (nth 3 job) it 1e-6)
      (cp-out-at rows seed (car job) (nth 3 job) it 1e-6))
)

;; Exact straight native WCS path on the seed plane. Unknown reads/curves/fits
;; refuse; never flatten OCS vertices or invent a closing edge.
(defun cp-dap-path (en z / ed typ flags verts pts ok p)
  (setq ed (entget en) typ (cdr (assoc 0 ed)) flags (cdr (assoc 70 ed))
        pts (cp-dap-audit-points en) ok (and (numberp z) pts))
  (cond
    ((equal typ "LINE") (if (/= (length pts) 2) (setq ok nil)))
    ((and (member typ '("LWPOLYLINE" "POLYLINE"))
          (numberp flags) (= 0 (logand flags 126)))
      (setq verts (h566-polyverts en))
      (if (or (null verts) (/= (length pts) (+ (length verts) (logand flags 1))))
        (setq ok nil))
      (foreach p verts (if (/= (cadr p) 0.0) (setq ok nil)))
      (if (and (= 1 (logand flags 1)) (not (equal (car pts) (car (reverse pts)) 1e-8))) (setq ok nil)))
    (T (setq ok nil)))
  (foreach p pts (if (not (equal (caddr p) z 1e-6)) (setq ok nil)))
  (if ok (mapcar 'cp-xy pts)))

;; cp-out-here is T when this U center already sits in a CPDG outline.
;; Either result layer counts. A fresh outline is not in the pre-run snapshot.
(defun cp-out-here (recs pt / hit it)
  (setq hit nil)
  (if (and pt (numberp (car pt)) (numberp (cadr pt)))
    (foreach it recs
      (if (and it (numberp (nth 1 it)) (numberp (nth 3 it))
               (bc-in pt (list (list (nth 1 it) (nth 2 it))
                               (list (nth 3 it) (nth 4 it)))))
        (setq hit T)
      )
    )
  )
  hit
)

(defun cp-fix-demo (/ a b c gs wide segs ring seeds pairs hitL hitR up low left right bot pkt
                      inner top2 left2 right2 bot2 pkt2)
  (setq a (list "a" (list 0.0 0.0) (list 1.0 0.0)))
  (setq b (list "b" (list 1.0 0.0) (list 1.0 1.0)))
  (setq c (list "c" (list 10.0 0.0) (list 11.0 0.0)))
  (setq gs (cp-join (list a b c) 0.5))
  (setq wide (cp-join (list
                        (list "L" (list 0.0 0.0) (list 0.0 4.0))
                        (list "B" (list 0.0 0.0) (list 4.0 0.0))
                        (list "R" (list 4.0 0.0) (list 4.0 4.0))
                        (list "U" (list 4.0 4.0) (list 0.0 4.0))
                        (list "F" (list 20.0 0.0) (list 21.0 0.0))) 0.5))
  (setq segs (list
               (list (list 0.0 0.0) (list 1.0 0.0))
               (list (list 1.0 0.0) (list 1.0 1.0))
               (list (list 1.0 1.0) (list 0.0 1.0))))
  (setq ring (cp-ring segs 1.5))
  (if (and (= (length gs) 2) (= (length wide) 2) (= (length ring) 4)
           (cp-source-demo)
           (equal (cp-bo-seeds (list 0.2 0.3 0.0)
                               (list (list 0.0 0.0) (list 1.0 1.0))
                               (list (list 0.0 0.0) (list 2.0 2.0)))
                  (list (list 0.2 0.3 0.0)))
           (null (cp-bo-seeds (list 1.5 0.3 0.0)
                              (list (list 0.0 0.0) (list 2.0 2.0))
                              (list (list 0.0 0.0) (list 1.0 1.0))))
           (cp-inside (list 0.5 0.5) ring)
           (cp-hit (list 0.5 0.0) ring 0.01)
           (not (cp-hit (list 0.5 0.5) ring 0.01))
           (cp-ok (list 0.5 0.5) ring nil 0.01)
           (setq seeds (cp-seeds ring nil))
           (> (length seeds) 0)
           (cp-ok (car seeds) ring nil 0.01)
           (setq pairs (list
                         (cons "L" (list (list 0.0 0.0) (list 0.0 1.0)))
                         (cons "R" (list (list 2.0 0.0) (list 2.0 1.0)))))
           (setq hitL (cp-ray-at (list 1.0 0.5) pi pairs nil))
           (setq hitR (cp-ray-at (list 1.0 0.5) 0.0 pairs nil))
           (equal (car hitL) "L")
           (equal (car hitR) "R")
           (equal (cp-bracket (list 0.0 10.0 5.0) 4.0) (list 0.0 5.0))
           (null (cp-bracket (list 0.0) 4.0))
           (null (cp-bracket (list 0.0 5.0 10.0) 5.0))
           (equal (cp-circle-nearest
                    (list (list "far" (list 0.8 0.0)) (list "near" (list 0.3 0.0)))
                    (list 0.0 0.0) 1.0)
                  (list "near" (list 0.3 0.0) 0.3 0.5) 1e-9)
           (null (cp-circle-nearest (list (list "corner" (list 0.8 0.8))) (list 0.0 0.0) 1.0))
           (null (cp-circle-nearest (list (list "zero" (list 0.0 0.0))) (list 0.0 0.0) 0.0))
           (setq up (list (list (list 0.0 1.2) (list 4.0 1.2))))
           (setq low (list (list (list 0.0 1.0) (list 4.0 1.0))))
           (setq left (list (list (list 0.0 0.0) (list 0.0 1.0))))
           (setq right (list (list (list 4.0 0.0) (list 4.0 1.0))))
           (setq bot (list (list (list 0.0 0.0) (list 4.0 0.0))))
           (setq pkt (cp-pocket (list (list up) (list low) (list left) (list right) (list bot)) (list 2.0 0.5)))
           (and pkt (cp-in-grp low (car pkt)) (not (cp-in-grp up (car pkt))))
           (setq inner (list (list (list 0.2 1.0) (list 3.8 1.0))))
           (setq top2 (list (list (list 0.0 2.0) (list 4.0 2.0))))
           (setq left2 (list (list (list 0.0 0.0) (list 0.0 2.0))))
           (setq right2 (list (list (list 4.0 0.0) (list 4.0 2.0))))
           (setq bot2 (list (list (list 0.0 0.0) (list 4.0 0.0))))
           (setq pkt2 (cp-pocket (list (list inner) (list top2) (list left2) (list right2) (list bot2)) (list 2.0 0.5)))
           (and pkt2 (cp-in-grp inner (car pkt2)) (not (cp-in-grp top2 (car pkt2))))
           (equal (cp-item-box (list (list "e" 0.0 1.0 2.0 3.0) (list "f" -1.0 0.0 1.0 4.0)))
                  (list -1.0 0.0 2.0 4.0))
           (equal (cp-union-flat (list 0.0 0.0 1.0 1.0) (list 2.0 -1.0 3.0 0.5))
                  (list 0.0 -1.0 3.0 1.0))
           (equal (cp-u-pt (list "u" 0.0 0.0 4.0 3.0)) (list 2.0 1.5 0.0))
           (null (cp-u-pt (list "flat" 0.0 1.0 4.0 1.0)))
           (null (cp-u-pt (list "thin" 2.0 0.0 2.0 3.0))))
    T
    (progn (princ "\ncp-fix-demo failed") nil)
  )
)

(if (vl-catch-all-error-p (vl-catch-all-apply 'cp-fix-demo nil))
  (princ "\ncp-fix-demo failed")
)

;; cp-wall-items keeps every curve on the role's own source layers, so a short
;; cap that closes the U is not lost to the three-segment U eligibility gate.
;; recs is bc-records for the role: filtering is Lisp-only, never a per-cell gather.
(defun cp-wall-items (recs cbox lays cell / out it ed)
  (setq out nil)
  (if lays
    (progn
      (foreach it recs
        (if (and it (bc-meet it cbox))
          (progn
            (setq ed (h566-read (car it) '(8)))
            (if (and ed (bc-lay-has (cdr (assoc 8 ed)) lays))
              (setq out (cons it out)))
          )
        )
      )
      (if out (reverse out) cell)
    )
  )
)