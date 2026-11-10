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
        ((null owner) (list "err" "Kh\U+00F4ng c\U+00F3 ngu\U+1ED3n tr\U+00EAn c\U+00E1c layer \U+0111\U+00E3 ch\U+1ECDn trong v\U+00F9ng."))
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

(defun xcp-snapshot-live-p (snap / en ed sp)
  (setq en (car snap)
        ed (vl-catch-all-apply 'xcp-read (list en))
        sp (xcp-space-of en))
  (and (not (vl-catch-all-error-p ed)) ed
       (equal (cadr snap) ed)
       sp (equal (caddr snap) sp)
       (equal (cadddr snap) (cdr (assoc 8 ed)))))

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
    (if out (list "ok" out) (list "err" "Kh\U+00F4ng c\U+00F3 n\U+00E9t ngu\U+1ED3n h\U+1ED7 tr\U+1EE3 trong v\U+00F9ng qu\U+00E9t."))))

(defun xcp-handle (en / ed)
  (setq ed (if (= (type en) 'ENAME) (entget en) nil))
  (if ed (cdr (assoc 5 ed)) "?")
)

(defun xcp-registration-evidence (space / *GUI-FROM* *GUI-ZONE* *LTQ-SPACES*
                                    marks rows rawss i en ed app sp rec top bot
                                    members raw-current recs snapshots keys bad snap tick)
  ;; Decode the full registration index, not only endpoints inside the picked zone.
  (setq *GUI-FROM* nil *GUI-ZONE* nil *LTQ-SPACES* nil
        tick (getvar "MILLISECS"))
  (setq rawss (vl-catch-all-apply 'ssget
                 (list "_X" (list (list -3 (list "H566REG"))))))
  (if (vl-catch-all-error-p rawss)
    (setq bad "Kh\U+00F4ng th\U+1EC3 qu\U+00E9t marker H566REG."))
  (if (and (null bad) rawss)
    (progn
      (setq i 0)
      (while (and (< i (sslength rawss)) (null bad))
        (setq en (ssname rawss i)
              ed (vl-catch-all-apply 'xcp-read (list en))
              app (if (and (not (vl-catch-all-error-p ed)) ed) (cp-reg-app-of ed))
              sp (xcp-space-of en))
        (if (or (vl-catch-all-error-p ed) (null app) (null sp))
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
            (setq snap (xcp-source-snapshot en))
            (if (null snap)
              (setq bad "Kh\U+00F4ng ch\U+1EE5p \U+0111\U+01B0\U+1EE3c marker H566REG."))
            (if snap (setq snapshots (append snapshots (list snap)))))
          (h566-perf "xcp-reg-snapshots" tick)))))
  (cond
    (bad (list "err" bad))
    ((null recs) (list "err" "Kh\U+00F4ng c\U+00F3 \U+0111\U+0103ng k\U+00FD H566REG h\U+1EE3p l\U+1EC7 trong kh\U+00F4ng gian ngu\U+1ED3n."))
    (T (list "ok" recs snapshots keys))))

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

(defun xcp-guide-contact-p (atom rec z / top bot pts)
  (setq top (cp-reg-top rec) bot (cp-reg-bot rec))
  (if (and top bot (equal z (caddr top) 1e-6) (equal z (caddr bot) 1e-6))
    (setq pts (cp-dap-trace-contacts (car atom) (cadr atom)
                                     (cp-reg-xy top) (cp-reg-xy bot))))
  (if pts T))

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
    (if (not (bc-lay-has (cadr src) talays)) (setq hit T)))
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

(defun xcp-components (sources regs talays / *CP-DAP-WHY* edges src en z base got atoms full-comps body-atoms body-comps
                       full-comp body-comp atom cand srcrow provenance ents keys rec key guard protected-ents body-rows body-sources
                       body-row retained-body-atoms body-atom body-en slope-atoms direct direct-protected slope-rows
                       slope-row slope-key why guide-hit out)
  (setq *CP-DAP-WHY* nil)
  (foreach src sources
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
  (if (null *CP-DAP-WHY*) (setq atoms (cp-dap-trace-node edges)))
  (if (and (null *CP-DAP-WHY*) (null atoms))
    (setq *CP-DAP-WHY* "Kh\U+00F4ng t\U+1EA1o \U+0111\U+01B0\U+1EE3c \U+0111\U+1ED3 th\U+1ECB ngu\U+1ED3n ch\U+00EDnh x\U+00E1c."))
  (if (null *CP-DAP-WHY*)
    (progn
      (foreach src sources
        (if (not (vl-some '(lambda (a) (xcp-atom-source-p a (car src))) atoms))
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
        (setq ents nil keys nil)
        (foreach atom body-comp
          (foreach srcrow (caddr atom)
            (if (not (bc-lay-has (cadr srcrow) talays))
              (if (not (member (car srcrow) ents))
                (setq ents (append ents (list (car srcrow)))))))
        )
        (foreach atom body-comp
          (foreach rec (cadr regs)
            (if (xcp-guide-contact-p atom rec base)
              (progn
                (setq key (strcat (cp-reg-stag rec) "|" (cp-reg-sguide rec)))
                (if (not (member key keys)) (setq keys (append keys (list key))))))))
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
              (list (list ents body-comp keys "KEEP" "registered body contact")))))
          (T
            (setq body-rows (append body-rows
              (list (list ents body-comp keys "AUX" "detached body; no registered guide"))))))
      )
      (foreach src sources
        (if (not (bc-lay-has (cadr src) talays))
          (setq body-sources (append body-sources (list src)))) )
      (setq body-rows (xcp-merge-source-rows body-sources body-rows))
      ;; Freeze the retained body atom set before extending to slopes; never grow from a slope.
      (foreach atom body-atoms
        (setq guard nil)
        (foreach srcrow (caddr atom)
          (if (not (bc-lay-has (cadr srcrow) talays))
            (progn
              (setq body-row (xcp-source-row (car srcrow) body-rows))
              (if (or (null body-row) (/= (nth 3 body-row) "AUX"))
                (setq guard T)))))
        (if guard (setq retained-body-atoms (append retained-body-atoms (list atom))))
      )
      ;; A slope source is retained only by direct contact with the fixed retained-body set.
      (foreach src sources
        (if (bc-lay-has (cadr src) talays)
          (progn
            (setq en (car src) slope-atoms nil direct nil direct-protected nil keys nil)
            (foreach atom atoms
              (if (xcp-atom-source-p atom en)
                (progn
                  (setq slope-atoms (append slope-atoms (list atom)))
                  (foreach body-atom retained-body-atoms
                    (if (cp-dap-trace-edge-touch atom body-atom)
                      (progn
                        (setq direct T)
                        (foreach srcrow (caddr body-atom)
                          (if (not (bc-lay-has (cadr srcrow) talays))
                            (progn
                              (setq body-row (xcp-source-row (car srcrow) body-rows))
                              (if (null body-row)
                                (setq direct-protected T)
                                (progn
                                  (foreach slope-key (nth 2 body-row)
                                    (if (not (member slope-key keys))
                                      (setq keys (append keys (list slope-key)))))
                                  (if (= (nth 3 body-row) "PROTECTED")
                                    (setq direct-protected T)))))))))))))
            (cond
              ((or (member en protected-ents) (null slope-atoms))
                (setq slope-row (list (list en) slope-atoms keys "PROTECTED" "original component guard or missing provenance")))
              ((or direct-protected (> (length keys) 1))
                (setq slope-row (list (list en) slope-atoms keys "PROTECTED" "shared/protected retained body contact")))
              (direct
                (setq slope-row (list (list en) slope-atoms keys "KEEP" "taluy retained to body toe; no propagation beyond toe")))
              (T
                (setq slope-row (list (list en) slope-atoms keys "AUX" "detached taluy; no retained body contact"))))
            (setq slope-rows (append slope-rows (list slope-row)))))
      )
      (setq out (append body-rows slope-rows))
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

(defun xcp-preview (components sources regs layers context owner zonehandles / deletes keeps protected row en
                                                        pick oldfirst set res srcsnaps state)
  (foreach row components
    (cond ((= (nth 3 row) "AUX")
            (foreach en (car row) (if (not (member en deletes)) (setq deletes (append deletes (list en))))))
          ((= (nth 3 row) "KEEP") (setq keeps (append keeps (car row))))
          (T (setq protected (append protected (car row))))))
  (foreach row components
    (if (= (nth 3 row) "PROTECTED")
      (princ (strcat "\n[xcp] PROTECTED / " (nth 4 row) " / entities="
                     (itoa (length (car row)))))))
  (princ (strcat "\n[xcp] Window UCS=" (vl-prin1-to-string *GUI-WIN*)
                 " layers=" (vl-prin1-to-string layers)
                 " registrations=" (itoa (length (nth 3 regs)))
                 " KEEP=" (itoa (length keeps)) " AUX=" (itoa (length deletes))
                 " PROTECTED=" (itoa (length protected))))
  (setq srcsnaps nil)
  (foreach src sources (setq srcsnaps (append srcsnaps (list (nth 4 src)))))
  (setq state (xcp-layer-snapshots layers))
  (if (or (null state) (/= (length zonehandles) (length (xcp-zone-handles))))
    (list "err" "Kh\U+00F4ng ch\U+1EE5p \U+0111\U+01B0\U+1EE3c b\U+1EB1ng ch\U+1EE9ng ph\U+00F2ng xem." )
    (if (null deletes)
      (progn (princ "\n[xcp] Kh\U+00F4ng c\U+00F3 c\U+1EE5m r\U+1EDDi \U+0111\U+1EE7 \U+0111i\U+1EC1u ki\U+1EC7n; kh\U+00F4ng x\U+00F3a.")
             (list "none" nil srcsnaps regs state context owner zonehandles *GUI-WIN*))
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
                  (T (list "ready" deletes srcsnaps regs state context owner zonehandles *GUI-WIN*)))))))))))

