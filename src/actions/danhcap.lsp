

;; Both drawing buttons share source selection, geometry and one owned lifecycle.
(defun tb-trace-run (clockwise / olderr osmd cmdch picked work
                     p1 p2 flt ss i e ed lay all-lst
                     txtlay cens keep w1 w2
                     uopen fuzz cnt-closed
                     cnt-skip skip-typ cnt-join
                     items pts path seen paths bad perf *tb-low-diag* *tb-clockwise*
                     spec lab outlay aci prior ltab lrec changed ustate *cp-in-err*)

  (setq spec (if clockwise
               (list "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n" "H566_duonghoanthien" 1)
               (list (tb-noi-lab) "H566_duonghientrang" 3)))
  (setq lab (car spec) outlay (cadr spec) aci (caddr spec) *tb-clockwise* clockwise)
  ;; install the handler before any prompt, and never bind the symbol T
  (setq olderr *error*)
  (setq osmd (getvar "OSMODE") cmdch (getvar "CMDECHO") uopen nil)
  (defun *error* (msg)
    (setq *cp-in-err* T *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil)
    (setq *error* olderr)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\n" lab " d\U+1EEBng v\U+00EC l\U+1ED7i: " msg))
    )
    (if (and uopen (= (getvar "CMDACTIVE") 0))
      (progn
        ;; An empty owned group must never U the user's preceding work.
        (setq changed (or (not (equal prior (entlast)))
          (not (equal ltab (if (setq lrec (tblobjname "LAYER" outlay)) (entget lrec))))))
        (setq ustate (cp-undo-close uopen changed T) uopen (car ustate))
        (if (or uopen (and changed (not (cadr ustate))))
          (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn ho\U+00E0n t\U+00E1c nh\U+00F3m; ki\U+1EC3m tra b\U+1EA3n sao."))
      )
    )
    (if (numberp osmd) (setvar "OSMODE" osmd))
    (if (numberp cmdch) (setvar "CMDECHO" cmdch))
    (princ)
  )

  (cond
    ( (or (/= (getvar "CMDACTIVE") 0) (not (cp-undo-ready (getvar "UNDOCTL"))))
      (princ (strcat "\n" lab " c\U+1EA7n host r\U+1EA3nh, UNDO All v\U+00E0 kh\U+00F4ng c\U+00F3 nh\U+00F3m UNDO \U+0111ang m\U+1EDF. Ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc.")) )
    ( (and *GUI-FROM* (or (null (car *GUI-WIN*)) (null (cadr *GUI-WIN*)) (null *GUI-ZONE*)))
      (princ "\nCh\U+01B0a ch\U+1ECDn v\U+00F9ng. Kh\U+00F4ng k\U+1EBB.") )

    ;; ponytail: one list. Enter ends it. Order does not matter.
    ( (progn
        (setq picked (if *GUI-FROM*
                       (tb-lay-list (gui-lay-get lab))
                       (tb-pick-lays (strcat "\n" lab " (c\U+00E1c n\U+00E9t, kh\U+00F4ng c\U+1EA7n th\U+1EE9 t\U+1EF1, Enter \U+0111\U+1EC3 xong): "))))
        (setq work (cp-st-visible-lays picked))
        (null work))
      (princ (strcat "\nCh\U+01B0a ch\U+1ECDn layer n\U+1ED1i. " lab " d\U+1EEBng.")) )
    ( (tb-lays-wild work)
      (alert (strcat "T\U+00EAn layer ch\U+1EE9a k\U+00FD t\U+1EF1 \U+0111\U+1EB7c bi\U+1EC7t m\U+00E0 ssget hi\U+1EC3u l\U+00E0 wildcard."
                     "\n" lab " d\U+1EEBng.")) )
    ( (tb-lays-blocked work nil)
      (alert (strcat "Layer \U+0111ang \U+0111\U+00F3ng b\U+0103ng, \U+0111ang kh\U+00F3a,"
                     "\nho\U+1EB7c kh\U+00F4ng th\U+1EA5y layer trong b\U+1EA3n v\U+1EBD."
                     "\n" lab " d\U+1EEBng.")) )

    ;; -----------------------------------------------------------------------
    ;; the edit
    ( T
      (if *GUI-FROM*
        (setq p1 (car *GUI-WIN*) p2 (cadr *GUI-WIN*))
        (progn
          (setq p1 (getpoint "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t, ho\U+1EB7c Enter \U+0111\U+1EC3 l\U+1EA5y c\U+1EA3 b\U+1EA3n v\U+1EBD: "))
          (if p1
            (setq p2 (getcorner p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: "))
          )
        )
      )
      (if (and p1 (not p2))
        (princ (strcat "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. " lab " d\U+1EEBng."))
        (progn
          (setq perf (h566-perf (if clockwise "bat-dau-duonghoanthien" "bat-dau-danhcap") nil))
          (setq flt (list (cons 0 "LINE,ARC,SPLINE,LWPOLYLINE,POLYLINE")
                          (cons 8 (bc-lay-str work))))
          (if p1
            (setq ss (cp-window-ssget p1 p2
                       '("LINE" "ARC" "SPLINE" "LWPOLYLINE" "POLYLINE") work))
            (setq ss (ssget "X" flt))
          )

          (setq all-lst '() i 0)
          (if ss
            (while (< i (sslength ss))
              (setq e (ssname ss i))
              (if (and (gui-zone-has e) (cp-source-visible-p e))
                (progn
                  (setq lay (cdr (assoc 8 (h566-read e '(0 8)))))
                  (if (bc-lay-has lay work)
                    (setq all-lst (cons e all-lst))
                  )
                )
              )
              (setq i (1+ i))
            )
          )

          (setq perf (h566-perf "quet-net-theo-layer" perf))
          ;; A GUI operation draws only from the captured zone and registered
          ;; station circles with a positive radius; source calibration is not needed.
          (if (and *GUI-FROM* p1 p2)
            (progn
              (setq txtlay (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
              (setq w1 (trans p1 1 0) w2 (trans p2 1 0))
              (setq cens
                (if (and txtlay (numberp *CPDG-RAD*) (> *CPDG-RAD* 0.0))
                  (cp-reg-cens
                    (list (list (min (car w1) (car w2)) (min (cadr w1) (cadr w2)))
                          (list (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))
                    txtlay)
                  nil))
              (setq perf (h566-perf "doc-tam-da-dang-ky" perf))
              (if (null cens)
                (progn
                  (setq all-lst nil)
                  (princ (strcat "\nCh\U+01B0a \U+0111\U+1EE7 l\U+00FD tr\U+00ECnh v\U+00E0 b\U+00E1n k\U+00EDnh cho v\U+00F9ng ch\U+1ECDn. " lab " d\U+1EEBng.")))
                (progn
                  (setq keep nil)
                  (foreach e all-lst
                    (setq ed (vl-catch-all-apply 'bc-ent-box (list e)))
                    (if (and (not (vl-catch-all-error-p ed))
                             (cp-k98-in-circles ed cens *CPDG-RAD*))
                      (setq keep (cons e keep))
                    )
                  )
                  (setq all-lst keep)
                )
              )
            )
          )
          (setq perf (h566-perf "loc-vong-tron-va-COM-box" perf))

          (if (null all-lst)
            (princ (strcat "\nV\U+00F9ng ch\U+1ECDn kh\U+00F4ng c\U+00F3 n\U+00E9t n\U+1ED1i. " lab " d\U+1EEBng."))
            (progn
              (setvar "OSMODE" 0)
              (setvar "CMDECHO" 0)

              ;; ponytail: 0.05 joins ends; only the junction sweep varies.
              ;; A wider gap stays open. Source lines are not deleted.
              (setq fuzz 0.05)
              (setq cnt-closed 0 cnt-skip 0 skip-typ nil cnt-join 0)
              (setq items nil seen nil)
              (foreach e all-lst
                (if (and (= (type e) 'ENAME) (h566-live-p e) (not (member e seen)))
                  (progn
                    (setq seen (cons e seen))
                    (cond
                      ((tb-closed-p e)
                        (setq cnt-closed (1+ cnt-closed)))
                      ((tb-blocked-p e)
                        (setq cnt-skip (1+ cnt-skip)))
                      (T
                        (setq pts (tb-open-pts e))
                        (if pts
                          (setq items (cons (list e pts) items))
                          (progn
                            (setq cnt-skip (1+ cnt-skip))
                            (if (null skip-typ)
                              (setq skip-typ (cdr (assoc 0 (h566-read e '(0 8)))))
                            )
                          )
                        ))
                    )
                  )
                )
              )
              (setq perf (h566-perf "doc-dinh-net" perf))
              (setq *tb-low-diag* T)
              (setq paths (vl-catch-all-apply 'tb-low-paths (list items fuzz)))
              (setq perf (h566-perf "noi-net" perf))
              (if (vl-catch-all-error-p paths)
                (progn
                  (princ (strcat "\n" lab " l\U+1ED7i n\U+1ED1i: " (vl-catch-all-error-message paths)))
                  (setq paths nil)
                )
              )
              (setq bad nil)
              (if paths
                (progn
                  ;; Snapshot full DXF (including TrueColor) before any output edit.
                  (setq prior (entlast)
                        ltab (if (setq lrec (tblobjname "LAYER" outlay)) (entget lrec)))
                  (setq uopen (and (= (getvar "CMDACTIVE") 0)
                                   (cp-undo-ready (getvar "UNDOCTL"))
                                   (cp-cmd (list "_.UNDO" "_Begin"))
                                   (= (getvar "CMDACTIVE") 0)
                                   (= 8 (logand (getvar "UNDOCTL") 8))))
                  (if (null uopen)
                    (progn
                      (setq bad T)
                      (princ "\nCh\U+01B0a m\U+1EDF \U+0111\U+01B0\U+1EE3c nh\U+00F3m ho\U+00E0n t\U+00E1c ri\U+00EAng. Ch\U+01B0a t\U+1EA1o n\U+00E9t."))
                    (foreach path paths
                      (setq ed (tb-prefer-ed (cadr path) picked))
                      (if (null ed)
                        (setq ed (h566-read (car (cadr path)) '(8 38)))
                      )
                      (if (and (h566-fixed-layer outlay aci) (tb-path-poly ed (car path) 256 outlay))
                        (setq cnt-join (1+ cnt-join))
                        (if (null bad)
                          (progn
                            (setq bad T)
                            (princ (strcat "\n" lab " kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c polyline."))
                          )
                        )
                      )
                    )
                  )
                )
              )
              (gui-lay-put lab (cp-gui-join picked))
              (gui-snap-save)

              (if uopen
                (progn
                  (setq changed (or (not (equal prior (entlast)))
                    (not (equal ltab (if (setq lrec (tblobjname "LAYER" outlay)) (entget lrec))))))
                  (setq ustate (cp-undo-close uopen changed bad) uopen (car ustate))
                  (if (and bad (cadr ustate)) (setq cnt-join 0))
                  (if (or uopen (and bad changed (not (cadr ustate))))
                    (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng/ho\U+00E0n t\U+00E1c nh\U+00F3m; ki\U+1EC3m tra b\U+1EA3n sao."))
                )
              )
              (setvar "OSMODE" osmd)
              (setvar "CMDECHO" cmdch)
              (setq *error* olderr)

              (h566-perf "tao-net-luu-cai-dat-Undo" perf)
              (princ (strcat "\n" lab " \U+0111\U+00E3 v\U+1EBD " (itoa cnt-join)
                             " n\U+00E9t m\U+1EDBi t\U+1EEB " (itoa (length items))
                             " n\U+00E9t th\U+1EB3ng, kh\U+00F4ng x\U+00F3a n\U+00E9t c\U+0169, \U+0111\U+1EC3 l\U+1EA1i "
                             (itoa cnt-closed) " \U+0111\U+01B0\U+1EDDng k\U+00EDn, b\U+1ECF qua "
                             (itoa cnt-skip)
                             (if skip-typ (strcat " ki\U+1EC3u " skip-typ) "")
                             "."))
              (princ (strcat "\nN\U+00E9t m\U+1EDBi n\U+1EB1m tr\U+00EAn layer " outlay ". L\U+1EC7nh kh\U+00F4ng \U+0111\U+1ED5i layer hi\U+1EC7n h\U+00E0nh."))
              (if (and (> cnt-join 0) (not uopen) (not bad))
                (princ "\nM\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a."))
            )
          )
        )
      )
    )
  )
  (setq *error* olderr *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil)
  (princ)
)

(defun h566-op-danhcap ()
  (tb-trace-run nil)
)

(defun h566-op-duonghoanthien ()
  (tb-trace-run T)
)
