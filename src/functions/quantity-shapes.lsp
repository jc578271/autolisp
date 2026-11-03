

;; ltq-shape returns ("ok" (left right)) or ("err" reason). Only a native
;; closed, unfitted, unbulged, simple outline of at least three meaningful
;; vertices in the WCS plane is accepted; nothing is repaired, closed, exploded
;; or flattened. The raw ring is validated before the calculation-only
;; reduction and the reduced ring is validated again, so reduction can never
;; conceal a crossing or a flattening.
(defun ltq-shape (en / obj oname cl res raw vs norm ok item nrm pair why)
  (setq obj (vl-catch-all-apply 'vlax-ename->vla-object (list en)))
  (cond
    ( (or (vl-catch-all-error-p obj) (null obj))
      (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c \U+0111\U+1ED1i t\U+01B0\U+1EE3ng") )
    ( T
      (setq oname (vl-catch-all-apply 'vla-get-ObjectName (list obj)))
      (cond
        ( (vl-catch-all-error-p oname)
          (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c t\U+00EAn \U+0111\U+1ED1i t\U+01B0\U+1EE3ng (ObjectName)") )
        ( (not (member oname (list "AcDbPolyline" "AcDb2dPolyline")))
          (list "err" (strcat "kh\U+00F4ng ph\U+1EA3i LWPOLYLINE/POLYLINE 2D ("
                              (if (= (type oname) 'STR) oname "?") ")")) )
        ( T
          ;; Compare with the documented VLAX True symbol, like tb-closed-p; a
          ;; raw -1 is a different value from what vla-get-Closed returns. A
          ;; failed read is not evidence that the outline is open.
          (setq cl (vl-catch-all-apply 'vla-get-Closed (list obj)))
          (cond
            ( (vl-catch-all-error-p cl)
              (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c tr\U+1EA1ng th\U+00E1i \U+0111\U+00F3ng polyline (Closed)") )
            ( (/= cl :vlax-true)
              (list "err" "polyline kh\U+00F4ng \U+0111\U+00F3ng") )
            ( T
              (setq res (vl-catch-all-apply 'h566-polyverts (list en)))
              (cond
                ( (or (vl-catch-all-error-p res) (null res))
                  (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c \U+0111\U+1EC9nh (polyline \U+0111\U+00E3 fit ho\U+1EB7c l\U+1ED7i ActiveX)") )
                ( T
                  (setq ok T)
                  (foreach item res
                    (if (or (not (listp item)) (not (listp (car item)))
                            (not (numberp (car (car item))))
                            (not (numberp (cadr (car item))))
                            (not (numberp (cadr item))))
                      (setq ok nil)))
                  (cond
                    ( (not ok) (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c \U+0111\U+1EC9nh polyline") )
                    ( T
                      (setq raw (mapcar 'car res))
                      (ltq-log-angles raw)
                      ;; Every raw bulge is checked before any vertex is
                      ;; dropped, so an arc can never be flattened away.
                      (setq ok T)
                      (foreach item res
                        (if (> (abs (cadr item)) 1e-9) (setq ok nil)))
                      (cond
                        ( (not ok)
                          (list "err" "polyline c\U+00F3 cung (bulge)") )
                        ( (setq why (ltq-ring-error raw nil))
                          (list "err" why) )
                        ( T
                          (setq norm (ltq-norm raw))
                          (cond
                            ( (/= (car norm) "ok")
                              (list "err" (cadr norm)) )
                            ( (setq vs (cadr norm) why (ltq-ring-error vs T))
                              (list "err" why) )
                            ( T
                              ;; The WCS XY frame is required; Elevation is never a datum.
                              (setq nrm (vl-catch-all-apply 'h566-read (list en '(210))))
                              (cond
                                ( (or (vl-catch-all-error-p nrm) (not (listp nrm)))
                                  (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c ph\U+00E1p tuy\U+1EBFn polyline") )
                                ( T
                                  (setq nrm (cdr (assoc 210 nrm)))
                                  (if (and nrm
                                           (not (and (<= (abs (car nrm)) 1e-9)
                                                     (<= (abs (cadr nrm)) 1e-9)
                                                     (> (caddr nrm) 0.0))))
                                    (list "err" "m\U+1EB7t ph\U+1EB3ng OCS kh\U+00F4ng h\U+1ED7 tr\U+1EE3")
                                    (progn
                                      (setq pair (ltq-upper-pair vs))
                                      (if (null pair)
                                        (list "err" "c\U+1EA1nh tr\U+00EAn kh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh (bi\U+00EAn tr\U+00E1i/ph\U+1EA3i kh\U+00F4ng t\U+00E1ch \U+0111\U+01B0\U+1EE3c)")
                                        (list "ok" pair)) ) ) ) ) ) ) )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )

;; ltq-col-ys is every registration centre Y in one calibrated X column; the
;; whole registration set bounds a row, not only the scan window.
(defun ltq-col-ys (rows ax / out r)
  (foreach r rows
    (if (and (numberp ax) (numberp (nth 3 r)) (equal (nth 3 r) ax 1e-9))
      (setq out (cons (cadr (car r)) out))
    )
  )
  (reverse out)
)

(defun ltq-band-y-p (band y)
  (and (or (null (car band)) (>= y (car band)))
       (or (null (cadr band)) (<= y (cadr band))))
)

;; ltq-space-of returns one entity's space (OwnerID) or nil when it cannot be
;; established. It never guesses, so an unknown space cannot license a mix.
(defun ltq-space-of (en / obj id cached)
  (if (setq cached (assoc en *LTQ-SPACES*))
    (cdr cached)
    (if en
      (progn
        (setq obj (vl-catch-all-apply 'vlax-ename->vla-object (list en)))
        (if (not (vl-catch-all-error-p obj))
          (setq id (vl-catch-all-apply 'vla-get-OwnerID (list obj))))
        (if (and (not (vl-catch-all-error-p id)) id) id)))))

(defun ltq-local-rows (rows osp / out r sp)
  (foreach r rows
    (setq sp (ltq-space-of (cp-reg-tdot (cadr r))))
    (if (null sp)
      (h566-stop "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c kh\U+00F4ng gian m\U+1EB7t c\U+1EAFt \U+0111\U+00E3 \U+0111\U+0103ng k\U+00FD; kh\U+00F4ng b\U+1ECF qua m\U+1ED1c."))
    (if (and osp sp (equal sp osp)) (setq out (cons r out)))
  )
  (reverse out)
)

;; ltq-tks reads every visible Text TK label in the current space once. An
;; unreadable label cannot be excluded without silently licensing another
;; height, so any failure stops the whole report. The geometry window and
;; radius never filter the labels: one may sit outside them.
(defun ltq-tks (tklays ctab / out lay sel i n en tx it ed bad tick vis
                            select-ms visible-ms align-ms box-ms text-ms)
  (setq select-ms 0.0 visible-ms 0.0 align-ms 0.0 box-ms 0.0 text-ms 0.0)
  (foreach lay tklays
    (setq tick (getvar "MILLISECS"))
    (setq sel (vl-catch-all-apply 'ssget
                (list "X" (list (cons 0 "TEXT,MTEXT")
                                (cons 8 (bc-lay-str (list lay)))
                                (cons 410 ctab)))))
    (setq select-ms (+ select-ms (h566-perf nil tick)))
    (if (vl-catch-all-error-p sel) (setq bad T sel nil))
    (setq i 0 n (if sel (sslength sel) 0))
    (while (< i n)
      (setq en (ssname sel i) tick (getvar "MILLISECS"))
      (setq vis (cp-source-visible-p en))
      (setq visible-ms (+ visible-ms (h566-perf nil tick)))
      (if vis
        (progn
          (setq tick (getvar "MILLISECS")
                tx (vl-catch-all-apply 'kg-text-x-read (list en)))
          (setq align-ms (+ align-ms (h566-perf nil tick)))
          (setq tick (getvar "MILLISECS")
                it (vl-catch-all-apply 'bc-ent-box (list en)))
          (setq box-ms (+ box-ms (h566-perf nil tick)))
          (setq tick (getvar "MILLISECS")
                ed (vl-catch-all-apply 'h566-read (list en '(1 5))))
          (setq text-ms (+ text-ms (h566-perf nil tick)))
          (if (and (not (vl-catch-all-error-p tx)) (numberp tx)
                   (not (vl-catch-all-error-p it)) (listp it)
                   (not (vl-catch-all-error-p ed)) ed)
            (setq out (cons (list tx it en ed) out))
            (setq bad T))))
      (setq i (1+ i))))
  ;; Nested totals partition measured native work, not extra command durations.
  (h566-perf "XH/TextTK/selection" (list select-ms))
  (h566-perf "XH/TextTK/visibility-layer" (list visible-ms))
  (h566-perf "XH/TextTK/alignment" (list align-ms))
  (h566-perf "XH/TextTK/bbox" (list box-ms))
  (h566-perf "XH/TextTK/text-handle" (list text-ms))
  (if bad
    (list "err" "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c m\U+1ED9t Text TK; h\U+1EE7y b\U+00E1o c\U+00E1o, kh\U+00F4ng ghi file")
    (list "ok" (reverse out)))
)