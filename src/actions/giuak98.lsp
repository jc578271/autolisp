

(defun h566-op-giuak98 ( / olderr osmd cmdch uopen ent ed etyp lay badch wc ltab f70
                     p1 p2 flt ss i e sg pts ends cnt-ns cnt-skip
                     cnt-off cnt-draw done en ustate tent ted ttyp tlay txs dx
                     off rows keep row srows w1 w2 ob perf started
                     *REG-BATCH* *REG-MARKS*)

  (setq perf (h566-perf "bat-dau-dang-ky [doc-it-lap] [tra-bang-1-luot] [loc-hop-do-thuc] [chi-muc-zone] [khoa-hop-quet-TK]" nil) started perf)
  (setq olderr *error*)
  (setq osmd (getvar "OSMODE") cmdch (getvar "CMDECHO") uopen nil)
  (defun *error* (msg)
    (setq *GUI-FROM* nil *GUI-WIN* nil *GUI-ZONE* nil)
    (setq *REG-BATCH* nil *REG-MARKS* nil)
    (setq *error* olderr)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\nd\U+00F3ng TK d\U+1EEBng v\U+00EC l\U+1ED7i: " msg))
    )
    ;; A busy host is reported, not cancelled from an error handler: no
    ;; command, entity, view or undo work runs until the host is idle.
    (if (/= (getvar "CMDACTIVE") 0)
      (princ "\nl\U+1EC7nh c\U+00F2n b\U+1EADn; ch\U+01B0a t\U+1EF1 h\U+1EE7y. Ki\U+1EC3m tra marker tr\U+01B0\U+1EDBc khi ti\U+1EBFp t\U+1EE5c.")
      (progn
        ;; Only a group this run opened, and only once the host is idle.
        (if uopen
          (progn
            (setq ustate (cp-undo-close uopen T nil) uopen (car ustate))
            (if uopen
              (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c c\U+1EE7a l\U+1EC7nh; ki\U+1EC3m tra marker."))
          )
        )
      )
    )
    (if (numberp osmd) (setvar "OSMODE" osmd))
    (if (numberp cmdch) (setvar "CMDECHO" cmdch))
    (princ)
  )

  ;; A live sample still wins. After a restart the remembered sample layers
  ;; plus the validated cpg-off are enough for the GUI scan; the command line
  ;; keeps its explicit picks.
  (setq ent (car (if *GUI-FROM*
                     (gui-picked "D\U+00F3ng TK")
                     (tb-pick "\nCh\U+1ECDn m\U+1ED9t d\U+00F3ng TK (d\U+00F3ng v\U+1EDBi tim tuy\U+1EBFn): "))))
  (setq ed (if ent (h566-read ent '(0 8)) nil))
  (setq etyp (if ed (cdr (assoc 0 ed)) ""))
  (setq lay (if ed (cdr (assoc 8 ed))
              (if *GUI-FROM* (car (tb-lay-list (gui-lay-get "D\U+00F3ng TK"))))))

  (cond
    ( (not (h566-radius-p *CPDG-RAD*))
      (princ "
Ch\U+01B0a nh\U+1EADp b\U+00E1n k\U+00EDnh d\U+01B0\U+01A1ng h\U+1EEFu h\U+1EA1n. \U+0110\U+0103ng k\U+00FD d\U+1EEBng, ch\U+01B0a t\U+1EA1o marker.") )
    ( (or (null lay) (and (null *GUI-FROM*) (null ent)))
      (princ "\nCh\U+01B0a ch\U+1ECDn d\U+00F3ng TK. d\U+00F3ng TK d\U+1EEBng.") )
    ( (null (cp-st-visible-lays (list lay)))
      (princ "\nLayer d\U+00F3ng TK \U+0111ang t\U+1EAFt/\U+0111\U+00F3ng b\U+0103ng ho\U+1EB7c kh\U+00F4ng c\U+00F3. H\U+00E3y LAYON/THAW tr\U+01B0\U+1EDBc khi \U+0110\U+0103ng k\U+00FD.") )
    ( (and ed (= etyp "INSERT"))
      (alert "\U+0110\U+1ED1i t\U+01B0\U+1EE3ng ch\U+1ECDn l\U+00E0 BLOCK. L\U+1EC7nh kh\U+00F4ng ph\U+00E1 kh\U+1ED1i. d\U+00F3ng TK d\U+1EEBng.") )
    ( (progn
        (setq badch nil)
        (foreach wc (list "|" "," "*" "?" "`")
          (if (vl-string-search wc lay) (setq badch wc))
        )
        badch)
      (alert (strcat "T\U+00EAn layer ch\U+1EE9a k\U+00FD t\U+1EF1 \U+0111\U+1EB7c bi\U+1EC7t m\U+00E0 ssget hi\U+1EC3u l\U+00E0 wildcard."
                     "\nd\U+00F3ng TK d\U+1EEBng.")) )
    ( (progn
        (setq ltab (tblsearch "LAYER" lay))
        (if (not ltab)
          T
          (progn
            (setq f70 (cdr (assoc 70 ltab)))
            (or (/= 0 (logand 1 f70))
                (/= 0 (logand 4 f70)))
          )
        ))
      (alert (strcat "Layer \U+0111ang \U+0111\U+00F3ng b\U+0103ng, \U+0111ang kh\U+00F3a,"
                     "\nho\U+1EB7c kh\U+00F4ng th\U+1EA5y layer trong b\U+1EA3n v\U+1EBD."
                     "\nd\U+00F3ng TK d\U+1EEBng.")) )
    ( T
      (setq tent (car (if *GUI-FROM*
                          (gui-picked "L\U+00FD tr\U+00ECnh")
                          (tb-pick "\nCh\U+1ECDn m\U+1ED9t ch\U+1EEF l\U+00FD tr\U+00ECnh: "))))
      (setq ted (if tent (h566-read tent '(0 8)) nil))
      (setq ttyp (if ted (cdr (assoc 0 ted)) ""))
      (setq tlay (if ted (cdr (assoc 8 ted))
                  (if *GUI-FROM* (car (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh"))))))
      (setq badch nil)
      (foreach wc (list "|" "," "*" "?" "`")
        (if (and tlay (vl-string-search wc tlay)) (setq badch wc))
      )
      (cond
        ( (or (null tlay) (and (null *GUI-FROM*) (null tent)))
          (princ "\nCh\U+01B0a ch\U+1ECDn ch\U+1EEF l\U+00FD tr\U+00ECnh. d\U+00F3ng TK d\U+1EEBng.") )
        ( (and ted (not (member ttyp (list "TEXT" "MTEXT"))))
          (princ "\n\U+0110\U+1ED1i t\U+01B0\U+1EE3ng ch\U+1ECDn kh\U+00F4ng ph\U+1EA3i ch\U+1EEF l\U+00FD tr\U+00ECnh. d\U+00F3ng TK d\U+1EEBng.") )
        ( badch
          (alert (strcat "T\U+00EAn layer ch\U+1EEF ch\U+1EE9a k\U+00FD t\U+1EF1 \U+0111\U+1EB7c bi\U+1EC7t m\U+00E0 ssget hi\U+1EC3u l\U+00E0 wildcard."
                         "\nd\U+00F3ng TK d\U+1EEBng.")) )
        ( (not (numberp (setq off (if *GUI-FROM* (cpg-off)
                                              (cpg-offset tent ent)))))
          (princ "\nKh\U+00F4ng \U+0111o \U+0111\U+01B0\U+1EE3c l\U+1EC7ch X gi\U+1EEFa ch\U+1EEF l\U+00FD tr\U+00ECnh v\U+00E0 d\U+00F3ng TK. d\U+00F3ng TK d\U+1EEBng.") )
        ( T
      ;; Seven decimals: the calibration test is exact to 1e-6, so a 3-decimal
      ;; print hides the near-miss a retry needs to see.
      (princ (strcat "\nKho\U+1EA3ng c\U+00E1ch X gi\U+1EEFa ch\U+1EEF v\U+00E0 d\U+00F3ng \U+0111\U+00E3 ch\U+1ECDn: " (rtos off 2 7)))
      (if *GUI-FROM*
        (setq p1 (car *GUI-WIN*) p2 (cadr *GUI-WIN*))
        (progn
          (setq p1 (getpoint "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t, ho\U+1EB7c Enter \U+0111\U+1EC3 l\U+1EA5y c\U+1EA3 b\U+1EA3n v\U+1EBD: "))
          (if p1 (setq p2 (getcorner p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: ")))
        )
      )
      (if (and p1 (not p2))
        (princ "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. d\U+00F3ng TK d\U+1EEBng.")
        (progn
          (setq perf (h566-perf "doc-mau-va-hieu-chuan" perf))
          (setq srows '() cnt-skip 0 cnt-ns 0 cnt-off 0)
          (if *GUI-FROM*
            ;; GUI: resolve only the guides this zone owns, independently
            ;; of radius; only marker drawing needs the accepted value.
            (progn
              (setq w1 (trans p1 1 0) w2 (trans p2 1 0))
              (setq srows
                (cp-st-dongs
                  (list (list (min (car w1) (car w2)) (min (cadr w1) (cadr w2)))
                        (list (max (car w1) (car w2)) (max (cadr w1) (cadr w2))))
                  (if tlay (list tlay)) (list lay)))
              (if (null srows)
                (princ "\nKh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh \U+0111\U+01B0\U+1EE3c d\U+00F3ng tim trong v\U+00F9ng ch\U+1ECDn. d\U+00F3ng TK d\U+1EEBng."))
            )
            ;; Command line keeps its explicit picks and drawing-wide scan.
            (progn
              (setq txs (kg-text-xs tlay p1 p2))
              (if (null txs)
                (princ "\nV\U+00F9ng ch\U+1ECDn kh\U+00F4ng c\U+00F3 ch\U+1EEF l\U+00FD tr\U+00ECnh. d\U+00F3ng TK d\U+1EEBng.")
                (progn
                  (setq flt (list (cons 0 "LINE,LWPOLYLINE,POLYLINE") (cons 8 lay)))
                  (if p1
                    (setq ss (cp-window-ssget p1 p2
                               '("LINE" "LWPOLYLINE" "POLYLINE") (list lay)))
                    (setq ss (ssget "X" flt))
                  )
                  (if (null ss)
                    (princ "\nV\U+00F9ng ch\U+1ECDn kh\U+00F4ng c\U+00F3 d\U+00F3ng TK. d\U+00F3ng TK d\U+1EEBng.")
                    (progn
                      (setq rows '() i 0)
                      (while (< i (sslength ss))
                        (setq e (ssname ss i))
                        (cond
                          ((not (cp-source-visible-p e)) (setq cnt-skip (1+ cnt-skip)))
                          ((tb-closed-p e)
                            (setq cnt-skip (1+ cnt-skip)))
                          ((null (setq sg (tb-segs e)))
                            (setq cnt-ns (1+ cnt-ns)))
                          ((or (null (setq pts (kg-chain sg))) (null (cdr pts)))
                            (setq cnt-ns (1+ cnt-ns)))
                          (T
                            (setq dx (kg-chain-x pts))
                            (setq ends (kg-low-end pts))
                            (if (> (distance (car ends) (cadr ends)) 1e-8)
                              (setq rows (cons (list dx e) rows))
                              (setq cnt-skip (1+ cnt-skip))
                            ))
                        )
                        (setq i (1+ i))
                      )
                      (setq keep (kg-keep (mapcar 'car rows) txs off))
                      (foreach row rows
                        (if (kg-hit (car row) keep)
                          (setq srows (cons (list (list (car row) 0.0)
                                                  (cadr row) tent)
                                            srows))
                          (setq cnt-off (1+ cnt-off))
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
          (setq perf (h566-perf (strcat "ghep-ly-trinh-dong-TextTK ("
                                       (itoa (length srows)) ")") perf))
          (if (null srows)
                (progn
                  (princ (strcat "\nd\U+00F3ng TK \U+0111\U+1ECDc " (itoa (if ss (sslength ss) 0))
                                 " n\U+00E9t, b\U+1ECF qua " (itoa cnt-off)
                                 " d\U+00F3ng l\U+1EC7ch l\U+00FD tr\U+00ECnh, b\U+1ECF qua " (itoa cnt-skip)
                                 " d\U+00F3ng kh\U+00F4ng c\U+00F3 \U+0111\U+1EA7u d\U+01B0\U+1EDBi, b\U+1ECF qua "
                                 (itoa cnt-ns) " n\U+00E9t kh\U+00F4ng th\U+1EB3ng."))
                  (princ "\nKh\U+00F4ng c\U+00F3 g\U+00EC \U+0111\U+1EC3 \U+0111\U+0103ng k\U+00FD. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a.")
                )
                (progn
                  (setq cnt-draw 0 done T)
                  ;; One owned group around marker creation only.
                  (setq uopen (and (member "COMMAND-S" (atoms-family 1))
                                   (cp-undo-ready (getvar "UNDOCTL"))
                                   (= (getvar "CMDACTIVE") 0)
                                   (cp-cmd (list "_.UNDO" "_Begin"))
                                   (= (getvar "CMDACTIVE") 0)
                                   (= 8 (logand (getvar "UNDOCTL") 8))))
                  (if (null uopen)
                    (princ "\nCh\U+01B0a m\U+1EDF \U+0111\U+01B0\U+1EE3c nh\U+00F3m ho\U+00E0n t\U+00E1c ri\U+00EAng. d\U+00F3ng TK d\U+1EEBng, ch\U+01B0a t\U+1EA1o marker.")
                    (progn
                      (cp-reg-app)
                      ;; One decoded owned-marker index for the batch.
                      (setq *REG-MARKS* (cp-reg-marks) *REG-BATCH* T)
                      (setq perf (h566-perf "doc-marker-cu" perf))
                      (foreach row srows
                        (if (cp-reg-one (cadr row) (caddr row))
                          (setq cnt-draw (1+ cnt-draw))
                          (setq done nil)
                        )
                      )
                      (setq perf (h566-perf "tao-cham-va-vong-tron" perf))
                      (setq *REG-BATCH* nil *REG-MARKS* nil)
                      (setq ustate (cp-undo-close uopen (> cnt-draw 0) nil))
                      (setq uopen (car ustate))
                      (if (not done)
                        (princ "\nM\U+1ED9t s\U+1ED1 d\U+00F3ng ch\U+01B0a \U+0111\U+0103ng k\U+00FD \U+0111\U+01B0\U+1EE3c; ki\U+1EC3m tra marker c\U+00F2n l\U+1EA1i."))
                      (if uopen
                        (princ "\nCh\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+00F3ng nh\U+00F3m ho\U+00E0n t\U+00E1c; ki\U+1EC3m tra marker."))
                    )
                  )
                  (setvar "OSMODE" osmd)
                  (setvar "CMDECHO" cmdch)
                  (setq *error* olderr)
                  (h566-perf "dong-Undo-va-tra-cai-dat" perf)
                  (h566-perf "tong-dang-ky" started)
                  (princ (strcat "\nd\U+00F3ng TK \U+0111\U+00E3 \U+0111\U+0103ng k\U+00FD " (itoa cnt-draw)
                                 " m\U+1EB7t c\U+1EAFt: hai ch\U+1EA5m v\U+00E0ng \U+1EDF hai \U+0111\U+1EA7u g\U+1ED1c v\U+00E0 m\U+1ED9t v\U+00F2ng tr\U+00F2n H566_vongtron."
                                 ;; The skip counters are only updated by the
                                 ;; command-line scan. GUI mode prints them as
                                 ;; not measured instead of a misleading zero.
                                 (if *GUI-FROM*
                                   " Xem t\U+1EEBng d\U+00F2ng \"B\U+1ECF qua ...\" \U+1EDF tr\U+00EAn cho l\U+00FD tr\U+00ECnh b\U+1ECB t\U+1EEB ch\U+1ED1i;"
                                   (strcat " B\U+1ECF qua " (itoa cnt-skip)
                                           " d\U+00F3ng kh\U+00F4ng c\U+00F3 \U+0111\U+1EA7u d\U+01B0\U+1EDBi, b\U+1ECF qua "
                                           (itoa cnt-ns) " n\U+00E9t kh\U+00F4ng th\U+1EB3ng, b\U+1ECF qua "
                                           (itoa cnt-off) " d\U+00F3ng l\U+1EC7ch l\U+00FD tr\U+00ECnh;"))
                                 " Kh\U+00F4ng s\U+1EEDa h\U+00ECnh ngu\U+1ED3n, kh\U+00F4ng Extend. M\U+1ED9t l\U+1EC7nh U ho\U+00E0n t\U+00E1c c\U+1EA3 nh\U+00F3m. Kh\U+00F4ng ghi b\U+1EA3n v\U+1EBD ra \U+0111\U+0129a."))
                )
              )
        )
      )
        )
      )
  (setq *error* olderr)
  (if (numberp osmd) (setvar "OSMODE" osmd))
  (if (numberp cmdch) (setvar "CMDECHO" cmdch))
  (princ)
)