(defun xcp-revalidate (proof layers / regs-now owner-now hidden handles ok snap en)
  (setq owner-now (xcp-zone-owner layers))
  (setq ok (and (= (car owner-now) "ok")
                (equal (xcp-context) (nth 5 proof))
                (equal *GUI-WIN* (nth 8 proof))
                (equal (nth 6 proof) (cadr owner-now))
                (= (length (nth 7 proof)) (length (xcp-zone-handles)))
                (equal (xcp-layer-snapshots layers) (nth 4 proof))))
  (setq handles (xcp-zone-handles))
  (foreach en (nth 7 proof) (if (not (member en handles)) (setq ok nil)))
  (foreach snap (nth 2 proof) (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (foreach snap (nth 2 (nth 3 proof)) (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (setq hidden (xcp-hidden-source-census layers (nth 6 proof)))
  (if (/= (car hidden) "ok") (setq ok nil))
  (setq regs-now (xcp-registration-evidence (nth 6 proof)))
  (if (or (/= (car regs-now) "ok")
          (not (equal (cadr regs-now) (cadr (nth 3 proof))))
          (not (equal (cadddr regs-now) (cadddr (nth 3 proof)))))
    (setq ok nil))
  ok)

;; journal belongs to the action so its error handler sees partial erasures.
(defun xcp-delete (proof layers / deletes snaps regs en snap fresh ed app sp lay pts srcrow valid result bad)
  (setq deletes (cadr proof) snaps (nth 2 proof) regs (nth 3 proof))
  (if (not (xcp-revalidate proof layers))
    (setq bad "B\U+1EB1ng ch\U+1EE9ng preview \U+0111\U+00E3 thay \U+0111\U+1ED5i; kh\U+00F4ng x\U+00F3a."))
  (foreach en deletes
    (if (null bad)
      (progn
        (setq snap (xcp-snapshot-find en snaps)
              fresh (xcp-source-snapshot en)
              ed (if fresh (cadr fresh))
              sp (xcp-space-of en)
              lay (if (and (not (vl-catch-all-error-p ed)) ed) (cdr (assoc 8 ed)))
              app (if (and (not (vl-catch-all-error-p ed)) ed) (cp-reg-app-of ed))
              pts (cp-dap-audit-points en)
              srcrow (list en lay sp pts snap nil)
              valid (and snap fresh (equal snap fresh)
                         (xcp-snapshot-live-p snap)
                         (member en (nth 7 proof))
                         sp (equal sp (nth 6 proof))
                         lay (bc-lay-has lay layers)
                         (null app) pts
                         (cp-source-visible-p en)
                         (not (vl-catch-all-error-p ed))))
        ;; Recheck the full native WCS source path inside the picked UCS rectangle.
        (if (and valid (not (xcp-source-inside-p srcrow))) (setq valid nil))
        (if (not valid)
          (setq bad (strcat "M\U+1EE5c ti\U+00EAu kh\U+00F4ng c\U+00F2n \U+0111\U+1EE7 b\U+1EB1ng ch\U+1EE9ng: " (xcp-handle en)))
          (progn
            (setq result (vl-catch-all-apply 'entdel (list en)))
            (if (and (not (vl-catch-all-error-p result)) (xcp-erased-p en))
              (setq journal (append journal (list en)))
              (setq bad (strcat "entdel kh\U+00F4ng x\U+00E1c nh\U+1EADn \U+0111\U+01B0\U+1EE3c: " (xcp-handle en)))))))))
  (if (null bad)
    (progn
      (foreach en deletes (if (not (xcp-erased-p en)) (setq bad "Readback c\U+00F2n th\U+1EA5y handle trong t\U+1EADp x\U+00F3a.")))
      (foreach snap snaps
        (if (not (member (car snap) deletes))
          (if (not (xcp-snapshot-live-p snap)) (setq bad "Ngu\U+1ED3n gi\U+1EEF l\U+1EA1i kh\U+00F4ng c\U+00F2n nguy\U+00EAn."))))
      (foreach snap (nth 2 regs)
        (if (not (xcp-snapshot-live-p snap)) (setq bad "Marker H566REG thay \U+0111\U+1ED5i.")))))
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
  ok)

(defun xcp-proof-restored-p (proof / ok snap)
  (setq ok T)
  (foreach snap (nth 2 proof)
    (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  (foreach snap (nth 2 (nth 3 proof))
    (if (not (xcp-snapshot-live-p snap)) (setq ok nil)))
  ok)

(defun h566-op-xoacongtrinhphu (/ *LTQ-SPACES* *XCP-OWNERS* *XCP-XDATA-FAST* *XCP-XDATA-NATIVE*
                                *CP-DAP-WHY* *cp-in-err* olderr osmd cmdch clay oldfrom oldwin oldzone layers owner
                                reg sources talay-result talays components hidden zonehandles context proof begun owned
                                status result journal rollback final bad tick started)
  (setq olderr *error* osmd (getvar "OSMODE") cmdch (getvar "CMDECHO")
        clay (getvar "CLAYER") oldfrom *GUI-FROM* oldwin *GUI-WIN* oldzone *GUI-ZONE*
        begun nil owned nil journal nil *LTQ-SPACES* nil *XCP-OWNERS* nil *CP-DAP-WHY* nil
        *XCP-XDATA-FAST* 0 *XCP-XDATA-NATIVE* 0 started (getvar "MILLISECS"))
  (defun *error* (msg)
    (setq *error* olderr *cp-in-err* T)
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
  (princ "\n[xcp] build=261110-xdata-fast-1")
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
          (setq owner (xcp-zone-owner (cadr layers)))
          (if (/= (car owner) "ok") (setq bad (cadr owner))
            (setq owner (cadr owner))))
      )
      (if (null bad)
        (progn
          (setq hidden (xcp-hidden-source-census (cadr layers) owner))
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
          (setq tick (getvar "MILLISECS") sources (xcp-sources (cadr layers) owner))
          (h566-perf "xcp-sources" tick)
          (if (/= (car sources) "ok") (setq bad (cadr sources))
            (setq sources (cadr sources))))
      )
      (if (null bad)
        (progn
          (setq talay-result (xcp-taluy-layers (cadr layers)))
          (if (/= (car talay-result) "ok")
            (setq bad (cadr talay-result))
            (progn
              (setq talays (cadr talay-result))
              (if (= (length talays) (length (cadr layers)))
                (setq bad "Tat ca layer deu la taluy; khong co than/mat de xac nhan."))))
      ))
      (if (null bad)
        (progn
          (setq tick (getvar "MILLISECS") components (xcp-components sources reg talays))
          (h566-perf "xcp-components" tick)
          (if (/= (car components) "ok") (setq bad (cadr components))
            (setq components (cadr components))))
      )
      (if (null bad)
        (progn
          (setq tick (getvar "MILLISECS") zonehandles (xcp-zone-handles) context (xcp-context))
          (if (null context)
            (setq bad "Kh\U+00F4ng ch\U+1EE5p \U+0111\U+01B0\U+1EE3c tr\U+1EA1ng th\U+00E1i b\U+1EA3n v\U+1EBD/UCS."))
          (if (null bad)
            (setq proof (xcp-preview components sources reg (cadr layers) context owner zonehandles)))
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
                  (princ (strcat "\n[xcp] \U+0110\U+00E3 x\U+00F3a " (itoa (length journal))
                                 " entity theo preview; gi\U+1EEF nguy\U+00EAn "
                                 (itoa (- (length sources) (length journal))) " entity.")))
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
