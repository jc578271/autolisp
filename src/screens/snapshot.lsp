

;; cp-gui-join is the comma format for the layer lists shown on the dialog.
(defun cp-gui-join (lst / out s)
  (setq out "")
  (foreach s lst
    (setq out (if (= out "") s (strcat out "," s)))
  )
  out
)

;; ---------------------------------------------------------------------------
;; GUI settings persist as one data-only env string, H566_GUI_SETTINGS_V1.
;; Loading reads the text, never evaluates it, and accepts only named keys with
;; their allowed shapes. APPLOAD loads once; a dialog return or an accepted
;; registration saves. A missing or rejected snapshot leaves the session as is.
;; ---------------------------------------------------------------------------

;; gui-snap-lay normalizes one comma layer string, or nil when it is not safe.
(defun gui-snap-lay (raw / names)
  (setq names (if (= (type raw) 'STR) (cp-gui-names (tb-lay-list raw)) nil))
  (if names (cp-gui-join names))
)

;; gui-snap-lt-ok accepts nil, or one or many non-empty layer names.
(defun gui-snap-lt-ok (val one / names)
  (cond
    ( (null val) T )
    ( T
      (setq names (cp-gui-names val))
      (if names (if one (= (length names) 1) T))
    )
  )
)

;; gui-snap-save writes one canonical snapshot with explicit nil for cleared
;; fields. T only follows a successful native store write.
(defun gui-snap-save (/ out key val res)
  (gui-mig-classify)
  (cond
    ((not (gui-snap-ok (list
       (list "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn"
             (cdr (assoc "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn" *GUI-LAY*))))))
      (princ "\nDuong tu nhien phai la mot layer hoac nil. Chua ghi cai dat.")
      nil)
    (*H566-MIG*
    (progn
      (princ "\nC\U+00F3 l\U+1EF1a ch\U+1ECDn l\U+00FD tr\U+00ECnh c\U+0169 ch\U+01B0a gi\U+1EA3i quy\U+1EBFt. Ch\U+01B0a ghi \U+0111\U+00E8 H566_GUI_SETTINGS_V1.")
      nil
    ))
    (T
    (progn
      (setq out (list (list "h566-ver" 1)))
      (foreach key (gui-common-keys)
        (setq val (gui-snap-lay (gui-lay-get key)))
        (setq out (append out (list (list key (if val val nil)))))
      )
      (setq out (append out (list (list "cpg-rad"
        (if (h566-radius-p *CPDG-RAD*) *CPDG-RAD* nil)))))
      ;; The X calibration is a scalar, never an ENAME. A live measurement
      ;; seeds the in-session memory when no value is recorded yet, so a later
      ;; hidden or off source still shows and stores the last accepted pair.
      ;; Only an explicit pick or clear replaces that memory, with nil.
      (setq val (vl-catch-all-apply 'gui-dong-dx nil))
      (if (numberp val)
        (if (null *CPDG-OFF*) (setq *CPDG-OFF* val))
        (setq val *CPDG-OFF*))
      (setq out (append out (list (list "cpg-off" (if (numberp val) val nil)))))
      (setq val (vl-catch-all-apply 'gui-tk-dx nil))
      (if (numberp val)
        (if (null *CPDG-TK-OFF*) (setq *CPDG-TK-OFF* val))
        (setq val *CPDG-TK-OFF*))
      (setq out (append out (list (list "cpg-tk-off" (if (numberp val) val nil)))))
      (setq out (append out (list (list "lt-kl"
        (if (gui-snap-lt-ok *LT-KL* nil) *LT-KL* nil)))))
      (setq out (append out (list (list "page" *GUI-PAGE*))))
      (setq res (vl-catch-all-apply 'setenv
                  (list "H566_GUI_SETTINGS_V1" (vl-prin1-to-string out))))
      (if (or (vl-catch-all-error-p res) (null res))
        (progn
          (princ "\nKh\U+00F4ng l\U+01B0u \U+0111\U+01B0\U+1EE3c c\U+00E0i \U+0111\U+1EB7t GUI v\U+00E0o H566_GUI_SETTINGS_V1.")
          nil)
        T)
    ))
  )
)

;; gui-snap-ok accepts only the named keys with their allowed shapes. nil is the
;; canonical cleared value; a present invalid value rejects the whole snapshot.
(defun gui-snap-ok (res / e key val ok seen)
  (setq ok (and (listp res) res) seen nil)
  (foreach e (if ok res nil)
    (if ok
      (if (or (not (listp e)) (null e) (not (listp (cdr e)))
              (/= (length e) 2)
              (not (= (type (car e)) 'STR)) (member (car e) seen))
        (setq ok nil)
        (progn
          (setq key (car e) val (cadr e))
          (setq seen (cons key seen))
          (cond
            ( (= key "h566-ver")
              (if (not (equal val 1)) (setq ok nil)) )
            ( (or (member key (gui-text-keys))
                  (= key "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn"))
              (if (and (not (null val))
                       (not (and (= (type val) 'STR)
                                 (= (length (tb-lay-list val)) 1)
                                 (or (/= key "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn")
                                     (equal val (car (tb-lay-list val)))))))
                (setq ok nil)) )
            ( (or (member key (gui-common-keys))
                  (= key "N\U+1ED1i n\U+00E9t th\U+1EA5p"))
              (if (and (not (null val)) (not (gui-snap-lay val)))
                (setq ok nil)) )
            ;; Retired role surfaces and drawing inputs: reject a malformed
            ;; legacy value, but a well-formed one is accepted and discarded.
            ( (member key (list "L\U+1EC1 GC" "M\U+1EB7t \U+0111\U+01B0\U+1EDDng" "Taluy" "\U+0110\U+00E1y \U+0111\U+1EAFp"))
              (if (and (not (null val)) (not (gui-snap-lay val)))
                (setq ok nil)) )
            ( (member key (list "giuak98" "bienk98" "danhcap" "cpdg"))
              (if (not (member val (list "0" "1"))) (setq ok nil)) )
            ( (member key (list "cpg-rad" "lt-rad"))
              (if (and (not (null val))
                       (not (h566-radius-p val)))
                (setq ok nil)) )
            ( (member key (list "cpg-off" "cpg-tk-off"))
              (if (and (not (null val)) (not (numberp val))) (setq ok nil)) )
            ( (member key (list "lt-text" "lt-dong"))
              (if (not (gui-snap-lt-ok val T)) (setq ok nil)) )
            ( (= key "lt-kl")
              (if (not (gui-snap-lt-ok val nil)) (setq ok nil)) )
            ( (= key "page")
              (if (not (or (null val)
                           (member val (list "station" "pld" "kl" "lt"))))
                (setq ok nil)) )
            ( T (setq ok nil) )
          )
        )
      )
    )
  )
  ok
)

;; gui-snap-load reads the stored text as data and replaces only safe globals.
;; A canonical snapshot assigns every owned field, including nil. A legacy one
;; is classified without prompting; a conflict waits for an explicit choice.
(defun gui-snap-load (/ raw res ok e key val lay ver)
  (setq raw (vl-catch-all-apply 'getenv (list "H566_GUI_SETTINGS_V1")))
  (if (and (not (vl-catch-all-error-p raw)) (= (type raw) 'STR) (/= raw ""))
    (progn
      (setq res (vl-catch-all-apply 'read (list raw)))
      (setq ok (if (vl-catch-all-error-p res)
                 nil
                 (vl-catch-all-apply 'gui-snap-ok (list res))))
      (if (and (not (vl-catch-all-error-p ok)) ok)
        (progn
          (setq lay nil ver nil)
          (foreach e res
            (setq key (car e) val (cadr e))
            ;; Presence in the validated snapshot wins, including an explicit clear.
            (if (and (= key "N\U+1ED1i n\U+00E9t th\U+1EA5p")
                     (not (assoc (tb-noi-lab) res)))
              (setq key (tb-noi-lab)))
            (cond
              ( (= key "h566-ver") (setq ver val) )
              ( (member key (gui-common-keys))
                (setq lay (append lay (list (cons key (gui-snap-lay val))))) )
              ( (= key "cpg-rad") (setq *CPDG-RAD* val) )
              ( (= key "cpg-off") (setq *CPDG-OFF* val) )
              ( (= key "cpg-tk-off") (setq *CPDG-TK-OFF* val) )
              ( (= key "lt-rad") (setq *LT-RAD* val) )
              ( (= key "lt-text") (setq *LT-TEXT* val) )
              ( (= key "lt-dong") (setq *LT-DONG* val) )
              ( (= key "lt-kl") (setq *LT-KL* val) )
              ( (= key "page") (setq *GUI-PAGE* val) )
            )
          )
          (setq *GUI-LAY* lay)
          (setq *GUI-ROWS* nil)
          (setq *GUI-PICK* nil *GUI-TICK* nil *LT-PICK* nil)
          (if (= ver 1)
            (progn
              ;; A valid older snapshot owns the new fields too: absent Text TK
              ;; and cpg-tk-off are cleared, never inherited from this session.
              (if (not (assoc "cpg-tk-off" res)) (setq *CPDG-TK-OFF* nil))
              (setq *LT-TEXT* (tb-lay-list (gui-lay-get "L\U+00FD tr\U+00ECnh")))
              (if (/= (length *LT-TEXT*) 1) (setq *LT-TEXT* nil))
              (setq *LT-DONG* (tb-lay-list (gui-lay-get "D\U+00F3ng TK")))
              (if (/= (length *LT-DONG*) 1) (setq *LT-DONG* nil))
              (setq *LT-RAD* *CPDG-RAD*)
              (if (not (member *GUI-PAGE* (list "station" "pld" "kl")))
                (setq *GUI-PAGE* "station"))
              (setq *H566-MIG* nil)
              (setq *H566-GUI-VER* 1))
            (progn
              (if (= *GUI-PAGE* "lt") (setq *GUI-PAGE* "kl"))
              (if (not (member *GUI-PAGE* (list "station" "pld" "kl")))
                (setq *GUI-PAGE* "station"))
              (gui-mig-classify))
          )
        )
      )
    )
  )
)

;; gui-snap-once loads one snapshot per session. A later APPLOAD sees the
;; marker and keeps the values the user changed in this session.
(defun gui-snap-once ()
  (if (null *H566-GUI-LOADED*)
    (progn
      (gui-snap-load)
      (setq *H566-GUI-LOADED* T)
    )
  )
)

;; cp-role-pts keeps the box centers of one source layer, in record order.
(defun cp-role-pts (records lay / out it pt)
  (setq out nil)
  (foreach it records
    (if (and lay (= (strcase (car it)) (strcase lay))
             (setq pt (cp-u-pt it)))
      (setq out (cons pt out))
    )
  )
  (reverse out)
)

;; cp-gui-lay-of accepts or refuses one existing selection and returns its layer.
(defun cp-gui-lay-of (sel / ed lay)
  (if sel
    (progn
      (setq ed (h566-read (car sel) '(0 8)))
      (setq lay (if ed (cdr (assoc 8 ed)) nil))
      (cond
        ( (and ed (= (cdr (assoc 0 ed)) "INSERT"))
          (alert "\U+0110\U+1ED1i t\U+01B0\U+1EE3ng ch\U+1ECDn l\U+00E0 BLOCK. L\U+1EC7nh kh\U+00F4ng ph\U+00E1 kh\U+1ED1i. CPDG d\U+1EEBng.") nil )
        ( (or (null lay) (= lay ""))
          (princ "\n\U+0110\U+1ED1i t\U+01B0\U+1EE3ng kh\U+00F4ng c\U+00F3 layer. Kh\U+00F4ng \U+0111\U+0103ng k\U+00FD.") nil )
        ;; A marker on the H566 output layer is refused by role, and says so.
        ;; Reporting it as a hidden source sent the operator to LAYON/THAW for nothing.
        ( (cp-output-layer-p lay)
          (princ "\nDa chon layer H566_vongtron (vong tron dang ky), khong phai mau nguon. Chon lai TEXT/MTEXT ly trinh hoac dong TK.") "*CPDG-RETRY*" )
        ( (not (cp-source-visible-p (car sel)))
          (princ (strcat "\nNguon dang an (layer: " lay "). Hay LAYON/THAW truoc khi chon mau.")) nil )
        ( (cp-lay-bad lay)
          (alert (strcat "Layer " lay " \U+0111ang \U+0111\U+00F3ng b\U+0103ng ho\U+1EB7c \U+0111ang kh\U+00F3a. CPDG d\U+1EEBng.")) nil )
        ( T lay )
      )
    )
  )
)

;; cp-gui-pick-layer reads one sample and returns its layer, or nil after refusing it.
;; A marker tap re-asks in place instead of cancelling the whole pick.
(defun cp-gui-pick-layer (msg / sel lay)
  (setq sel (entsel msg) lay (cp-gui-lay-of sel))
  (while (cp-retry-p lay)
    (setq sel (entsel msg) lay (cp-gui-lay-of sel)))
  lay
)