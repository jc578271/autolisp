(vl-load-com)

;; Read only requested fields. These pairs are algorithm inputs, never a full
;; entity definition to pass to entmod. All entity edits use native setters.
;; Callers hold main entities. On conversion failure only, distinguish a
;; deleted remembered sample from a live object that must not be skipped.
(defun h566-object (en / obj ss)
  (if en
    (progn
      (setq obj (vl-catch-all-apply 'vlax-ename->vla-object (list en)))
      (if (vl-catch-all-error-p obj)
        (progn
          (setq ss (ssget "X"))
          (if (and ss (ssmemb en ss))
            (h566-stop "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c \U+0111\U+1ED1i t\U+01B0\U+1EE3ng c\U+00F2n t\U+1ED3n t\U+1EA1i; kh\U+00F4ng b\U+1ECF qua ngu\U+1ED3n.")))
        (if (and obj (not (vlax-erased-p obj))) obj)))))

(defun h566-live-p (en)
  (if (h566-object en) T))

(defun h566-stop (msg)
  (princ (strcat "\nH566 d\U+1EEBng an to\U+00E0n: " msg))
  (exit))

(defun h566-kind (obj / name hit)
  (setq name (vla-get-ObjectName obj))
  (setq hit (assoc name
    (list (cons "AcDbLine" "LINE") (cons "AcDbPolyline" "LWPOLYLINE")
          (cons "AcDb2dPolyline" "POLYLINE") (cons "AcDb3dPolyline" "POLYLINE")
          (cons "AcDbPolygonMesh" "POLYLINE") (cons "AcDbPolyFaceMesh" "POLYLINE")
          (cons "AcDbText" "TEXT") (cons "AcDbMText" "MTEXT")
          (cons "AcDbBlockReference" "INSERT") (cons "AcDbMInsertBlock" "INSERT")
          (cons "AcDbArc" "ARC") (cons "AcDbCircle" "CIRCLE")
          (cons "AcDbSpline" "SPLINE") (cons "AcDbEllipse" "ELLIPSE")
          (cons "AcDbSolid" "SOLID") (cons "AcDbTrace" "TRACE")
          (cons "AcDbHatch" "HATCH"))))
  (if hit (cdr hit) name))

(defun h566-rgb (obj / col rgb)
  (setq col (vla-get-TrueColor obj))
  (if (= (vla-get-ColorMethod col) 194)
    (setq rgb (+ (* 65536 (vla-get-Red col)) (* 256 (vla-get-Green col))
                 (vla-get-Blue col))))
  (vlax-release-object col)
  rgb)

;; ConstantWidth legitimately fails for nonuniform widths. GetWidth confirms
;; that case; an unrelated failure on a uniform-width curve must still stop.
(defun h566-width (obj / value coords i sw ew first varied)
  (setq value (vl-catch-all-apply 'vla-get-ConstantWidth (list obj)))
  (if (vl-catch-all-error-p value)
    (progn
      (setq coords (cp-reg-com-val (vla-get-Coordinates obj)) i 0)
      (while coords
        (vla-GetWidth obj i 'sw 'ew)
        (if (null first) (setq first sw))
        (if (or (/= sw first) (/= ew first)) (setq varied T))
        (setq coords (cddr coords) i (1+ i)))
      (if (not varied) (h566-stop "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c b\U+1EC1 r\U+1ED9ng polyline.")))
    value))

;; Long MTEXT stores 250-character chunks in repeated DXF 3 groups, then the
;; final DXF 1 remainder. Concatenate in entity order so no chunk is dropped;
;; native strings also avoid the COM conversion to '?' on pre-2021 hosts.
(defun h566-text (ed / txt p)
  (if (= (cdr (assoc 0 ed)) "MTEXT")
    (progn
      (setq txt "")
      (foreach p ed
        (if (= (car p) 3) (setq txt (strcat txt (cdr p)))))
      (strcat txt (if (assoc 1 ed) (cdr (assoc 1 ed)) "")))
    (if (assoc 1 ed) (cdr (assoc 1 ed)) "")))

;; DXF 6 is omitted for BYLAYER, which COM reported as "ByLayer". A named
;; linetype reaches entmake exactly as stored, without COM character loss.
(defun h566-ltype (ed / lt)
  (if (setq lt (cdr (assoc 6 ed))) lt "ByLayer"))

(defun h566-read (en codes / obj out code val xd ed)
  ;; The liveness check already obtained this object; do not marshal it twice.
  (if (setq obj (h566-object en))
    (progn
          ;; Native data: one read per call for text, linetype, layer and
          ;; H566REG. Numeric/COM fields below stay unchanged.
          (setq ed (entget en))
          (foreach code codes
            (setq val
              (cond
                ((= code 0) (h566-kind obj))
                ((= code 1) (h566-text ed))
                ((= code 5) (vla-get-Handle obj))
                ((= code 6) (h566-ltype ed))
                ;; Native names preserve \U+ escapes on pre-2021 hosts;
                ;; COM converts unsupported layer characters to '?'.
                ((= code 8) (cdr (assoc 8 ed)))
                ((= code 10) (cp-reg-com-val (vla-get-StartPoint obj)))
                ((= code 11) (cp-reg-com-val (vla-get-EndPoint obj)))
                ((= code 38)
                  (if (= (h566-kind obj) "LWPOLYLINE") (vla-get-Elevation obj)))
                ((= code 40) (vla-get-Height obj))
                ((= code 43)
                  (if (= (h566-kind obj) "LWPOLYLINE") (h566-width obj)))
                ((= code 48) (vla-get-LinetypeScale obj))
                ((= code 60) (if (= (vla-get-Visible obj) :vlax-false) 1 0))
                ((= code 62) (vla-get-Color obj))
                ((= code 210)
                  (if (member (vla-get-ObjectName obj) '("AcDbPolyline" "AcDb2dPolyline"))
                    (cp-reg-com-val (vla-get-Normal obj))))
                ((= code 370) (vla-get-Lineweight obj))
                ((= code 420) (h566-rgb obj))
                ((= code -3)
                  (setq xd (cp-reg-com-data en))
                  (if (null xd) (h566-stop "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c H566REG c\U+1EE7a ngu\U+1ED3n."))
                  (if (cadr xd) (list (cadr xd))))
                (T (h566-stop "m\U+00E3 tr\U+01B0\U+1EDDng \U+0111\U+1ECDc kh\U+00F4ng \U+0111\U+01B0\U+1EE3c h\U+1ED7 tr\U+1EE3."))))
            (if val (setq out (cons (cons code val) out))))
          (reverse out))))

;; LW vertices are XY OCS; heavy 2D vertices are XYZ-shaped OCS (Z ignored).
;; Fitted polylines expose control points, so never treat them as straight edges.
(defun h566-polyverts (en / obj name coords stride i p bul out)
  (setq obj (vlax-ename->vla-object en) name (vla-get-ObjectName obj))
  (if (and (member name '("AcDbPolyline" "AcDb2dPolyline" "AcDb3dPolyline"))
           (or (= name "AcDbPolyline") (= (vla-get-Type obj) 0)))
    (progn
      (setq coords (cp-reg-com-val (vla-get-Coordinates obj))
            stride (if (= name "AcDbPolyline") 2 3) i 0)
      (if (/= (* (/ (length coords) stride) stride) (length coords))
        (h566-stop "m\U+1EA3ng t\U+1ECDa \U+0111\U+1ED9 polyline kh\U+00F4ng \U+0111\U+1EA7y \U+0111\U+1EE7."))
      (while coords
        (setq p (if (= stride 2) (list (car coords) (cadr coords))
                  (list (car coords) (cadr coords)
                        (if (= name "AcDb3dPolyline") (caddr coords) 0.0)))
              bul (if (= name "AcDb3dPolyline") 0.0 (vla-GetBulge obj i))
              out (cons (list p bul) out)
              coords (if (= stride 2) (cddr coords) (cdddr coords)) i (1+ i)))
      (reverse out))))

;; Main entities only: a native pickset excludes VERTEX/SEQEND/ATTRIB. The
;; exact entnext tail bounds membership, including outputs in another layout.
;; ponytail: one native main-entity set per tail query; no per-entity COM scan.
(defun h566-tail (from / en names main out)
  (if (h566-live-p from)
    (progn
      (setq en (entnext from))
      (while en (setq names (cons en names) en (entnext en)))
      (if names
        (progn
          (setq main (ssget "X"))
          (if (null main) (h566-stop "kh\U+00F4ng \U+0111\U+1ECDc \U+0111\U+01B0\U+1EE3c t\U+1EADp entity ch\U+00EDnh sau bo."))
          (foreach en names
            (if (and main (ssmemb en main)) (setq out (cons en out))))))))
  out)

;; cp-mat-aci is the visible color of one material result layer.
(defun cp-mat-aci (layer)
  (cond
    ( (member layer '("566_CPDG_LDXKC" "566_CPDG_TC")) 4 )
    ( (member layer '("566_K98_LDXKC" "566_K98_TC")) 6 )
    ( (member layer '("566_LOPDAP")) 3 )
    ( T 7 )))

(defun tb-v- (a b)
  (list (- (car a) (car b)) (- (cadr a) (cadr b)))
)

(defun tb-dot (a b)
  (+ (* (car a) (car b)) (* (cadr a) (cadr b)))
)

(defun tb-cross (a b)
  (- (* (car a) (cadr b)) (* (cadr a) (car b)))
)

(defun tb-len (a)
  (sqrt (max 0.0 (tb-dot a a)))
)

;; Source visibility is not editability: a visible LOCKED layer is readable.
;; Never change layer state, and never apply this gate to H566REG metadata.
(defun cp-lay-visible-p (lay / rec flags color)
  (setq rec (if lay (tblsearch "LAYER" lay))
        flags (cdr (assoc 70 rec)) color (cdr (assoc 62 rec)))
  (and rec (numberp flags) (= 0 (logand 1 flags))
       (or (null color) (and (numberp color) (>= color 0))))
)

;; An H566 output layer is a role rule, not a visibility fact: an entity on it is
;; refused as a sample because it is a marker, never because the source is hidden.
(defun cp-output-layer-p (lay)
  (and (= (type lay) 'STR) (= (strcase lay) "H566_VONGTRON"))
)

(defun cp-source-visible-p (en / ed)
  (and en (setq ed (h566-read en '(8 60)))
       (= 0 (cdr (assoc 60 ed)))
       (not (cp-output-layer-p (cdr (assoc 8 ed))))
       (cp-lay-visible-p (cdr (assoc 8 ed)))))

;; h566-retag is the one output setter. A material result keeps its own ACI
;; even when the new entity inherited a TrueColor; H566_BO stays white.
;; Setting the ACI clears any inherited TrueColor, so the visible color cannot
;; keep a stale RGB value even on an already-existing layer.
(defun h566-retag (en layer / obj)
  (setq obj (vlax-ename->vla-object en))
  (vla-put-Layer obj layer)
  (vla-put-Color obj (cp-mat-aci layer)))

