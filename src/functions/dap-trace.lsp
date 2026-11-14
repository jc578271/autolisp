;; DAP-only source graph. Nodes are exact contacts; no endpoint welding.
(defun cp-dap-trace-edge-eq (a b)
  (or (and (equal (car a) (car b)) (equal (cadr a) (cadr b))) (and (equal (car a) (cadr b)) (equal (cadr a) (car b)))))
(defun cp-dap-trace-add-edge (a b en lay rec edges)
  (cp-dap-trace-atom-add a b (list en lay rec a b) edges))
(defun cp-dap-trace-z (en / pts) (setq pts (cp-dap-audit-points en)) (if pts (caddr (car pts))))
(defun cp-dap-trace-path-edges (rec z edges / en lay ed dxf typ normal pts i p)
  (setq en (car rec) ed (h566-read en '(0 8)) dxf (entget en)
        lay (if ed (cdr (assoc 8 ed))) typ (if dxf (cdr (assoc 0 dxf)))
        normal (if dxf (cdr (assoc 210 dxf)))
        pts (if (and ed (or (equal typ "LINE")
                            (and (member typ '("LWPOLYLINE" "POLYLINE"))
                                 (or (null normal) (equal normal (list 0.0 0.0 1.0) 1e-12)))))
              (cp-dap-path en z)))
  (if pts (foreach p (cp-dap-audit-points en) (if (/= (caddr p) z) (setq pts nil))))
  (if (and ed lay pts)
    (progn
      (setq i 0)
      (while (< i (1- (length pts)))
        (setq edges (cp-dap-trace-add-edge (nth i pts) (nth (1+ i) pts)
                                           en lay rec edges)
              i (1+ i)))
      (list edges T))
    (list edges nil)))
(defun cp-dap-trace-edge-less (a b)
  (or (cp-dap-trace-point-less (car a) (car b))
      (and (equal (car a) (car b)) (cp-dap-trace-point-less (cadr a) (cadr b)))))
(defun cp-dap-trace-on-segment (p a b / ab ap len dot tol)
  ;; Coordinate-scaled rounding bound; never move a source vertex or extend projection.
  (setq ab (tb-v- b a) ap (tb-v- p a) len (tb-dot ab ab) dot (tb-dot ap ab)
        tol (* 8.0 2.220446049250313e-16
              (max (abs (car p)) (abs (cadr p)) (abs (car a)) (abs (cadr a))
                   (abs (car b)) (abs (cadr b)))))
  (and (> len 0.0) (<= (abs (tb-cross ab ap)) (* tol (sqrt len)))
       (>= dot 0.0) (<= dot len)))
(defun cp-dap-trace-contacts (a b c d / r s q den ta tb pa pb p out)
  (setq r (tb-v- b a) s (tb-v- d c) q (tb-v- c a)
        den (tb-cross r s) out nil)
  (foreach p (list a b c d)
    (if (and (cp-dap-trace-on-segment p a b)
             (cp-dap-trace-on-segment p c d) (not (member p out)))
      (setq out (cons p out))))
  (if (and (null out) (/= den 0.0))
    (progn
      (setq ta (/ (tb-cross q s) den) tb (/ (tb-cross q r) den))
      (if (and (>= ta 0.0) (<= ta 1.0) (>= tb 0.0) (<= tb 1.0))
        (progn
          (setq pa (list (+ (car a) (* ta (car r)))
                         (+ (cadr a) (* ta (cadr r))))
                pb (list (+ (car c) (* tb (car s)))
                         (+ (cadr c) (* tb (cadr s)))))
          (if (equal pa pb)
            (setq out (list pa))
            (setq *CP-DAP-WHY* "giao-nut-khong-xac-dinh-so"))))))
  (reverse out))
(defun cp-dap-trace-cut-add (i p cuts / n out row)
  (setq n 0 out nil)
  (foreach row cuts
    (setq out (cons (if (= n i)
                      (if (member p row) row (append row (list p))) row) out)
          n (1+ n)))
  (reverse out))
(defun cp-dap-trace-atom-add (a b src edges / edge hit out old)
  (if (cp-dap-trace-point-less b a)
    (setq edge (list b a (list src)))
    (setq edge (list a b (list src))))
  (if (equal a b) edges
    (progn
      (setq out nil hit nil)
      (foreach old edges
        (if (cp-dap-trace-edge-eq old edge)
          (progn
            (setq hit T)
            (if (not (member src (caddr old)))
              (setq old (list (car old) (cadr old)
                              (append (caddr old) (list src)))))))
        (setq out (cons old out)))
      (if hit (reverse out) (cons edge edges)))))
(defun cp-dap-trace-node (edges / cuts i j n a b x p pts atom src out edge)
  ;; ponytail: station-local pairwise noding is O(E^2); add a spatial index only for dense sections.
  (setq cuts nil)
  (foreach edge edges (setq cuts (append cuts (list (list (car edge) (cadr edge))))))
  (setq i 0 n (length edges))
  (while (and (< i n) (null *CP-DAP-WHY*))
    (setq j (1+ i))
    (while (and (< j n) (null *CP-DAP-WHY*))
      (setq a (nth i edges) b (nth j edges))
      (if (cp-dap-trace-edge-less b a) (setq x a a b b x))
      (foreach p (cp-dap-trace-contacts (car a) (cadr a) (car b) (cadr b))
        (setq cuts (cp-dap-trace-cut-add i p cuts)
              cuts (cp-dap-trace-cut-add j p cuts)))
      (setq j (1+ j)))
    (setq i (1+ i)))
  (setq out nil i 0)
  (foreach edge edges
    (setq pts (vl-sort (nth i cuts) 'cp-dap-trace-point-less))
    (while (cdr pts)
      (setq atom (list (car pts) (cadr pts)))
      (if (not (equal (car atom) (cadr atom)))
        (foreach src (caddr edge)
          (if (and (cp-dap-trace-on-segment (car atom) (nth 3 src) (nth 4 src))
                   (cp-dap-trace-on-segment (cadr atom) (nth 3 src) (nth 4 src)))
            (setq out (cp-dap-trace-atom-add (car atom) (cadr atom) src out))
            (setq *CP-DAP-WHY* "giao-nut-khong-xac-dinh-so"))))
      (setq pts (cdr pts)))
    (setq i (1+ i)))
  (if (null *CP-DAP-WHY*) (reverse out)))
(defun cp-dap-trace-collect (recs lays z / edges rec ed lay got)
  (foreach rec recs
    (setq ed (h566-read (car rec) '(0 8))
          lay (if ed (cdr (assoc 8 ed))))
    (if (and lay (bc-lay-has lay lays))
      (progn
        (setq got (cp-dap-trace-path-edges rec z edges))
        (if (cadr got)
          (setq edges (car got))
          (setq *CP-DAP-WHY* (strcat "nguon-khong-ho-tro " (cp-dap-tag rec)))))))
  (if (null *CP-DAP-WHY*) (cp-dap-trace-node edges)))
;; Try real first-layer anchors in canonical order; a failed tail is not a ring.
;; Keep the full graph and stop at the first clockwise ring in this component.
;; A generated endpoint closure at the canonical anchor is only the last resort:
;; keep it aside and let a later source-closed clockwise ring in the same
;; component win first. Retried anchors still may not cut a tail with a chord.
(defun cp-dap-trace-pick (comp first edges grounds cen marker z cens rad rows / remain hit edge dir walk picked saved savehit admission why)
  (setq remain comp)
  (while (and remain (null picked))
    (setq hit (cp-dap-trace-anchor remain first comp)
          edge (nth (car hit) remain))
    (foreach dir (list (list (car edge) (cadr edge)) (list (cadr edge) (car edge)))
      (if (null picked)
        (progn
          (setq walk (cp-dap-trace-walk (car dir) (cadr dir) edges))
          (if (and (car walk) (< (cp-dap-trace-area (car walk)) 0.0))
            (progn
              ;; A ground-touching outer pocket must not reject another face
              ;; on the same Taluy. Compare only real Taluy atoms of this ring.
              (setq admission (cp-dap-trace-ground-admit (cadr walk) first grounds cen marker z cens rad rows))
              (if (equal (car admission) "ok")
                (if (nth 3 walk)
                  ;; Generated closure is eligible only from the first canonical
                  ;; anchor, and the first saved candidate is never overwritten.
                  (if (and (equal remain comp) (null saved))
                    (setq saved walk savehit hit))
                  (setq picked walk))
                (setq why (cadr admission))))))))
    (if (null picked) (setq remain (vl-remove edge remain))))
  (if picked (list (cadr hit) picked)
    (if saved (list (cadr savehit) saved) (list nil nil why))))
;; cp-dap-trace-taluy-layers keeps exact configured anchors inside Bo K95 sources.
(defun cp-dap-trace-taluy-layers (lays / talays lay why)
  (setq talays (gui-field-layers "Taluy"))
  (if (null talays) (setq why "Chưa chọn layer Taluy cho Bo K95."))
  (foreach lay talays
    (if (null why)
      (cond
        ((null (tblsearch "LAYER" lay))
          (setq why (strcat "Layer Taluy không tồn tại: " lay ".")))
        ((not (bc-lay-has lay lays))
          (setq why (strcat "Layer Taluy chưa có trong Bo K95: " lay "."))))))
  (if why (list "err" why) (list "ok" talays)))

;; Đường hiện trạng is an admission source, never a Bo K95 graph edge.
(defun cp-dap-trace-ground-layers (/ raw lays lay table why)
  (setq raw (gui-lay-get (tb-noi-lab))
        lays (gui-field-layers (tb-noi-lab)))
  (if (or (not (equal (type raw) 'STR)) (= raw "") (null lays)
          (= (substr raw 1 1) ",")
          (vl-string-search ",," raw)
          (and (> (strlen raw) 0) (= (substr raw (strlen raw) 1) ",")))
    (setq why "Ch\U+01B0a ch\U+1ECDn layer \U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng h\U+1EE3p l\U+1EC7."))
  (foreach lay lays
    (if (null why)
      (cond
        ((or (not (equal (type lay) 'STR)) (= lay "") (tb-lay-wild lay))
          (setq why "T\U+00EAn layer \U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng kh\U+00F4ng h\U+1EE3p l\U+1EC7."))
        ((member (strcase lay)
          '("566_CPDG" "566_CPDG_LDXKC" "566_CPDG_TC" "566_CPDG_OFF"
            "566_K98_LDXKC" "566_K98_TC" "H566_K95" "H566_BO"
            "H566_DIEMBO" "H566_VONGTRON" "H566_DONG" "H566_DONGTK"
            "H566_LYTRINH" "H566_BIENK98" "566_LOPDAP"))
          (setq why "Kh\U+00F4ng d\U+00F9ng layer k\U+1EBFt qu\U+1EA3 l\U+00E0m \U+0110\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng."))
        (T
          (setq table (vl-catch-all-apply 'tblsearch (list "LAYER" lay)))
          (cond
            ((or (vl-catch-all-error-p table) (null table))
              (setq why (strcat "Layer \"" lay "\" kh\U+00F4ng t\U+1ED3n t\U+1EA1i.")))
            ((not (cp-lay-visible-p lay))
              (setq why (strcat "Layer \"" lay "\" kh\U+00F4ng hi\U+1EC7n ho\U+1EB7c kh\U+00F4ng th\U+1EC3 d\U+00F9ng l\U+00E0m ngu\U+1ED3n."))))))))
  (if why (list "err" why) (list "ok" lays)))

;; Gather each configured layer through the established captured-scope reader.
(defun cp-dap-trace-ground-records (lays cens rad / out seen lay result it en why)
  (foreach lay lays
    (if (null why)
      (progn
        (setq result (vl-catch-all-apply 'kb-ground-records (list (list lay) cens rad)))
        (cond
          ((vl-catch-all-error-p result)
            (setq why (strcat "Kh\U+00F4ng thu th\U+1EADp \U+0111\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng: " lay ".")))
          ((or (not (listp result)) (not (equal (car result) "ok"))
               (not (listp (cadr result))))
            (setq why (strcat "Kh\U+00F4ng x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng: " lay ".")))
          (T
            (foreach it (cadr result)
              (if (or (not (listp it)) (/= (length it) 5)
                      (not (equal (type (car it)) 'ENAME))
                      (not (vl-every 'numberp (cdr it)))
                      (> (nth 1 it) (nth 3 it)) (> (nth 2 it) (nth 4 it)))
                (setq why (strcat "Ngu\U+1ED3n \U+0111\U+01B0\U+1EDDng hi\U+1EC7n tr\U+1EA1ng kh\U+00F4ng h\U+1EE3p l\U+1EC7: " lay "."))
                (progn
                  (setq en (car it))
                  (if (not (member en seen))
                    (setq seen (cons en seen) out (cons it out)))))))))))
  (if why (list "err" why) (list "ok" (reverse out))))

;; Keep profiles separate so coincident entities remain competing sources.
(defun cp-dap-trace-ground-profiles (x0 x1 grounds cen marker z cens rad rows / *CP-K98-WHY* it bucket space anchor-space result segs plane profiles why w1 w2 window)
  (setq anchor-space (ltq-space-of marker))
  (if (null anchor-space)
    (setq why "Kh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh \U+0111ư\U+1EDDng hi\U+1EC7n tr\U+1EA1ng cùng kh\U+00F4ng gian."))
  (if (and (null why) *GUI-FROM*)
    (if (null *GUI-WIN*)
      (setq why "Kh\U+00F4ng c\U+00F3 cửa sổ chọn đường hiện trạng.")
      (progn
        (setq result (vl-catch-all-apply
                       '(lambda ()
                          (setq w1 (trans (car *GUI-WIN*) 1 0)
                                w2 (trans (cadr *GUI-WIN*) 1 0))
                          (list (list (min (car w1) (car w2)) (min (cadr w1) (cadr w2)))
                                (list (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))) nil))
        (if (vl-catch-all-error-p result)
          (setq why "Kh\U+00F4ng chuẩn hóa được cửa sổ chọn đường hiện trạng.")
          (setq window result)))))
  (foreach it grounds
    (if (and (null why) (<= (nth 1 it) x1) (<= x0 (nth 3 it)))
      (progn
        (setq bucket (cp-k98-buckets (list it) cens rad rows))
        (cond
          (*CP-K98-WHY*
            (setq why "Kh\U+00F4ng x\U+00E1c \U+0111ịnh duy nhất trạm sở hữu đường hiện trạng."))
          ((null bucket)
            (setq why "Kh\U+00F4ng x\U+00E1c \U+0111ịnh trạm sở hữu đường hiện trạng."))
          ((not (equal (caar bucket) cen 1e-6)) nil)
          (T
            (setq space (ltq-space-of (car it)))
            (cond
              ((null space)
                (setq why "Kh\U+00F4ng x\U+00E1c định không gian nguồn đường hiện trạng."))
              ((not (cp-reg-same-space (car it) marker)) nil)
              (T
                (setq result (vl-catch-all-apply 'kb-ground-read (list it)))
                (cond
                  ((or (vl-catch-all-error-p result) (not (listp result))
                       (not (equal (car result) "ok")) (null (cadr result)))
                    (setq why (strcat "Kh\U+00F4ng hỗ trợ hình đường hiện trạng tại X cần kiểm: "
                                      (if (and (listp result) (cadr result)) (cadr result) "khong-doc-duoc"))))
                  (T
                    (setq segs (cadr result) plane (caddr (caar segs)))
                    (if (not (numberp plane))
                      (setq why "Kh\U+00F4ng chứng minh được mặt phẳng nguồn đường hiện trạng.")
                      (if (equal plane z 1e-9)
                        (setq profiles (cons (list (car it) segs) profiles)))))))))))))
  (if why (list "err" why) (list "ok" (reverse profiles) window)))

;; The strict Taluy-above-ground check compares against every source via max Y.
(defun cp-dap-trace-ground-elevation (x profiles cen rad window / profile result count y why)
  (foreach profile profiles
    (setq result (kb-ground-y x (cadr profile) cen rad window))
    (cond
      ((equal (car result) "ok")
        (setq count (1+ (if count count 0))
              y (if (and y (> y (cadr result))) y (cadr result))))
      ((not (equal (cadr result) "tn-khong-phu-X-trong-vung"))
        (setq why (cadr result)))))
  (cond
    (why (list "err" why))
    ((null count) (list "err" "Không có đường hiện trạng phủ X đỉnh Taluy trong vùng chọn."))
    (T (list "ok" y)))
)

;; Compare every tied actual Taluy maximum; horizontal maxima are partitioned
;; at every terrain vertex and checked at interval endpoints and midpoints.
(defun cp-dap-trace-ground-admit (comp lay grounds cen marker z cens rad rows / edge src pt a b top points spans span x0 x1 why result profiles window hit xs profile seg p x mid)
  (foreach edge comp
    (if (vl-some '(lambda (src) (equal (cadr src) lay)) (caddr edge))
      (foreach pt (list (car edge) (cadr edge))
        (if (numberp (cadr pt))
          (if (or (null top) (> (cadr pt) top)) (setq top (cadr pt)))))))
  (if (null top) (setq why "Không đọc được đỉnh hình học Taluy."))
  (foreach edge comp
    (if (and (null why) (vl-some '(lambda (src) (equal (cadr src) lay)) (caddr edge)))
      (progn
        (setq a (car edge) b (cadr edge))
        (foreach pt (list a b)
          (if (and (= (cadr pt) top)
                   (not (vl-some '(lambda (old) (equal (cp-reg-xy old) (cp-reg-xy pt))) points)))
            (setq points (cons pt points))))
        (if (and (= (cadr a) top) (= (cadr b) top) (/= (car a) (car b)))
          (progn
            (setq span (list (min (car a) (car b)) (max (car a) (car b))))
            (if (not (member span spans)) (setq spans (cons span spans))))))))
  (foreach pt points
    (if (null why)
      (progn
        (setq result (vl-catch-all-apply 'cp-dap-point-p (list pt cen rad)))
        (if (or (vl-catch-all-error-p result) (null result))
          (setq why "Đỉnh Taluy ngoài trạm hoặc cửa sổ đã chọn.")
          (progn
            (setq result (cp-dap-trace-ground-profiles (car pt) (car pt) grounds cen marker z cens rad rows))
            (if (equal (car result) "err")
              (setq why (cadr result))
              (progn
                (setq profiles (cadr result) window (caddr result)
                      hit (cp-dap-trace-ground-elevation (car pt) profiles cen rad window))
                (cond
                  ((equal (car hit) "err") (setq why (cadr hit)))
                  ((not (> top (cadr hit)))
                    (setq why "Đỉnh Taluy không cao hơn đường hiện trạng tại cùng X."))))))))))
  (foreach span spans
    (if (null why)
      (progn
        (setq x0 (car span) x1 (cadr span)
              result (cp-dap-trace-ground-profiles x0 x1 grounds cen marker z cens rad rows))
        (if (equal (car result) "err")
          (setq why (cadr result))
          (progn
            (setq profiles (cadr result) window (caddr result) xs (list x0 x1))
            (foreach profile profiles
              (foreach seg (cadr profile)
                ;; A clipped profile may enter the window/circle between samples.
                ;; Require its whole overlapping straight segment inside instead.
                (if (<= (max x0 (min (caar seg) (caadr seg)))
                        (min x1 (max (caar seg) (caadr seg))))
                  (foreach x (list (max x0 (min (caar seg) (caadr seg)))
                                   (min x1 (max (caar seg) (caadr seg))))
                    (if (not (equal (car (kb-ground-y x (list seg) cen rad window)) "ok"))
                      (setq why "Không chứng minh được đường hiện trạng phủ toàn bộ đỉnh ngang trong vùng chọn."))))
                (foreach p seg
                  (if (and (<= x0 (car p) x1) (not (member (car p) xs)))
                    (setq xs (cons (car p) xs))))))
            (setq xs (vl-sort xs '<))
            (while (and xs (null why))
              (setq x (car xs) hit (cp-dap-trace-ground-elevation x profiles cen rad window))
              (cond
                ((equal (car hit) "err") (setq why (cadr hit)))
                ((not (> top (cadr hit)))
                  (setq why "Đỉnh Taluy không cao hơn đường hiện trạng trên toàn bộ đoạn ngang.")))
              (if (and (null why) (cdr xs))
                (progn
                  (setq mid (/ (+ x (cadr xs)) 2.0)
                        hit (cp-dap-trace-ground-elevation mid profiles cen rad window))
                  (cond
                    ((equal (car hit) "err") (setq why (cadr hit)))
                    ((not (> top (cadr hit)))
                      (setq why "Đỉnh Taluy không cao hơn đường hiện trạng trên toàn bộ đoạn ngang.")))))
              (setq xs (cdr xs))))))))
  (if why (list "err" why) (list "ok")))

(defun cp-dap-trace-bucket-job (bucket lays talays grounds cens rad rows / cen marker recs first lay reg row z ed edges comp picked walk job jobs lastwhy edge-src src tagsrc)
  (setq cen (car bucket) first (car talays) recs (cddr bucket) reg nil)
  (foreach row rows
    (if (equal (car row) cen 1e-6) (setq reg (cadr row))))
  (setq marker (if reg (cp-reg-tdot reg)))
  (if (null marker) (setq *CP-DAP-WHY* "khong-co-khong-gian-marker"))
  (foreach rec recs
    (if (and marker (not (cp-reg-same-space (car rec) marker)))
      (setq *CP-DAP-WHY* (strcat "khac-khong-gian " (cp-dap-tag rec)))))
  (foreach rec recs
    (setq ed (h566-read (car rec) '(8)))
    (if (and (null z) ed (bc-lay-has (cdr (assoc 8 ed)) talays))
      (setq z (cp-dap-trace-z (car rec)))))
  (if (null z) (setq *CP-DAP-WHY* "Không có nét Taluy trong trạm."))
  (if (null *CP-DAP-WHY*) (setq edges (cp-dap-trace-collect recs lays z)))
  (if (and (null *CP-DAP-WHY*) (null edges)) (setq *CP-DAP-WHY* "khong-co-canh-nguon"))
  (if (and (null *CP-DAP-WHY*) edges)
    (progn
      ;; Only configured Taluy anchors; later Taluy layers need source-closed rings.
      (foreach lay talays
        (foreach comp (cp-dap-trace-anchor-components edges lay)
          (setq picked (cp-dap-trace-pick comp lay edges grounds cen marker z cens rad rows)
                walk (cadr picked))
          (if (and (car walk) (or (equal lay first) (null (nth 3 walk))))
            (progn
              ;; picked is (anchor walk); used contains real atoms only and
              ;; optional field 6 labels GENERATED closure.
              (setq job (list "H566_K95" (car walk) (car picked) cen
                              (cadr walk) z (nth 3 walk)))
              (if (not (vl-some '(lambda (old) (cp-dap-trace-same-ring (cadr old) (cadr job))) jobs))
                (setq jobs (append jobs (list job)))))
            (progn
              (setq lastwhy (if (nth 2 picked) (nth 2 picked) "Không có vòng K95 khép hợp lệ từ Taluy.") edge-src (car comp) tagsrc nil)
              (foreach src (caddr edge-src)
                (if (and (null tagsrc) (equal (cadr src) lay))
                  (setq tagsrc (nth 2 src))))
              (princ (strcat "\nBỏ qua DAP " (rtos (car cen) 2 3) "," (rtos (cadr cen) 2 3)
                             " Taluy " (if tagsrc (cp-dap-tag tagsrc) lay) ": " lastwhy))))))
      (if (and (null *CP-DAP-WHY*) (null jobs))
        (setq *CP-DAP-WHY* (if lastwhy lastwhy "Không có vòng K95 khép từ Taluy.")))
      jobs)))
(defun cp-dap-trace-jobs (recs lays cens rad rows / talcheck talays gcheck glays gresult grounds ready selected buckets bucket out jobs ed lay rec)
  (setq *CP-DAP-WHY* nil *CP-K98-WHY* nil selected nil out nil ready nil)
  (setq talcheck (cp-dap-trace-taluy-layers lays))
  (if (equal (car talcheck) "ok")
    (setq talays (cadr talcheck))
    (setq *CP-DAP-WHY* (cadr talcheck) *CP-K98-WHY* *CP-DAP-WHY*))
  (if talays
    (progn
      (setq gcheck (cp-dap-trace-ground-layers))
      (if (equal (car gcheck) "ok")
        (progn
          (setq glays (cadr gcheck)
                gresult (cp-dap-trace-ground-records glays cens rad))
          (if (equal (car gresult) "ok")
            (setq grounds (cadr gresult) ready T)
            (setq *CP-DAP-WHY* (cadr gresult) *CP-K98-WHY* *CP-DAP-WHY*)))
        (setq *CP-DAP-WHY* (cadr gcheck) *CP-K98-WHY* *CP-DAP-WHY*))))
  (foreach rec (if ready recs nil)
    (setq ed (h566-read (car rec) '(8)) lay (if ed (cdr (assoc 8 ed))))
    (if (and ed lay (bc-lay-has lay lays)
             (not (bc-lay-has lay (list "566_CPDG" "566_CPDG_LDXKC" "566_CPDG_TC"
               "566_CPDG_OFF" "566_K98_LDXKC" "566_K98_TC" "H566_K95"
               "H566_BO" "H566_DIEMBO" "H566_VONGTRON" "H566_DONG" "H566_LYTRINH"))))
      (setq selected (cons rec selected))))
  (setq buckets (if ready (cp-k98-buckets (reverse selected) cens rad rows)))
  (if *CP-K98-WHY* nil
    (progn
      (foreach bucket buckets
        (setq *CP-DAP-WHY* nil
              jobs (cp-dap-trace-bucket-job bucket lays talays grounds cens rad rows))
        (if jobs
          (setq out (append out jobs))
          (if *CP-DAP-WHY* (princ (strcat "\nB\U+1ECF qua DAP " (rtos (car (car bucket)) 2 3)
                                         "," (rtos (cadr (car bucket)) 2 3) ": " *CP-DAP-WHY*)))))
      (if (and (null out) *CP-DAP-WHY*)
        (setq *CP-K98-WHY* *CP-DAP-WHY*))
      out)))

;; A CPDG face may not borrow an endpoint chord: every ring side must be one of
;; the real noded atoms, with an original source segment covering that atom.
(defun cp-cpdg-trace-source-p (pts atoms / n i a b edge src valid bad why)
  (setq n (length pts) i 0 bad (< n 3)
        why (if (< n 3) "duong-bao-it-hon-ba-dinh" nil))
  (while (and (< i n) (not bad))
    (setq a (nth i pts) b (nth (if (= i (1- n)) 0 (1+ i)) pts)
          edge (cp-dap-trace-edge-at a b atoms) valid nil)
    (if (or (null edge) (null (caddr edge)))
      (setq bad T why "canh-mat-khoi-nguon")
      (progn
        (foreach src (caddr edge)
          (if (and (listp src) (= (type (car src)) 'ENAME)
                   (h566-live-p (car src)) (= (type (cadr src)) 'STR)
                   (listp (nth 2 src))
                   (listp (nth 3 src)) (listp (nth 4 src))
                   (cp-dap-trace-on-segment a (nth 3 src) (nth 4 src))
                   (cp-dap-trace-on-segment b (nth 3 src) (nth 4 src)))
            (setq valid T)))
        (if (null valid) (setq bad T why "khong-co-doan-nguon-hop-le"))))
    (setq i (1+ i)))
  (if (and bad (null *CP-DAP-WHY*)) (setq *CP-DAP-WHY* why))
  (not bad))

;; Remove acyclic tails on a private edge list. Dividers and all cyclic atoms
;; remain; a source endpoint gap is never healed here.
(defun cp-cpdg-trace-degree (p edges / n edge)
  (setq n 0)
  (foreach edge edges
    (if (or (equal p (car edge)) (equal p (cadr edge))) (setq n (1+ n))))
  n)
(defun cp-cpdg-trace-prune (edges / work changed out edge)
  (setq work edges changed T)
  (while (and changed work)
    (setq changed nil out nil)
    (foreach edge work
      (if (or (<= (cp-cpdg-trace-degree (car edge) work) 1)
              (<= (cp-cpdg-trace-degree (cadr edge) work) 1))
        (setq changed T)
        (setq out (cons edge out))))
    (setq work (reverse out)))
  work)

;; Follow one directed half-edge until that exact direction returns. The visit
;; cap is twice the atom count; endpoints are never a closure condition.
(defun cp-cpdg-trace-face (a b edges / start u v next edge i dirs used ring reason area)
  (setq start (list a b) u a v b i 0 dirs nil used nil ring nil reason nil)
  (while (and (< i (* 2 (length edges))) (null reason))
    (cond
      ((and (> i 0) (equal (list u v) start)) (setq reason "closed"))
      ((member (list u v) dirs) (setq reason "directed-edge-repeat"))
      ((null (setq edge (cp-dap-trace-edge-at u v edges)))
        (setq reason "edge-without-source"))
      (T
        (setq dirs (cons (list u v) dirs) used (cons edge used)
              ring (cons u ring) i (1+ i)
              next (cp-dap-trace-next u v edges))
        (if next
          (setq u v v next)
          (setq reason "open-end")))))
  (if (null reason) (setq reason "visit-limit"))
  (setq dirs (reverse dirs) used (reverse used) ring (reverse ring))
  (if (equal reason "closed")
    (progn
      (setq area (cp-dap-trace-area ring))
      (if (or (not (cp-dap-trace-simple-p ring)) (= area 0.0))
        (setq ring nil area nil reason "non-simple-or-zero-area")
        (if (not (cp-cpdg-trace-source-p ring used))
          (setq ring nil area nil reason "unproven-source-edge")))))
  (list ring used area dirs reason))

;; Canonicalize only the start vertex. Keep every real noded vertex in output.
(defun cp-cpdg-trace-canonical (pts / best i p)
  (setq i 0)
  (foreach p pts
    (if (or (null best) (cp-dap-trace-point-less p (nth best pts))) (setq best i))
    (setq i (1+ i)))
  (if best (cp-dap-trace-rotate pts best)))

;; Enumerate each directed face once. The positive exterior and both directions
;; of the same simple loop are not competing candidates.
(defun cp-cpdg-trace-faces (edges / work seen dirs edge dir face ring area used out old)
  (setq *CP-DAP-WHY* nil work (cp-cpdg-trace-prune edges) seen nil out nil)
  (foreach edge work
    (foreach dir (list (list (car edge) (cadr edge))
                       (list (cadr edge) (car edge)))
      (if (and (null *CP-DAP-WHY*) (not (member dir seen)))
        (progn
          (setq face (cp-cpdg-trace-face (car dir) (cadr dir) work)
                dirs (nth 3 face) seen (append seen dirs)
                ring (car face) used (cadr face) area (nth 2 face))
          (if (and ring (< area 0.0))
            (if (not (cp-cpdg-trace-source-p ring used))
              (if (null *CP-DAP-WHY*)
                (setq *CP-DAP-WHY* "canh-khong-co-chung-minh-nguon"))
              (progn
                (setq ring (cp-cpdg-trace-canonical ring) old nil)
                (foreach old out
                  (if (cp-dap-trace-same-ring ring (car old)) (setq old T)))
                (if (not old)
                  (setq out (append out (list (list ring used area dirs)))))))))))
  (if (null *CP-DAP-WHY*) out)))

;; A nested simple ring introduces a hole/multiple boundary, which one output
;; polyline cannot represent faithfully. Boundary points are not interior.
(defun cp-cpdg-trace-point-in-ring (pt ring / n i a b x y cross hit boundary)
  (setq n (length ring) i 0 hit nil boundary nil)
  (while (< i n)
    (setq a (nth i ring) b (nth (if (= i (1- n)) 0 (1+ i)) ring))
    (if (cp-dap-trace-on-segment pt a b) (setq boundary T))
    (if (or (and (<= (cadr a) (cadr pt)) (< (cadr pt) (cadr b)))
            (and (<= (cadr b) (cadr pt)) (< (cadr pt) (cadr a))))
      (progn
        (setq cross (+ (car a) (* (/ (- (cadr pt) (cadr a))
                                   (- (cadr b) (cadr a)))
                                (- (car b) (car a)))))
        (if (< (car pt) cross) (setq hit (not hit)))))
    (setq i (1+ i)))
  (and hit (not boundary)))
(defun cp-cpdg-trace-nested-p (faces / a b pa pb bad)
  (foreach a faces
    (foreach b faces
      (if (and (not (equal (car a) (car b))) (car a) (car b))
        (progn
          (setq pa (car (car a)) pb (car (car b)))
          (if (or (cp-cpdg-trace-point-in-ring pa (car b))
                  (cp-cpdg-trace-point-in-ring pb (car a)))
            (setq bad T)))))
  bad))

;; Largest absolute bounded face wins. Canonical geometry breaks exact-area ties
;; independently of source/layer/entity enumeration order.
(defun cp-cpdg-trace-ring-before (a b / pa pb less done)
  (setq pa a pb b less nil done nil)
  (while (and pa pb (not done))
    (cond
      ((cp-dap-trace-point-less (car pa) (car pb)) (setq less T done T))
      ((cp-dap-trace-point-less (car pb) (car pa)) (setq done T))
      (T (setq pa (cdr pa) pb (cdr pb))))
  (if (and (not done) (null pa) pb) T less)))
(defun cp-cpdg-trace-largest (edges / faces best face area oldarea)
  (setq *CP-DAP-WHY* nil faces (cp-cpdg-trace-faces edges))
  (if (and faces (cp-cpdg-trace-nested-p faces))
    (setq *CP-DAP-WHY* "long-vung-khong-the-bieu-dien-mot-duong-kin"))
  (if (and faces (null *CP-DAP-WHY*))
    (foreach face faces
      (setq area (abs (nth 2 face)) oldarea (if best (abs (nth 2 best)) nil))
      (if (or (null best) (> area oldarea)
              (and (= area oldarea)
                   (cp-cpdg-trace-ring-before (car face) (car best))))
        (setq best face))))
  (if (null *CP-DAP-WHY*) best))

;; Adjacent source U outlines share atoms, but each owns its largest bounded
;; face. A station-wide maximum drops the smaller shoulder beside the roadbed.
(defun cp-cpdg-trace-regions (edges recs lays / faces anchors out rec box face best)
  (setq faces (cp-cpdg-trace-faces edges) anchors (cp-role-items nil lays recs))
  (if (and faces (cp-cpdg-trace-nested-p faces))
    (setq *CP-DAP-WHY* "long-vung-khong-the-bieu-dien-mot-duong-kin"))
  (if (null *CP-DAP-WHY*)
    (if anchors
      (foreach rec anchors
        (setq best nil box (list (list (nth 1 rec) (nth 2 rec))
                                (list (nth 3 rec) (nth 4 rec))))
        (foreach face faces
          (if (and (vl-every '(lambda (p) (bc-in p box)) (car face))
                   (vl-some '(lambda (atom)
                     (vl-some '(lambda (src) (equal (car src) (car rec)))
                              (caddr atom))) (cadr face))
                   (or (null best) (< (nth 2 face) (nth 2 best))
                       (and (= (nth 2 face) (nth 2 best))
                            (cp-cpdg-trace-ring-before (car face) (car best)))))
            (setq best face)))
        (if (and best (not (vl-some '(lambda (old)
                         (cp-dap-trace-same-ring (car old) (car best))) out)))
          (setq out (append out (list (append best (list rec)))))))
      ;; Preserve the seed-free LINE-only selector when there is no source U.
      (if (setq best (cp-cpdg-trace-largest edges)) (setq out (list best)))))
  (if (null *CP-DAP-WHY*) out))

;; One station may produce several source-owned contours, never synthetic edges.
(defun cp-cpdg-trace-bucket-job (bucket lays rows / cen recs reg row marker axis z rec edges faces face owners roles pts x0 x1 p atom src anchor lay jobs)
  (setq cen (car bucket) recs (cddr bucket) reg nil)
  (foreach row rows (if (equal (car row) cen 1e-6) (setq reg (cadr row))))
  (setq marker (if reg (cp-reg-tdot reg))
        axis (if reg (cp-reg-axis-at rows cen))
        z (if reg (caddr (cp-reg-top reg))))
  (cond
    ((null marker) (setq *CP-DAP-WHY* "khong-co-marker-tram"))
    ((not (numberp axis)) (setq *CP-DAP-WHY* "truc-tram-khong-xac-dinh"))
    ((not (numberp z)) (setq *CP-DAP-WHY* "mat-phang-tram-khong-xac-dinh")))
  (foreach rec recs
    (if (null *CP-DAP-WHY*)
      (if (not (cp-reg-same-space (car rec) marker))
        (setq *CP-DAP-WHY* (strcat "khac-khong-gian " (cp-dap-tag rec))))))
  (if (null *CP-DAP-WHY*) (setq edges (cp-dap-trace-collect recs lays z)))
  (if (and (null *CP-DAP-WHY*) edges)
    (progn
      (setq faces (cp-cpdg-trace-regions edges recs lays)
            owners (cp-role-items nil lays recs))
      ;; Classify the complete source population, not whether each face hits TK.
      (if (and (null *CP-DAP-WHY*) (> (length owners) 1))
        (progn
          (setq roles (cp-k98-class owners axis))
          (if *CP-K98-WHY* (setq *CP-DAP-WHY* *CP-K98-WHY*))
          (setq roles (mapcar '(lambda (r) (cons (cadr r) (car r))) roles))))))
  (foreach face (if (null *CP-DAP-WHY*) faces nil)
    (setq pts (car face) x0 (car (car pts)) x1 x0)
    (foreach p (cdr pts)
      (setq x0 (min x0 (car p)) x1 (max x1 (car p))))
    (setq atom (car (cadr face)) src (car (caddr atom))
          anchor (if (nth 4 face) (nth 4 face) (nth 2 src))
          lay (if roles (cdr (assoc (car anchor) roles))
                (if (= (cp-k98-gap x0 x1 axis) 0.0)
                  "566_CPDG_TC" "566_CPDG_LDXKC")))
    (cond
      ((null lay) (setq *CP-DAP-WHY* "khong-xac-dinh-vai-tro-nguon"))
      ((and anchor (cp-cpdg-trace-source-p pts (cadr face)))
        (setq jobs (append jobs (list (list lay pts anchor cen (cadr face) z nil)))))
      (T (setq *CP-DAP-WHY* "khong-co-nguon-thuc-cho-duong-bao"))))
  (if (and (null edges) (null *CP-DAP-WHY*))
    (setq *CP-DAP-WHY* "khong-co-canh-nguon"))
  (if (null *CP-DAP-WHY*) jobs))

(defun cp-cpdg-trace-jobs (recs lays cens rad rows / selected rec ed lay buckets bucket out job)
  (setq *CP-DAP-WHY* nil *CP-K98-WHY* nil selected nil out nil)
  (foreach rec recs
    (setq ed (h566-read (car rec) '(8)) lay (if ed (cdr (assoc 8 ed))))
    (if (and ed lay (bc-lay-has lay lays)
             (not (bc-lay-has lay '(
               "566_CPDG" "566_CPDG_LDXKC" "566_CPDG_TC" "566_CPDG_OFF"
               "566_K98_LDXKC" "566_K98_TC" "H566_K95" "H566_BO"
               "H566_DIEMBO" "H566_VONGTRON" "H566_DONG" "H566_LYTRINH")))
             (cp-source-visible-p (car rec)))
      (setq selected (cons rec selected))))
  (setq buckets (cp-k98-buckets (reverse selected) cens rad rows))
  (if (null *CP-K98-WHY*)
    (foreach bucket buckets
      (if (null *CP-K98-WHY*)
        (progn
          (setq *CP-DAP-WHY* nil job (cp-cpdg-trace-bucket-job bucket lays rows))
          (if job
            (setq out (append out job))
            (if *CP-DAP-WHY*
              (princ (strcat "\nBo CPDG bo qua tram X="
                (rtos (car (car bucket)) 2 3) ", Y="
                (rtos (cadr (car bucket)) 2 3) ": " *CP-DAP-WHY*)))))))
  (if *CP-K98-WHY* nil out)))

(defun cp-dap-trace-normalize (pts / out i n prev p next best changed)
  (if (and pts (equal (car pts) (car (reverse pts))))
    (setq pts (reverse (cdr (reverse pts)))))
  (setq changed T)
  (while (and changed (> (length pts) 3))
    (setq changed nil out nil i 0 n (length pts))
    (while (< i n)
      (setq prev (nth (if (= i 0) (1- n) (1- i)) pts)
            p (nth i pts)
            next (nth (if (= i (1- n)) 0 (1+ i)) pts))
      (if (and (not changed) (cp-dap-trace-on-segment p prev next))
        (setq changed T)
        (setq out (append out (list p))))
      (setq i (1+ i)))
    (if changed (setq pts out)))
  (setq i 0 n (length pts) best nil)
  (while (< i n)
    (if (or (null best) (cp-dap-trace-point-less (nth i pts) (nth best pts)))
      (setq best i))
    (setq i (1+ i)))
  (if best (cp-dap-trace-rotate pts best)))
(defun cp-dap-trace-same-ring (a b)
  (or (equal (cp-dap-trace-normalize a) (cp-dap-trace-normalize b))
      (equal (cp-dap-trace-normalize a)
             (cp-dap-trace-normalize (reverse b)))))
(defun cp-dap-trace-taken (job rows / hit row en pts src)
  (setq src (car (nth 2 job)))
  (foreach row rows
    (if (and (not hit) (equal (car row) (nth 3 job) 1e-6)
             (equal (cadr row) (car job)))
      (progn
        (setq en (car (caddr row)))
        (if (and (cp-reg-same-space en src)
                 (setq pts (cp-dap-path en (nth 5 job)))
                 (cp-dap-trace-same-ring (cadr job) pts))
          (setq hit T))))
  hit))
(defun cp-dap-trace-make (job / lay pts anchor src z ed data before tail en got actual ok cpdg aci)
  (setq lay (car job) pts (cadr job) anchor (nth 2 job) src (car anchor) z (nth 5 job)
        cpdg (member lay '("566_CPDG_LDXKC" "566_CPDG_TC"))
        aci (cp-mat-aci lay) ed (entget src) before (entlast) tail before)
  (while (and tail (entnext tail)) (setq tail (entnext tail)))
  (if (and (= (getvar "CMDACTIVE") 0) ed (cp-dap-trace-simple-p pts)
           (< (cp-dap-trace-area pts) 0.0)
           (or (not cpdg) (and (null (nth 6 job))
                               (cp-cpdg-trace-source-p pts (nth 4 job)))))
    (progn
      (setq data (append (list (cons 0 "LWPOLYLINE") (cons 100 "AcDbEntity")
                               (cons 8 lay) (cons 62 aci))
                         (if (assoc 67 ed) (list (assoc 67 ed)))
                         (if (assoc 410 ed) (list (assoc 410 ed)))
                         (list (cons 100 "AcDbPolyline") (cons 90 (length pts))
                               (cons 70 1) (cons 38 z) (cons 210 (list 0.0 0.0 1.0)))
                         (mapcar '(lambda (p) (cons 10 p)) pts)))
      (setq data (entmake data) en (entlast))
      ;; A failed make or extra appended entity is not proof of cleanup ownership.
      (if (and data tail en (not (equal en before)) (h566-live-p en)
               (equal (entnext tail) en) (null (entnext en)))
        (progn
          (setq got (entget en)
                actual (cp-dap-path en z)
                ok (and got
                        (equal (cdr (assoc 0 got)) "LWPOLYLINE")
                        (equal (cdr (assoc 8 got)) lay)
                        (equal (cdr (assoc 62 got)) aci)
                        (numberp (cdr (assoc 70 got)))
                        (= 1 (logand 1 (cdr (assoc 70 got))))
                        (equal (cdr (assoc 38 got)) z)
                        (cp-reg-same-space en src)
                        (equal actual (append pts (list (car pts))))
                        (or (not cpdg)
                            (and (null (nth 6 job))
                                 (cp-cpdg-trace-source-p pts (nth 4 job))))))
          (if ok
            (progn
              (if (nth 6 job)
                (princ (strcat "\nDAP n\U+1ED1i b\U+1ED5 sung cu\U+1ED1i-\U+0111\U+1EA7u [endpoint-final-to-first; kh\U+00F4ng ph\U+1EA3i n\U+00E9t ngu\U+1ED3n]: ("
                  (rtos (car (nth 1 (nth 6 job))) 2 8) "," (rtos (cadr (nth 1 (nth 6 job))) 2 8)
                  ")->(" (rtos (car (nth 2 (nth 6 job))) 2 8) "," (rtos (cadr (nth 2 (nth 6 job))) 2 8)
                  "), L=" (rtos (nth 3 (nth 6 job)) 2 10))))
              1)
            (progn
              (if (and (= (getvar "CMDACTIVE") 0) (h566-live-p en)) (entdel en))
              (if (h566-live-p en) -1 0))))
        (if (or (null en) (equal en before)) 0 -1)))
    0))
