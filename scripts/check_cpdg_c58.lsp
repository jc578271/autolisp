;; Read-only regression on the supplied Km35+559.98 drawing; no entity edits.
(defun h566-check-cpdg-c58 (/ *GUI-FROM* recs lays rows jobs areas roles tc h en job)
  (setq *GUI-FROM* nil)
  (foreach h '("2790406" "2790405" "2790404" "2790403" "2790402"
               "2790401" "2790400" "27903FF" "27903FE" "27903FD"
               "27903FC" "27903FB" "27903FA")
    (if (setq en (handent h)) (setq recs (cons (bc-ent-box en) recs))))
  (if (/= (length recs) 13)
    "PENDING: open the supplied C58 drawing with its 13 source entities"
    (progn
      (setq lays (list (cdr (assoc 8 (entget (handent "2790402"))))
                       (cdr (assoc 8 (entget (handent "27903FE")))))
            rows (cp-reg-dongs (list (list 439805.0 2443050.0)
                                    (list 439887.0 2443100.0)) T)
            jobs (cp-cpdg-trace-jobs recs lays (mapcar 'car rows) 70.0 rows))
      (foreach job jobs
        (setq roles (cons (car job) roles))
        (if (= (car job) "566_CPDG_TC") (setq tc job))
        (if (cp-cpdg-trace-source-p (cadr job) (nth 4 job))
          (setq areas (cons (abs (cp-dap-trace-area (cadr job))) areas))))
      (if (and (= (length rows) 1)
               (equal (cp-reg-stag (cadr (car rows))) "EFC8B")
               (= (length jobs) 3)
               (= (length (vl-remove-if-not '(lambda (r) (= r "566_CPDG_LDXKC")) roles)) 2)
               (= (length (vl-remove-if-not '(lambda (r) (= r "566_CPDG_TC")) roles)) 1)
               tc (equal (abs (cp-dap-trace-area (cadr tc))) 2.1 1e-6)
               (equal (cdr (assoc 5 (entget (car (nth 2 tc))))) "27903FE")
               (= (length (vl-remove-if-not '(lambda (a) (equal a 1.68 1e-6)) areas)) 2)
               (= (length (vl-remove-if-not '(lambda (a) (equal a 2.1 1e-6)) areas)) 1)
               (equal (apply '+ areas) 5.46 1e-6)
               (null *CP-DAP-WHY*) (null *CP-K98-WHY*))
        "PASS C58: LDXKC 1.68 + TC 2.10 + LDXKC 1.68; correct source ownership and real edges"
        (strcat "FAIL C58: " (vl-prin1-to-string (list (length jobs) areas roles *CP-DAP-WHY* *CP-K98-WHY*)))))))
