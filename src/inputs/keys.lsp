

(defun gui-common-keys ()
  (list "\U+0110\U+01B0\U+1EDDng t\U+1EF1 nhi\U+00EAn" (tb-noi-lab) "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n" "Taluy" "K98" "Bo K95" "Bo CPDG" "D\U+00F3ng TK" "L\U+00FD tr\U+00ECnh" "Text TK")
)

;; Text TK is the independently picked label beside the centreline guide. It is
;; a single-layer field like Lý trình and does not replace the station sample.
(defun gui-text-keys ()
  (list "L\U+00FD tr\U+00ECnh" "D\U+00F3ng TK" "Text TK")
)

(defun gui-multi-keys ()
  (list (tb-noi-lab) "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n" "Taluy" "K98" "Bo K95" "Bo CPDG")
)

;; gui-seed folds the two old row names onto the canonical keys and drops unsafe
;; payloads. It never creates a display row and never arms an operation.
(defun gui-seed (/ keep old)
  (setq keep nil)
  (foreach pair *GUI-LAY*
    (if (and (listp pair) (= (type (car pair)) 'STR)
             (or (null (cdr pair)) (= (type (cdr pair)) 'STR)))
      (setq keep (cons pair keep))
    )
  )
  (setq *GUI-LAY* (reverse keep))
  (foreach old (list "N\U+1ED1i n\U+00E9t th\U+1EA5p" "V\U+1EBFt b\U+00F9n" "N\U+1ED1i" "\U+0110\U+00E1nh c\U+1EA5p" "N\U+1ED1i \U+0111\U+00E1nh c\U+1EA5p (n\U+00E9t b\U+1ECB c\U+1EAFt tr\U+01B0\U+1EDBc)"
                     "N\U+1ED1i \U+0111\U+00E1nh c\U+1EA5p (n\U+00E9t b\U+1ECB c\U+1EAFt - n\U+00E9t ch\U+00EDnh - c\U+00E1c n\U+00E9t n\U+1ED1i)")
    (if (assoc old *GUI-LAY*)
      (progn
        (gui-lay-add (tb-noi-lab) (gui-lay-get old))
        (setq *GUI-LAY* (vl-remove (assoc old *GUI-LAY*) *GUI-LAY*))
      )
    )
  )
  ;; The two old K98 role lists fold onto the one K98 list, LDXKC first.
  (foreach old (list "K98 LDXKC" "K98 TC")
    (if (assoc old *GUI-LAY*)
      (progn
        (gui-lay-add "K98" (gui-lay-get old))
        (setq *GUI-LAY* (vl-remove (assoc old *GUI-LAY*) *GUI-LAY*))
      )
    )
  )
  ;; The retired role surfaces and drawing input never come back as layer lists.
  ;; Taluy remains a layer list, but its old sample ENAME is always discarded.
  (foreach old (list "L\U+1EC1 GC" "M\U+1EB7t \U+0111\U+01B0\U+1EDDng" "\U+0110\U+00E1y \U+0111\U+1EAFp")
    (setq keep nil)
    (foreach pair *GUI-LAY*
      (if (not (equal (car pair) old)) (setq keep (cons pair keep)))
    )
    (setq *GUI-LAY* (reverse keep))
  )
  (setq keep nil)
  (foreach pair *GUI-ROWS*
    (if (not (and (listp pair)
                  (member (car pair) (list "Taluy" "\U+0110\U+00E1y \U+0111\U+1EAFp"))))
      (setq keep (cons pair keep))
    )
  )
  (setq *GUI-ROWS* (reverse keep))
)

(defun gui-row-put (lab en / old)
  (setq old (assoc lab *GUI-ROWS*))
  (setq *GUI-ROWS*
    (if old
      (subst (cons lab en) old *GUI-ROWS*)
      (append *GUI-ROWS* (list (cons lab en)))
    )
  )
  en
)

(defun gui-field-layers (lab)
  (if (= lab "KL")
    (cp-gui-names *LT-KL*)
    (tb-lay-list (gui-lay-get lab))
  )
)

;; A count is display only. The stored value stays the layer-name list.
(defun gui-lay-count (lab)
  (itoa (length (gui-field-layers lab)))
)

;; The count is the single clickable item in its value list. Rebuilding the
;; list unselected is what lets a later single click fire the f_* action again.
(defun gui-lay-count-fill (key lab)
  (start_list key)
  (add_list (gui-lay-count lab))
  (end_list)
  (set_tile key "")
)

(defun gui-dx-text (/ dx)
  (setq dx (vl-catch-all-apply 'gui-dong-dx nil))
  (if (not (numberp dx)) (setq dx *CPDG-OFF*))
  (if (numberp dx) (rtos dx 2 3) "")
)

(defun gui-lay-get (lab / pair)
  (setq pair (assoc lab *GUI-LAY*))
  (if (and pair (= (type (cdr pair)) 'STR) (/= (cdr pair) "")) (cdr pair) "")
)

(defun cp-gui-names (lst / ok s)
  (if (listp lst)
    (progn
      (setq ok T)
      (foreach s lst
        (if (not (and (= (type s) 'STR) (/= s "")))
          (setq ok nil)
        )
      )
      (if ok lst nil)
    )
  )
)