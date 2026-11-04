

;; h566-fixed-layer ensures one dedicated output layer exists and its visible
;; colour is exactly aci. Only that layer record's colour changes; flags, state
;; and every other property stay as they are. A missing layer is created (the
;; caller owns the undo group). nil means unusable, so the caller must not
;; report success.
(defun h566-fixed-layer (layer aci / rec obj made col tc meth)
  (if (null (tblsearch "LAYER" layer))
    (cp-lay layer aci)
  )
  (if (cp-lay-bad layer)
    nil
    (progn
      (setq rec (tblobjname "LAYER" layer))
      (setq obj (if rec (vl-catch-all-apply 'vlax-ename->vla-object (list rec))))
      (if (or (null obj) (vl-catch-all-error-p obj))
        nil
        (progn
          (setq made (vl-catch-all-apply 'vla-put-Color (list obj aci)))
          (setq col (vl-catch-all-apply 'vla-get-Color (list obj)))
          (setq tc (vl-catch-all-apply 'vla-get-TrueColor (list obj)))
          (setq meth (if (or (null tc) (vl-catch-all-error-p tc))
                       nil
                       (vl-catch-all-apply 'vla-get-ColorMethod (list tc))))
          (if (or (vl-catch-all-error-p made)
                  (vl-catch-all-error-p col)
                  (/= col aci)
                  (not (equal meth 195)))
            nil
            T))))))

(defun kb-extend-run (side-mode / olderr osmd cmdch uopen lay lays badch wc ltab f70
                     p1 p2 w1 w2 whole box cl sa
                     items it txtlay cens rrows sides pr sb
                     cnt-skip cnt-draw specs done ground-lays ground-result ground-records ground-check top
                     todo en mode ustate opname buckets b row owners chains ch elig raw sgn sg vs
                     dest dflag src-ed prior newent owned made status moved failed lbad
                     k95 rings k95why other cands cd pd srcz nbot side sp src *CP-DAP-WHY*)

  ;; install the handler before any prompt, and never bind the symbol T
  (setq opname (if (= side-mode "sides") "m\U+1EDF r\U+1ED9ng bi\U+00EAn K98" "m\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98")
        olderr *error*)
  (setq osmd (getvar "OSMODE") cmdch (getvar "CMDECHO") uopen nil)
  (defun *error* (msg)
    (setq *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil)
    (setq *error* olderr)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\n" opname " d\U+1EEBng v\U+00EC l\U+1ED7i: " msg))
    )
    ;; A busy host is reported, not cancelled from an error handler: no
    ;; command, entity, view or undo work runs until the host is idle.
    (if (/= (getvar "CMDACTIVE") 0)
      (princ "\nl\U+1EC7nh c\U+00F2n b\U+1EADn; ch\U+01B0a t\U+1EF1 h\U+1EE7y. Ki\U+1EC3m tra b\U+1EA3n sao tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c.")
      (progn
        (if (numberp mode)
          (vl-catch-all-apply 'setvar (list "TRIMEXTENDMODE" mode))
        )
        ;; Bottom result parts belong to this run only; sides keeps its copies.
        (if (not (equal side-mode "sides"))
          (foreach en made
            (if (and en (h566-live-p en)) (entdel en)))
        )
        ;; Only a group this run opened, and only once the host is idle.
        (if uopen
          (progn
            (setq ustate (cp-undo-close uopen T nil) uopen (car ustate))
            (if uopen
              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c c\U+1EE7a l\U+1EC7nh; ki\U+1EC3m tra b\U+1EA3n sao."))
          )
        )
      )
    )
    (if (numberp osmd) (setvar "OSMODE" osmd))
    (if (numberp cmdch) (setvar "CMDECHO" cmdch))
    (princ)
  )

  (cond

    ;; GUI and command line read the one K98 layer list.
    ( (progn
        (setq lays nil)
        (if *GUI-FROM*
          (setq lays (kb-k98-lays))
          (setq lays (tb-pick-lays "\nCh\U+1ECDn layer K98 (Enter \U+0111\U+1EC3 xong): "))
        )
        (null lays))
      (princ (strcat "\nCh\U+01B0a ch\U+1ECDn layer K98. " opname " d\U+1EEBng.")) )

    ;; a wildcard inside the layer name would make ssget match more than the
    ;; user asked for, and no escaper is written here
    ( (progn
        (setq badch nil)
        (foreach lay lays
          (foreach wc (list "|" "," "*" "?" "`")
            (if (and lay (vl-string-search wc lay))
              (setq badch wc))
          )
        )
        badch)
      (alert (strcat "T\U+00EAn layer ch\U+1EE9a k\U+00FD t\U+1EF1 \U+0111\U+1EB7c bi\U+1EC7t m\U+00E0 ssget hi\U+1EC3u l\U+00E0 wildcard."
                     "\n" opname " d\U+1EEBng.")) )

    ;; a frozen layer cannot be edited, and neither can a locked one
    ( (progn
        (setq badch nil)
        (foreach lay lays
          (setq ltab (tblsearch "LAYER" lay))
          (if (not ltab)
            (setq badch T)
            (progn
              (setq f70 (cdr (assoc 70 ltab)))
              (if (or (not (numberp f70))
                      (/= 0 (logand 1 f70))
                      (/= 0 (logand 4 f70)))
                (setq badch T))
            )
          )
        )
        badch)
      (alert (strcat "Layer \U+0111ang \U+0111\U+00F3ng b\U+0103ng, \U+0111ang kh\U+00F3a,"
                     "\nho\U+1EB7c kh\U+00F4ng th\U+1EA5y layer trong b\U+1EA3n v\U+1EBD."
                     "\n" opname " d\U+1EEBng.")) )

    ;; Sides alone require one explicit readable ground layer, never a fallback.
    ;; Locked visible ground is read only and needs no layer-state changes.
    ( (and (= side-mode "sides")
           (progn
             (setq ground-lays (tb-lay-list
               (gui-lay-get "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn")))
             (or (/= (length ground-lays) 1)
                 (not (equal (car ground-lays)
                   (gui-lay-get "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn")))
                 (not (cp-lay-visible-p (car ground-lays))))))
      (princ "\nChon dung mot layer Duong tu nhien dang hien truoc khi mo rong bien K98. Chua sua hinh hoc.") )

    ;; CPDG radius and the PLD sample pair decide every candidate. No radius
    ;; means no geometry and no whole-drawing gather.
    ( (or (not (numberp *CPDG-RAD*)) (<= *CPDG-RAD* 0.0))
      (princ (strcat "\nCh\U+01B0a nh\U+1EADp b\U+00E1n k\U+00EDnh CPDG. " opname " d\U+1EEBng.")) )

    ( (progn
        (setq txtlay (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
        (null txtlay))
      (princ (strcat "\nCh\U+01B0a ch\U+1ECDn ch\U+1EEF l\U+00FD tr\U+00ECnh. " opname " d\U+1EEBng.")) )


    ;; -----------------------------------------------------------------------
    ;; the edit
    ( T
      (if (null txtlay)
        (princ (strcat "\nCh\U+01B0a ch\U+1ECDn ch\U+1EEF l\U+00FD tr\U+00ECnh. " opname " d\U+1EEBng."))
        (progn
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
        (princ (strcat "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. " opname " d\U+1EEBng."))
        (progn
          ;; The picked window selects station anchors in WCS, as in c:CPDG.
          ;; Source bottoms are filtered by those station circles, not the window.
          (setq whole (null p1) box nil)
          (if whole
            (progn
              (setq p1 (getvar "EXTMIN") p2 (getvar "EXTMAX"))
              (setq box (list
                          (list (min (car p1) (car p2)) (min (cadr p1) (cadr p2)))
                          (list (max (car p1) (car p2)) (max (cadr p1) (cadr p2))))))
            (progn
              (setq w1 (trans p1 1 0) w2 (trans p2 1 0))
              (setq box (list
                          (list (min (car w1) (car w2)) (min (cadr w1) (cadr w2)))
                          (list (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))))
          )
          ;; One station circle owns each bottom; the window only chose which
          ;; lý trình anchors are in play. Anchors come first so source objects
          ;; are filtered by circle (bounding box only) before any detailed work.
          (setq specs '() sides '() cnt-skip 0)
          (setq rrows (cp-reg-dongs box txtlay))
          (setq cens (if rrows (mapcar 'car rrows)))
          (if (null cens)
            (princ (strcat "\nKh\U+00F4ng th\U+1EA5y l\U+00FD tr\U+00ECnh kh\U+1EDBp d\U+00F3ng trong c\U+1EEDa s\U+1ED5. " opname " d\U+1EEBng."))
            (progn
              ;; One source entity is one object: no join, no pairwise scan.
              (setq items '())
              (foreach it (bc-records lays)
                (if (cp-k98-in-circles it cens *CPDG-RAD*)
                  (setq items (cons it items))
                  (setq cnt-skip (1+ cnt-skip))
                )
              )
              (if (null items)
                (princ (strcat "\nV\U+00F9ng ch\U+1ECDn kh\U+00F4ng c\U+00F3 n\U+00E9t K98. " opname " d\U+1EEBng."))
                (if (= side-mode "sides")
                  (progn
                    (setq ground-result (vl-catch-all-apply 'kb-ground-records
                                          (list ground-lays cens *CPDG-RAD*)))
                    (if (vl-catch-all-error-p ground-result)
                      (setq ground-result (list "err" "tn-loi-doc-danh-sach-nguon")))
                    (if (equal (car ground-result) "ok")
                      (progn
                    (setq ground-records (cadr ground-result)
                          buckets (cp-k98-buckets items cens *CPDG-RAD* rrows))
                    (if (and (null buckets) (null *CP-K98-WHY*))
                      (setq *CP-K98-WHY* "khong-co-bucket-tram"))
                    (foreach b buckets
                      (setq elig nil)
                      ;; Validate sources. A real failure refuses; a floor-only
                      ;; stroke is valid but carries no side, so it is never an
                      ;; outer-object candidate and never a station error.
                      (foreach it (cddr b)
                        (if (null *CP-K98-WHY*)
                          (progn
                            (setq owners 0)
                            (foreach row rrows
                              (if (and (equal (car b) (car row) 1e-6)
                                       (cp-reg-same-space (car it)
                                         (cp-reg-tdot (cadr row))))
                                (setq owners (1+ owners))))
                            (if (/= owners 1)
                              (setq *CP-K98-WHY* "khong-xac-dinh-duoc-tram-cung-khong-gian")
                              (progn
                                (setq vs (kb-side-read it))
                                (if (and (null *CP-K98-WHY*)
                                         (kb-side-bearing (car vs)))
                                  (setq elig (append elig (list it))))
                              )
                            )
                          )
                        )
                      )
                      ;; The shared role rule names the two outer objects; only
                      ;; those two get one outward, floor-adjacent side each.
                      ;; Middle objects are not targets.
                      (if (and (null *CP-K98-WHY*) elig)
                        (foreach it (cp-k98-class elig (cadr b))
                          (if (and (null *CP-K98-WHY*)
                                   (= (car it) "566_CPDG_LDXKC"))
                            (progn
                              (setq raw (cdr it)
                                    sgn (kb-side-sign raw (cadr b)))
                              (if (null sgn)
                                (setq *CP-K98-WHY* "ldxkc-khong-huong-ra-ngoai")
                                (progn
                                  (setq vs (kb-side-read raw))
                                  (if (null *CP-K98-WHY*)
                                    (setq pr (kb-side-out vs sgn)))
                                  (if (and (null *CP-K98-WHY*) pr)
                                    (progn
                                      (setq ground-check (vl-catch-all-apply 'kb-side-ground-check
                                        (list pr raw (car b) *CPDG-RAD* ground-records rrows)))
                                      (if (vl-catch-all-error-p ground-check)
                                        (setq ground-check (list "err" "tn-loi-doc-so-sanh")))
                                      (if (and (equal (car ground-check) "ok") (cadr ground-check))
                                        (setq specs (append specs (list pr)))
                                        (progn
                                          (setq top (cadr (cadr pr)))
                                          (princ (strcat "\nBo qua bien K98 [en=" (cadddr vs)
                                            " tram=(" (kb-side-num (caar b)) "," (kb-side-num (cadar b)) ")"
                                            " side=" (if (< sgn 0.0) "-1" "+1")
                                            " X=" (kb-side-num (car top)) " Ybien=" (kb-side-num (cadr top))
                                            (if (equal (car ground-check) "ok")
                                              (strcat " Ytn=" (kb-side-num (caddr ground-check)) " tren-hoac-bang")
                                              (strcat " " (cadr ground-check))) "]"))))))
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                      )
                      (princ (strcat "\nKhong mo rong bien K98: " (cadr ground-result)
                                     ". Chua sua hinh hoc.")))
                    ;; Skipped counts source objects, not copied edges.
                    (setq cnt-skip (- (length items) (length specs)))
                    (if *CP-K98-WHY*
                      (progn
                        (setq specs nil)
                        (princ (strcat "\nKh\U+00F4ng m\U+1EDF r\U+1ED9ng bi\U+00EAn K98: " *CP-K98-WHY*
                                       ". Ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc.")))
                    )
                  )
                  (progn
                    (setq sides (kb-out-sides items cens *CPDG-RAD* rrows))
                    (cond
                      ( (and (null sides) *CP-K98-WHY*)
                        (princ (strcat "\nKh\U+00F4ng ph\U+00E2n lo\U+1EA1i \U+0111\U+01B0\U+1EE3c \U+0111\U+00E1y K98: " *CP-K98-WHY*
                                       ". m\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98 d\U+1EEBng, ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc.")) )
                      ( sides
                        ;; Recognition runs once from pre-run sources before output.
                        ;; No same-side fill means no bottom extension.
                        (setq k95 (kb-k95-rings rrows)
                              rings (car k95) k95why (cadr k95))
                        (if (null rings)
                          (progn
                            (setq *CP-K98-WHY* (if k95why k95why "khong-co-vung-k95-cung-tram"))
                            (princ (strcat "\nKh\U+00F4ng m\U+1EDF r\U+1ED9ng \U+0111\U+00E1y K98: " *CP-K98-WHY*
                                           ". Kh\U+00F4ng t\U+1EF1 n\U+1ED1i ra ngo\U+00E0i v\U+00F9ng K95 c\U+00F9ng b\U+00EAn.")))
                          (foreach pr sides
                            (setq cl (car pr) sb (kb-bottom cl (cadr pr)))
                            (if sb
                              (setq specs (cons (list (caddr (car cl))
                                                      (list (car sb) (cadr sb))
                                                      nil
                                                      (caddr pr) (cadddr pr) (cadr pr) (nth 4 pr))
                                                specs))
                          )
                        )
                      )
                    )
                    )
                    (setq cnt-skip (- (length items) (length specs)))
                )
              )
            )
          )
          )

          ;; One fixed result layer per mode. A protected destination refuses
          ;; before any owned undo group or entity; its flags are never repaired.
          (setq dest (if (= side-mode "sides") "H566_bienk98" "H566_dayk98"))
          (if (and specs (null *CP-K98-WHY*))
            (progn
              (setq ltab (tblsearch "LAYER" dest))
              (if ltab
                (progn
                  (setq dflag (cdr (assoc 70 ltab)))
                  (if (or (not (numberp dflag))
                          (/= 0 (logand 1 dflag))
                          (/= 0 (logand 4 dflag)))
                    (setq *CP-K98-WHY* "layer-dau-ra-dang-khoa-hoac-dong-bang")))
              )
              (if *CP-K98-WHY*
                (progn
                  (setq specs nil)
                  (if (= side-mode "sides")
                    (princ (strcat "\nKh\U+00F4ng m\U+1EDF r\U+1ED9ng bi\U+00EAn K98: " *CP-K98-WHY*
                                   ". Ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc."))
                    (princ (strcat "\nKh\U+00F4ng m\U+1EDF r\U+1ED9ng \U+0111\U+00E1y K98: " *CP-K98-WHY*
                                   ". Ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc.")))))))
          (if (null specs)
            (progn
              (if (= side-mode "sides")
                (princ (strcat "\n" opname " \U+0111\U+1ECDc " (itoa (length items))
                               " bi\U+00EAn K98, b\U+1ECF qua " (itoa cnt-skip) " bi\U+00EAn."))
                (princ (strcat "\nm\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98 \U+0111\U+1ECDc " (itoa (length items))
                               " \U+0111\U+00E1y K98, b\U+1ECF qua " (itoa cnt-skip) " bi\U+00EAn.")))
              (princ "\nKh\U+00F4ng c\U+00F3 g\U+00EC \U+0111\U+1EC3 v\U+1EBD. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a.")
            )
                (progn
                  (setvar "OSMODE" 0)
                  (setvar "CMDECHO" 0)
                  (setq mode (if (= side-mode "sides")
                               (vl-catch-all-apply 'getvar (list "TRIMEXTENDMODE"))))
                  (if (numberp mode) (setvar "TRIMEXTENDMODE" 0))
                  (setq cnt-draw 0 todo '() done nil)
                  ;; A complete owned undo group and idle host are required before output.
                  (setq uopen (and (member "COMMAND-S" (atoms-family 1))
                                   (cp-undo-ready (getvar "UNDOCTL"))
                                   (= (getvar "CMDACTIVE") 0)
                                   (cp-cmd (list "_.UNDO" "_Begin"))
                                   (= (getvar "CMDACTIVE") 0)
                                   (= 8 (logand (getvar "UNDOCTL") 8))))
                  (if (null uopen)
                    (princ (strcat "\nCh\U+01B0a m\U+1EDF \U+0111\U+01B0\U+1EE3c nh\U+00F3m ho\U+00E0n t\U+00E1c ri\U+00EAng. " opname " d\U+1EEBng, ch\U+01B0a s\U+1EEDa h\U+00ECnh h\U+1ECDc."))
                    (progn
                      (if (= side-mode "sides")
                        (progn
                          (setq owned nil failed nil moved 0
                                lbad (not (h566-fixed-layer "H566_bienk98" 6)))
                          (if lbad (setq failed T))
                          (foreach pr specs
                            (if (not failed)
                              (progn
                                (setq prior (entlast)
                                      src-ed (list (cons 8 "H566_bienk98")
                                                   (cons 62 6)
                                                   (cons 38 (cadr (car pr))))
                                      newent (entmake (tb-poly-data src-ed (cadr pr) nil))
                                      en (entlast))
                                (if (and newent en (not (equal prior en)))
                                  (progn
                                    (setq cnt-draw (1+ cnt-draw)
                                          owned (append owned (list (list en pr))))
                                    (foreach sa (caddr pr)
                                      (setq todo (append todo
                                        (list (list en (trans (kb-inpt (car sa) (cadr sa)) 0 1)))))
                                    )
                                  )
                                  (setq failed T)
                                )
                              )
                            )
                          )
                          (if (not failed)
                            (setq done (if todo
                              (cp-cmd (append (list "_.EXTEND" "") todo (list "")))))
                          )
                          (if (not done) (setq failed T))
                          (if (not failed)
                            (foreach pr owned
                              (setq status (kb-side-copy-check (car pr) (cadr pr)))
                              (if (equal status 1)
                                (setq moved (1+ moved))
                                (setq failed T)))
                          )
                          (if failed
                            (progn
                              (foreach pr owned
                                (if (h566-live-p (car pr)) (entdel (car pr))))
                              (setq cnt-draw 0)
                              (if lbad
                                (princ "\nKh\U+00F4ng t\U+1EA1o ho\U+1EB7c kh\U+00F4ng \U+0111\U+1EB7t \U+0111\U+01B0\U+1EE3c m\U+00E0u layer H566_bienk98; \U+0111\U+00E3 d\U+1ECDn c\U+00E1c pline m\U+1EDBi c\U+1EE7a l\U+01B0\U+1EE3t n\U+00E0y. Kh\U+00F4ng s\U+1EEDa ngu\U+1ED3n ho\U+1EB7c k\U+1EBFt qu\U+1EA3 c\U+0169.")
                                (princ "\nM\U+1EDF r\U+1ED9ng bi\U+00EAn K98 kh\U+00F4ng x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c m\U+1ECDi \U+0111\U+1EA7u tr\U+00EAn; \U+0111\U+00E3 d\U+1ECDn c\U+00E1c pline m\U+1EDBi c\U+1EE7a l\U+01B0\U+1EE3t n\U+00E0y. Kh\U+00F4ng s\U+1EEDa ngu\U+1ED3n ho\U+1EB7c k\U+1EBFt qu\U+1EA3 c\U+0169.")))
                          )
                        )
                        (progn
                          (setq lbad (not (h566-fixed-layer "H566_dayk98" 6)))
                          (if lbad (setq failed T))
                          (setq made nil cands nil)
                          ;; The finite endpoint comes only from every admitted K95
                          ;; vertex; no scratch entity or native target can truncate it.
                          (if (not failed)
                            (foreach pr specs
                              (if (not failed)
                                (progn
                                  (setq sb (nth 1 pr)
                                        side (nth 5 pr)
                                        src (car (nth 6 pr))
                                        sp (if src (ltq-space-of src))
                                        srcz (if src (kb-bottom-plane src)))
                                  (if (or (null sp) (not (numberp srcz)))
                                    (setq failed T)
                                    (progn
                                      (setq other (kb-bottom-k95-ray (car sb) (cadr sb)
                                                    (nth 3 pr) (nth 4 pr)
                                                    side sp srcz rings))
                                      (if other
                                        (setq cands (append cands
                                          (list (list (cadr sb) other (nth 3 pr) (nth 4 pr)
                                                      side sp srcz src))))
                                        (setq cnt-skip (1+ cnt-skip)))
                                    )
                                  )
                                )
                              )
                            )
                          )
                          ;; Clip each finite ray to admitted rings and emit only
                          ;; accepted interior parts as separate open lines.
                          (if (not failed)
                            (progn
                              (setq pd nil nbot 0)
                              (foreach cd cands
                                (setq raw (kb-bottom-k95-parts
                                            (car cd) (cadr cd) (caddr cd) (cadddr cd)
                                            (nth 4 cd) (nth 5 cd) (nth 6 cd) rings))
                                (if raw (setq nbot (1+ nbot)) (setq cnt-skip (1+ cnt-skip)))
                                (foreach sa raw
                                  (setq pd (append pd
                                    (list (list sa (nth 6 cd) (nth 5 cd) (nth 7 cd)))))))
                              (foreach pr pd
                                (if (not failed)
                                  (progn
                                    (setq src-ed (entget (cadddr pr))
                                          prior (entlast)
                                          newent (entmake (kb-bottom-data src-ed (car pr) (cadr pr)))
                                          en (entlast))
                                    (if (and newent en (not (equal prior en)))
                                      (progn
                                        (setq made (append made (list en)))
                                        (if (kb-bottom-made en (car (car pr)) (cadr (car pr))
                                                            (cadr pr) (caddr pr))
                                          (setq cnt-draw (1+ cnt-draw))
                                          (setq failed T)))
                                      (setq failed T)))))
                            )
                          )
                          ;; Failure removes only this run's tracked bottom entities.
                          (if failed
                            (progn
                              (if (= (getvar "CMDACTIVE") 0)
                                (progn
                                  (foreach en made (if (h566-live-p en) (entdel en))))
                                (princ "\nAutoCAD c\U+00F2n b\U+1EADn; ch\U+01B0a d\U+1ECDn \U+0111\U+01B0\U+1EE3c c\U+00E1c pline t\U+1EA1m c\U+1EE7a l\U+01B0\U+1EE3t n\U+00E0y."))
                              (setq cnt-draw 0 made nil)))
                        )
                      )
                      (setq ustate (cp-undo-close uopen (> cnt-draw 0) nil))
                      (setq uopen (car ustate))
                      (if uopen
                        (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c; ki\U+1EC3m tra b\U+1EA3n sao."))
                    )
                  )
                  (if (numberp mode) (setvar "TRIMEXTENDMODE" mode))
                  (setq mode nil)
                  (setvar "OSMODE" osmd)
                  (setvar "CMDECHO" cmdch)
                  (setq *error* olderr)
                  (if (= side-mode "sides")
                    (if (and (not failed) (= moved (length specs)))
                      (princ (strcat "\nM\U+1EDF r\U+1ED9ng bi\U+00EAn K98 \U+0111\U+00E3 t\U+1EA1o v\U+00E0 Extend " (itoa cnt-draw)
                                     " pline theo c\U+1EA1nh K98 \U+0111\U+1EE7 \U+0111i\U+1EC1u ki\U+1EC7n, b\U+1ECF qua " (itoa cnt-skip)
                                     " bi\U+00EAn. N\U+00E9t m\U+1EDBi n\U+1EB1m tr\U+00EAn layer H566_bienk98, m\U+00E0u t\U+00EDm (ACI 6). M\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a."))
                      (if (not failed)
                        (princ "\nM\U+1EDF r\U+1ED9ng bi\U+00EAn K98 kh\U+00F4ng x\U+00E1c nh\U+1EADn ho\U+00E0n t\U+1EA5t; kh\U+00F4ng ghi nh\U+1EADn th\U+00E0nh c\U+00F4ng.")))
                    (if failed
                      (if lbad
                        (princ "\nKh\U+00F4ng t\U+1EA1o ho\U+1EB7c kh\U+00F4ng \U+0111\U+1EB7t \U+0111\U+01B0\U+1EE3c m\U+00E0u layer H566_dayk98; ch\U+01B0a ghi nh\U+1EADn th\U+00E0nh c\U+00F4ng.")
                        (princ "\nm\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98 kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c pline; ch\U+01B0a ghi nh\U+1EADn th\U+00E0nh c\U+00F4ng."))
                      (if (= cnt-draw 0)
                        (princ "\nm\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98 kh\U+00F4ng c\U+00F3 ph\U+1EA7n n\U+00E0o n\U+1EB1m trong v\U+00F9ng K95 c\U+00F9ng b\U+00EAn; kh\U+00F4ng t\U+1EA1o n\U+00E9t.")
                        (princ (strcat "\nm\U+1EDF r\U+1ED9ng \U+0111\U+00E1y k98 \U+0111\U+00E3 t\U+1EA1o " (itoa cnt-draw)
                                       " ph\U+1EA7n tr\U+00EAn " (itoa nbot)
                                       " \U+0111\U+00E1y K98, b\U+1ECF qua " (itoa cnt-skip)
                                       " bi\U+00EAn. Ph\U+1EA7n n\U+1EB1m tr\U+00EAn layer H566_dayk98, m\U+00E0u t\U+00EDm (ACI 6), ch\U+1EC9 trong v\U+00F9ng K95 c\U+00F9ng b\U+00EAn. M\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a.")))))
                )
              )
            )
          )
        )
      )
      )
    )
  (setq *error* olderr)
  (princ)
)

(defun h566-op-bienk98 () (kb-extend-run "bottom"))
(defun h566-op-morongbienk98 () (kb-extend-run "sides"))

;; c:BOCAT runs the command-line boundary command once per cross-section.
;; APPLOAD this file in a drawing you opened yourself, then run BOCAT.
;; The command never opens a drawing and never writes a drawing to disk.
;; One U reverts every new boundary. The source geometry stays.
;; Pick the interior point while zoomed in. The closed loop is detected from that point.
;; Then window the other sections. Each one is zoomed in before the same boundary.

