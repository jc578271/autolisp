

;; cp-reg-app creates the H566REG app id once. regapp itself errors when the
;; id already exists, so the table is checked first.
;; One rule for the shared radius: finite and positive, with no size cutoff.
(defun h566-radius-p (v / ok)
  (and (numberp v) (> v 0.0)
       (not (vl-catch-all-error-p
              (setq ok (vl-catch-all-apply '- (list v v)))))
       (= ok 0.0)))

(defun cp-reg-app ()
  (if (not (tblsearch "APPID" "H566REG"))
    (regapp "H566REG")
  )
  T
)

;; cp-reg-xdata marks one owned output entity: the two endpoint dots, the H566
;; tag and the optional drawn guide. The payload is the durable identity:
;; schema, role, station/source handles (the pair key), original layer, station
;; layer and text, both original endpoints and the calibrated axis X. A
;; registered marker survives save/reopen because it is only XDATA on entities
;; this tool owns.
;; One (-3 ...) pair, ready to be appended to an entmake list as one element.
(defun cp-reg-xdata (role stag sguide olay tlay ident top bot axis)
  (list (list -3 (list "H566REG"
                       (cons 1000 "V2")
                       (cons 1000 role)
                       (cons 1000 stag)
                       (cons 1000 sguide)
                       (cons 1000 olay)
                       (cons 1000 tlay)
                       (cons 1000 ident)
                       (cons 1010 top)
                       (cons 1010 bot)
                       (cons 1040 axis))))
)

;; cp-reg-app-of returns the H566REG xdata list of one entity, or nil. Native
;; The decoded reader wraps the app list one level deeper than the entmake data does.
(defun cp-reg-app-of (ed / xd apps hit a)
  (setq xd (assoc -3 ed))
  (if (and xd (listp (cdr xd)))
    (progn
      (setq apps (if (= (type (car (cdr xd))) 'STR)
                     (list (cdr xd))
                     (cdr xd)))
      (foreach a apps
        (if (and (listp a) (= (car a) "H566REG")) (setq hit a))
      )
    )
  )
  hit
)

;; cp-reg-pt-p is a finite XY point from XDATA.
(defun cp-reg-pt-p (p)
  (and (listp p) (numberp (car p)) (numberp (cadr p)))
)

;; cp-reg-xy drops Z from a stored endpoint.
(defun cp-reg-xy (p)
  (list (car p) (cadr p))
)

;; GetXData returns SafeArrays, sometimes wrapped in Variants; points are arrays.
(defun cp-reg-com-val (v)
  (cond
    ((= (type v) 'VARIANT) (cp-reg-com-val (vlax-variant-value v)))
    ((= (type v) 'SAFEARRAY) (vlax-safearray->list v))
    (T v)))

;; Read only owned-marker metadata, not source geometry. Nil means the caller
;; must stop the operation; a successful no-app read still returns type/layer.
;; COM is fast on large REGAPP tables. Legacy COM may replace unsupported string
;; characters with '?', so suspect payloads fall back to native entget.
;; ponytail: literal '?' also falls back; tighten detection only if common/slow.
;; Historical "com" names stay to avoid a cross-module symbol rename.
(defun cp-reg-com-data (en / fast ed app bad p)
  (setq fast
    (vl-catch-all-apply
      '(lambda (/ obj codes vals)
        (setq obj (vlax-ename->vla-object en))
        (vla-GetXData obj "H566REG" 'codes 'vals)
        (setq codes (cp-reg-com-val codes)
              vals (mapcar 'cp-reg-com-val (cp-reg-com-val vals)))
        (if (and (listp codes) (= (length codes) (length vals))
                 (vl-every 'numberp codes)
                 (or (null codes)
                     (and (equal (car codes) 1001) (equal (car vals) "H566REG")))
                 (not (vl-some '(lambda (v)
                                 (and (= (type v) 'STR) (vl-string-search "?" v))) vals)))
          (list T (if codes
                    (cons (car vals) (mapcar 'cons (cdr codes) (cdr vals)))))))
      nil))
  (if (and (not (vl-catch-all-error-p fast)) fast)
    fast
    (progn
      (setq ed (vl-catch-all-apply 'entget (list en '("H566REG"))))
      (if (and (not (vl-catch-all-error-p ed)) ed)
        (progn
          (setq app (cp-reg-app-of ed))
          (if app
            (foreach p (cdr app)
              (if (not (numberp (car p))) (setq bad T)))
            (setq app nil))
          (if (not bad) (list T app)))))))

(defun cp-reg-com-ed (en / ed xd etyp layer)
  (setq ed (vl-catch-all-apply 'entget (list en)))
  (if (vl-catch-all-error-p ed)
    nil
    (progn
      (setq xd (cp-reg-com-data en)
            etyp (cdr (assoc 0 ed))
            etyp (cond ((= etyp "TEXT") "TEXT")
                       ;; SOLID and TRACE share one marker shape; ssget excludes TRACE.
                       ((or (= etyp "SOLID") (= etyp "TRACE")) "SOLID")
                       ((= etyp "LINE") "LINE")
                       ((= etyp "CIRCLE") "CIRCLE"))
            layer (cdr (assoc 8 ed)))
      (if (and xd etyp (= (type layer) 'STR))
        (append (list (cons 0 etyp) (cons 8 layer))
                (if (cadr xd) (list (list -3 (cadr xd)))))))))