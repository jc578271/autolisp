

;; c:H566DONGTK draws one LINE between each selected registered endpoint pair.
;; It reads only persisted markers: no source scan, no guide rediscovery and no
;; extension. Both dots must be selected in one drawing space. Repeating the
;; command replaces that key's owned GUIDE instead of duplicating it.
(defun h566-op-dongtk (/ olderr osmd cmdch uopen p1 p2 zone recs n done made
                        old en key ustate keys marks m ok)
  (setq olderr *error*)
  (setq osmd (getvar "OSMODE") cmdch (getvar "CMDECHO") uopen nil)
  (defun *error* (msg)
    (setq *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil)
    (setq *error* olderr)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\nV\U+1EBD d\U+00F3ng TK d\U+1EEBng v\U+00EC l\U+1ED7i: " msg)))
    (if (/= (getvar "CMDACTIVE") 0)
      (princ "\nl\U+1EC7nh c\U+00F2n b\U+1EADn; ch\U+01B0a t\U+1EF1 h\U+1EE7y.")
      (if uopen
        (progn
          (setq ustate (cp-undo-close uopen T nil) uopen (car ustate))
          (if uopen
            (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c; ki\U+1EC3m tra n\U+00E9t m\U+1EDBi.")))))
    (if (numberp osmd) (setvar "OSMODE" osmd))
    (if (numberp cmdch) (setvar "CMDECHO" cmdch))
    (princ)
  )
  (if *GUI-FROM*
    (setq p1 (car *GUI-WIN*) p2 (cadr *GUI-WIN*))
    (progn
      (setq p1 (getpoint "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t c\U+1EE7a v\U+00F9ng v\U+1EBD d\U+00F3ng TK: "))
      (if p1 (setq p2 (getcorner p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: ")))
    )
  )
  (cond
    ( (or (null p1) (null p2))
      (princ "\nCh\U+01B0a ch\U+1ECDn v\U+00F9ng. V\U+1EBD d\U+00F3ng TK d\U+1EEBng.") )
    ( T
      (if (not *GUI-FROM*) (setq zone (cp-window-ssget p1 p2 nil nil)))
      ;; A lone dot or tag is not a pair; diagnose instead of pairing by
      ;; proximity. Only complete V2 keys become lines. One decoded scan serves
      ;; both this diagnostic and every key's previous guide lookup below.
      (setq marks (cp-reg-marks))
      (setq recs (cp-reg-recs marks))
      (setq keys nil)
      (foreach m marks
        (if (and (cp-reg-in-zone (caddr m) zone)
                 (not (member (car m) keys)))
          (setq keys (cons (car m) keys))))
      (if (< (length recs) (length keys))
        (princ (strcat "\nB\U+1ECF qua " (itoa (- (length keys) (length recs)))
                       " marker thi\U+1EBFu c\U+1EB7p ho\U+1EB7c tr\U+00F9ng vai.")))
      (cond
        ( (null recs)
          (princ "\nKh\U+00F4ng th\U+1EA5y marker \U+0111\U+0103ng k\U+00FD h\U+1EE3p l\U+1EC7. V\U+1EBD d\U+00F3ng TK d\U+1EEBng.") )
        ;; A protected destination is refused before any owned undo group or
        ;; entity; its flags are not repaired and prior owned GUIDEs stay.
        ( (and (tblsearch "LAYER" "H566_dongtk") (cp-lay-bad "H566_dongtk"))
          (princ "\nLayer H566_dongtk \U+0111ang kh\U+00F3a ho\U+1EB7c \U+0111\U+00F3ng b\U+0103ng. V\U+1EBD d\U+00F3ng TK d\U+1EEBng, ch\U+01B0a t\U+1EA1o n\U+00E9t.") )
        ( T
          (setq made 0 done T)
          (setq uopen (and (member "COMMAND-S" (atoms-family 1))
                           (cp-undo-ready (getvar "UNDOCTL"))
                           (= (getvar "CMDACTIVE") 0)
                           (cp-cmd (list "_.UNDO" "_Begin"))
                           (= (getvar "CMDACTIVE") 0)
                           (= 8 (logand (getvar "UNDOCTL") 8))))
          (if (null uopen)
            (princ "\nCh\U+01B0a m\U+1EDF \U+0111\U+01B0\U+1EE3c nh\U+00F3m ho\U+00E0n t\U+00E1c ri\U+00EAng. V\U+1EBD d\U+00F3ng TK d\U+1EEBng, ch\U+01B0a t\U+1EA1o n\U+00E9t.")
            (progn
              (cp-reg-app)
              ;; One fixed GUIDE layer, created and coloured inside this owned
              ;; group. A failed create/set/readback is never reported as success.
              (setq ok (h566-fixed-layer "H566_dongtk" 2))
              (if (not ok) (setq done nil))
              (foreach en recs
                (if (and ok
                         (cp-reg-in-zone (cp-reg-tdot en) zone)
                         (cp-reg-in-zone (cp-reg-bdot en) zone)
                         (cp-reg-space-p en))
                  (progn
                    (setq key (strcat (cp-reg-stag en) "|" (cp-reg-sguide en)))
                    (setq old (cp-reg-owned-of marks key "GUIDE"))
                    ;; Destination naming is not source provenance: the original
                    ;; source layer still rides in the GUIDE payload.
                    (if (entmake
                          (append
                            (tb-line-data (list (cons 8 "H566_dongtk")
                                                (cons 62 2))
                                          (cp-reg-top en) (cp-reg-bot en))
                            (cp-reg-xdata "GUIDE" (cp-reg-stag en)
                                          (cp-reg-sguide en) (cp-reg-olay en)
                                          (nth 9 en) (nth 12 en)
                                          (cp-reg-top en) (cp-reg-bot en)
                                          (cp-reg-axis en))))
                      (progn
                        (setq made (1+ made))
                        (foreach n old
                          (if (and (h566-live-p n) (/= n (entlast))) (entdel n)))
                      )
                      (setq done nil)
                    )
                  )
                )
              )
              (setq ustate (cp-undo-close uopen (> made 0) nil))
              (setq uopen (car ustate))
              (if (and (not done) ok)
                (princ "\nM\U+1ED9t s\U+1ED1 c\U+1EB7p marker kh\U+00F4ng v\U+1EBD \U+0111\U+01B0\U+1EE3c; ki\U+1EC3m tra n\U+00E9t c\U+00F2n l\U+1EA1i."))
              (if (not ok)
                (princ "\nKh\U+00F4ng t\U+1EA1o ho\U+1EB7c kh\U+00F4ng \U+0111\U+1EB7t \U+0111\U+01B0\U+1EE3c m\U+00E0u layer H566_dongtk. V\U+1EBD d\U+00F3ng TK kh\U+00F4ng ghi nh\U+1EADn th\U+00E0nh c\U+00F4ng."))
              (if uopen
                (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c; ki\U+1EC3m tra n\U+00E9t m\U+1EDBi."))
            )
          )
          (setvar "OSMODE" osmd)
          (setvar "CMDECHO" cmdch)
          (setq *error* olderr)
          (if ok
            (princ (strcat "\nV\U+1EBD d\U+00F3ng TK \U+0111\U+00E3 k\U+1EBB " (itoa made)
                           " n\U+00E9t tr\U+00EAn layer H566_dongtk, m\U+00E0u v\U+00E0ng (ACI 2), ch\U+1EC9 t\U+1EEB marker \U+0111\U+00E3 \U+0110\U+0103ng k\U+00FD. Kh\U+00F4ng \U+0111\U+1ECDc l\U+1EA1i h\U+00ECnh ngu\U+1ED3n, kh\U+00F4ng Extend. M\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m.")))
        )
      )
    )
  )
  (setq *error* olderr)
  (if (numberp osmd) (setvar "OSMODE" osmd))
  (if (numberp cmdch) (setvar "CMDECHO" cmdch))
  (princ)
)