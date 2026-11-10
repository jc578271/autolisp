;; Run with LOAD in real AutoCAD after APPLOAD of src/hoang_566.lsp.
;; Read-only XData parity/timing check; does not replace H566 dialog verification.
(defun h566-check-registration-xdata (/ ss i en reference native-ms new-ms started differences row result)
  (if (or (not (and (boundp '*H566-LOAD-OK*) *H566-LOAD-OK*))
          (/= 0 (getvar "CMDACTIVE")) (/= 0 (logand 8 (getvar "UNDOCTL"))))
    (princ "\nRefused: load H566 first; require idle AutoCAD without an open Undo group.")
    (progn
      (setq ss (ssget "_X" '((-3 ("H566REG")))))
      (setq i 0 started (getvar "MILLISECS"))
      (if ss
        (repeat (sslength ss)
          (setq en (ssname ss i) i (1+ i))
          (setq reference (cons (list en (list T (cp-reg-app-of (entget en '("H566REG"))))) reference))))
      (setq native-ms (- (getvar "MILLISECS") started) started (getvar "MILLISECS") differences 0)
      (foreach row reference
        (setq result (cp-reg-com-data (car row)))
        (if (not (equal result (cadr row))) (setq differences (1+ differences))))
      (setq new-ms (- (getvar "MILLISECS") started))
      (princ "\nH566 real-AutoCAD XData check: ")
      (prin1 (list 'drawing (strcat (getvar "DWGPREFIX") (getvar "DWGNAME"))
                   'markers (length reference) 'native-ms native-ms 'new-ms new-ms
                   'differences differences 'clayer (getvar "CLAYER") 'undoctl (getvar "UNDOCTL"))))))
(h566-check-registration-xdata)
(princ)
