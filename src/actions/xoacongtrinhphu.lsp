;; Conservative removal of detached finishing-layer components.

(defun xcp-finite-p (v)
  (and (numberp v) (< (abs v) 1e100)))

(defun xcp-finite-point-p (p)
  (and (listp p) (>= (length p) 3)
       (xcp-finite-p (car p)) (xcp-finite-p (cadr p))
       (xcp-finite-p (caddr p))))

(defun xcp-protected-layer-p (lay)
  (and (= (type lay) 'STR)
       (or (wcmatch (strcase lay) "H566_*")
           (wcmatch (strcase lay) "566_*"))))

(defun xcp-layer-state (lay / rec flags color)
  (setq rec (if (= (type lay) 'STR) (tblsearch "LAYER" lay))
        flags (cdr (assoc 70 rec))
        color (cdr (assoc 62 rec)))
  (if (and rec (numberp flags) (numberp color)
           (= 0 (logand flags 7)) (>= color 0))
    (list lay flags color)))

(defun xcp-layers (/ raw lays lay seen bad)
  (setq raw (gui-lay-get "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n")
        lays (gui-field-layers "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n"))
  (cond
    ((or (= raw "") (null lays)) (list "err" "Ch\U+01B0a ch\U+1ECDn layer \U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n."))
    ((or (= (substr raw 1 1) ",")
         (= (substr raw (strlen raw) 1) ",")
         (vl-string-search ",," raw))
      (list "err" "Danh s\U+00E1ch layer \U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n kh\U+00F4ng h\U+1EE3p l\U+1EC7."))
    (T
      (setq bad nil seen nil)
      (foreach lay lays
        (if (or (/= (type lay) 'STR) (= lay "")
                (/= lay (vl-string-trim " " lay))
                (vl-string-search (chr 9) lay)
                (tb-lay-wild lay)
                (xcp-protected-layer-p lay)
                (bc-lay-has lay seen)
                (null (xcp-layer-state lay)))
          (setq bad lay)
          (setq seen (append seen (list lay))))
      (if bad
        (list "err" (strcat "Layer kh\U+00F4ng h\U+1EE3p l\U+1EC7, \U+0111ang t\U+1EAFt/\U+0111\U+00F3ng b\U+0103ng/kh\U+00F3a, ho\U+1EB7c kh\U+00F4ng \U+0111\U+01B0\U+1EE3c h\U+1ED7 tr\U+1EE3: " bad))
        (list "ok" lays))))))

;; Taluy roles come only from the configured exact layer list.
(defun xcp-taluy-layers (layers / raw talays lay bad seen)
  (setq raw (gui-lay-get "Taluy")
        talays (gui-field-layers "Taluy"))
  (cond
    ((or (= raw "") (null talays))
      (list "err" "Chua chon layer Taluy."))
    ((or (= (substr raw 1 1) ",")
         (= (substr raw (strlen raw) 1) ",")
         (vl-string-search ",," raw))
      (list "err" "Danh sach layer Taluy khong hop le."))
    (T
      (setq bad nil seen nil)
      (foreach lay talays
        (if (or (/= (type lay) 'STR) (= lay "")
                (/= lay (vl-string-trim " " lay))
                (vl-string-search (chr 9) lay)
                (tb-lay-wild lay)
                (vl-string-search "#" lay)
                (vl-string-search "@" lay)
                (vl-string-search "." lay)
                (vl-string-search "~" lay)
                (vl-string-search "[" lay)
                (vl-string-search "]" lay)
                (bc-lay-has lay seen)
                (not (bc-lay-has lay layers))
                (null (xcp-layer-state lay)))
          (setq bad lay)
          (setq seen (append seen (list lay)))))
      (if bad
        (list "err" (strcat "Layer Taluy khong hop le, ngoai tap Duong hoan thien, hoac dang an/khoa: " bad))
        (progn
          (princ (strcat "\n[xcp] Layer taluy da cau hinh: " (vl-prin1-to-string talays)))
          (list "ok" talays))))))

(defun xcp-zone-handles (/ i out en)
  (setq i 0)
  (if (and *GUI-ZONE* (= (type *GUI-ZONE*) 'PICKSET))
    (while (< i (sslength *GUI-ZONE*))
      (setq en (ssname *GUI-ZONE* i)
            out (cons en out)
            i (1+ i))))
  (reverse out))

;; Common DXF owner 330 is outside every 102 group; reactor 330 is not an owner.
(defun xcp-owner-ref (ed / pair code value depth owner bad rec)
  (setq depth 0)
  (foreach pair ed
    (setq code (car pair) value (cdr pair))
    (cond
      ((= code 102)
        (cond
          ((/= (type value) 'STR) (setq bad T))
          ((= (substr value 1 1) "{") (setq depth (1+ depth)))
          ((= value "}")
            (if (> depth 0) (setq depth (1- depth)) (setq bad T)))
          (T (setq bad T))))
      ((and (= code 330) (= depth 0))
        (if (or owner (/= (type value) 'ENAME))
          (setq bad T)
          (setq owner value)))))
  (if (and (null bad) (= depth 0) owner
           (setq rec (vl-catch-all-apply 'entget (list owner)))
           (not (vl-catch-all-error-p rec))
           (equal (cdr (assoc 0 rec)) "BLOCK_RECORD"))
    owner))

;; Read each entity's current owner natively; bridge once per block to OwnerID.
;; The mapping is action-local and does not cache entity membership or snapshots.
(defun xcp-space-of (en / *LTQ-SPACES* ed owner hit sp)
  (setq ed (vl-catch-all-apply 'entget (list en)))
  (if (and (not (vl-catch-all-error-p ed)) ed
           (setq owner (xcp-owner-ref ed)))
    (if (setq hit (assoc owner *XCP-OWNERS*))
      (cdr hit)
      (progn
        (setq sp (ltq-space-of en))
        (if (numberp sp)
          (progn
            (setq *XCP-OWNERS* (cons (cons owner sp) *XCP-OWNERS*))
            sp))))))

(defun xcp-zone-owner (layers / i en ed lay owner sp bad)
  (setq i 0)
  (while (and *GUI-ZONE* (< i (sslength *GUI-ZONE*)) (null bad))
    (setq en (ssname *GUI-ZONE* i)
          ed (entget en)
          lay (cdr (assoc 8 ed)))
    (if (and lay (bc-lay-has lay layers))
      (progn
        (setq sp (xcp-space-of en))
        (cond
          ((null sp) (setq bad "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c OwnerID ngu\U+1ED3n"))
          ((and owner (not (equal owner sp)))
            (setq bad "v\U+00F9ng qu\U+00E9t ch\U+1EE9a nhi\U+1EC1u kh\U+00F4ng gian"))
          (T (setq owner sp)))))
    (setq i (1+ i)))
  (cond (bad (list "err" bad))
        ((null owner) (list "empty" nil))
        (T (list "ok" owner))))

;; Hidden target-layer entities are only a refusal census; geometry candidates
;; still come exclusively from the captured crossing set.
(defun xcp-hidden-source-census (layers owner / ss i en sp bad)
  (setq ss (vl-catch-all-apply 'ssget
             (list "_X" (list (cons 8 (bc-lay-str layers)) (cons 60 1)))))
  (if (vl-catch-all-error-p ss)
    (setq bad "Kh\U+00F4ng ki\U+1EC3m tra \U+0111\U+01B0\U+1EE3c ngu\U+1ED3n b\U+1ECB \U+1EA9n tr\U+00EAn c\U+00E1c layer \U+0111\U+00E3 ch\U+1ECDn."))
  (if (and (null bad) ss)
    (progn
      (setq i 0)
      (while (and (< i (sslength ss)) (null bad))
        (setq en (ssname ss i) sp (xcp-space-of en))
        (cond
          ((null sp) (setq bad "Kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c OwnerID c\U+1EE7a ngu\U+1ED3n b\U+1ECB \U+1EA9n."))
          ((equal sp owner)
            (setq bad (strcat "C\U+00F3 ngu\U+1ED3n b\U+1ECB \U+1EA9n tr\U+00EAn layer \U+0111\U+00E3 ch\U+1ECDn; kh\U+00F4ng th\U+1EC3 x\U+00E1c nh\U+1EADn c\U+1EE5m: "
                              (xcp-handle en)))))
        (setq i (1+ i)))))
  (if bad (list "err" bad) (list "ok" T)))

;; A filtered entget walks the large REGAPP table on every snapshot.
;; Keep full native DXF and all applications; uncertain COM data uses native XDATA.
;; ponytail: binary/unknown values and suspect strings keep the lossless native path.
(defun xcp-read (en / ed fast)
  (setq ed (vl-catch-all-apply 'entget (list en)))
  (if (and (not (vl-catch-all-error-p ed)) ed)
    (progn
      (setq fast
        (vl-catch-all-apply
          '(lambda (/ obj codes vals pair code value name app apps seen bad)
            (setq obj (vlax-ename->vla-object en))
            (vla-GetXData obj "" 'codes 'vals)
            (setq codes (cp-reg-com-val codes)
                  vals (mapcar 'cp-reg-com-val (cp-reg-com-val vals)))
            (if (and (listp codes) (= (length codes) (length vals))
                     (vl-every '(lambda (code) (= (type code) 'INT)) codes)
                     (or (null codes) (= (car codes) 1001)))
              (progn
                (foreach pair (mapcar 'cons codes vals)
                  (setq code (car pair) value (cdr pair))
                  (if (and (= (type value) 'STR) (vl-string-search "?" value))
                    (setq bad T))
                  (cond
                    ((= code 1001)
                      (if name (setq apps (cons (cons name (reverse app)) apps)))
                      (setq name value app nil)
                      (if (and (= (type name) 'STR) (/= name "")
                               (not (member (strcase name) seen)))
                        (setq seen (cons (strcase name) seen))
                        (setq bad T)))
                    ((and name
                          (cond
                            ((member code '(1000 1003 1005)) (= (type value) 'STR))
                            ((= code 1002) (member value '("{" "}")))
                            ((member code '(1010 1011 1012 1013))
                              (and (xcp-finite-point-p value) (= (length value) 3)))
                            ((member code '(1040 1041 1042)) (xcp-finite-p value))
                            ((member code '(1070 1071)) (= (type value) 'INT))))
                      (setq app (cons pair app)))
                    (T (setq bad T))))
                (if name (setq apps (cons (cons name (reverse app)) apps)))
                (if (null bad) (list T (reverse apps))))))
          nil))
      (if (and (not (vl-catch-all-error-p fast)) fast)
        (progn
          (setq *XCP-XDATA-FAST* (1+ *XCP-XDATA-FAST*))
          (append ed (if (cadr fast) (list (cons -3 (cadr fast))))))
        (progn
          (setq *XCP-XDATA-NATIVE* (1+ *XCP-XDATA-NATIVE*)
                ed (vl-catch-all-apply 'entget (list en '("*"))))
          (if (and (not (vl-catch-all-error-p ed)) ed) ed))))))

(defun xcp-source-snapshot (en / ed sp lay)
  (setq ed (vl-catch-all-apply 'xcp-read (list en))
        sp (xcp-space-of en))
  (if (and (not (vl-catch-all-error-p ed)) ed sp)
    (list en ed sp (cdr (assoc 8 ed))))
)

;; entget confirms native erasure without COM conversion or a drawing-wide scan.
(defun xcp-erased-p (en / ed)
  (setq ed (vl-catch-all-apply 'entget (list en)))
  (and (= (type en) 'ENAME) (not (vl-catch-all-error-p ed)) (null ed)))

(defun xcp-snapshot-live-p (snap / en ed sp fresh)
  (if (equal (caddr snap) "HEADER-DEFINITION")
    (and (setq fresh (xcp-header-definition-snapshot (car snap)))
         (or (equal snap fresh)
             (and owned journal (xcp-header-definition-live-p snap fresh journal))))
    (progn
      (setq en (car snap)
            ed (vl-catch-all-apply 'xcp-read (list en))
            sp (xcp-space-of en))
      (and (not (vl-catch-all-error-p ed)) ed
           (equal (cadr snap) ed)
           sp (equal (caddr snap) sp)
           (equal (cadddr snap) (cdr (assoc 8 ed)))))))

(defun xcp-snapshot-find (en snaps / hit snap)
  (foreach snap snaps (if (equal en (car snap)) (setq hit snap)))
  hit)

(defun xcp-source-by-en (en sources / hit src)
  (foreach src sources (if (equal en (car src)) (setq hit src)))
  hit)

(defun xcp-sources (layers owner / i en ed lay typ sp app pts snap src out bad)
  (setq i 0)
  (while (and *GUI-ZONE* (< i (sslength *GUI-ZONE*)) (null bad))
    (setq en (ssname *GUI-ZONE* i)
          ed (vl-catch-all-apply 'entget (list en))
          lay (if (and (not (vl-catch-all-error-p ed)) ed) (cdr (assoc 8 ed))))
    (if (and lay (bc-lay-has lay layers))
      (progn
        (setq typ (cdr (assoc 0 ed)) sp (xcp-space-of en)
              snap (xcp-source-snapshot en)
              app (if snap (cp-reg-app-of (cadr snap))))
        (cond
          ((null snap)
            (setq bad (strcat "Khong doc duoc snapshot/XDATA nguon: " (xcp-handle en))))
          ((or (null sp) (not (equal owner sp)))
            (setq bad (strcat "OwnerID kh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh/h\U+1EE3p l\U+1EC7 t\U+1EA1i " (xcp-handle en))))
          ((not (cp-source-visible-p en))
            (setq bad (strcat "Ngu\U+1ED3n \U+1EA9n/t\U+1EAFt ho\U+1EB7c kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c: " (xcp-handle en))))
          ((not (member typ '("LINE" "LWPOLYLINE" "POLYLINE")))
            (setq bad (strcat "H\U+00ECnh h\U+1ECDc ngu\U+1ED3n kh\U+00F4ng h\U+1ED7 tr\U+1EE3: " (xcp-handle en) "/" typ)))
          (T
            (setq pts (cp-dap-audit-points en))
            (if (or (null pts) (not (vl-every 'xcp-finite-point-p pts)) (null snap))
              (setq bad (strcat "Kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c h\U+00ECnh h\U+1ECDc ngu\U+1ED3n: " (xcp-handle en)))
              (setq src (list en lay sp pts snap (if app T nil))
                    out (append out (list src))))))))
    (setq i (1+ i)))
  (if bad (list "err" bad)
    (if out (list "ok" out) (list "empty" "No supported finishing geometry in captured scope."))))

(defun xcp-handle (en / ed)
  (setq ed (if (= (type en) 'ENAME) (entget en) nil))
  (if ed (cdr (assoc 5 ed)) "?")
)

;; Cover both the raw H566REG census and every candidate cp-reg-marks reads,
;; including other spaces and candidates that currently have no registration.
(defun xcp-registration-census ()
  (vl-catch-all-apply 'ssget
    (list "_X" (list (cons -4 "<OR") (list -3 (list "H566REG"))
                     (cons -4 "<AND") (cons 0 "TEXT,SOLID,LINE,CIRCLE")
                     (cons 8 "H566_*") (cons -4 "AND>") (cons -4 "OR>")))))

;; Capture all inputs BEFORE decoding; the complete witness is checked again
;; after decoding and around the owned erase batch, never trusted as a cache.
(defun xcp-registration-witness (/ ss i en snap out bad)
  (setq ss (xcp-registration-census) i 0)
  (if (or (vl-catch-all-error-p ss) (null ss))
    (setq bad "Cannot capture the complete registration input census."))
  (while (and (null bad) (< i (sslength ss)))
    (setq en (ssname ss i) snap (xcp-source-snapshot en))
    (if (null snap)
      (setq bad "Cannot snapshot a registration decoder input.")
      (setq out (cons snap out)))
    (setq i (1+ i)))
  (if bad (list "err" bad) (list "ok" (reverse out))))

;; Reuse derived records only while ALL their inputs are still identical.
;; Each call reads current membership, full DXF/all XDATA and native ownership.
(defun xcp-registration-current-p (regs / ss snaps snap ok)
  (setq ss (xcp-registration-census) snaps (nth 4 regs)
        ok (and (= (car regs) "ok") snaps
                (not (vl-catch-all-error-p ss)) ss
                (= (sslength ss) (length snaps))))
  (foreach snap snaps
    (if (not (and ok (ssmemb (car snap) ss) (xcp-snapshot-live-p snap)))
      (setq ok nil)))
  ok)

(defun xcp-registration-evidence (space / *GUI-FROM* *GUI-ZONE* *LTQ-SPACES*
                                    marks rows rawss i en ed app sp rec top bot
                                    members raw-current recs snapshots keys bad snap tick witness)
  ;; Decode the full registration index, not only endpoints inside the picked zone.
  (setq *GUI-FROM* nil *GUI-ZONE* nil *LTQ-SPACES* nil
        tick (getvar "MILLISECS") witness (xcp-registration-witness))
  (if (/= (car witness) "ok") (setq bad (cadr witness)))
  (setq rawss (vl-catch-all-apply 'ssget
                 (list "_X" (list (list -3 (list "H566REG"))))))
  (if (vl-catch-all-error-p rawss)
    (setq bad "Kh\U+00F4ng th\U+1EC3 qu\U+00E9t marker H566REG."))
  (if (and (null bad) rawss)
    (progn
      (setq i 0)
      (while (and (< i (sslength rawss)) (null bad))
        (setq en (ssname rawss i)
              snap (assoc en (cadr witness))
              ed (if snap (cadr snap))
              app (if ed (cp-reg-app-of ed))
              sp (if snap (caddr snap)))
        (if (or (null snap) (null ed) (null app) (not (numberp sp)))
          (setq bad "Marker H566REG kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c ho\U+1EB7c kh\U+00F4ng r\U+00F5 OwnerID."))
        (if (and (null bad) sp)
          (setq *LTQ-SPACES* (cons (cons en sp) *LTQ-SPACES*)))
        (if (and sp (equal sp space))
          (setq raw-current (cons en raw-current)))
        (setq i (1+ i)))
      (setq tick (h566-perf "xcp-reg-census" tick)
            marks (vl-catch-all-apply 'cp-reg-marks nil)
            tick (h566-perf "xcp-reg-decode" tick))
      (if (vl-catch-all-error-p marks)
        (setq bad "Kh\U+00F4ng gi\U+1EA3i m\U+00E3 \U+0111\U+01B0\U+1EE3c marker H566REG."))
      (if (null bad)
        (progn
          (setq rows (cp-reg-recs marks))
          (foreach rec rows
            (setq top (cp-reg-tdot rec) bot (cp-reg-bdot rec)
                  sp (xcp-space-of top))
            (if (or (null sp) (null (xcp-space-of bot)))
              (setq bad "C\U+1EB7p marker c\U+00F3 OwnerID kh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh."))
            (if (and (null bad)
                     (or (equal sp space) (equal (xcp-space-of bot) space)))
              (if (not (cp-reg-space-p rec))
                (setq bad "C\U+1EB7p H566REG b\U+1EAFc qua kh\U+00F4ng gian ho\U+1EB7c sai vai tr\U+00F2.")))
            (if (and (null bad) (equal sp space))
              (progn
                (if (or (not (xcp-finite-point-p (cp-reg-top rec)))
                        (not (xcp-finite-point-p (cp-reg-bot rec)))
                        (not (xcp-finite-p (cp-reg-axis rec))))
                  (setq bad "T\U+1ECDa \U+0111\U+1ED9 ho\U+1EB7c tr\U+1EE5c H566REG kh\U+00F4ng h\U+1EE3p l\U+1EC7."))
                (setq recs (append recs (list rec))
                      keys (append keys (list (strcat (cp-reg-stag rec) "|" (cp-reg-sguide rec))))
                      members (append members
                        (vl-remove nil (list (cp-reg-tdot rec) (cp-reg-bdot rec)
                                              (cp-reg-tag rec) (cp-reg-gl rec))))))))
          (foreach en raw-current
            (if (not (member en members))
              (setq bad "Marker H566REG b\U+1ECB thi\U+1EBFu, tr\U+00F9ng, sai payload ho\U+1EB7c b\U+1ECB b\U+1ECF s\U+00F3t khi gi\U+1EA3i m\U+00E3.")))
          (foreach en members
            (if (not (member en raw-current))
              (setq bad "B\U+1EA3n ghi H566REG kh\U+00F4ng c\U+00F3 trong census marker g\U+1ED1c.")))
          (setq tick (h566-perf "xcp-reg-pairs" tick))
          (foreach en raw-current
            (setq snap (assoc en (cadr witness)))
            (if (null snap)
              (setq bad "Kh\U+00F4ng ch\U+1EE5p \U+0111\U+01B0\U+1EE3c marker H566REG."))
            (if snap (setq snapshots (append snapshots (list snap)))))
          (setq tick (h566-perf "xcp-reg-snapshots" tick))
          (if (and (null bad) recs
                   (not (xcp-registration-current-p (list "ok" recs snapshots keys (cadr witness)))))
            (setq bad "Registration inputs changed while decoding; stop without erasing."))
          (h566-perf "xcp-reg-inputs-readback" tick)))))
  (cond
    (bad (list "err" bad))
    ((null recs) (list "err" "Kh\U+00F4ng c\U+00F3 \U+0111\U+0103ng k\U+00FD H566REG h\U+1EE3p l\U+1EC7 trong kh\U+00F4ng gian ngu\U+1ED3n."))
    (T (list "ok" recs snapshots keys (cadr witness)))))

(defun xcp-window-contains-p (pt / p a b x0 y0 x1 y1)
  (setq p (vl-catch-all-apply 'trans (list pt 0 1))
        a (if *GUI-WIN* (car *GUI-WIN*))
        b (if *GUI-WIN* (cadr *GUI-WIN*)))
  (and (not (vl-catch-all-error-p p)) (xcp-finite-point-p p)
       (xcp-finite-point-p a) (xcp-finite-point-p b)
       (/= (car a) (car b)) (/= (cadr a) (cadr b))
       (equal (caddr p) (caddr a) 1e-6)
       (equal (caddr a) (caddr b) 1e-6)
       (setq x0 (min (car a) (car b)) y0 (min (cadr a) (cadr b))
             x1 (max (car a) (car b)) y1 (max (cadr a) (cadr b)))
       (> (car p) x0) (< (car p) x1)
       (> (cadr p) y0) (< (cadr p) y1)))

(defun xcp-source-inside-p (src / pt ok)
  (setq ok T)
  (foreach pt (nth 3 src)
    (if (not (xcp-window-contains-p pt)) (setq ok nil)))
  ok)

;; Only the actual TK upper endpoint anchors a body, never its vertical span.
(defun xcp-guide-contact-p (atom top z / p)
  (setq p (cp-reg-xy top))
  (and (equal z (caddr top) 1e-6)
       (or (equal p (car atom)) (equal p (cadr atom))
           (cp-dap-trace-on-segment p (car atom) (cadr atom)))))

(defun xcp-atom-components (atoms / remain pending atom cand next comp out)
  (setq remain atoms)
  (while remain
    (setq pending (list (car remain)) remain (cdr remain) comp nil)
    (while pending
      (setq atom (car pending) pending (cdr pending) next nil)
      (foreach cand remain
        (if (cp-dap-trace-edge-touch atom cand)
          (setq pending (append pending (list cand)))
          (setq next (cons cand next))))
      (setq remain (reverse next) comp (cons atom comp)))
    (setq out (append out (list (reverse comp))))
  )
  out)

(defun xcp-atom-source-p (atom en / src hit)
  (foreach src (caddr atom)
    (if (equal en (car src)) (setq hit T)))
  hit)

(defun xcp-body-atom-p (atom talays / src hit)
  (foreach src (caddr atom)
    (if (and (not (bc-lay-has (cadr src) talays))
             (not (xcp-ditch-role-p (cadr src)))) (setq hit T)))
  hit)

(defun xcp-merge-source-rows (sources rows / src en row atom key atoms keys state reason found out)
  ;; One native entity gets one conservative disposition across every body component.
  (foreach src sources
    (setq en (car src) atoms nil keys nil state "AUX" reason "detached body")
    (setq found nil)
    (foreach row rows
      (if (member en (car row))
        (progn
          (setq found T)
          (foreach atom (nth 1 row)
            (if (and (xcp-atom-source-p atom en) (not (member atom atoms)))
              (setq atoms (append atoms (list atom)))))
          (foreach key (nth 2 row)
            (if (not (member key keys)) (setq keys (append keys (list key)))))
          (cond
            ((= (nth 3 row) "PROTECTED")
              (setq state "PROTECTED" reason (nth 4 row)))
            ((and (= (nth 3 row) "KEEP") (/= state "PROTECTED"))
              (setq state "KEEP" reason (nth 4 row)))
            ((and (= (nth 3 row) "PENDING") (member state '("AUX" "PENDING")))
              (setq state "PENDING" reason (nth 4 row)))
            ((and (= (nth 3 row) "AUX") (= state "AUX"))
              (setq reason (nth 4 row)))))))
    (if (or (not found) (null atoms))
      (setq state "PROTECTED" reason "missing source atom provenance"))
    (if (> (length keys) 1)
      (setq state "PROTECTED" reason "multiple registered guide owners"))
    (setq out (append out (list (list (list en) atoms keys state reason)))))
  out)

(defun xcp-source-row (en rows / row hit)
  (foreach row rows (if (member en (car row)) (setq hit row)))
  hit)

;; These exact observed roles admit supporting geometry, never erase authority.
(defun xcp-ditch-role-p (lay)
  (and (= (type lay) 'STR) (bc-lay-has lay '("Ranh Trai" "Ranh Phai"))))

;; All actual TK lines stay read-only and sealed. Only a live registered source
;; top grants MAIN authority; a shared baseline identifies a section, not MAIN.
;; Anchors: (section-key actual-top entity MAIN|PENDING); outer payload unchanged.
(defun xcp-tk-evidence (regs layers owner erased / raw lays lay i en ed snap pts top bot state
                                                 records states groups rec row key keys group anchors direct bad)
  (setq raw (gui-lay-get "D\U+00F3ng TK") lays (gui-field-layers "D\U+00F3ng TK") i 0)
  (if (or (null lays) (= raw "") (= (substr raw 1 1) ",")
          (= (substr raw (strlen raw) 1) ",") (vl-string-search ",," raw))
    (setq bad "Chua chon dung layer Dong TK."))
  (foreach lay lays
    (if (or (tb-lay-wild lay) (bc-lay-has lay layers) (null (xcp-layer-state lay)))
      (setq bad "Layer Dong TK khong an toan hoac trung layer xoa.")))
  (while (and (null bad) *GUI-ZONE* (< i (sslength *GUI-ZONE*)))
    (setq en (ssname *GUI-ZONE* i))
    (if (member en erased)
      (if (not (xcp-erased-p en)) (setq bad "TK census erased allowance is not confirmed."))
      (progn
        (setq ed (vl-catch-all-apply 'entget (list en)))
        (if (or (vl-catch-all-error-p ed) (null ed))
          (setq bad "Unreadable captured member during TK census.")
          (if (bc-lay-has (cdr (assoc 8 ed)) lays)
            (progn
              (setq snap (xcp-source-snapshot en) lay (cdr (assoc 8 ed))
                    pts (if (and snap (= (cdr (assoc 0 ed)) "LINE"))
                          (list (cdr (assoc 10 ed)) (cdr (assoc 11 ed))))
                    state (xcp-layer-state lay))
              (if (not (and snap (equal (caddr snap) owner) state (cp-source-visible-p en)
                            (= (cdr (assoc 0 ed)) "LINE") (= (length pts) 2)
                            (vl-every 'xcp-finite-point-p pts)
                            (equal (caar pts) (car (cadr pts)) 1e-6)
                            (equal (caddr (car pts)) (caddr (cadr pts)) 1e-6)
                            (/= (cadar pts) (cadr (cadr pts)))))
                (setq bad (strcat "Dong TK khong phai LINE dung hop le: " (xcp-handle en)))
                (progn
                  (setq top (if (> (cadar pts) (cadr (cadr pts))) (car pts) (cadr pts))
                        bot (if (> (cadar pts) (cadr (cadr pts))) (cadr pts) (car pts))
                        records (append records (list (list en snap top bot lay))))
                  (if (not (member state states)) (setq states (append states (list state)))))))))))
    (setq i (1+ i)))
  (foreach row records
    (foreach rec (cadr regs)
      (if (and (= (xcp-handle (car row)) (cp-reg-sguide rec))
               (bc-lay-has (nth 4 row) (list (cp-reg-olay rec)))
               (equal (nth 2 row) (cp-reg-top rec) 1e-6)
               (equal (nth 3 row) (cp-reg-bot rec) 1e-6))
        (progn
          (setq key (strcat (cp-reg-stag rec) "|" (cp-reg-sguide rec))
                group (list (nth 3 row) key (car row)))
          (if (not (member group groups)) (setq groups (append groups (list group))))))))
  (foreach row records
    (if (xcp-window-contains-p (nth 2 row))
      (progn
        (setq keys nil direct nil)
        (foreach group groups
          (if (and (equal (cadr (nth 3 row)) (cadar group) 1e-6)
                   (equal (caddr (nth 3 row)) (caddar group) 1e-6))
            (progn
              (if (not (member (cadr group) keys)) (setq keys (cons (cadr group) keys)))
              (if (equal (car row) (nth 2 group)) (setq direct T)))))
        (if (/= (length keys) 1)
          (setq bad "Dong TK chua gan duy nhat voi ly trinh da dang ky; khong xoa.")
          (setq anchors (append anchors
            (list (list (car keys) (nth 2 row) (car row) (if direct "MAIN" "PENDING")))))))))
  (cond (bad (list "err" bad))
        ((null anchors) (list "err" "Khong co dau tren Dong TK hop le trong vung quet."))
        (T (list "ok" (list raw lays records anchors states)))))

;; Re-read every TK dependency; registration has its own independent fresh seal.
(defun xcp-tk-current-p (proof erased / seal ok en fresh)
  (setq seal (nth 11 proof)
        ok (and (= (length seal) 5)
                (equal (gui-lay-get "D\U+00F3ng TK") (car seal))
                (equal (gui-field-layers "D\U+00F3ng TK") (cadr seal))))
  (foreach en (cadr proof)
    (if (assoc en (nth 2 seal)) (setq ok nil)))
  (foreach en erased
    (if (not (and (member en (cadr proof)) (xcp-erased-p en))) (setq ok nil)))
  (if (and ok (not (equal (nth 4 seal) "HEADER-ONLY")))
    (progn
      (setq fresh (xcp-tk-evidence (nth 3 proof) (mapcar 'car (nth 4 proof)) (nth 6 proof) erased))
      (setq ok (and (= (car fresh) "ok") (equal (cadr fresh) seal)))))
  ok)

;; Payload: raw finishing/Taluy policy, parsed layers, native witness records,
;; witness membership and layer states. Valid empty paths remain sealed records.
(defun xcp-ditch-evidence (layers talays owner erased / *CP-DAP-WHY* i en ed lay snap pts src got
                                                           witnesses members states state bad)
  (setq i 0 *CP-DAP-WHY* nil)
  (foreach lay talays
    (if (xcp-ditch-role-p lay) (setq bad "Layer ranh khong duoc dong thoi la Taluy.")))
  (while (and *GUI-ZONE* (< i (sslength *GUI-ZONE*)) (null bad))
    (setq en (ssname *GUI-ZONE* i))
    (if (member en erased)
      (if (not (xcp-erased-p en)) (setq bad "Erased-target allowance is not natively confirmed."))
      (progn
        (setq ed (vl-catch-all-apply 'entget (list en)))
        (if (or (vl-catch-all-error-p ed) (null ed))
          (setq bad "Unreadable captured member during ditch census.")
          (progn
            (setq lay (cdr (assoc 8 ed)))
            (if (and (xcp-ditch-role-p lay) (not (bc-lay-has lay layers)))
              (progn
                (setq snap (xcp-source-snapshot en)
                      state (xcp-layer-state lay)
                      pts (if snap (cp-dap-audit-points en)))
                (cond
                  ((or (bc-lay-has lay layers) (bc-lay-has lay talays))
                    (setq bad "Configured ditch role conflicts with BODY/Taluy inputs."))
                  ((or (null snap) (not (equal (caddr snap) owner))
                       (null state) (not (cp-source-visible-p en))
                       (xcp-protected-layer-p lay)
                       (cp-reg-app-of (cadr snap))
                       (not (member (cdr (assoc 0 ed)) '("LINE" "LWPOLYLINE" "POLYLINE")))
                       (null pts) (not (vl-every 'xcp-finite-point-p pts)))
                    (setq bad (strcat "Unsafe/unreadable ditch witness: " (xcp-handle en))))
                  (T
                    (setq src (list en lay owner pts snap nil)
                          got (cp-dap-trace-path-edges src (caddr (car pts)) nil))
                    (if (or (not (cadr got)) *CP-DAP-WHY* (not (xcp-source-inside-p src)))
                      (setq bad (strcat "Unsupported or clipped ditch witness: " (xcp-handle en)))
                      (progn
                        (setq witnesses (append witnesses (list src))
                              members (append members (list en)))
                        (if (not (member state states)) (setq states (append states (list state))))))))))))))
    (setq i (1+ i)))
  (if bad (list "err" bad)
    (list "ok" (list (gui-lay-get "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n")
                     (gui-lay-get "Taluy") layers talays witnesses members states))))

;; Evidence is explicit in proof[10], never a dynamically scoped validity cache.
;; Header-only proofs seal policy but have no geometry witness dependency.
(defun xcp-ditch-current-p (proof erased / seal fresh ok en)
  (setq seal (nth 10 proof)
        ok (and (= (length seal) 7)
                (equal (gui-lay-get "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n") (nth 0 seal))
                (equal (gui-lay-get "Taluy") (nth 1 seal))
                (equal (gui-field-layers "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n") (nth 2 seal))
                (equal (gui-field-layers "Taluy") (nth 3 seal))))
  (foreach en (cadr proof)
    (if (member en (nth 5 seal)) (setq ok nil)))
  (foreach en erased
    (if (not (and (member en (cadr proof)) (xcp-erased-p en))) (setq ok nil)))
  (if (and ok (not (equal (nth 6 seal) "HEADER-ONLY")))
    (progn
      (setq fresh (xcp-ditch-evidence (nth 2 seal) (nth 3 seal) (nth 6 proof) erased))
      (setq ok (and (= (car fresh) "ok") (equal (cadr fresh) seal)))))
  ok)

;; Freeze connected ORIGINAL BODY components after whole-source merging.
;; Registered components share an owner only by the same actual registration key;
;; detached owners use the canonical full component's native BODY handles.
;; Owner: (identity atoms registration-keys conservative-state body-handles).
(defun xcp-body-owners (components rows talays / comp atom provenance en ents handles keys key state row id old out)
  (foreach comp components
    (setq ents nil keys nil state "AUX")
    (foreach atom comp
      (foreach provenance (caddr atom)
        (if (and (not (bc-lay-has (cadr provenance) talays))
                 (not (xcp-ditch-role-p (cadr provenance))))
          (progn
            (setq en (car provenance))
            (if (not (member en ents)) (setq ents (cons en ents)))))))
    (foreach en ents
      (setq row (xcp-source-row en rows))
      (cond
        ((or (null row) (= (nth 3 row) "PROTECTED")) (setq state "PROTECTED"))
        ((and (= (nth 3 row) "KEEP") (/= state "PROTECTED")) (setq state "KEEP"))
        ((and (= (nth 3 row) "PENDING") (= state "AUX")) (setq state "PENDING")))
      (foreach key (nth 2 row) (if (not (member key keys)) (setq keys (cons key keys)))))
    (if (or (null ents) (> (length keys) 1)) (setq state "PROTECTED"))
    (setq handles (acad_strlsort (mapcar 'xcp-handle ents))
          id (if (= (length keys) 1) (list "REGISTERED" (car keys)) (cons "BODY" handles))
          old (assoc id out))
    (if old
      (progn
        (cond
          ((or (= state "PROTECTED") (= (nth 3 old) "PROTECTED")) (setq state "PROTECTED"))
          ((or (= state "KEEP") (= (nth 3 old) "KEEP")) (setq state "KEEP"))
          ((or (= state "PENDING") (= (nth 3 old) "PENDING")) (setq state "PENDING")))
        (setq handles (acad_strlsort (append handles (vl-remove-if '(lambda (h) (member h handles)) (nth 4 old))))
              out (subst (list id (append (nth 1 old) comp) keys state handles) old out)))
      (setq out (append out (list (list id comp keys state handles))))))
  out)

;; Only exact noded contacts to frozen owners count; no slope/terrain transit.
(defun xcp-owner-contacts (atoms owners / atom owner hit out)
  (foreach owner owners
    (setq hit nil)
    (foreach atom atoms
      (if (vl-some '(lambda (body) (cp-dap-trace-edge-touch atom body)) (nth 1 owner))
        (setq hit T)))
    (if hit (setq out (append out (list owner)))))
  out)

;; Retain frozen BODY identities for the later station pass, including conflicts.
(defun xcp-owner-seal (contacts guard / ids owner)
  (foreach owner contacts
    (if (not (member (car owner) ids)) (setq ids (append ids (list (car owner)))))
    ;; PENDING is not erase authority: stage2 still needs a genuine AUX column.
    (if (not (member (nth 3 owner) '("AUX" "PENDING"))) (setq guard T)))
  (list ids (if (or guard (> (length ids) 1)) T nil)
        (if (vl-some '(lambda (o) (= (nth 3 o) "PENDING")) contacts) "PENDING")))

(defun xcp-components (sources regs talays ditch-sources tk-evidence / *CP-DAP-WHY* edges src en z base got nodes atoms ditch-atoms
                       original support full-comps body-atoms body-comps full-comp body-comp atom srcrow provenance
                       ents keys rec key guard protected-ents body-rows body-sources owners contacts owner
                       ditch-comp ditch-rows ditch-row ditch-handles handles unresolved slope-atoms slope-rows
                       slope-row state reason guide-hit out ditch-source-rows allcontacts pending pending-rows)
  (setq *CP-DAP-WHY* nil)
  (foreach src (append sources ditch-sources)
    (setq en (car src) z (cp-dap-trace-z en))
    (if (not (numberp z)) (setq *CP-DAP-WHY* (strcat "Z ngu\U+1ED3n kh\U+00F4ng x\U+00E1c \U+0111\U+1ECBnh " (xcp-handle en))))
    (if (null base) (setq base z))
    (if (and (numberp z) (not (equal z base 1e-6)))
      (setq *CP-DAP-WHY* (strcat "Ngu\U+1ED3n kh\U+00F4ng c\U+00F9ng m\U+1EB7t ph\U+1EB3ng " (xcp-handle en))))
    (if (null *CP-DAP-WHY*)
      (progn
        (setq got (cp-dap-trace-path-edges src base edges))
        (if (cadr got)
          (setq edges (car got))
          (setq *CP-DAP-WHY* (strcat "H\U+00ECnh h\U+1ECDc/OCS/bulge kh\U+00F4ng an to\U+00E0n " (xcp-handle en)))))))
  (if (null *CP-DAP-WHY*) (setq nodes (cp-dap-trace-node edges)))
  ;; Strip witness provenance from the original-only safety/BODY graph.
  ;; A validated zero-length ditch has no atoms and therefore cannot bridge a tip.
  (foreach atom nodes
    (setq original nil support nil)
    (foreach provenance (caddr atom)
      (cond
        ((xcp-source-by-en (car provenance) sources)
          (setq original (cons provenance original))
          (if (xcp-ditch-role-p (cadr provenance)) (setq support (cons provenance support))))
        ((xcp-source-by-en (car provenance) ditch-sources) (setq support (cons provenance support)))
        (T (setq *CP-DAP-WHY* "Unknown noded source provenance."))))
    (if original (setq atoms (append atoms (list (list (car atom) (cadr atom) (reverse original))))))
    (if support (setq ditch-atoms (append ditch-atoms (list (list (car atom) (cadr atom) (reverse support)))))))
  (if (and (null *CP-DAP-WHY*) (null atoms))
    (setq *CP-DAP-WHY* "Kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+1ED3 th\U+1ECB ngu\U+1ED3n ch\U+00EDnh x\U+00E1c."))
  (if (null *CP-DAP-WHY*)
    (progn
      (foreach src sources
        (if (and (or (not (xcp-ditch-role-p (cadr src)))
                     (not (vl-every '(lambda (p) (equal p (car (nth 3 src)))) (nth 3 src))))
                 (not (vl-some '(lambda (a) (xcp-atom-source-p a (car src))) atoms)))
          (setq *CP-DAP-WHY* (strcat "Ngu\U+1ED3n kh\U+00F4ng c\U+00F3 provenance n\U+00fat ch\U+00EDnh x\U+00E1c: " (xcp-handle (car src))))))
      (setq full-comps (xcp-atom-components atoms))
      (foreach atom atoms
        (if (xcp-body-atom-p atom talays)
          (setq body-atoms (append body-atoms (list atom)))))
      (if (and (null *CP-DAP-WHY*) (null body-atoms))
        (setq *CP-DAP-WHY* "Kh\U+00F4ng c\U+00F3 n\U+00E9t th\U+00E2n/m\U+1EB7t kh\U+00F4ng ph\U+1EA3i taluy \U+0111\U+1EC3 x\U+00E1c nh\U+1EADn."))
      (if (null *CP-DAP-WHY*) (setq body-comps (xcp-atom-components body-atoms)))
      ;; A full-graph boundary, marker, or missing-owner member protects its entire original component.
      (foreach full-comp full-comps
        (setq ents nil guard nil)
        (foreach atom full-comp
          (if (null (caddr atom)) (setq guard T))
          (foreach provenance (caddr atom)
            (setq en (car provenance) srcrow (xcp-source-by-en en sources))
            (if (not (member en ents)) (setq ents (append ents (list en))))
            (if (or (null srcrow)
                    (nth 5 srcrow)
                    (not (xcp-source-inside-p srcrow)))
              (setq guard T)))
        )
        (if guard
          (foreach en ents
            (if (not (member en protected-ents))
              (setq protected-ents (append protected-ents (list en))))))
      )
      ;; Classify only body atoms; slope-only atoms cannot connect body components.
      (foreach body-comp body-comps
        (setq ents nil keys nil pending nil)
        (foreach atom body-comp
          (foreach srcrow (caddr atom)
            (if (and (not (bc-lay-has (cadr srcrow) talays))
                     (not (xcp-ditch-role-p (cadr srcrow))))
              (if (not (member (car srcrow) ents))
                (setq ents (append ents (list (car srcrow)))))))
        )
        (foreach atom body-comp
          (foreach rec (nth 3 tk-evidence)
            (if (xcp-guide-contact-p atom (cadr rec) base)
              (if (= (nth 3 rec) "MAIN")
                (progn
                  (setq key (car rec))
                  (if (not (member key keys)) (setq keys (append keys (list key)))))
                (setq pending T)))))
        (if keys (setq guide-hit T))
        (setq guard nil)
        (foreach en ents (if (member en protected-ents) (setq guard T)))
        (cond
          ((null ents)
            (setq body-rows (append body-rows
              (list (list nil body-comp keys "PROTECTED" "missing body source provenance")))) )
          (guard
            (setq body-rows (append body-rows
              (list (list ents body-comp keys "PROTECTED" "original component boundary/marker guard")))))
          ((> (length keys) 1)
            (setq body-rows (append body-rows
              (list (list ents body-comp keys "PROTECTED" "shared registered guides")))))
          ((= (length keys) 1)
            (setq body-rows (append body-rows
              (list (list ents body-comp keys "KEEP" "actual registered TK upper endpoint on body")))))
          (pending
            (setq body-rows (append body-rows
              (list (list ents body-comp nil "PENDING" "unregistered TK body needs positive AUX station evidence")))))
          (T
            (setq body-rows (append body-rows
              (list (list ents body-comp keys "AUX" "detached body; no registered guide"))))))
      )
      (foreach src sources
        (if (and (not (bc-lay-has (cadr src) talays))
                 (not (xcp-ditch-role-p (cadr src))))
          (setq body-sources (append body-sources (list src)))) )
      (setq body-rows (xcp-merge-source-rows body-sources body-rows)
            owners (xcp-body-owners body-comps body-rows talays))
      ;; Preserve each whole BODY's frozen identity, including pending-only owners.
      (foreach srcrow body-rows
        (setq en (caar srcrow) contacts nil)
        (foreach owner owners
          (if (vl-some '(lambda (a) (xcp-atom-source-p a en)) (nth 1 owner))
            (setq contacts (cons owner contacts))))
        (setq pending-rows (append pending-rows
          (list (append srcrow (list (xcp-owner-seal contacts (member en protected-ents))))))))
      (setq body-rows pending-rows)
      ;; Label only ditch-only components, without joining the frozen BODY owners.
      (foreach ditch-comp (xcp-atom-components ditch-atoms)
        (setq contacts (xcp-owner-contacts ditch-comp owners) handles nil
              owner (if (and (= (length contacts) 1)
                             (member (nth 3 (car contacts)) '("KEEP" "AUX" "PENDING"))) (car contacts)))
        (foreach atom ditch-comp
          (foreach provenance (caddr atom)
            (setq en (xcp-handle (car provenance)))
            (if (not (member en handles)) (setq handles (cons en handles)))))
        (setq handles (acad_strlsort handles)
              ditch-rows (append ditch-rows (list (list ditch-comp owner handles contacts))))
        (princ (strcat "\n[xcp] DITCH handles=" (vl-prin1-to-string handles)
                       " BODY=" (vl-prin1-to-string (mapcar '(lambda (o) (nth 4 o)) contacts))
                       " state=" (if owner (nth 3 owner) "PROTECTED"))))
      (foreach src ditch-sources
        (if (not (vl-some '(lambda (a) (xcp-atom-source-p a (car src))) ditch-atoms))
          (princ (strcat "\n[xcp] DITCH zero-edge witness=" (xcp-handle (car src))))))
      ;; Configured ditches remain original targets; witnesses never do.
      ;; A native zero-length ditch is classified at its own point, not an edge.
      (foreach src sources
        (if (xcp-ditch-role-p (cadr src))
          (progn
            (setq en (car src) slope-atoms nil contacts nil allcontacts nil unresolved nil keys nil)
            (foreach atom ditch-atoms
              (if (xcp-atom-source-p atom en) (setq slope-atoms (cons atom slope-atoms))))
            (foreach ditch-row ditch-rows
              (if (vl-some '(lambda (a) (xcp-atom-source-p a en)) (car ditch-row))
                (progn
                  (setq allcontacts (append allcontacts (nth 3 ditch-row)))
                  (if (cadr ditch-row)
                    (if (not (member (cadr ditch-row) contacts))
                      (setq contacts (cons (cadr ditch-row) contacts)))
                    (setq unresolved T)))))
            (if (null slope-atoms)
              (foreach owner owners
                (if (vl-some '(lambda (a) (xcp-guide-contact-p a (car (nth 3 src)) base)) (nth 1 owner))
                  (setq contacts (cons owner contacts)))))
            (foreach owner contacts
              (foreach key (nth 2 owner) (if (not (member key keys)) (setq keys (cons key keys)))))
            (setq state "PROTECTED" reason "ditch owner is unresolved/conflicting")
            (if (and (not (member en protected-ents)) (xcp-source-inside-p src)
                     (not (nth 5 src)) (not unresolved) (= (length contacts) 1)
                     (member (nth 3 (car contacts)) '("KEEP" "AUX" "PENDING")))
              (setq state (nth 3 (car contacts)) reason "unique frozen BODY owner of configured ditch"))
            (setq ditch-source-rows
              (append ditch-source-rows
                (list (list (list en) slope-atoms keys state reason
                            (xcp-owner-seal (append contacts allcontacts) (or unresolved (member en protected-ents))))))))))
      ;; Each entire native Taluy collects direct and ditch-mediated contacts once.
      ;; No owner set is ever extended from another Taluy, even at a shared tip.
      (foreach src sources
        (if (bc-lay-has (cadr src) talays)
          (progn
            (setq en (car src) slope-atoms nil keys nil allcontacts nil unresolved nil ditch-handles nil)
            (foreach atom atoms
              (if (xcp-atom-source-p atom en) (setq slope-atoms (append slope-atoms (list atom)))))
            (setq contacts (xcp-owner-contacts slope-atoms owners))
            (foreach ditch-row ditch-rows
              (if (vl-some '(lambda (a)
                              (vl-some '(lambda (d) (cp-dap-trace-edge-touch a d)) (car ditch-row))) slope-atoms)
                (progn
                  (foreach key (nth 2 ditch-row)
                    (if (not (member key ditch-handles)) (setq ditch-handles (cons key ditch-handles))))
                  (setq owner (cadr ditch-row)
                        allcontacts (append allcontacts (nth 3 ditch-row)))
                  (if owner
                    (if (not (member owner contacts)) (setq contacts (append contacts (list owner))))
                    (setq unresolved T)))))
            (foreach owner contacts
              (foreach key (nth 2 owner) (if (not (member key keys)) (setq keys (append keys (list key))))))
            (setq state "PROTECTED" reason "Taluy ownership is missing, conflicting or protected.")
            (cond
              ((or (member en protected-ents) (null slope-atoms))
                (setq reason "original component guard or missing provenance"))
              ((and (not unresolved) (= (length contacts) 1)
                    (member (nth 3 (car contacts)) '("KEEP" "AUX" "PENDING")))
                (setq state (nth 3 (car contacts)) reason "unique frozen BODY owner; direct/ditch contact")))
            (setq slope-row (list (list en) slope-atoms keys state reason
                                  (xcp-owner-seal (append contacts allcontacts) (or unresolved (member en protected-ents))))
                  slope-rows (append slope-rows (list slope-row)))
            (princ (strcat "\n[xcp] TALUY " (xcp-handle en) " " state
                           " BODY=" (vl-prin1-to-string (mapcar '(lambda (o) (nth 4 o)) contacts))
                           " owners=" (vl-prin1-to-string (mapcar 'car contacts))
                           " ditches=" (vl-prin1-to-string (if ditch-handles (acad_strlsort ditch-handles)))
                           " unresolved=" (if unresolved "yes" "no") " / " reason)))))
      ;; PENDING never reaches the erase preview as AUX; its seal is stage2-only.
      (foreach srcrow (append body-rows ditch-source-rows slope-rows)
        (if (= (nth 3 srcrow) "PENDING")
          (setq srcrow (list (car srcrow) (nth 1 srcrow) (nth 2 srcrow) "PROTECTED"
                            "pending TK owner needs positive AUX station evidence" (nth 5 srcrow))))
        (setq out (append out (list srcrow))))
    )
  )
  (cond (*CP-DAP-WHY* (list "err" *CP-DAP-WHY*))
        ((not guide-hit) (list "err" "Kh\U+00F4ng c\U+00F3 th\U+00E2n/m\U+1EB7t n\U+00E0o giao d\U+00F3ng \U+0111\U+00E3 \U+0111\U+0103ng k\U+00FD; kh\U+00F4ng cho ph\U+00E9p x\U+00F3a."))
        (T (list "ok" out))))

(defun xcp-layer-snapshots (layers / out lay state)
  (foreach lay layers
    (setq state (xcp-layer-state lay))
    (if state (setq out (append out (list state)))))
  (if (= (length out) (length layers)) out))

(defun xcp-context (/ doc)
  (setq doc (vl-catch-all-apply 'vla-get-ActiveDocument (list (vlax-get-acad-object))))
  (if (not (vl-catch-all-error-p doc))
    (list doc (vla-get-Name doc) (vla-get-FullName doc) (getvar "DWGNAME")
          (getvar "CTAB") (getvar "CVPORT") (getvar "TILEMODE")
          (getvar "UCSNAME") (getvar "UCSORG")
          (getvar "UCSXDIR") (getvar "UCSYDIR"))))

;; Header candidates use only the one configured original Lý trình layer.
(defun xcp-header-input (/ raw lays lay)
  (setq raw (gui-lay-get "L\U+00FD tr\U+00ECnh")
        lays (gui-field-layers "L\U+00FD tr\U+00ECnh"))
  (cond
    ((or (/= (type raw) 'STR) (= raw "") (null lays))
      (list "PROTECTED" "Lý trình input is missing."))
    ((/= (length lays) 1)
      (list "PROTECTED" "Lý trình must contain exactly one layer."))
    (T
      (setq lay (car lays))
      (if (or (/= (type lay) 'STR) (= lay "") (/= raw lay)
              (/= lay (vl-string-trim " " lay))
              (tb-lay-wild lay) (xcp-protected-layer-p lay)
              (null (xcp-layer-state lay)))
        (list "PROTECTED" "Lý trình layer is not one exact usable original layer.")
        (list "ok" lay)))))

(defun xcp-header-zone-owner (input / lay i en ed snap sp owner bad)
  (setq lay (if (= (car input) "ok") (cadr input)))
  (if lay
    (progn
      (setq i 0)
      (while (and *GUI-ZONE* (< i (sslength *GUI-ZONE*)) (null bad))
        (setq en (ssname *GUI-ZONE* i)
              ed (vl-catch-all-apply 'entget (list en)))
        (cond
          ((or (vl-catch-all-error-p ed) (null ed))
            (setq bad "Unreadable entity in captured header scope."))
          ((equal lay (cdr (assoc 8 ed)))
            (setq snap (xcp-source-snapshot en)
                  sp (if snap (caddr snap)))
            (cond
              ((null snap) (setq bad "Header source snapshot/ownership is unreadable."))
              ((not (cp-source-visible-p en)) (setq bad "Header source is hidden or unreadable."))
              ((null sp) (setq bad "Header source OwnerID is unknown."))
              ((and owner (not (equal owner sp)))
                (setq bad "Header scope contains multiple spaces."))
              (T (setq owner sp)))))
        (setq i (1+ i)))))
  (cond (bad (list "err" bad))
        (owner (list "ok" owner))
        (T (list "err" "No validated header entity in captured scope."))))

;; AutoLISP or returns a Boolean, not the first present DXF value.
(defun xcp-header-value (ed code fallback / pair)
  (if (setq pair (assoc code ed)) (cdr pair) fallback))

(defun xcp-header-coordinate (en ed / typ normal p q r x)
  (setq typ (cdr (assoc 0 ed))
        normal (xcp-header-value ed 210 '(0.0 0.0 1.0)))
  (if (equal normal '(0.0 0.0 1.0) 1e-6)
    (cond
      ((= typ "TEXT")
        (setq p (if (or (/= (xcp-header-value ed 72 0) 0)
                       (/= (xcp-header-value ed 73 0) 0))
                  (cdr (assoc 11 ed)) (cdr (assoc 10 ed)))
              q (if p (vl-catch-all-apply 'trans (list p en 0)))
              x (kg-text-x en))
        (if (and (not (vl-catch-all-error-p q)) (xcp-finite-point-p q)
                 (xcp-finite-p x) (equal x (car q) 1e-6))
          (list x (cadr q) (caddr q))))
      ((= typ "INSERT")
        (setq p (cdr (assoc 10 ed))
              q (if p (vl-catch-all-apply 'trans (list p en 0))))
        (if (and (not (vl-catch-all-error-p q)) (xcp-finite-point-p q)) q))
      ((= typ "LINE")
        (setq p (cdr (assoc 10 ed)) r (cdr (assoc 11 ed))
              q (if p (vl-catch-all-apply 'trans (list p en 0)))
              r (if r (vl-catch-all-apply 'trans (list r en 0))))
        (if (and (not (vl-catch-all-error-p q))
                 (not (vl-catch-all-error-p r))
                 (xcp-finite-point-p q) (xcp-finite-point-p r)
                 (equal (car q) (car r) 1e-6)
                 (equal (caddr q) (caddr r) 1e-6))
          (list (car q) (cadr q) (caddr q)))))))

(defun xcp-header-entity-inside-p (en / snap ed typ obj box mn mx x y z pt ok p)
  (setq snap (xcp-source-snapshot en)
        ed (if snap (cadr snap))
        typ (if ed (cdr (assoc 0 ed)))
        ok T)
  (cond
    ((or (null snap) (not (xcp-header-coordinate en ed))) nil)
    ((= typ "LINE")
      (setq p (mapcar '(lambda (pt)
                         (vl-catch-all-apply 'trans (list pt en 0)))
                       (list (cdr (assoc 10 ed)) (cdr (assoc 11 ed)))))
      (foreach pt p
        (if (or (vl-catch-all-error-p pt) (not (xcp-window-contains-p pt)))
          (setq ok nil)))
      ok)
    ((member typ '("TEXT" "INSERT"))
      (setq obj (vl-catch-all-apply 'vlax-ename->vla-object (list en)))
      (if (or (vl-catch-all-error-p obj) (null obj))
        (setq ok nil)
        (progn
          (setq box
            (vl-catch-all-apply
              '(lambda (o / lo hi)
                 (vla-GetBoundingBox o 'lo 'hi)
                 (list (cp-reg-com-val lo) (cp-reg-com-val hi)))
              (list obj)))
          (if (or (vl-catch-all-error-p box) (not (listp box))
                  (/= (length box) 2))
            (setq ok nil)
            (progn
              (setq mn (car box) mx (cadr box))
              (if (or (not (xcp-finite-point-p mn))
                      (not (xcp-finite-point-p mx)))
                (setq ok nil)
                (foreach x (list (car mn) (car mx))
                  (foreach y (list (cadr mn) (cadr mx))
                    (foreach z (list (caddr mn) (caddr mx))
                      (if (not (xcp-window-contains-p (list x y z)))
                        (setq ok nil))))))))))
      ok)
    (T nil)))

;; The observed header symbol uses a small, straight, zero-width LWPOLYLINE.
;; Keep tilted, elevated, thick, curved or more complex polylines protected.
(defun xcp-header-polyline-p (ed / count flags points pair code value bad)
  (setq count (cdr (assoc 90 ed)) flags (cdr (assoc 70 ed)))
  (foreach pair ed
    (setq code (car pair) value (cdr pair))
    (cond
      ((= code 10)
        (if (and (listp value) (= (length value) 2)
                 (xcp-finite-p (car value)) (xcp-finite-p (cadr value)))
          (setq points (cons value points))
          (setq bad T)))
      ((member code '(38 39 40 41 42 43))
        (if (or (not (xcp-finite-p value)) (/= value 0.0))
          (setq bad T)))
      ((= code 210)
        (if (not (equal value '(0.0 0.0 1.0) 1e-6)) (setq bad T)))))
  (and (equal (cdr (assoc 0 ed)) "LWPOLYLINE")
       (= (type count) 'INT) (>= count 2) (<= count 12)
       (= count (length points)) (member flags '(0 1)) (null bad)))

;; A definition is not a drawing-space source. Capture its table, BLOCK_RECORD,
;; BLOCK begin and complete ordered membership without the entity OwnerID bridge.
;; ponytail: only nonempty definitions with at most 12 plain primitives are supported.
(defun xcp-header-definition-snapshot (block / bed name table owner red cur ed typ items n done bad)
  (setq bed (vl-catch-all-apply 'xcp-read (list block)))
  (if (and (not (vl-catch-all-error-p bed)) bed
           (equal (cdr (assoc 0 bed)) "BLOCK")
           (setq name (cdr (assoc 2 bed))))
    (progn
      (setq table (vl-catch-all-apply 'tblsearch (list "BLOCK" name))
            owner (xcp-owner-ref bed)
            red (if owner (vl-catch-all-apply 'xcp-read (list owner))))
      (if (and (not (vl-catch-all-error-p table)) table
               owner (not (vl-catch-all-error-p red)) red
               (equal (cdr (assoc 0 red)) "BLOCK_RECORD")
               (equal block (tblobjname "BLOCK" name)))
        (progn
          (setq cur (cdr (assoc -2 table)) n 0)
          (while (and (null bad) (not done) (< n 13))
            (cond
              ((null cur) (setq done T))
              ((/= (type cur) 'ENAME) (setq bad T))
              (T
                (setq ed (vl-catch-all-apply 'xcp-read (list cur))
                      typ (if (and (not (vl-catch-all-error-p ed)) ed)
                            (cdr (assoc 0 ed))))
                (cond
                  ((or (vl-catch-all-error-p ed) (null ed)
                       (not (equal (xcp-owner-ref ed) owner)))
                    (setq bad T))
                  ((equal typ "ENDBLK")
                    (setq items (append items (list (list cur ed))) done T))
                  ((or (member typ '("LINE" "ARC" "CIRCLE"))
                       (and (= typ "LWPOLYLINE") (xcp-header-polyline-p ed)))
                    (setq items (append items (list (list cur ed)))
                          cur (vl-catch-all-apply 'entnext (list cur))
                          n (1+ n)))
                  (T (setq bad T))))))
          (if (and (null bad) done (> n 0))
            (list block (list bed table (list owner red) items)
                  "HEADER-DEFINITION" name)))))))

;; BLOCK_RECORD lists INSERT references in {BLKREFS}. Erasing our own INSERT
;; may remove its 331 entry without modifying the symbol definition itself.
(defun xcp-header-record-stable (ed journal / pair code value depth refs seen out bad)
  (setq depth 0)
  (foreach pair ed
    (setq code (car pair) value (cdr pair))
    (cond
      ((= code 102)
        (cond
          ((/= (type value) 'STR) (setq bad T))
          ((= (substr value 1 1) "{")
            (if (= depth 0) (setq refs (equal value "{BLKREFS")))
            (setq depth (1+ depth)))
          ((= value "}")
            (if (> depth 0) (setq depth (1- depth)) (setq bad T))
            (if (= depth 0) (setq refs nil)))
          (T (setq bad T))))
      ((and (= code 331) refs (= depth 1))
        (if (or (/= (type value) 'ENAME) (member value seen))
          (setq bad T)
          (progn
            (setq seen (cons value seen))
            (if (and (member value journal) (xcp-erased-p value))
              (setq pair nil))))))
    (if pair (setq out (cons pair out))))
  (if (and (equal (cdr (assoc 0 ed)) "BLOCK_RECORD")
           (null bad) (= depth 0))
    (list T (reverse out))))

;; Keep every definition field, XDATA and member exact; only owned erased
;; references in the record's BLKREFS list may differ during the owned Undo group.
(defun xcp-header-definition-live-p (snap fresh journal / before after old now)
  (setq before (cadr snap) after (cadr fresh)
        old (xcp-header-record-stable (cadr (nth 2 before)) journal)
        now (xcp-header-record-stable (cadr (nth 2 after)) journal))
  (and old now
       (equal (car snap) (car fresh))
       (equal (caddr snap) (caddr fresh))
       (equal (cadddr snap) (cadddr fresh))
       (equal (nth 0 before) (nth 0 after))
       (equal (nth 1 before) (nth 1 after))
       (equal (car (nth 2 before)) (car (nth 2 after)))
       (equal (nth 3 before) (nth 3 after))
       (equal old now)))

(defun xcp-header-block-evidence (en ed / name block bed flags path obj dynamic attrs snap bad)
  (setq name (cdr (assoc 2 ed))
        block (if (and (= (type name) 'STR) (/= name ""))
                (tblobjname "BLOCK" name))
        bed (if block (vl-catch-all-apply 'entget (list block)))
        obj (vl-catch-all-apply 'vlax-ename->vla-object (list en))
        dynamic (if (not (vl-catch-all-error-p obj))
                  (vl-catch-all-apply 'vlax-get-property (list obj 'IsDynamicBlock)))
        attrs (if (not (vl-catch-all-error-p obj))
                (vl-catch-all-apply 'vlax-get-property (list obj 'HasAttributes)))
        flags (if (and bed (not (vl-catch-all-error-p bed)))
                (cdr (assoc 70 bed)))
        path (if (and bed (not (vl-catch-all-error-p bed)))
               (xcp-header-value bed 1 "")))
  (if (or (null block) (vl-catch-all-error-p bed) (null bed)
          (vl-catch-all-error-p obj) (vl-catch-all-error-p dynamic)
          (vl-catch-all-error-p attrs)
          (not (member dynamic (list :vlax-false nil)))
          (not (member attrs (list :vlax-false nil)))
          (/= (cdr (assoc 0 bed)) "BLOCK")
          (not (numberp flags)) (/= flags 0)
          (not (= (type path) 'STR)) (/= path "") (assoc 360 bed)
          (/= (xcp-header-value ed 66 0) 0))
    (setq bad "Block is attributed, dynamic, external, or unreadable."))
  (if (null bad)
    (if (null (setq snap (xcp-header-definition-snapshot block)))
      (setq bad "Block definition is empty, complex, or unreadable.")))
  (if bad (list "PROTECTED" bad)
    (list "ok" (list (xcp-handle block) (list snap)))))

(defun xcp-header-text-groups (texts / groups rec group candidate)
  ;; Each anchor forms its own exact-axis candidate; overlaps are refused later,
  ;; so a chain of near-neighbors can never widen the 1e-6 column tolerance.
  (foreach rec texts
    (setq candidate
      (vl-remove-if-not
        '(lambda (item)
           (and (equal (nth 3 rec) (nth 3 item) 1e-6)
                (equal (nth 5 rec) (nth 5 item) 1e-6)))
        texts))
    (if (not (member candidate groups))
      (setq groups (append groups (list candidate))))
  )
  groups)

(defun xcp-header-layout-p (texts symbols lines prototype / km other rec txt station flat ys xs zs style height normal rot bad
                                      desc sym sed point blockev stem p1 p2 tip offsets y xlo xhi zlo zhi)
  (setq km nil other nil ys nil xs nil zs nil bad nil)
  (if (/= (length texts) 3) (setq bad "Column must contain exactly three TEXT entities."))
  (foreach rec texts
    (setq txt (nth 8 rec) station (if (= (type txt) 'STR) (cpg-station-m txt))
          flat (if (= (type txt) 'STR)
                 (vl-string-trim (strcat " " (chr 9) (chr 10) (chr 13)) txt) ""))
    (if (or (not (xcp-finite-p (nth 3 rec)))
            (not (xcp-finite-p (nth 4 rec)))
            (not (xcp-finite-p (nth 5 rec)))
            (not (xcp-finite-p (nth 7 rec))) (<= (nth 7 rec) 0.0)
            (/= (type (nth 6 rec)) 'STR) (= (nth 6 rec) "")
            (not (equal (nth 9 rec) '(0.0 0.0 1.0) 1e-6))
            (not (equal (nth 10 rec) 0.0 1e-6))
            (/= (type txt) 'STR)
            (= (vl-string-trim (strcat " " (chr 9) (chr 10) (chr 13)) txt) "")
            (vl-string-search "\\\\" txt) (vl-string-search "%%" txt))
      (setq bad "Unsupported, empty, formatted, or non-horizontal TEXT."))
    (cond
      ((numberp station)
        (if km (setq bad "Duplicate KM station role.") (setq km rec)))
      ((and (/= flat "") (cpg-allnum flat))
        (setq bad "Non-KM numeric text is not a header line."))
      (T (setq other (append other (list rec)))))
    (setq xs (append xs (list (nth 3 rec)))
          ys (append ys (list (nth 4 rec)))
          zs (append zs (list (nth 5 rec))))
    (if (null style) (setq style (nth 6 rec) height (nth 7 rec)
                           normal (nth 9 rec) rot (nth 10 rec))
      (if (or (/= style (nth 6 rec))
              (not (equal height (nth 7 rec) 1e-6))
              (not (equal normal (nth 9 rec) 1e-6))
              (not (equal rot (nth 10 rec) 1e-6))
              (not (equal (nth 5 (car texts)) (nth 5 rec) 1e-6))
              (not (equal (nth 3 (car texts)) (nth 3 rec) 1e-6)))
        (setq bad "Column has conflicting axis, style, height, normal, or rotation.")))
  )
  (if xs
    (setq xlo (apply 'min xs) xhi (apply 'max xs)
          zlo (apply 'min zs) zhi (apply 'max zs)))
  (if (or (null km) (/= (length other) 2))
    (setq bad "Column needs one KM and two nonnumeric header lines."))
  (if (or (null xlo) (null xhi) (> (- xhi xlo) 1e-6)
          (null zlo) (null zhi) (> (- zhi zlo) 1e-6))
    (setq bad "Fixed column axis/Z spread exceeds 1e-6."))
  (if (and km (= (length other) 2))
    (if (or (<= (nth 4 (car other)) (nth 4 km))
            (<= (nth 4 (cadr other)) (nth 4 km))
            (equal (nth 4 (car other)) (nth 4 (cadr other)) 1e-6))
      (setq bad "Header lines must occupy two distinct rows above KM.")))
  (if (or (/= (length symbols) 1) (/= (length lines) 1))
    (setq bad "Column needs one supported symbol and one matching stem."))
  (if (and km (= (length symbols) 1) (= (length lines) 1))
    (progn
      (setq sym (car symbols) sed (nth 1 sym) point (nth 3 sym)
            blockev (nth 4 sym) stem (car lines)
            p1 (nth 3 stem) p2 (nth 4 stem)
            xlo (min xlo (car point) (car p1) (car p2))
            xhi (max xhi (car point) (car p1) (car p2))
            zlo (min zlo (caddr point) (caddr p1) (caddr p2))
            zhi (max zhi (caddr point) (caddr p1) (caddr p2)))
      (if (or (> (- xhi xlo) 1e-6) (> (- zhi zlo) 1e-6))
        (setq bad "Symbol/stem does not share the complete fixed column axis/Z."))
      (if (or (/= (type (car blockev)) 'STR) (null (cadr blockev)))
        (setq bad (if (= (type (nth 11 sym)) 'STR) (nth 11 sym)
                    "Symbol definition is unsupported or unreadable.")))
      (if (or (/= (xcp-header-value sed 66 0) 0)
              (not (xcp-finite-p (nth 5 sym))) (<= (nth 5 sym) 0.0)
              (not (xcp-finite-p (nth 6 sym))) (<= (nth 6 sym) 0.0)
              (not (xcp-finite-p (nth 7 sym))) (<= (nth 7 sym) 0.0)
              (not (equal (nth 9 sym) '(0.0 0.0 1.0) 1e-6))
              (not (equal (nth 8 sym) 0.0 1e-6)))
        (setq bad "Symbol transform is unsupported."))
      (cond
        ((equal p1 point 1e-6) (setq tip p2))
        ((equal p2 point 1e-6) (setq tip p1))
        (T (setq bad "Stem does not connect exactly to the symbol insertion.")))
      (if (or (null tip) (not (equal (car point) (car tip) 1e-6))
              (not (equal (caddr point) (caddr tip) 1e-6))
              (equal (cadr point) (cadr tip) 1e-6))
        (setq bad "Stem topology does not match the column axis."))
      (if (null bad)
        (setq offsets
          (vl-sort (list (- (nth 4 (car other)) (nth 4 km))
                         (- (nth 4 (cadr other)) (nth 4 km))) '<)
              desc (list (car km) style height offsets
                         (car blockev) (nth 5 sym) (nth 6 sym)
                         (nth 7 sym) (nth 8 sym)
                         (- (cadr point) (nth 4 km))
                         (list 0.0 (if (< (cadr tip) (cadr point)) -1.0 1.0) 0.0)
                         (nth 9 sym))))))
  (if (or bad (null desc))
    (list "PROTECTED" (if bad bad "Column prototype is incomplete."))
    (if (and prototype
             (or (/= (nth 1 desc) (nth 1 prototype))
                 (not (equal (nth 2 desc) (nth 2 prototype) 1e-6))
                 (not (equal (nth 3 desc) (nth 3 prototype) 1e-6))
                 (/= (nth 4 desc) (nth 4 prototype))
                 (not (equal (nth 5 desc) (nth 5 prototype) 1e-6))
                 (not (equal (nth 6 desc) (nth 6 prototype) 1e-6))
                 (not (equal (nth 7 desc) (nth 7 prototype) 1e-6))
                 (not (equal (nth 8 desc) (nth 8 prototype) 1e-6))
                 (not (equal (nth 9 desc) (nth 9 prototype) 1e-6))
                 (not (equal (nth 10 desc) (nth 10 prototype) 1e-6))
                 (not (equal (nth 11 desc) (nth 11 prototype) 1e-6))))
      (list "PROTECTED" "Column differs from the complete registered prototype.")
      (list "ok" desc))))

(defun xcp-header-protected-handles (regs / protected rec value h)
  (foreach rec (cadr regs)
    (foreach value (list (cp-reg-stag rec) (cp-reg-sguide rec)
                         (cp-reg-tdot rec) (cp-reg-bdot rec)
                         (cp-reg-tag rec) (cp-reg-gl rec))
      (setq h (if (= (type value) 'ENAME) (xcp-handle value) value))
      (if (and (= (type h) 'STR) (/= h "?") (not (member h protected)))
        (setq protected (cons h protected)))))
  (reverse protected))

(defun xcp-header-protected-p (members protected snaps / en h snap hit)
  (foreach en members
    (setq h (xcp-handle en) snap (xcp-snapshot-find en snaps))
    (if (or (member h protected) (null snap)
            (cp-reg-app-of (cadr snap)))
      (setq hit T)))
  (list hit protected))

(defun xcp-header-scan (layer regs owner / i en ed snap sp typ point textrec symrec linerec block-result
                              texts symbols lines snaps allmembers groups group rec x z matches members
                              registered staghandles protected-handles protection layout descriptor prototypes proto-bad proto proto-reason
                              rawrows row rowmembers row-snaps state reason out targets other overlap used
                              p1 p2 blockev symbols-for-row lines-for-row key rowtexts bad)
  (setq i 0 staghandles nil
        protected-handles (xcp-header-protected-handles regs))
  (foreach rec (cadr regs)
    (if (not (member (cp-reg-stag rec) staghandles))
      (setq staghandles (cons (cp-reg-stag rec) staghandles))))
  (while (and *GUI-ZONE* (< i (sslength *GUI-ZONE*)))
    (setq en (ssname *GUI-ZONE* i)
          ed (vl-catch-all-apply 'entget (list en)))
    (cond
      ((or (vl-catch-all-error-p ed) (null ed))
        (setq bad "Unreadable entity in captured header population."))
      ((equal layer (cdr (assoc 8 ed)))
        (setq snap (xcp-source-snapshot en)
              sp (if snap (caddr snap))
              typ (cdr (assoc 0 ed)))
        (cond
          ((or (null snap) (null sp) (not (equal sp owner)))
            (setq bad "Header candidate snapshot/OwnerID is unknown or changed."))
          ((not (cp-source-visible-p en))
            (setq bad "Header candidate is hidden or unreadable."))
          ((not (xcp-header-entity-inside-p en))
            (setq bad "Header entity is partial, outside, or has unreadable extents."))
          (T
            (setq snaps (append snaps (list snap))
                  allmembers (append allmembers (list en))
                  point (xcp-header-coordinate en ed))
            (cond
              ((null point) (setq bad "Header candidate has unsupported normal or axis."))
              ((= typ "TEXT")
                (setq textrec (list en ed snap (car point) (cadr point) (caddr point)
                                    (cdr (assoc 7 ed)) (cdr (assoc 40 ed))
                                    (cdr (assoc 1 ed))
                                    (xcp-header-value ed 210 '(0.0 0.0 1.0))
                                    (xcp-header-value ed 50 0.0) T)
                      texts (append texts (list textrec))))
              ((= typ "INSERT")
                (setq block-result (xcp-header-block-evidence en ed)
                      blockev (if (= (car block-result) "ok") (cadr block-result))
                      symrec (list en ed snap point blockev
                                   (xcp-header-value ed 41 1.0)
                                   (xcp-header-value ed 42 1.0)
                                   (xcp-header-value ed 43 1.0)
                                   (xcp-header-value ed 50 0.0)
                                   (xcp-header-value ed 210 '(0.0 0.0 1.0)) T
                                   (if blockev nil (cadr block-result)))
                      symbols (append symbols (list symrec)))
                (if blockev
                  (foreach snap (cadr blockev)
                    (if (not (xcp-snapshot-find (car snap) snaps))
                      (setq snaps (append snaps (list snap)))))))
              ((= typ "LINE")
                (setq p1 (vl-catch-all-apply 'trans (list (cdr (assoc 10 ed)) en 0))
                      p2 (vl-catch-all-apply 'trans (list (cdr (assoc 11 ed)) en 0)))
                (if (and (not (vl-catch-all-error-p p1))
                         (not (vl-catch-all-error-p p2))
                         (xcp-finite-point-p p1) (xcp-finite-point-p p2)
                         (equal (car p1) (car p2) 1e-6)
                         (equal (caddr p1) (caddr p2) 1e-6))
                  (setq linerec (list en ed snap p1 p2 T)
                        lines (append lines (list linerec)))
                  (setq bad "Nonvertical or unsupported LINE on header layer.")))
              (T (setq bad "Unsupported entity type on configured header layer.")))))))
    (setq i (1+ i)))
  (setq groups (xcp-header-text-groups texts))
  (foreach group groups
    (setq x (nth 3 (car group)) z (nth 5 (car group))
          matches nil members (mapcar 'car group) registered nil)
    (foreach symrec symbols
      (if (and (equal x (car (nth 3 symrec)) 1e-6)
               (equal z (caddr (nth 3 symrec)) 1e-6))
        (progn (setq matches (append matches (list symrec)))
               (setq members (append members (list (car symrec)))))))
    (setq symbols-for-row matches matches nil)
    (foreach linerec lines
      (if (and (equal x (car (nth 3 linerec)) 1e-6)
               (equal z (caddr (nth 3 linerec)) 1e-6))
        (progn (setq matches (append matches (list linerec)))
               (setq members (append members (list (car linerec)))))))
    (setq lines-for-row matches)
    (foreach rec group
      (if (member (xcp-handle (car rec)) staghandles) (setq registered T)))
    (setq protection (xcp-header-protected-p members protected-handles snaps)
          layout (xcp-header-layout-p group symbols-for-row lines-for-row nil)
          descriptor (if (= (car layout) "ok") (cadr layout)))
    (if registered
      (if descriptor (setq prototypes (append prototypes (list descriptor)))
        (setq proto-bad T proto-reason (cadr layout))))
    (setq key (list owner layer z x)
          rawrows (append rawrows
            (list (list key members (if descriptor (car descriptor)) registered
                        (car protection) (if descriptor nil (cadr layout)) descriptor
                        symbols-for-row lines-for-row))))
    (foreach en members (if (not (member en used)) (setq used (append used (list en)))))
  )
  (foreach symrec symbols
    (if (not (member (car symrec) used))
      (setq rawrows (append rawrows
        (list (list (list owner layer nil (car (nth 3 symrec)))
                    (list (car symrec)) nil nil nil
                    "Orphan symbol is not part of a complete text column." nil
                    (list symrec) nil))))))
  (foreach linerec lines
    (if (not (member (car linerec) used))
      (setq rawrows (append rawrows
        (list (list (list owner layer nil (car (nth 3 linerec)))
                    (list (car linerec)) nil nil nil
                    "Orphan stem is not part of a complete text column." nil
                    nil (list linerec)))))))
  (if (and prototypes (not proto-bad))
    (progn
      (setq proto (car prototypes))
      (foreach descriptor (cdr prototypes)
        (if (not (equal (cdr descriptor) (cdr proto) 1e-6))
          (setq proto-bad T proto-reason "Registered header prototypes conflict.")))
      (if proto-bad (setq proto nil))))
  (foreach row rawrows
    (setq members (nth 1 row) registered (nth 3 row)
          protection (xcp-header-protected-p members protected-handles snaps)
          layout nil state "PROTECTED"
          reason (if proto-reason (strcat "Registered prototype unavailable: " proto-reason)
                   "No complete compatible registered prototype."))
    ;; Recover the complete text group by its member handles, never by Y/style.
    (setq rowtexts nil)
    (foreach rec texts (if (member (car rec) members)
                       (setq rowtexts (append rowtexts (list rec)))))
    (if (car protection)
      (setq state "KEEP"
            reason (if (nth 5 row)
                     (strcat "Registered column protected; prototype refused: " (nth 5 row))
                     "Registered stag/sguide/marker or H566REG member."))
      (if registered
        (setq state "KEEP" reason "Complete registered station column.")
        (if (and (null bad) (nth 6 row) proto)
          (progn
            (setq layout (xcp-header-layout-p rowtexts (nth 7 row) (nth 8 row) proto))
            (if (= (car layout) "ok")
              (setq state "AUX" reason "Complete column matches registered native layout.")
              (setq reason (cadr layout))))
          (if (nth 5 row) (setq reason (nth 5 row))))))
    (if bad (setq state "PROTECTED" reason bad))
    (setq row-snaps nil)
    (foreach en members
      (setq snap (xcp-snapshot-find en snaps))
      (if snap (setq row-snaps (append row-snaps (list snap)))))
    (setq out (append out
      (list (list (car row) members (nth 2 row) state reason row-snaps
                  (nth 6 row) registered))))
  )
  ;; Any member assigned to two axis groups protects both complete groups.
  (setq rawrows out out nil)
  (foreach row rawrows
    (setq overlap nil)
    (foreach other rawrows
      (if (and (not (equal row other))
               (vl-some '(lambda (en) (member en (nth 1 other))) (nth 1 row)))
        (setq overlap T)))
    (if overlap
      (setq row (list (car row) (nth 1 row) (nth 2 row) "PROTECTED"
                      "Overlapping axis assignments protect every affected column."
                      (nth 5 row) (nth 6 row) (nth 7 row))))
    (setq out (append out (list row))))
  (if bad
    (setq out (append out (list (list (list owner layer nil nil) nil nil
                                     "PROTECTED" bad nil nil nil)))))
  (foreach row out
    (if (= (nth 3 row) "AUX")
      (foreach en (nth 1 row)
        (if (not (member en targets)) (setq targets (append targets (list en))))))
  )
  (setq protection (xcp-header-protected-p allmembers protected-handles snaps))
  (list out targets (cadr protection) snaps prototypes
        (if bad "PROTECTED" "ok") bad))

(defun xcp-header-evidence (regs owner / raw input lay scan payload)
  (setq raw (gui-lay-get "L\U+00FD tr\U+00ECnh")
        input (xcp-header-input)
        lay (if (= (car input) "ok") (cadr input)))
  (if lay
    (setq scan (xcp-header-scan lay regs owner))
    (setq scan (list nil nil nil nil nil "PROTECTED" (cadr input))))
  (setq payload
    (list raw lay (car scan) (cadr scan) (nth 2 scan) (nth 3 scan)
          (nth 4 scan) (xcp-zone-handles) owner
          (list (car input) (nth 5 scan) (nth 6 scan))))
  (list "ok" payload))

(defun xcp-header-layer-union (layers headers / out lay)
  (setq out layers lay (if headers (nth 1 headers)))
  (if (and lay (not (bc-lay-has lay out)))
    (setq out (append out (list lay))))
  out)

(defun xcp-header-authorized-p (en proof snap fresh / headers row ok ed app sp lay)
  (setq headers (nth 9 proof)
        row (xcp-header-row en (nth 2 headers))
        ed (if fresh (cadr fresh))
        app (if ed (cp-reg-app-of ed))
        sp (if fresh (caddr fresh))
        lay (if ed (cdr (assoc 8 ed)))
        ok (and (member en (nth 3 headers)) row
                (= (nth 3 row) "AUX")
                (equal snap fresh) (xcp-snapshot-live-p snap)
                (member en (nth 7 proof))
                sp (equal sp (nth 6 proof))
                lay (equal lay (nth 1 headers))
                (null app)
                (not (member (xcp-handle en) (nth 4 headers)))
                (xcp-header-entity-inside-p en)
                (not (car (xcp-header-protected-p (nth 1 row)
                                                  (nth 4 headers) (nth 2 proof)))))
  )
  ok)

(defun xcp-header-row (en rows / row hit)
  (foreach row rows (if (member en (nth 1 row)) (setq hit row)))
  hit)

(defun xcp-header-current-p (proof regs-now / fresh)
  (setq fresh (xcp-header-evidence regs-now (nth 6 proof)))
  (and (= (car fresh) "ok") (equal (cadr fresh) (nth 9 proof))))

;; R-05: full dependency scans bracket the batch, not every entity.
;; The target's complete data/protection/extents are checked separately below.
(defun xcp-header-target-current-p (proof journal / headers layers input owner-now)
  (setq headers (nth 9 proof) layers (mapcar 'car (nth 4 proof))
        input (xcp-header-input) owner-now (xcp-zone-owner layers))
  (and owned (= (getvar "CMDACTIVE") 0)
       (= 8 (logand (getvar "UNDOCTL") 8))
       (equal (gui-lay-get "L\U+00FD tr\U+00ECnh") (nth 0 headers))
       (= (car input) (car (nth 9 headers)))
       (equal *GUI-WIN* (nth 8 proof))
       (equal (xcp-context) (nth 5 proof))
       (equal (xcp-zone-handles) (nth 7 proof))
       (= (car owner-now) "ok")
       (equal (cadr owner-now) (nth 6 proof))
       (equal (xcp-layer-snapshots layers) (nth 4 proof))
       (vl-every 'xcp-erased-p journal)))

(defun xcp-preview (components sources regs layers context owner zonehandles headers ditch-evidence tk-evidence phase / deletes keeps protected row en
                                                        pick oldfirst res srcsnaps state all-layers snap hrow
                                                        hkeep haux hprotected hkeep-ents haux-ents hprotect-ents)
  (foreach row components
    (cond ((= (nth 3 row) "AUX")
            (foreach en (car row) (if (not (member en deletes)) (setq deletes (append deletes (list en))))))
          ((= (nth 3 row) "KEEP") (setq keeps (append keeps (car row))))
          (T (setq protected (append protected (car row))))))
  (foreach row components
    (if (= (nth 3 row) "PROTECTED")
      (princ (strcat "\n[xcp] PROTECTED / " (nth 4 row) " / entities="
                     (itoa (length (car row)))))))
  ;; Keep complete AUX columns live until the post-TK native station pass.
  (if (/= phase "TK")
    (foreach en (nth 3 headers)
      (if (not (member en deletes)) (setq deletes (append deletes (list en))))))
  (foreach hrow (nth 2 headers)
    (cond
      ((= (nth 3 hrow) "KEEP")
        (setq hkeep (1+ (if hkeep hkeep 0))
              hkeep-ents (+ (if hkeep-ents hkeep-ents 0) (length (nth 1 hrow)))))
      ((= (nth 3 hrow) "AUX")
        (setq haux (1+ (if haux haux 0))
              haux-ents (+ (if haux-ents haux-ents 0) (length (nth 1 hrow)))))
      (T (setq hprotected (1+ (if hprotected hprotected 0))
               hprotect-ents (+ (if hprotect-ents hprotect-ents 0)
                                (length (nth 1 hrow)))))))
  (princ (strcat "\n[xcp] Header layer=" (vl-prin1-to-string (nth 1 headers))))
  (foreach hrow (nth 2 headers)
    (princ (strcat "\n[xcp] HEADER " (nth 3 hrow)
                   " / handles=" (vl-prin1-to-string (mapcar 'xcp-handle (nth 1 hrow)))
                   " / " (if (= (type (nth 4 hrow)) 'STR) (nth 4 hrow)
                            (vl-prin1-to-string (nth 4 hrow))))))
  (princ (strcat "\n[xcp] HEADERS KEEP=" (itoa (if hkeep hkeep 0))
                 " columns/" (itoa (if hkeep-ents hkeep-ents 0)) " entities"
                 " AUX=" (itoa (if haux haux 0)) " columns/"
                 (itoa (if haux-ents haux-ents 0)) " entities"
                 " PROTECTED=" (itoa (if hprotected hprotected 0))
                 " columns/" (itoa (if hprotect-ents hprotect-ents 0)) " entities"))
  (if (/= (cadr (nth 9 headers)) "ok")
    (princ (strcat "\n[xcp] HEADERS PROTECTED / " (caddr (nth 9 headers))))
  )
  (princ (strcat "\n[xcp] Preview stage=" phase " Window UCS=" (vl-prin1-to-string *GUI-WIN*)
                 " layers=" (vl-prin1-to-string layers)
                 " registrations=" (itoa (length (nth 3 regs)))
                 " KEEP=" (itoa (length keeps)) " AUX=" (itoa (length deletes))
                 " PROTECTED=" (itoa (length protected))))
  (setq srcsnaps nil)
  (foreach src sources (setq srcsnaps (append srcsnaps (list (nth 4 src)))))
  (foreach snap (nth 5 headers)
    (if (null (xcp-snapshot-find (car snap) srcsnaps))
      (setq srcsnaps (append srcsnaps (list snap)))))
  (setq all-layers (xcp-header-layer-union layers headers)
        state (xcp-layer-snapshots all-layers))
  (if (or (null state) (/= (length zonehandles) (length (xcp-zone-handles)))
          (/= (length ditch-evidence) 7) (/= (length tk-evidence) 5)
          (vl-some '(lambda (en) (assoc en (nth 2 tk-evidence))) deletes)
          (vl-some '(lambda (en) (member en deletes)) (nth 5 ditch-evidence)))
    (list "err" "Unsafe preview evidence or read-only ditch/erase intersection." )
    (if (null deletes)
      (progn
        (princ (if (and (= phase "TK") (nth 3 headers))
                 "\n[xcp] TK targets=0; deferred AUX station columns require STAGE2."
                 "\n[xcp] Kh\U+00F4ng c\U+00F3 c\U+1EE5m r\U+1EDDi \U+0111\U+1EE7 \U+0111i\U+1EC1u ki\U+1EC7n; kh\U+00F4ng x\U+00F3a."))
        (list (if (and (= phase "TK") (nth 3 headers)) "ready" "none")
              nil srcsnaps regs state context owner zonehandles *GUI-WIN* headers ditch-evidence tk-evidence))
      (progn
        (setq pick (ssadd))
        (foreach en deletes (ssadd en pick))
        (setq oldfirst (vl-catch-all-apply 'ssgetfirst nil))
        (if (vl-catch-all-error-p oldfirst)
          (list "err" "Kh\U+00F4ng l\U+01B0u \U+0111\U+01B0\U+1EE3c selection c\U+0169." )
          (progn
            (setq res (vl-catch-all-apply 'sssetfirst (list nil pick)))
            (if (vl-catch-all-error-p res)
              (list "err" "Kh\U+00F4ng highlight \U+0111\U+01B0\U+1EE3c \U+0111\U+00FAng preview." )
              (progn
                (princ "\n[xcp] T\U+1EADp x\U+00F3a ch\U+00EDnh x\U+00E1c:")
                (foreach en deletes (princ (strcat " " (xcp-handle en))))
                (setq res (vl-catch-all-apply 'sssetfirst
                             (list (car oldfirst) (cadr oldfirst))))
                (cond
                  ((vl-catch-all-error-p res) (list "err" "Kh\U+00F4ng kh\U+00F4i ph\U+1EE5c selection c\U+0169; d\U+1EEBng tr\U+01B0\U+1EDBc khi x\U+00F3a."))
                  (T (list "ready" deletes srcsnaps regs state context owner zonehandles *GUI-WIN* headers ditch-evidence tk-evidence)))))))))))

;; The original records were decoded against a sealed complete input witness.
;; Fresh equality of that witness proves the same records without decoding again.
(defun xcp-revalidate (proof layers / owner-now hidden handles ok snap en all-layers)
  (setq all-layers (xcp-header-layer-union layers (nth 9 proof))
        owner-now (xcp-zone-owner all-layers))
  (setq ok (and (= (car owner-now) "ok")
                (equal (xcp-context) (nth 5 proof))
                (equal *GUI-WIN* (nth 8 proof))
                (equal (nth 6 proof) (cadr owner-now))
                (= (length (nth 7 proof)) (length (xcp-zone-handles)))
                (equal (xcp-layer-snapshots all-layers) (nth 4 proof))))
  (setq handles (xcp-zone-handles))
  (foreach en (nth 7 proof) (if (not (member en handles)) (setq ok nil)))
  (foreach snap (nth 2 proof) (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (setq hidden (xcp-hidden-source-census all-layers (nth 6 proof)))
  (if (/= (car hidden) "ok") (setq ok nil))
  (if (not (xcp-registration-current-p (nth 3 proof)))
    (setq ok nil)
    (if (not (xcp-header-current-p proof (nth 3 proof))) (setq ok nil)))
  (if (or (not (xcp-ditch-current-p proof nil)) (not (xcp-tk-current-p proof nil))) (setq ok nil))
  ok)

;; journal belongs to the action so its error handler sees partial erasures.
;; Full dependency scans bracket the native batch before owned Undo can close.
(defun xcp-delete (proof layers / deletes snaps regs headers en snap fresh ed app sp lay pts srcrow valid result bad header-target tick hidden)
  (setq deletes (cadr proof) snaps (nth 2 proof) regs (nth 3 proof)
        headers (nth 9 proof))
  (if (not (xcp-revalidate proof layers))
    (setq bad "B\U+1EB1ng ch\U+1EE9ng preview \U+0111\U+00E3 thay \U+0111\U+1ED5i; kh\U+00F4ng x\U+00F3a."))
  (setq tick (getvar "MILLISECS"))
  (foreach en deletes
    (if (null bad)
      (progn
        (setq header-target (member en (nth 3 headers))
              snap (xcp-snapshot-find en snaps)
              fresh (xcp-source-snapshot en)
              ed (if fresh (cadr fresh))
              sp (if header-target (if fresh (caddr fresh)) (xcp-space-of en))
              lay (if (and (not (vl-catch-all-error-p ed)) ed) (cdr (assoc 8 ed)))
              app (if (and (not (vl-catch-all-error-p ed)) ed) (cp-reg-app-of ed))
              pts (if header-target nil (cp-dap-audit-points en))
              srcrow (if header-target nil (list en lay sp pts snap nil))
              valid
                (if header-target
                  (and (xcp-header-target-current-p proof journal)
                       (xcp-header-authorized-p en proof snap fresh)
                       (cp-source-visible-p en))
                  (and snap fresh (equal snap fresh)
                       (xcp-snapshot-live-p snap)
                       (member en (nth 7 proof))
                       sp (equal sp (nth 6 proof))
                       lay (bc-lay-has lay layers)
                       (null app) pts
                       (cp-source-visible-p en)
                       (not (vl-catch-all-error-p ed)))))
        ;; Geometry keeps its original path checks; header types use whole extents.
        (if (and valid (not header-target) (not (xcp-source-inside-p srcrow)))
          (setq valid nil))
        (if (not valid)
          (setq bad (strcat "M\U+1EE5c ti\U+00EAu kh\U+00F4ng c\U+00F2n \U+0111\U+1EE7 b\U+1EB1ng ch\U+1EE9ng: " (xcp-handle en)))
          (progn
            (setq result (vl-catch-all-apply 'entdel (list en)))
            (if (and (not (vl-catch-all-error-p result)) (xcp-erased-p en))
              (setq journal (append journal (list en)))
              (setq bad (strcat "entdel kh\U+00F4ng x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c: " (xcp-handle en)))))))))
  (setq tick (h566-perf "xcp-target-erase" tick))
  (if (null bad)
    (progn
      (foreach en deletes (if (not (xcp-erased-p en)) (setq bad "Readback c\U+00F2n th\U+1EA5y handle trong t\U+1EADp x\U+00F3a.")))
      (foreach snap snaps
        (if (not (member (car snap) deletes))
          (if (not (xcp-snapshot-live-p snap)) (setq bad "Ngu\U+1ED3n gi\U+1EEF l\U+1EA1i kh\U+00F4ng c\U+00F2n nguy\U+00EAn."))))
      (foreach snap (nth 2 regs)
        (if (not (xcp-snapshot-live-p snap)) (setq bad "Marker H566REG thay \U+0111\U+1ED5i.")))
      (setq hidden (xcp-hidden-source-census (mapcar 'car (nth 4 proof)) (nth 6 proof)))
      (if (or (/= (car hidden) "ok") (not (xcp-registration-current-p regs)))
        (setq bad "Batch registration/hidden-source evidence changed; roll back the entire run."))
      (h566-perf "xcp-final-evidence" tick)))
  (list (null bad) journal bad))

(defun xcp-revalidate-after-delete (proof / snaps regs deletes layers ok snap en)
  (setq snaps (nth 2 proof) regs (nth 3 proof) deletes (cadr proof)
        layers (mapcar 'car (nth 4 proof))
        ok (and (equal (xcp-context) (nth 5 proof))
                (equal *GUI-WIN* (nth 8 proof))
                (equal (xcp-zone-handles) (nth 7 proof))
                (equal (xcp-layer-snapshots layers) (nth 4 proof))))
  (foreach en deletes (if (not (xcp-erased-p en)) (setq ok nil)))
  (foreach snap snaps
    (if (not (member (car snap) deletes))
      (if (not (xcp-snapshot-live-p snap)) (setq ok nil))))
  (foreach snap (nth 2 regs) (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (if (or (not ok) (not (xcp-ditch-current-p proof deletes))
          (not (xcp-tk-current-p proof deletes))) (setq ok nil))
  ok)

(defun xcp-proof-restored-p (proof / ok snap)
  (setq ok T)
  (foreach snap (nth 2 proof)
    (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (foreach snap (nth 2 (nth 3 proof))
    (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (if (or (not (xcp-ditch-current-p proof nil)) (not (xcp-tk-current-p proof nil))
          (not (xcp-registration-current-p (nth 3 proof)))) (setq ok nil))
  ok)

;; The original crossing set retains erased ENAMEs. Only this owned journal may
;; be absent; never silently drop an unreadable/missing captured source.
(defun xcp-survivor-zone (proof erased / pick en ed seen bad)
  (if (not (and owned (= (getvar "CMDACTIVE") 0)
                (= 8 (logand (getvar "UNDOCTL") 8))
                (equal erased journal) (equal (xcp-zone-handles) (nth 7 proof))))
    (setq bad "Station pass lost the original scope/owned Undo."))
  (foreach en erased
    (if (or (member en seen) (not (member en (cadr proof))) (not (xcp-erased-p en)))
      (setq bad "Station pass has an unconfirmed/unowned erase allowance."))
    (setq seen (cons en seen)))
  (setq pick (ssadd))
  (foreach en (nth 7 proof)
    (if (not (member en erased))
      (progn
        (setq ed (vl-catch-all-apply 'entget (list en)))
        (if (or (vl-catch-all-error-p ed) (null ed))
          (setq bad "Captured source disappeared outside the TK erase journal.")
          (ssadd en pick)))))
  (if bad (list "err" bad) (list "ok" pick)))

;; Rise to the sealed native KM coordinate on its actual X/Z column.
;; Start at the nearest lower same-column TK bottom, clipped upward by the
;; captured window and same-column lower headers; no aligned TK means no ray.
(defun xcp-station-ray (row headers tk / snap start a b floor rec bot other point)
  (setq snap (xcp-snapshot-find (nth 2 row) (nth 5 headers))
        start (if snap (xcp-header-coordinate (car snap) (cadr snap))))
  ;; ponytail: non-WCS-aligned windows protect station paths; support rotated
  ;; window clipping only when a genuine desktop case requires it.
  (if (and start (xcp-window-contains-p start)
           (equal (getvar "UCSXDIR") '(1.0 0.0 0.0) 1e-12)
           (equal (getvar "UCSYDIR") '(0.0 1.0 0.0) 1e-12))
    (progn
      (setq a (trans (car *GUI-WIN*) 1 0) b (trans (cadr *GUI-WIN*) 1 0))
      (foreach rec (nth 2 tk)
        (setq bot (nth 3 rec))
        (if (and (equal (car bot) (car start) 1e-6)
                 (equal (caddr bot) (caddr start) 1e-6) (< (cadr bot) (cadr start)))
          (setq floor (if floor (max floor (cadr bot)) (cadr bot)))))
      (if floor
        (progn
          (setq floor (max floor (min (cadr a) (cadr b))))
          (foreach other (nth 2 headers)
            (if (and (not (equal (car row) (car other))) (nth 6 other)
                     (setq snap (xcp-snapshot-find (nth 2 other) (nth 5 headers)))
                     (setq point (xcp-header-coordinate (car snap) (cadr snap)))
                     (equal (car point) (car start) 1e-6)
                     (equal (caddr point) (caddr start) 1e-6)
                     (< (cadr point) (- (cadr start) 1e-6)))
              (setq floor (max floor (cadr point)))))
          (if (< floor (cadr start))
            (list (list (car start) floor (caddr start)) start)))))))

;; Native finite-segment intersection against validated original straight atoms.
;; Select minimum Y upward. First-hit collinear overlap blocks, never skips
;; ahead to a higher path. Zero-edge sources have no atoms and cannot connect.
(defun xcp-station-first-hit (ray atoms z / atom a b p y best hits blocked overlap bad)
  (foreach atom atoms
    (setq a (append (car atom) (list z)) b (append (cadr atom) (list z))
          p (vl-catch-all-apply 'inters (list (car ray) (cadr ray) a b T)) overlap nil)
    (cond
      ((vl-catch-all-error-p p) (setq bad "Native station intersection failed." p nil))
      ((and (null p) (= (car a) (caar ray)) (= (car b) (caar ray))
            (<= (max (cadar ray) (min (cadr a) (cadr b)))
                (min (cadr (cadr ray)) (max (cadr a) (cadr b)))))
        (setq p (list (caar ray) (max (cadar ray) (min (cadr a) (cadr b))) z)
              overlap T)))
    (if p
      (if (not (xcp-finite-point-p p))
        (setq bad "Unreadable native station intersection.")
        (progn
          (setq y (cadr p))
          (cond
            ((null best) (setq best p hits (list atom) blocked overlap))
            ;; A rounding tie only adds blockers, never connects separate paths.
            ((equal y (cadr best) 1e-6)
              (setq hits (cons atom hits) blocked (or blocked overlap))
              (if (< y (cadr best)) (setq best p)))
            ((< y (cadr best)) (setq best p hits (list atom) blocked overlap)))))))
  (cond (bad (list "err" bad))
        ((null best) (list "empty" nil nil))
        ((or blocked (<= (cadr best) (cadar ray)) (not (xcp-window-contains-p best)))
          (list "PROTECTED" best hits))
        (T (list "ok" best hits))))

;; Walk both directions through real junctions only. A seed cannot authorize
;; TK-main/protected geometry, conflicting BODY/column owners, or a partial source.
(defun xcp-station-components (sources headers frozen tk / *CP-DAP-WHY* edges base src got atoms comp comps
                              row ray hit claims claim seeds ents en provenance old seal ids id guard
                              state reason out covered handles eligible walk-atoms other bodyrow found column)
  (setq *CP-DAP-WHY* nil)
  (foreach src sources
    (if (null *CP-DAP-WHY*)
      (progn
        (if (null base) (setq base (cp-dap-trace-z (car src))))
        (if (numberp base)
          (progn
            (setq got (cp-dap-trace-path-edges src base edges))
            (if (cadr got) (setq edges (car got))
              (setq *CP-DAP-WHY* "Unsafe remaining station path.")))
          (setq *CP-DAP-WHY* "Unknown station path plane."))))
    (setq en (car src) old (xcp-source-row en frozen) seal (nth 5 old))
    ;; Only explicit non-conflicting pending TK ownership may be resolved here.
    ;; Unknown/marked/partial/true MAIN rows remain barriers, never fallback AUX.
    (if (and old (= (nth 3 old) "PROTECTED") (null (nth 2 old))
             (equal (nth 2 seal) "PENDING") (not (cadr seal)) (= (length (car seal)) 1)
             (not (nth 5 src)) (xcp-source-inside-p src))
      (setq eligible (cons en eligible))))
  (if (null *CP-DAP-WHY*) (setq atoms (cp-dap-trace-node edges)))
  ;; First hit sees ALL original finishing paths, including MAIN/protected ones.
  (foreach row (nth 2 headers)
    (if (and (null *CP-DAP-WHY*) (= (nth 3 row) "AUX") (not (nth 7 row)))
      (progn
        (setq ray (xcp-station-ray row headers tk)
              hit (if (and ray (numberp base) (equal (caddar ray) base 1e-6))
                    (xcp-station-first-hit ray atoms base) (list "PROTECTED" nil nil)))
        (if (= (car hit) "err")
          (setq *CP-DAP-WHY* (cadr hit))
          (progn
            (setq claims (append claims (list (list (car row) (nth 2 hit) (cadr hit) (car hit))))
                  handles nil)
            (foreach comp (nth 2 hit)
              (foreach provenance (caddr comp)
                (if (not (member (car provenance) handles))
                  (setq handles (cons (car provenance) handles)))))
            (princ (strcat "\n[xcp] STATION column=" (vl-prin1-to-string (car row))
                           " first-hit=" (vl-prin1-to-string (cadr hit))
                           " sources=" (vl-prin1-to-string (mapcar 'xcp-handle handles))
                           " state=" (car hit))))))))
  (if (null *CP-DAP-WHY*)
    (progn
      ;; Do not walk through a MAIN edge at a shared tip. Overlapping barrier
      ;; provenance excludes the atom; whole-source checks below prevent fragments.
      (foreach row atoms
        (if (and (caddr row) (vl-every '(lambda (p) (member (car p) eligible)) (caddr row)))
          (setq walk-atoms (cons row walk-atoms))))
      (setq comps (xcp-atom-components (reverse walk-atoms)))
      (foreach comp comps
        (setq ents nil seeds nil ids nil guard nil)
        (foreach claim claims
          (if (vl-some '(lambda (a) (member a comp)) (nth 1 claim))
            (progn
              (if (or (/= (nth 3 claim) "ok")
                      (vl-some '(lambda (a) (not (member a comp))) (nth 1 claim)))
                (setq guard T))
              (if (not (member (car claim) seeds)) (setq seeds (cons (car claim) seeds))))))
        (foreach row comp
          (foreach provenance (caddr row)
            (setq en (car provenance))
            (if (not (member en ents)) (setq ents (append ents (list en))))))
        (foreach en ents
          (setq seal (nth 5 (xcp-source-row en frozen)))
          (if (or (not (member en eligible))
                  (vl-some '(lambda (a) (and (xcp-atom-source-p a en) (not (member a comp)))) atoms))
            (setq guard T))
          (foreach id (car seal) (if (not (member id ids)) (setq ids (cons id ids))))
          (if (not (member en covered)) (setq covered (cons en covered))))
        (setq state "PROTECTED" reason "no unique AUX station first-hit")
        (cond
          ((or guard (/= (length ids) 1) (> (length seeds) 1))
            (setq reason "station first-hit/whole-source/owner conflict; MAIN is not traversable"))
          ((= (length seeds) 1)
            (setq state "AUX" reason "native AUX column resolves unique pending BODY; MAIN edges excluded")))
        (setq out (append out (list (list ents comp nil state reason seeds))))
        (if seeds
          (princ (strcat "\n[xcp] STATION walk=" state " sources="
                         (vl-prin1-to-string (mapcar 'xcp-handle ents)) " / " reason))))
      ;; A zero-edge configured ditch may follow its sealed unique BODY only
      ;; after EVERY native BODY source has the same positive AUX column proof.
      ;; It never seeds, joins or propagates connectivity to another path.
      (foreach src sources
        (setq en (car src))
        (if (not (member en covered))
          (progn
            (setq state "PROTECTED" reason "MAIN/protected/non-walk source" column nil
                  old (xcp-source-row en frozen) seal (nth 5 old) id (car (car seal)))
            (if (and (member en eligible) (xcp-ditch-role-p (cadr src))
                     (vl-every '(lambda (p) (equal p (car (nth 3 src)))) (nth 3 src))
                     (equal (car id) "BODY") (cdr id))
              (progn
                (setq guard nil found nil)
                (foreach other sources
                  (if (member (xcp-handle (car other)) (cdr id))
                    (progn
                      (setq found (cons (xcp-handle (car other)) found)
                            bodyrow (xcp-source-row (car other) out))
                      (if (not (and bodyrow (= (nth 3 bodyrow) "AUX") (= (length (nth 5 bodyrow)) 1)))
                        (setq guard T)
                        (if (and column (not (equal column (nth 5 bodyrow))))
                          (setq guard T)
                          (setq column (nth 5 bodyrow)))))))
                (if (and (not guard) column (= (length found) (length (cdr id))))
                  (setq state "AUX" reason "zero-edge ditch follows whole station-proven frozen BODY"))
                (princ (strcat "\n[xcp] STATION zero-edge ditch=" (xcp-handle en)
                               " state=" state " BODY=" (vl-prin1-to-string (cdr id))))))
            (setq out (append out (list (list (list en) nil nil state reason column)))))))))
  (if *CP-DAP-WHY* (list "err" *CP-DAP-WHY*) (list "ok" out)))

;; This local PICKSET is made only after TK readback. All remaining sources and
;; station/TK/ditch dependencies are freshly read, not a second original preview.
;; journal/owned remain the action's; this helper never opens/closes/undoes a group.
(defun xcp-station-cleanup (initial sources frozen layers talays live-zone / *GUI-ZONE* before fresh remaining
                            headers ditch tk rows station-proof result index bad owner regs)
  (setq *GUI-ZONE* live-zone before journal owner (nth 6 initial) regs (nth 3 initial)
        fresh (xcp-sources layers owner))
  (cond ((= (car fresh) "ok") (setq remaining (cadr fresh)))
        ((= (car fresh) "empty") (setq remaining nil))
        (T (setq bad (cadr fresh))))
  (if (and (null bad)
           (not (equal remaining (vl-remove-if '(lambda (src) (member (car src) before)) sources))))
    (setq bad "Remaining original source census/snapshots changed after TK cleanup."))
  (if (null bad)
    (progn
      (setq fresh (xcp-header-evidence regs owner) headers (cadr fresh))
      (if (/= (car fresh) "ok") (setq bad (cadr fresh)))
      ;; Only the captured population changes; every column/layout/snapshot stays exact.
      (foreach index '(0 1 2 3 4 5 6 8 9)
        (if (not (equal (nth index headers) (nth index (nth 9 initial))))
          (setq bad "Deferred native station seed evidence changed after TK cleanup.")))))
  (if (null bad)
    (if (equal (nth 4 (nth 11 initial)) "HEADER-ONLY")
      (setq ditch (nth 10 initial) tk (nth 11 initial))
      (progn
        (setq fresh (xcp-ditch-evidence layers talays owner nil))
        (if (and (= (car fresh) "ok") (equal (cadr fresh) (nth 10 initial)))
          (setq ditch (cadr fresh))
          (setq bad "Remaining ditch witness evidence changed after TK cleanup."))
        (if (null bad)
          (progn
            (setq fresh (xcp-tk-evidence regs layers owner nil))
            (if (and (= (car fresh) "ok") (equal (cadr fresh) (nth 11 initial)))
              (setq tk (cadr fresh))
              (setq bad "Actual TK evidence changed after TK cleanup.")))))))
  (if (null bad)
    (progn
      (setq fresh (xcp-station-components remaining headers frozen tk))
      (if (= (car fresh) "ok") (setq rows (cadr fresh)) (setq bad (cadr fresh)))))
  (if (null bad)
    (progn
      (princ "\n[xcp] STAGE2 station preview of surviving sources; deferred AUX headers included.")
      (setq station-proof (xcp-preview rows remaining regs layers (nth 5 initial) owner
                                      (xcp-zone-handles) headers ditch tk "STATION"))
      (if (not (member (car station-proof) '("ready" "none")))
        (setq bad (cadr station-proof)))))
  (if (null bad)
    (progn
      (setq result (xcp-delete station-proof layers))
      (if (not (and (car result) (equal (cadr result) journal)
                    (equal journal (append before (cadr station-proof)))
                    (xcp-revalidate-after-delete station-proof)))
        (setq bad (if (caddr result) (caddr result) "Station erase/readback differs from its exact preview.")))))
  (list (null bad) station-proof bad))

(defun h566-op-xoacongtrinhphu (/ *LTQ-SPACES* *XCP-OWNERS* *XCP-XDATA-FAST* *XCP-XDATA-NATIVE*
                                *CP-DAP-WHY* *cp-in-err* olderr osmd cmdch clay oldfrom oldwin oldzone layers owner
                                reg sources talay-result talays ditch-result ditch-evidence tk-result tk-evidence components hidden zonehandles context proof begun owned
                                status result journal rollback final bad tick started header-input header-owner
                                header-result headers all-layers header-only header-targets geometry-targets
                                geometry-deleted header-deleted remaining en tk-deleted
                                survivor-result station-result station-proof run-proof)
  (setq olderr *error* osmd (getvar "OSMODE") cmdch (getvar "CMDECHO")
        clay (getvar "CLAYER") oldfrom *GUI-FROM* oldwin *GUI-WIN* oldzone *GUI-ZONE*
        begun nil owned nil journal nil *LTQ-SPACES* nil *XCP-OWNERS* nil *CP-DAP-WHY* nil
        *XCP-XDATA-FAST* 0 *XCP-XDATA-NATIVE* 0 started (getvar "MILLISECS"))
  (defun *error* (msg)
    (setq *error* olderr *cp-in-err* T *GUI-ZONE* oldzone)
    (if (and owned (= (getvar "CMDACTIVE") 0)
             (= 8 (logand (getvar "UNDOCTL") 8)))
      (progn
        (setq rollback (cp-undo-close owned (if journal T nil) (if journal T nil))
              owned (car rollback))
        (if (and (not owned) (cadr rollback) proof
                 (not (xcp-proof-restored-p proof)))
          (princ "\n[xcp] C\U+1EA3nh b\U+00E1o: Undo \U+0111\U+00E3 g\U+1EEDi nh\U+01B0ng readback kh\U+00F4ng x\U+00E1c nh\U+1EADn kh\U+00F4i ph\U+1EE5c.")))
      (if owned (princ "\n[xcp] AutoCAD b\U+1EADn/nh\U+00F3m Undo kh\U+00F4ng c\U+00F2n thu\U+1ED9c thao t\U+00E1c; kh\U+00F4ng t\U+1EF1 h\U+1EE7y.")))
    (if (numberp osmd) (vl-catch-all-apply 'setvar (list "OSMODE" osmd)))
    (if (numberp cmdch) (vl-catch-all-apply 'setvar (list "CMDECHO" cmdch)))
    (if (= (type clay) 'STR) (vl-catch-all-apply 'setvar (list "CLAYER" clay)))
    (setq *GUI-FROM* oldfrom *GUI-WIN* oldwin *GUI-ZONE* oldzone)
    (if (and msg (not (wcmatch (strcase msg) "*CANCEL*,*QUIT*")))
      (princ (strcat "\n[xcp] D\U+1EEBng an to\U+00E0n: " msg)))
    (princ))
  (princ "\n[xcp] build=261110-r04-header-columns-8")
  (cond
    ((not *GUI-FROM*) (setq bad "Ch\U+1EC9 ch\U+1EA1y qua H566 > V\U+1EBD h\U+00ECnh v\U+1EDBi v\U+00F9ng qu\U+00E9t m\U+1EDBi."))
    ((or (not (and (listp *GUI-WIN*) (= (length *GUI-WIN*) 2)
                   (xcp-finite-point-p (car *GUI-WIN*))
                   (xcp-finite-point-p (cadr *GUI-WIN*))
                   (/= (car (car *GUI-WIN*)) (car (cadr *GUI-WIN*)))
                   (/= (cadr (car *GUI-WIN*)) (cadr (cadr *GUI-WIN*)))
                   (equal (caddr (car *GUI-WIN*)) (caddr (cadr *GUI-WIN*)) 1e-6)))
         (not *GUI-ZONE*) (/= (type *GUI-ZONE*) 'PICKSET)
         (= 0 (sslength *GUI-ZONE*)))
      (setq bad "Thi\U+1EBFu v\U+00F9ng qu\U+00E9t m\U+1EDBi ho\U+1EB7c c\U+1EB7p g\U+00F3c kh\U+00F4ng h\U+1EE3p l\U+1EC7."))
    ((/= (getvar "CMDACTIVE") 0) (setq bad "AutoCAD \U+0111ang b\U+1EADn; kh\U+00F4ng th\U+1EF1c hi\U+1EC7n."))
    (T
      (setq layers (xcp-layers))
      (if (/= (car layers) "ok") (setq bad (cadr layers)))
      (if (null bad)
        (progn
          (setq header-input (xcp-header-input)
                owner (xcp-zone-owner (cadr layers)))
          (if (and (= (car owner) "empty") (= (car header-input) "ok"))
            (setq header-owner (xcp-header-zone-owner header-input)))
          (cond
            ((= (car owner) "ok") (setq owner (cadr owner)))
            ((and header-owner (= (car header-owner) "ok"))
              (setq owner (cadr header-owner) header-only T))
            (T (setq bad (if header-owner (cadr header-owner)
                           (if (/= (car header-input) "ok")
                             (cadr header-input) (cadr owner))))))
      ))
      (if (null bad)
        (progn
          (setq all-layers
            (xcp-header-layer-union (cadr layers)
              (if (= (car header-input) "ok") header-input nil))
                hidden (xcp-hidden-source-census all-layers owner))
          (if (/= (car hidden) "ok") (setq bad (cadr hidden))))
      )
      (if (null bad)
        (progn
          (h566-perf "xcp-preflight" started)
          (setq tick (getvar "MILLISECS") reg (xcp-registration-evidence owner))
          (h566-perf "xcp-registration-evidence" tick)
          (if (/= (car reg) "ok") (setq bad (cadr reg))))
      )
      (if (null bad)
        (progn
          (setq tick (getvar "MILLISECS") header-result (xcp-header-evidence reg owner))
          (h566-perf "xcp-headers" tick)
          (if (/= (car header-result) "ok")
            (setq bad (cadr header-result))
            (setq headers (cadr header-result)
                  all-layers (xcp-header-layer-union (cadr layers) (cadr header-result))))
          (if (null bad)
            (progn
              (setq hidden (xcp-hidden-source-census all-layers owner))
              (if (/= (car hidden) "ok") (setq bad (cadr hidden)))))
          (if (and (null bad) header-only
                   (or (null (nth 3 headers)) (null (nth 6 headers))
                       (/= (car (nth 9 headers)) "ok")
                       (/= (cadr (nth 9 headers)) "ok")))
            (setq bad "Header-only cleanup requires a complete registered prototype and positive AUX evidence.")))
      )
      (if (null bad)
        (progn
          (setq tick (getvar "MILLISECS") sources (xcp-sources (cadr layers) owner))
          (h566-perf "xcp-sources" tick)
          (cond
            ((= (car sources) "ok") (setq sources (cadr sources)))
            ((and header-only (= (car sources) "empty")) (setq sources nil))
            (T (setq bad (cadr sources))))
      ))
      (if (null bad)
        (progn
          (setq talay-result (xcp-taluy-layers (cadr layers)))
          (if (/= (car talay-result) "ok")
            (setq bad (cadr talay-result))
            (progn
              (setq talays (cadr talay-result))
              (if (and (not header-only)
                       (= (length talays) (length (cadr layers))))
                (setq bad "Tat ca layer deu la taluy; khong co than/mat de xac nhan."))))
      ))
      (if (null bad)
        (if header-only
          (setq ditch-evidence
            (list (gui-lay-get "\U+0110\U+01B0\U+1EDDng ho\U+00E0n thi\U+1EC7n")
                  (gui-lay-get "Taluy") (cadr layers) talays nil nil "HEADER-ONLY"))
          (progn
            (setq ditch-result (xcp-ditch-evidence (cadr layers) talays owner nil))
            (if (= (car ditch-result) "ok") (setq ditch-evidence (cadr ditch-result))
              (setq bad (cadr ditch-result))))))
      (if (null bad)
        (if header-only
          (setq tk-evidence (list (gui-lay-get "D\U+00F3ng TK")
                                  (gui-field-layers "D\U+00F3ng TK") nil nil "HEADER-ONLY"))
          (progn
            (setq tk-result (xcp-tk-evidence reg (cadr layers) owner nil))
            (if (= (car tk-result) "ok") (setq tk-evidence (cadr tk-result))
              (setq bad (cadr tk-result))))))
      (if (null bad)
        (if sources
          (progn
            (setq tick (getvar "MILLISECS")
                  components (xcp-components sources reg talays (nth 4 ditch-evidence) tk-evidence))
            (h566-perf "xcp-components" tick)
            (if (/= (car components) "ok") (setq bad (cadr components))
              (setq components (cadr components))))
          (setq components nil)))
      (if (null bad)
        (progn
          (setq tick (getvar "MILLISECS") zonehandles (xcp-zone-handles) context (xcp-context))
          (if (null context)
            (setq bad "Kh\U+00F4ng ch\U+1EE5p \U+0111\U+01B0\U+1EE3c tr\U+1EA1ng th\U+00E1i b\U+1EA3n v\U+1EBD/UCS."))
          (if (null bad)
            (progn
              (princ "\n[xcp] STAGE1 TK preview; AUX station columns deferred until stage2.")
              (setq proof (xcp-preview components sources reg (cadr layers) context owner zonehandles
                                       headers ditch-evidence tk-evidence "TK"))))
          (h566-perf "xcp-proof" tick)
          (if proof
            (if (= (car proof) "err") (setq bad (cadr proof))
              (progn
                (setq status (car proof))
                (if (not (member status (list "none" "ready")))
                  (setq bad "Preview status khong hop le; dung an toan."))))
          )
        ))
      (setq tick (getvar "MILLISECS"))
      (if (and (null bad) (= status "ready"))
        (cond
          ((not (xcp-revalidate proof (cadr layers)))
            (setq bad "Preview thay \U+0111\U+1ED5i tr\U+01B0\U+1EDBc khi x\U+00F3a; ch\U+1EA1y preview m\U+1EDBi."))
          ((or (/= (getvar "CMDACTIVE") 0)
               (not (member "COMMAND-S" (atoms-family 1)))
               (not (cp-undo-ready (getvar "UNDOCTL"))))
            (setq bad "AutoCAD b\U+1EADn, COMMAND-S kh\U+00F4ng c\U+00F3, ho\U+1EB7c nh\U+00F3m Undo kh\U+00E1c \U+0111ang m\U+1EDF."))
          (T
            (h566-perf "xcp-revalidate" tick)
            (setq begun (vl-catch-all-apply 'cp-cmd (list (list "_.UNDO" "_Begin"))))
            (if (and (not (vl-catch-all-error-p begun)) begun
                     (= (getvar "CMDACTIVE") 0)
                     (= 8 (logand (getvar "UNDOCTL") 8)))
              (setq owned T)
              (setq bad "Kh\U+00F4ng m\U+1EDF/x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c nh\U+00F3m Undo do thao t\U+00E1c s\U+1EDF h\U+1EEFu."))
            (if owned
              (progn
                (setq tick (getvar "MILLISECS") result (xcp-delete proof (cadr layers)))
                (if (not (and (listp result) (= (length result) 3) (car result)
                              (equal journal (cadr result))
                              (= (length journal) (length (cadr proof)))))
                  (setq bad (if (and (listp result) (= (length result) 3)
                                     (= (type (caddr result)) 'STR))
                              (caddr result) "Ket qua xoa khong khop journal; dung va hoan tac.")))
                (if (and (null bad) (not (xcp-revalidate-after-delete proof)))
                  (setq bad "Readback sau x\U+00F3a kh\U+00F4ng kh\U+1EDBp t\U+1EADp preview."))
                (h566-perf "xcp-erase-readback" tick)
                (if (null bad)
                  (progn
                    (setq tk-deleted (length journal))
                    (princ (strcat "\n[xcp] STAGE1 TK erased/readback=" (itoa tk-deleted)
                                   "; reobserve surviving native sources for STAGE2."))
                    (setq survivor-result (xcp-survivor-zone proof journal))
                    (if (/= (car survivor-result) "ok")
                      (setq bad (cadr survivor-result))
                      (progn
                        (setq station-result
                          (xcp-station-cleanup proof sources components (cadr layers) talays (cadr survivor-result))
                              station-proof (cadr station-result))
                        (if (not (car station-result)) (setq bad (caddr station-result)))))
                    ;; Keep the immutable INITIAL proof for error/whole-run Undo.
                    ;; Only this final readback view substitutes the combined journal.
                    (if (null bad)
                      (progn
                        (setq run-proof (cons (car proof) (cons journal (cddr proof))))
                        (if (not (and (equal journal (append (cadr proof) (cadr station-proof)))
                                      (xcp-revalidate-after-delete run-proof)
                                      (xcp-registration-current-p reg)))
                          (setq bad "Combined TK/station readback changed initial sources or dependencies."))))))
                (if (null bad)
                  (progn
                    (setq final (cp-undo-close owned nil nil) owned (car final))
                    (if owned
                      (setq bad "Kh\U+00F4ng \U+0111\U+00F3ng \U+0111\U+01B0\U+1EE3c nh\U+00F3m Undo c\U+1EE7a thao t\U+00E1c."))))
                (if bad
                  (if (and owned (= (getvar "CMDACTIVE") 0)
                           (= 8 (logand (getvar "UNDOCTL") 8)))
                    (progn
                      (setq rollback (cp-undo-close owned (if journal T nil) (if journal T nil))
                            owned (car rollback))
                      (if (and (not owned) (cadr rollback))
                        (if (xcp-proof-restored-p proof)
                          (setq bad (strcat bad " \U+0110\U+00E3 ho\U+00E0n t\U+00E1c; readback x\U+00E1c nh\U+1EADn ngu\U+1ED3n/marker \U+0111\U+01B0\U+1EE3c kh\U+00F4i ph\U+1EE5c."))
                          (setq bad (strcat bad " Undo sent nh\U+01B0ng readback ch\U+01B0a x\U+00E1c nh\U+1EADn kh\U+00F4i ph\U+1EE5c."))))
                    )
                    (if owned
                      (setq bad (strcat bad " AutoCAD b\U+1EADn; kh\U+00F4ng \U+0111\U+00F3ng nh\U+00F3m Undo c\U+1EE7a host."))))
                (if (null bad)
                  (progn
                    (setq header-targets (nth 3 (nth 9 proof))
                          geometry-targets (vl-remove-if
                            '(lambda (en) (member en header-targets)) journal)
                          geometry-deleted 0 header-deleted 0)
                    (foreach en journal
                      (if (member en header-targets)
                        (setq header-deleted (1+ header-deleted))
                        (if (member en geometry-targets)
                          (setq geometry-deleted (1+ geometry-deleted)))))
                    (setq remaining (max 0 (- (length sources) geometry-deleted)))
                    (princ (strcat "\n[xcp] stage1-tk-deleted=" (itoa tk-deleted)
                                   " stage2-station-geometry-deleted=" (itoa (- geometry-deleted tk-deleted))
                                   " stage2-header-deleted=" (itoa header-deleted)
                                   " total-deleted=" (itoa (length journal))
                                   " geometry-deleted=" (itoa geometry-deleted)
                                   " header-deleted=" (itoa header-deleted)
                                   " geometry-remaining=" (itoa remaining)))))
            )
        )
      )
    )
  ))))
  (if bad (princ (strcat "\n[xcp] " bad)))
  (if (and bad journal owned)
    (princ (strcat "\n[xcp] Ch\U+01B0a x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c ph\U+1EE5c h\U+1ED3i; handle \U+0111\U+00E3 x\U+00F3a="
                   (vl-prin1-to-string (mapcar 'xcp-handle journal)))))
  (if (numberp osmd) (vl-catch-all-apply 'setvar (list "OSMODE" osmd)))
  (if (numberp cmdch) (vl-catch-all-apply 'setvar (list "CMDECHO" cmdch)))
  (if (= (type clay) 'STR) (vl-catch-all-apply 'setvar (list "CLAYER" clay)))
  (setq *GUI-FROM* oldfrom *GUI-WIN* oldwin *GUI-ZONE* oldzone *error* olderr)
  (princ (strcat "\n[xcp] XDATA all-app: fast=" (itoa *XCP-XDATA-FAST*)
                 " native-fallback=" (itoa *XCP-XDATA-NATIVE*)))
  (h566-perf "xcp-total" started)
  (princ))
