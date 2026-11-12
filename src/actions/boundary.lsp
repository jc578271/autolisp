

;; UNDOCTL: bit 1 on, bit 2 single-step off, bit 8 no existing group.
(defun cp-undo-ready (ctl)
  (and (= 1 (logand ctl 3)) (= 0 (logand ctl 8)))
)

;; ponytail: all three exit paths share the same owned-group guard.
;; A true second result means U was sent, not that restoration was verified.
(defun cp-undo-close (owned changed discard / sent)
  (setq sent nil)
  (if (and owned (= (getvar "CMDACTIVE") 0)
           (= 8 (logand (getvar "UNDOCTL") 8))
           (cp-cmd (list "_.UNDO" "_End"))
           (= (getvar "CMDACTIVE") 0)
           (= 0 (logand (getvar "UNDOCTL") 8)))
    (progn
      (setq owned nil)
      (if (and changed discard)
        (setq sent (and (cp-cmd (list "_.U")) (= (getvar "CMDACTIVE") 0))))
    )
  )
  (list owned sent)
)

;; cp-bo-run shares the guarded output lifecycle for all material buttons.
;; kind is explicit: "CPDG" traces configured source faces; "K98" uses the
;; actual floor midpoint and native boundary; "DAP" traces Bo K95 source rings.
(defun cp-bo-run (kind / *cp-quiet* olderr osmd cmdch uopen hang cap
                  outlay outlays lays talcheck groundcheck txtlay cens rrows notim cwin
                  p1 p2 box i lay
                  gather inrecs recs cells old-out jobs job it obuck
                  nmiss nleft nmade njob njobs
                  seed cov cell cbox pick pkt grp far bset nnew zoomed oldgap caught
                  vget vtry vneed dapfail
                  chg newlays bad ustate rolled clay keep ltab f70
                  dapt dapph tres)

  (setq *cp-quiet* (equal kind "DAP") olderr *error*)
  (setq osmd (getvar "OSMODE") cmdch (getvar "CMDECHO") clay (getvar "CLAYER"))
  (setq outlays (cond
                  ( (equal kind "K98") (list "566_K98_LDXKC" "566_K98_TC") )
                  ( (equal kind "DAP") (list "H566_K95") )
                  ( T (list "566_CPDG_LDXKC" "566_CPDG_TC"))))
  (setq uopen nil hang nil cap nil vget nil vtry nil vneed nil *cp-in-err* nil)
  (defun *error* (msg)
    (setq *cp-in-err* T)
    (setq *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil *CPDG-FROM* nil)
    (setq *error* olderr)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\nCPDG d\U+1EEBng v\U+00EC l\U+1ED7i: " msg))
    )
    ;; A busy host is reported, not cancelled from an error handler: no
    ;; command, entity, view or undo work runs until the host is idle.
    (if (/= (getvar "CMDACTIVE") 0)
      (princ "\nCPDG c\U+00F2n b\U+1EADn; ch\U+01B0a t\U+1EF1 h\U+1EE7y. Ki\U+1EC3m tra b\U+1EA3n sao tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c.")
      (progn
        (if (numberp oldgap)
          (vl-catch-all-apply 'setvar (list "HPGAPTOL" oldgap))
        )
        (if vneed
          (progn
            (setq vneed nil)
            (if (not (if vget (cp-view-put vget) (cp-zoom-back)))
              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn kh\U+00F4i ph\U+1EE5c khung nh\U+00ECn ban \U+0111\U+1EA7u; ki\U+1EC3m tra b\U+1EA3n v\U+1EBD."))
          )
        )
        ;; Only this run's own group is closed, through the guarded owned
        ;; contract; another open group is never touched.
        (if uopen
          (progn
            (setq chg (or chg (and nmade (> nmade 0))
                          (vl-some '(lambda (name) (tblsearch "LAYER" name)) newlays)))
            (setq ustate (cp-undo-close uopen chg T) uopen (car ustate))
            (if (or uopen (not (cadr ustate)))
              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn ho\U+00E0n t\U+00E1c nh\U+00F3m CPDG; ki\U+1EC3m tra b\U+1EA3n sao tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c."))
          )
        )
      )
    )
    (if (numberp osmd) (setvar "OSMODE" osmd))
    (if (numberp cmdch) (setvar "CMDECHO" cmdch))
    (if (and clay (= (type clay) 'STR)) (setvar "CLAYER" clay))
    (setq *cp-in-err* nil)
    (princ)
  )

  ;; An already-open undo group may belong to another command. CPDG never closes
  ;; it; cp-undo-ready below refuses this run instead.


  (cond
    ( (not (member kind '("CPDG" "K98" "DAP")))
      (princ "\nThao t\U+00E1c bo kh\U+00F4ng h\U+1EE3p l\U+1EC7. Kh\U+00F4ng ch\U+1EA1y l\U+1EC7nh.") )
    ( (not (cp-undo-ready (getvar "UNDOCTL")))
      (princ "\nCPDG c\U+1EA7n UNDO All v\U+00E0 kh\U+00F4ng c\U+00F3 nh\U+00F3m UNDO \U+0111ang m\U+1EDF. CPDG d\U+1EEBng, ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc.") )
    ( T
      (if *GUI-FROM*
        (setq lays (cond
                     ((equal kind "CPDG") (tb-lay-list (gui-lay-get "Bo CPDG")))
                     ((equal kind "DAP") (tb-lay-list (gui-lay-get "Bo K95")))
                     (T (kb-k98-lays))))
        (setq lays (tb-pick-lays
                     (cond
                       ((equal kind "CPDG") "\nCh\U+1ECDn layer Bo CPDG (Enter \U+0111\U+1EC3 xong): ")
                       ((equal kind "DAP") "\nCh\U+1ECDn layer Bo K95 (Enter \U+0111\U+1EC3 xong): ")
                       (T "\nCh\U+1ECDn layer K98 (Enter \U+0111\U+1EC3 xong): "))))
      )
      (cond
        ( (null lays)
          (princ "\nCh\U+01B0a c\U+00F3 layer n\U+00E0o. CPDG d\U+1EEBng.") )
        ( (and (equal kind "DAP")
               (equal (car (setq talcheck (cp-dap-trace-taluy-layers lays))) "err"))
          (princ (strcat "\nBo K95 dừng: " (cadr talcheck))) )
        ( (and (equal kind "DAP")
               (equal (car (setq groundcheck (cp-dap-trace-ground-layers))) "err"))
          (princ (strcat "\nBo K95 dừng: " (cadr groundcheck))) )
        ( (progn
            (setq bad nil)
            (foreach lay outlays
              (setq ltab (tblsearch "LAYER" lay))
              (setq f70 (if ltab (cdr (assoc 70 ltab)) nil))
              (if (and ltab (or (not (numberp f70))
                                (/= 0 (logand 1 f70))
                                (/= 0 (logand 4 f70))))
                (setq bad T)))
            bad)
          (alert "Layer k\U+1EBFt qu\U+1EA3 \U+0111ang \U+0111\U+00F3ng b\U+0103ng ho\U+1EB7c \U+0111ang kh\U+00F3a. CPDG d\U+1EEBng.") )
        ( (or (not (numberp *CPDG-RAD*)) (<= *CPDG-RAD* 0.0))
          (princ "\nCh\U+01B0a nh\U+1EADp b\U+00E1n k\U+00EDnh CPDG. CPDG d\U+1EEBng.") )
        ( (progn
            (setq txtlay (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
            (null txtlay))
          (princ "\nCh\U+01B0a ch\U+1ECDn ch\U+1EEF l\U+00FD tr\U+00ECnh. CPDG d\U+1EEBng.") )
        ( T
            (progn
          (if *GUI-FROM*
            (setq p1 (car *GUI-WIN*) p2 (cadr *GUI-WIN*))
            (setq p1 (getpoint "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t, ho\U+1EB7c Enter \U+0111\U+1EC3 l\U+1EA5y c\U+1EA3 b\U+1EA3n v\U+1EBD: ") p2 nil)
          )
          (setq box nil)
          (if (null p1)
            (progn
              (setq p1 (getvar "EXTMIN") p2 (getvar "EXTMAX"))
              (setq box (list
                          (list (min (car p1) (car p2)) (min (cadr p1) (cadr p2)))
                          (list (max (car p1) (car p2)) (max (cadr p1) (cadr p2)))))
            )
            (progn
              (if (null p2)
                (setq p2 (getcorner p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: "))
              )
              (if (null p2)
                (princ "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. CPDG d\U+1EEBng.")
                (progn
                  (setq p1 (trans p1 1 0) p2 (trans p2 1 0))
                  (setq box (list
                              (list (min (car p1) (car p2)) (min (cadr p1) (cadr p2)))
                              (list (max (car p1) (car p2)) (max (cadr p1) (cadr p2)))))
                )
              )
            )
          )
          (if box
            (progn
              ;; DAP-only clocks. The total starts after the last user input
              ;; (layer lists and window corners), so prompt waiting is omitted.
              ;; Each phase prints the interval since the previous boundary.
              ;; DAP/BOUNDARY is nested inside DAP/bo and DAP/tong: it is never
              ;; added to a phase or counted twice.
              (setq dapt (if (equal kind "DAP") (getvar "MILLISECS") nil)
                    dapph dapt)
              (cp-stage "\U+0111\U+1ECDc n\U+00E9t m\U+1EB7t c\U+1EAFt")
              (setq rrows (cp-reg-dongs box txtlay))
              (setq cens (if rrows (mapcar 'car rrows)))
              (if dapt (setq dapph (h566-perf "DAP/doc-ly-trinh" dapph)))
              (if (null cens)
                (setq notim T)
                (progn
                  ;; The union of the selected circles only gathers walls for
                  ;; BOUNDARY. The circles, not this rectangle, own the U lists.
                  (setq cwin (cp-cens-box cens *CPDG-RAD*))
                  (setq gather (bc-gather cwin nil))
                  (if dapt (setq dapph (h566-perf "DAP/gom-net" dapph)))
                  ;; cadr keeps a line as wide as the window. car drops it as a frame,
                  ;; then no cell covers the U and every seed is skipped.
                  ;; Both the window and the station circle must admit a source
                  ;; record before it can become a wall, cell or old result.
                  (setq inrecs (cp-k98-only-in-circles
                                 (cadr gather) cens *CPDG-RAD*))
                  (if dapt (setq dapph (h566-perf "DAP/loc-vong-tron" dapph)))
                  (setq recs (if (member kind '("CPDG" "DAP")) inrecs
                               (cp-wall-drop inrecs nil)))
                  (if (and dapt (not (equal kind "DAP")))
                    (setq dapph (h566-perf "DAP/loc-tuong-bo" dapph)))
                  (setq cells (if (equal kind "K98") (bc-cells recs) nil))
                  (if dapt (setq dapph (h566-perf "DAP/chia-o" dapph)))
                  ;; K98 needs the pre-run CPDG floors as well as the prior K98
                  ;; exclusions. No generated contour becomes a floor or wall.
                  (setq old-out (cp-out-recs inrecs
                                  (if (equal kind "K98")
                                    (append outlays (list "566_CPDG_LDXKC" "566_CPDG_TC"))
                                    outlays)))
                  (if dapt (setq dapph (h566-perf "DAP/doc-ket-qua-cu" dapph)))
                  (if (equal kind "K98")
                    (setq obuck (cp-out-buckets old-out cens *CPDG-RAD* rrows)))
                  (cp-stage "\U+0111\U+1ECDc U")
                  (setq jobs (cond
                               ( (equal kind "K98")
                                 (if (null *CP-K98-WHY*)
                                   (cp-k98-bot-jobs (cp-role-items nil lays inrecs)
                                                    cens *CPDG-RAD* rrows obuck)) )
                               ( (equal kind "DAP")
                                 (cp-dap-trace-jobs inrecs lays cens *CPDG-RAD* rrows) )
                               ( (equal kind "CPDG")
                                 (cp-cpdg-trace-jobs inrecs lays cens *CPDG-RAD* rrows) )
                               ( T nil)))
                  (if dapt (setq dapph (h566-perf "DAP/doc-U" dapph)))
                  ;; One nearest-circle ownership pass for the pre-run results.
                  ;; Ambiguous ownership refuses before any boundary.
                  (if (and (member kind '("DAP" "CPDG")) jobs)
                    (progn
                      (setq obuck (cp-out-buckets old-out cens *CPDG-RAD* rrows))
                      (if *CP-K98-WHY* (setq jobs nil))))
                  (if dapt (setq dapph (h566-perf "DAP/quyen-ket-qua-cu" dapph)))
                )
              )
              (if (> (length jobs) 2000)
                (progn
                  (setq cap T keep nil i 0)
                  (foreach job jobs
                    (if (< i 2000)
                      (progn
                        (setq keep (cons job keep))
                        (setq i (1+ i))
                      )
                    )
                  )
                  (setq jobs (reverse keep))
                )
              )
              (cond
                ( notim
                  (princ "\nKh\U+00F4ng th\U+1EA5y l\U+00FD tr\U+00ECnh kh\U+1EDBp d\U+00F3ng trong c\U+1EEDa s\U+1ED5. CPDG d\U+1EEBng.") )
                ( (and (equal kind "K98") (null cells))
                  (princ "\nKh\U+00F4ng th\U+1EA5y n\U+00E9t m\U+1EB7t c\U+1EAFt trong c\U+1EEDa s\U+1ED5. CPDG d\U+1EEBng.") )
                ( (null jobs)
                  (if *CP-K98-WHY*
                    (princ (strcat "\nKh\U+00F4ng "
                                   (cond
                                     ((equal kind "DAP") "\U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c tr\U+1EA1m/quy\U+1EC1n s\U+1EDF h\U+1EEFu ngu\U+1ED3n K95: ")
                                     ((equal kind "CPDG") "x\U+00E1c \U+0111\U+1ECBnh ngu\U+1ED3n CPDG: ")
                                     (T "ph\U+00E2n lo\U+1EA1i \U+0111\U+01B0\U+1EE3c object U: "))
                                   *CP-K98-WHY* ". CPDG d\U+1EEBng, ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc."))
                    (princ (cond
                             ((equal kind "DAP") "\nKh\U+00F4ng c\U+00F3 v\U+00F2ng K95 k\U+00EDn h\U+1EE3p l\U+1EC7. Ki\U+1EC3m tra c\U+00E1c layer Bo K95 v\U+00E0 n\U+00E9t kh\U+00E9p trong v\U+00F9ng ch\U+1ECDn.")
                             ((equal kind "CPDG") "\nKh\U+00F4ng c\U+00F3 v\U+00F2ng ngu\U+1ED3n CPDG k\U+00EDn h\U+1EE3p l\U+1EC7 trong v\U+00F9ng ch\U+1ECDn.")
                             ((equal kind "K98") "\nKh\U+00F4ng c\U+00F3 K98 \U+0111\U+1EE7 \U+0111i\U+1EC1u ki\U+1EC7n bo trong c\U+1EEDa s\U+1ED5. CPDG d\U+1EEBng.")
                             (T "\nKh\U+00F4ng c\U+00F3 ngu\U+1ED3n bo h\U+1EE3p l\U+1EC7 trong c\U+1EEDa s\U+1ED5.")))) )
                ( T
                  (progn
                    (setq nmiss 0 nleft 0 nmade 0)
                    ;; ponytail: a missing layer is not a change until creation succeeds.
                    (setq chg nil newlays nil
                          keep outlays)
                    (foreach lay keep
                      (if (null (tblsearch "LAYER" lay)) (setq newlays (cons lay newlays))))
                    (setq uopen (and (cp-undo-ready (getvar "UNDOCTL"))
                                     (= (getvar "CMDACTIVE") 0)
                                     (cp-cmd (list "_.UNDO" "_Begin"))
                                     (= (getvar "CMDACTIVE") 0)
                                     (= 8 (logand (getvar "UNDOCTL") 8))))
                    (setq bad (or (not uopen)
                                  (vl-some '(lambda (lay)
                                              (not (cp-lay lay (cp-mat-aci lay))))
                                           keep)))
                    (setq chg (vl-some '(lambda (name) (tblsearch "LAYER" name)) newlays))
                    (setvar "OSMODE" 0)
                    (setvar "CMDECHO" 0)
                    (vl-catch-all-apply 'setvar (list "CLAYER" "0"))
                    (if dapt (setq dapph (h566-perf "DAP/chuan-bi-Undo-va-lop" dapph)))
                    (if bad
                      (progn
                        (if uopen
                          (princ "\nKh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c layer k\U+1EBFt qu\U+1EA3. CPDG d\U+1EEBng.")
                          (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn m\U+1EDF \U+0111\U+01B0\U+1EE3c nh\U+00F3m UNDO ri\U+00EAng. CPDG kh\U+00F4ng ti\U+1EBFp t\U+1EE5c s\U+1EEDa h\U+00ECnh h\U+1ECDc."))
                        (setq ustate (cp-undo-close uopen chg T) uopen (car ustate))
                        (if (cadr ustate)
                          (princ "\n\U+0110\U+00E3 g\U+1EEDi l\U+1EC7nh U cho nh\U+00F3m CPDG; ki\U+1EC3m tra l\U+1EA1i b\U+1EA3n sao.")
                          (if (or uopen chg)
                            (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn ho\U+00E0n t\U+00E1c nh\U+00F3m CPDG; ki\U+1EC3m tra l\U+1EA1i b\U+1EA3n sao.")))
                      )
                      (progn
                        (setq njob 0 njobs (length jobs))
                        (if (member kind '("DAP" "CPDG"))
                          (foreach job jobs
                            (if (not hang)
                              (progn
                                (setq njob (1+ njob))
                                (cp-stage (strcat "m\U+1EB7t c\U+1EAFt " (itoa njob) "/" (itoa njobs)))
                                (if (cp-dap-trace-taken job obuck)
                                  (setq nleft (1+ nleft))
                                  (progn
                                    (setq tres (cp-dap-trace-make job))
                                    (cond
                                      ((= tres 1) (setq nmade (1+ nmade) chg T))
                                      ((= tres 0)
                                        (setq nmiss (1+ nmiss))
                                        (princ "\nDAP kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c v\U+00F2ng \U+0111\U+00E3 ki\U+1EC3m ch\U+1EE9ng."))
                                      (T
                                        (setq nmiss (1+ nmiss) chg T dapfail T hang T)
                                        (princ "\nDAP kh\U+00F4ng x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c quy\U+1EC1n s\U+1EDF h\U+1EEFu/d\U+1ECDn n\U+00E9t m\U+1EDBi; d\U+1EEBng l\U+01B0\U+1EE3t.")))))))))
                        (if (equal kind "K98")
                          (foreach job jobs
                          (if (not hang)
                            (progn
                              (setq njob (1+ njob))
                              (cp-stage (strcat "\U+0111i\U+1EC3m " (itoa njob) "/" (itoa njobs)))
                              (setq outlay (car job) seed (cadr job) it (caddr job))
                                  (setq cov (if seed (bc-cover seed cells) nil))
                                  (if (and (null cov) it)
                                    (progn
                                      (setq cell (cp-u-near it recs))
                                      (if cell (setq cov (cons cell (bc-union cell))))
                                    )
                                  )
                                  (cond
                                    ( (null seed)
                                      (setq nmiss (1+ nmiss)) )
                                    ( (null cov)
                                      (setq nmiss (1+ nmiss))
                                      (princ (strcat "\nB\U+1ECF qua t\U+00E2m U X=" (rtos (car seed) 2 3)
                                                     " Y=" (rtos (cadr seed) 2 3)
                                                     ", kh\U+00F4ng c\U+00F3 v\U+00F9ng m\U+1EB7t c\U+1EAFt.")) )
                                    ( T
                                      (setq cell (car cov) cbox (bc-union cell))
                                      (cond
                                        ( (not (bc-in seed (bc-grow cbox 1.0)))
                                          (setq nmiss (1+ nmiss))
                                          (princ (strcat "\nB\U+1ECF qua t\U+00E2m U X=" (rtos (car seed) 2 3)
                                                         " Y=" (rtos (cadr seed) 2 3)
                                                         ", ngo\U+00E0i v\U+00F9ng m\U+1EB7t c\U+1EAFt.")) )
                                        ( (cond
                                            ( (equal kind "K98")
                                              (cp-k98-taken obuck seed job it) )
                                            ( T (cp-out-here old-out seed)) )
                                          (setq nleft (1+ nleft)) )
                                        ( T
                                          (setq pick seed)
                                          (cp-stage "t\U+00ECm bao")
                                          (setq pkt (cp-pocket cell pick))
                                          (setq grp (if pkt (car pkt) nil))
                                          (setq far (if pkt (cadr pkt) nil))
                                          (if (null grp)
                                            (setq nmiss (1+ nmiss))
                                            (progn
                                              (setq zoomed nil nnew 0 oldgap nil)
                                              ;; Snapshot once, before the first local zoom, so a
                                              ;; later bo view can never become the "original".
                                              (if (not vtry)
                                                (progn
                                                  (setq vtry T)
                                                  (setq vget (cp-view-get))))
                                              (setq bset (cp-bo-set grp))
                                              (cp-stage "zoom")
                                              ;; A snapshot can restore even a partial zoom + Esc.
                                              (setq vneed (if vget T nil))
                                              (setq zoomed (cp-zoom-pt pick far cbox grp))
                                              (if (and (null vget) zoomed) (setq vneed T))
                                              (setq oldgap (vl-catch-all-apply 'getvar (list "HPGAPTOL")))
                                              (cp-stage "bo")
                                              (setq dapfail nil)
                                              (if (numberp oldgap)
                                                (progn
                                                  (setq caught (vl-catch-all-apply 'setvar (list "HPGAPTOL" 0.0)))
                                                  (if (vl-catch-all-error-p caught)
                                                    (princ "\nKh\U+00F4ng \U+0111\U+1EB7t \U+0111\U+01B0\U+1EE3c dung sai bo. Kh\U+00F4ng t\U+1EF1 n\U+1ED1i khe.")
                                                    (setq nnew (cp-bo-one pick bset outlay))))
                                                (setq nnew (cp-bo-one pick bset outlay)))
                                              (if (/= (getvar "CMDACTIVE") 0) (cp-esc))
                                              (if (numberp oldgap)
                                                (vl-catch-all-apply 'setvar (list "HPGAPTOL" oldgap)))
                                              (setq oldgap nil)
                                              (if (/= (getvar "CMDACTIVE") 0)
                                                (setq hang T)
                                                (if (and (numberp nnew) (> nnew 0))
                                                  (setq nmade (+ nmade nnew))
                                                  (progn
                                                    (setq nmiss (1+ nmiss))
                                                    ;; A cancelled bo may have appended objects;
                                                    ;; keep the owned-group rollback available.
                                                    (if (and (numberp nnew) (< nnew 0))
                                                      (progn
                                                        (setq chg T)
                                                        (princ (strcat "\nBo \U+0111\U+00E3 h\U+1EE7y; c\U+00F2n "
                                                                       (itoa (- 0 nnew))
                                                                       " b\U+1EA3n ghi m\U+1EDBi. Ki\U+1EC3m tra/ho\U+00E0n t\U+00E1c nh\U+00F3m tr\U+01B0\U+1EDBc khi d\U+00F9ng s\U+1ED1 li\U+1EC7u."))))
                                                    (princ (strcat "\nCPDG ch\U+01B0a bo v\U+00F9ng X=" (rtos (car pick) 2 3)
                                                                   " Y=" (rtos (cadr pick) 2 3)
                                                                   ", n\U+00E9t=" (itoa (length grp)) "."))
                                                  )
                                                )
                                              )
                                              ;; Legacy path only: one previous-view return after
                                              ;; bo. A snapshot keeps the loop in the bo windows.
                                              (if (and (null vget) zoomed)
                                                (progn
                                                  (cp-stage "tr\U+1EA3 khung nh\U+00ECn")
                                                  (setq vneed nil)
                                                  (if (not (cp-zoom-back))
                                                    (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn tr\U+1EA3 khung nh\U+00ECn sau bo; ki\U+1EC3m tra b\U+1EA3n v\U+1EBD."))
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
                        (if (and uopen (/= (getvar "CMDACTIVE") 0))
                          (cp-esc)
                        )
                        ;; One restore, still inside the owned group, so one U keeps undoing CPDG.
                        (if vneed
                          (progn
                            (setq vneed nil)
                            (if (not (if vget (cp-view-put vget) (cp-zoom-back)))
                              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn kh\U+00F4i ph\U+1EE5c khung nh\U+00ECn ban \U+0111\U+1EA7u; ki\U+1EC3m tra b\U+1EA3n v\U+1EBD."))
                          )
                        )
                        (if dapt (setq dapph (h566-perf "DAP/tra-khung-nhin" dapph)))
                        (if (and (numberp nmade) (> nmade 0)) (setq chg T))
                        ;; Keep DAP owned cleanup inspectable; removing dots must not auto-undo it.
                        (setq ustate (cp-undo-close uopen chg (and (= nmade 0) (not (equal kind "DAP")))))
                        (setq uopen (car ustate) rolled (cadr ustate))
                        (if dapt (setq dapph (h566-perf "DAP/dong-nhom-Undo" dapph)))
                        (if (= nmade 0)
                          (progn
                            (cond
                              ( rolled
                                (princ (strcat "\nCPDG kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+01B0\U+1EDDng bo n\U+00E0o. \U+0110\U+00E3 g\U+1EEDi l\U+1EC7nh ho\U+00E0n t\U+00E1c nh\U+00F3m c\U+1EE7a l\U+1EA7n ch\U+1EA1y n\U+00E0y;"
                                               " ch\U+01B0a x\U+00E1c nh\U+1EADn kh\U+00F4i ph\U+1EE5c (b\U+1ECF qua " (itoa nmiss) ").")) )
                              ( uopen
                                (princ "\nCPDG kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+01B0\U+1EDDng bo n\U+00E0o. Ch\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m CPDG; ch\U+01B0a t\U+1EF1 ho\U+00E0n t\U+00E1c.") )
                              ( (not chg)
                                (princ "\nCPDG kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+01B0\U+1EDDng bo n\U+00E0o. Kh\U+00F4ng ghi nh\U+1EADn thay \U+0111\U+1ED5i c\U+1EA7n ho\U+00E0n t\U+00E1c; kh\U+00F4ng t\U+1EF1 g\U+1EEDi U.") )
                              ( T
                                (princ "\nCPDG kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+01B0\U+1EDDng bo n\U+00E0o. Ch\U+01B0a x\U+00E1c nh\U+1EADn ho\U+00E0n t\U+00E1c; ki\U+1EC3m tra l\U+1ECBch s\U+1EED tr\U+00EAn b\U+1EA3n sao tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c.") )
                            )
                            (princ "\nKi\U+1EC3m tra l\U+1EA1i b\U+1EA3n v\U+1EBD tr\U+01B0\U+1EDBc khi d\U+00F9ng s\U+1ED1 li\U+1EC7u.")
                          )
                          (progn
                            (if (not *cp-quiet*)
                              (princ (strcat "\n" kind " \U+0111\U+00E3 bo " (itoa nmade)
                                             " \U+0111\U+01B0\U+1EDDng tr\U+00EAn " (cp-gui-join outlays)
                                             ", b\U+1ECF qua " (itoa nmiss)
                                             ", \U+0111\U+1EC3 nguy\U+00EAn " (itoa nleft) ".")))
                            (if uopen
                              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m CPDG; ki\U+1EC3m tra b\U+1EA3n sao tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c.")
                              (if (not *cp-quiet*)
                                (princ "\nM\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a.")))
                          )
                        )
                        (if cap (princ "\n\U+0110\U+00E3 d\U+1EEBng \U+1EDF 2000 m\U+1EB7t c\U+1EAFt."))
                        (if (and hang (not dapfail)) (princ "\nL\U+1EC7nh bo c\U+00F2n treo. CPDG d\U+1EEBng ph\U+1EA7n c\U+00F2n l\U+1EA1i."))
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
  ;; Restore on every normal exit, including a failed output-layer creation.
  (if (numberp osmd) (setvar "OSMODE" osmd))
  (if (numberp cmdch) (setvar "CMDECHO" cmdch))
  (if (and clay (= (type clay) 'STR)) (setvar "CLAYER" clay))
  ;; The total ends after acceptance and every restore above. It contains all
  ;; DAP phases, including the nested DAP/BOUNDARY interval, exactly once.
  (if dapt (h566-perf "DAP/tong" dapt))
  (setq *error* olderr)
  (setq *CPDG-FROM* nil)
  (princ)
)

;; One shared lifecycle; each public command names its material explicitly.
(defun h566-op-cpdg () (cp-bo-run "CPDG"))
(defun h566-op-bok98 () (cp-bo-run "K98"))
(defun h566-op-bolopdap () (cp-bo-run "DAP"))

;; ---- CPDGX: read-only CSV export of 566_CPDG_LDXKC and 566_CPDG_TC with stations. ----

;; cpg-ati is the 1-based index of the first ch in s, or nil.
