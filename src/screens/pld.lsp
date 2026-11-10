

(defun gui-actions ()
  (gui-tabs)
  (action_tile "f_noinet" "(gui-request \"pld\" (tb-noi-lab) \"layers\")")
  (action_tile "f_duonghoanthien" "(gui-request \"pld\" \"\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n\" \"layers\")")
  (action_tile "f_taluy" "(gui-request \"pld\" \"Taluy\" \"layers\")")
  (action_tile "f_duongtunhien" "(gui-request \"pld\" \"\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn\" \"pick\")")
  (action_tile "c_duongtunhien" "(gui-request \"pld\" \"\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn\" \"field-clear\")")
  (action_tile "f_k98" "(gui-request \"pld\" \"K98\" \"layers\")")
  (action_tile "f_bok95" "(gui-request \"pld\" \"Bo K95\" \"layers\")")
  (action_tile "f_bocpdg" "(gui-request \"pld\" \"Bo CPDG\" \"layers\")")
  (action_tile "op_bienk98" "(gui-request \"pld\" \"bienk98\" \"op\")")
  (action_tile "op_morongbienk98" "(gui-request \"pld\" \"morongbienk98\" \"op\")")
  (action_tile "op_danhcap" "(gui-request \"pld\" \"danhcap\" \"op\")")
  (action_tile "op_duonghoanthien" "(gui-request \"pld\" \"duonghoanthien\" \"op\")")
  (action_tile "op_bok98" "(gui-request \"pld\" \"bok98\" \"op\")")
  (action_tile "op_bolopdap" "(gui-request \"pld\" \"bolopdap\" \"op\")")
  (action_tile "op_cpdg" "(gui-request \"pld\" \"cpdg\" \"op\")")
  (action_tile "op_dongtk" "(gui-request \"pld\" \"dongtk\" \"op\")")
  (action_tile "op_xoacongtrinhphu" "(gui-request \"pld\" \"xoacongtrinhphu\" \"op\")")
)

(defun gui-fill ()
  (gui-lay-count-fill "f_noinet" (tb-noi-lab))
  (gui-lay-count-fill "f_duonghoanthien" "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n")
  (gui-lay-count-fill "f_taluy" "Taluy")
  (set_tile "v_duongtunhien" (gui-lay-get "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn"))
  (gui-lay-count-fill "f_k98" "K98")
  (gui-lay-count-fill "f_bok95" "Bo K95")
  (gui-lay-count-fill "f_bocpdg" "Bo CPDG")
)

;; One button, one operation. The window is complete before the flags are set,
;; so a cancelled pick cannot start a command on a half-built window. Only the
;; window prompts are guarded; the native command owns its own *error* cleanup,
;; so a native failure propagates instead of being claimed as success here.
(defun gui-op (key / p1 p2 zone *GUI-ZONE*)
  (if (not (member key (list "giuak98" "bienk98" "morongbienk98" "danhcap"
                             "duonghoanthien" "cpdg" "dongtk" "bok98" "bolopdap"
                             "xoacongtrinhphu")))
    (princ "\nThao t\U+00E1c kh\U+00F4ng h\U+1EE3p l\U+1EC7. Kh\U+00F4ng ch\U+1EA1y l\U+1EC7nh.")
    (progn
      (setq p1 (vl-catch-all-apply 'getpoint
                  (list "\nG\U+00F3c th\U+1EE9 nh\U+1EA5t c\U+1EE7a v\U+00F9ng qu\U+00E9t: ")))
      (if (or (vl-catch-all-error-p p1) (null p1))
        (princ "\nCh\U+01B0a ch\U+1ECDn v\U+00F9ng. Kh\U+00F4ng k\U+1EBB.")
        (progn
          (setq p2 (vl-catch-all-apply 'getcorner (list p1 "\nG\U+00F3c c\U+00F2n l\U+1EA1i: ")))
          (if (or (vl-catch-all-error-p p2) (null p2))
            (princ "\nCh\U+01B0a ch\U+1ECDn g\U+00F3c th\U+1EE9 hai. Kh\U+00F4ng k\U+1EBB.")
            (progn
              ;; Capture the native crossing selection once, with the window in
              ;; view. This exact set, not a later global ssget, is the
              ;; authoritative source scope.
              (setq zone (gui-capture p1 p2 nil))
              (if (or (vl-catch-all-error-p zone) (null zone)
                      (= 0 (sslength zone)))
                (princ "\nV\U+00F9ng ch\U+1ECDn r\U+1ED7ng ho\U+1EB7c kh\U+00F4ng \U+0111\U+01B0a \U+0111\U+01B0\U+1EE3c v\U+00E0o m\U+00E0n h\U+00ECnh. Kh\U+00F4ng k\U+1EBB.")
                (progn
                  (setq *GUI-FROM* T)
                  (setq *GUI-WIN* (list p1 p2))
                  (setq *GUI-ZONE* zone)
                  (cond
                    ( (= key "giuak98") (h566-op-giuak98) )
                    ( (= key "bienk98") (h566-op-bienk98) )
                    ( (= key "morongbienk98") (h566-op-morongbienk98) )
                    ( (= key "danhcap") (h566-op-danhcap) )
                    ( (= key "duonghoanthien") (h566-op-duonghoanthien) )
                    ( (= key "dongtk") (h566-op-dongtk) )
                    ( (= key "xoacongtrinhphu") (h566-op-xoacongtrinhphu) )
                    ( (= key "bok98") (h566-op-bok98) )
                    ( (= key "bolopdap") (h566-op-bolopdap) )
                    ( T (h566-op-cpdg) )
                  )
                  (setq *GUI-ZONE* nil)
                  (setq *GUI-FROM* nil)
                  (setq *GUI-WIN* nil)
                )
              )
            )
          )
        )
      )
    )
  )
  (princ)
)