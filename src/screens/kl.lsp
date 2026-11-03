

(defun lt-gui-actions ()
  (gui-tabs)
  (action_tile "f_kl" "(gui-request \"kl\" \"KL\" \"layers\")")
  (action_tile "run" "(gui-request \"kl\" \"\" \"run\")")
  (action_tile "op_quad_coords" "(gui-request \"kl\" \"\" \"quad\")")
)

;; The Tinh KL page stores only its own KL list. Lý trình, Dóng TK and Bán
;; kính come from the one canonical common selection. *LT-* values are derived
;; compatibility aliases for legacy callers, never a second editable source.
(defun lt-gui-seed ()
  (setq *LT-KL* (cp-gui-names *LT-KL*))
  (setq *LT-TEXT* (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
  (if (/= (length *LT-TEXT*) 1) (setq *LT-TEXT* nil))
  (setq *LT-DONG* (tb-lay-list (gui-lay-get "D\U+00F3ng TK")))
  (if (/= (length *LT-DONG*) 1) (setq *LT-DONG* nil))
  (setq *LT-RAD* *CPDG-RAD*)
  (setq *LT-PICK* nil)
)

(defun lt-gui-rows ()
  (list "L\U+00FD tr\U+00ECnh" "D\U+00F3ng TK" "Kho\U+1EA3ng c\U+00E1ch X" "KL" "B\U+00E1n k\U+00EDnh")
)

(defun lt-gui-stat (lab)
  (cond
    ( (= lab "L\U+00FD tr\U+00ECnh") (gui-lay-get "L\U+00FD tr\U+00ECnh") )
    ( (= lab "D\U+00F3ng TK") (gui-lay-get "D\U+00F3ng TK") )
    ( (= lab "Kho\U+1EA3ng c\U+00E1ch X") (gui-dx-text) )
    ( (= lab "KL") (gui-lay-count "KL") )
    ( (= lab "B\U+00E1n k\U+00EDnh") (if (numberp *CPDG-RAD*) (rtos *CPDG-RAD* 2 3) "") )
    ( T "" )
  )
)

(defun lt-gui-fill ()
  (gui-lay-count-fill "f_kl" "KL")
)

;; Quét X/cao độ validates the same common inputs as Tính, then reads only.
;; A missing TK calibration is recovered with the station page's own sample
;; picker; a cancelled or unreadable sample still stops and writes nothing.
(defun lt-gui-quad-run (/ tlay klays tklays tkoff p1 p2 box perf total need lays rows off tko)
  (setq total (getvar "MILLISECS") perf total)
  (setq tlay (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
  (setq klays (cp-gui-names *LT-KL*))
  (setq tklays (tb-lay-list (gui-lay-get "Text TK")))
  (setq tkoff (cpg-tk-off))
  (setq perf (h566-perf "XH/gui-va-hieu-chuan-TextTK" perf))
  (cond
    ( (null tlay)
      (princ "\nCh\U+01B0a ch\U+1ECDn layer ch\U+1EEF l\U+00FD tr\U+00ECnh. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.") )
    ( (null klays)
      (princ "\nCh\U+01B0a ch\U+1ECDn layer KL. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.") )
    ( (null tklays)
      (princ "\nCh\U+01B0a ch\U+1ECDn layer Text TK. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.") )
    ( T
      ;; One signed measurement needs both samples. Ask only for a missing
      ;; row; re-ask both when existing rows no longer measure. A cancelled
      ;; attempt restores both fields and offsets, not a partial sample pair.
      (if (not (numberp tkoff))
        (progn
          (setq lays *GUI-LAY* rows *GUI-ROWS* off *CPDG-OFF* tko *CPDG-TK-OFF*)
          (if (null (gui-src "D\U+00F3ng TK"))
            (setq need (append need (list "D\U+00F3ng TK"))))
          (if (null (gui-src "Text TK"))
            (setq need (append need (list "Text TK"))))
          (if (null need) (setq need (list "D\U+00F3ng TK" "Text TK")))
          (while (and need (gui-field-pick (car need)))
            (setq need (cdr need))
          )
          (if (null need)
            (progn
              (setq tkoff (cpg-tk-off))
              ;; The pick may have selected another Text TK layer.
              (setq tklays (tb-lay-list (gui-lay-get "Text TK")))
              (if (numberp tkoff) (gui-snap-save))
            )
          )
          (if (not (numberp tkoff))
            (setq *GUI-LAY* lays *GUI-ROWS* rows
                  *CPDG-OFF* off *CPDG-TK-OFF* tko))
        )
      )
      (cond
        ( (not (numberp tkoff))
          (princ "\nCh\U+01B0a c\U+00F3 hi\U+1EC7u chu\U+1EA9n Text TK/D\U+00F3ng TK. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.") )
        ( T
          (setq p1 (vl-catch-all-apply 'getpoint
                      (list "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t c\U+1EE7a v\U+00F9ng qu\U+00E9t X/cao \U+0111\U+1ED9: ")))
          (cond
            ( (or (vl-catch-all-error-p p1) (null p1))
              (princ "\nCh\U+01B0a ch\U+1ECDn v\U+00F9ng. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.") )
            ( T
              (setq p2 (vl-catch-all-apply 'getcorner (list p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: ")))
              (if (or (vl-catch-all-error-p p2) (null p2))
                (princ "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. Qu\U+00E9t X/cao \U+0111\U+1ED9 d\U+1EEBng, kh\U+00F4ng ghi file.")
                (progn
                  (setq p1 (trans p1 1 0) p2 (trans p2 1 0))
                  (setq box
                    (list (list (min (car p1) (car p2)) (min (cadr p1) (cadr p2)))
                          (list (max (car p1) (car p2)) (max (cadr p1) (cadr p2)))))
                  (h566-perf "XH/chon-vung" perf)
                  (ltq-report tlay klays tklays box tkoff *CPDG-RAD*)
                )
              )
            )
          )
        )
      )
    )
  )
  (h566-perf "XH/tong-GUI-gom-chon-vung-va-hop-file" total)
  (princ)
)

;; Tính reads the same common station layers and radius as the geometry scans
;; and binds each row to its persisted registration: no Dóng TK layer, sample
;; pair or remembered calibration is consulted.
(defun lt-gui-run (/ p1 p2 box tlay klays perf total)
  (setq total (getvar "MILLISECS") perf total)
  (setq tlay (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
  (setq klays (cp-gui-names *LT-KL*))
  (setq perf (h566-perf "KL/gui-chuan-bi" perf))
  (cond
    ( (null tlay)
      (princ "\nCh\U+01B0a ch\U+1ECDn layer ch\U+1EEF l\U+00FD tr\U+00ECnh. T\U+00EDnh d\U+1EEBng, kh\U+00F4ng ghi file.") )
    ( (null klays)
      (princ "\nCh\U+01B0a ch\U+1ECDn layer KL. T\U+00EDnh d\U+1EEBng, kh\U+00F4ng ghi file.") )
    ( T
      (setq p1 (vl-catch-all-apply 'getpoint
                  (list "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t c\U+1EE7a v\U+00F9ng qu\U+00E9t: ")))
      (cond
        ( (or (vl-catch-all-error-p p1) (null p1))
          (princ "\nCh\U+01B0a ch\U+1ECDn v\U+00F9ng. T\U+00EDnh d\U+1EEBng, kh\U+00F4ng ghi file.") )
        ( T
          (setq p2 (vl-catch-all-apply 'getcorner (list p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: ")))
          (if (or (vl-catch-all-error-p p2) (null p2))
            (princ "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. T\U+00EDnh d\U+1EEBng, kh\U+00F4ng ghi file.")
            (progn
              (setq p1 (trans p1 1 0) p2 (trans p2 1 0))
              (setq box
                (list (list (min (car p1) (car p2)) (min (cadr p1) (cadr p2)))
                      (list (max (car p1) (car p2)) (max (cadr p1) (cadr p2)))))
              (h566-perf "KL/chon-vung" perf)
              (cpg-export tlay klays box *CPDG-RAD*)
            )
          ) )
      ) )
  )
  (h566-perf "KL/tong-GUI-gom-chon-vung-va-hop-file" total)
  (princ)
)

