param([string]$Console = 'C:/Program Files/Autodesk/AutoCAD 2025/accoreconsole.exe')
$ErrorActionPreference = 'Stop'
# Run production LISP against captured H3 geometry in a separate Core Console.
# Entity reads/owners are supplied by the snapshot; no live AutoCAD automation,
# SendCommand, drawing entities, trust changes, or DWG saves are used.
if (-not (Test-Path -LiteralPath $Console)) { throw 'AutoCAD Core Console not found; native check not run' }
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path.Replace('\','/')
$fixture = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot 'fixtures/k98_h3.json') | ConvertFrom-Json
$dir = Join-Path ([IO.Path]::GetTempPath()) ('h566-lifts-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($dir) | Out-Null
$result = (Join-Path $dir 'result.txt').Replace('\','/')
function Num($v) { return ([double]$v).ToString('R',[Globalization.CultureInfo]::InvariantCulture) }
function Pt($p) { return '(list ' + ((@($p) | ForEach-Object { Num $_ }) -join ' ') + ')' }
$rows = @(); $spaces = @()
foreach ($r in $fixture.Items) {
  $rec = '(list "' + $r.Handle + '" ' + (Num $r.Min[0]) + ' ' + (Num $r.Min[1]) + ' ' + (Num $r.Max[0]) + ' ' + (Num $r.Max[1]) + ')'
  $segs = @()
  for ($i=0; $i -lt $r.Points.Count-1; $i++) {
    $segs += '(list ' + (Pt $r.Points[$i]) + ' ' + (Pt $r.Points[$i+1]) + ' "' + $r.Layer + '")'
  }
  $rows += '(list ' + $rec + ' (list ' + ($segs -join ' ') + '))'
  $spaces += '(cons "' + $r.Handle + '" "' + [string]$r.Owner + '")'
}
$body = @'
(defun h3-check (/ sources spaces eligible roles row got fail flat profile it segs loose reversed)
  (setq sources (list ROWS) spaces (list SPACES) eligible nil fail nil *CP-K98-WHY* nil)
  ;; Only entity-adapter dependencies are replaced in this isolated process.
  ;; The lift filter and shared role/distance rules are the actual loaded code.
  (defun cp-reg-same-space (a b / aa bb)
    (and (setq aa (assoc a spaces)) (setq bb (assoc b spaces)) (equal (cdr aa) (cdr bb))))
  (defun cp-k98-ok (it) it)
  (foreach row sources
    (if (or (kb-side-bearing (cadr row)) (not (kb-lift-p (car row) (cadr row) sources)))
      (setq eligible (append eligible (list (car row))))))
  (if (/= (length eligible) 3) (setq fail (cons (list "eligible" (mapcar 'car eligible)) fail)))
  (setq roles (cp-k98-class eligible AXIS) got nil)
  (foreach row roles
    (if (equal (car row) "566_CPDG_LDXKC") (setq got (cons (cadr row) got))))
  (if (or (/= (length got) 2)
          (not (member "274885B" got)) (not (member "274885F" got)))
    (setq fail (cons (list "H3-outer-pair" got *CP-K98-WHY*) fail)))
  (foreach row sources
    (cond ((equal (caar row) "274885E") (setq flat row))
          ((equal (caar row) "274885F") (setq profile row))))
  (if (not (kb-lift-p (car flat) (cadr flat) (list profile)))
    (setq fail (cons "duplicate-floor" fail)))
  (setq reversed (mapcar '(lambda (s) (list (cadr s) (car s) (caddr s))) (reverse (cadr flat))))
  (if (not (kb-lift-p (car flat) reversed (list profile)))
    (setq fail (cons "reversed-floor" fail)))
  ;; Same X span/gap and layer is not permission to discard another stroke.
  (setq loose (cons "LOOSE" (cdar flat)) spaces (cons (cons "LOOSE" "1") spaces)
        segs (mapcar '(lambda (s) (list
          (list (caar s) (+ (cadar s) 0.1) (caddar s))
          (list (caadr s) (+ (cadadr s) 0.1) (caddr (cadr s))) (caddr s))) (cadr flat)))
  (if (kb-lift-p loose segs (list profile)) (setq fail (cons "independent-flat" fail)))
  (setq segs (mapcar '(lambda (s) (list
          (list (+ (caar s) 1e-7) (cadar s) (caddar s))
          (list (+ (caadr s) 1e-7) (cadadr s) (caddr (cadr s))) (caddr s))) (cadr flat)))
  (if (kb-lift-p (car flat) segs (list profile)) (setq fail (cons "near-is-not-exact" fail)))
  (setq segs (mapcar '(lambda (s) (list
          (list (caar s) (cadar s) 1.0)
          (list (caadr s) (cadadr s) 1.0) (caddr s))) (cadr flat)))
  (if (kb-lift-p (car flat) segs (list profile)) (setq fail (cons "other-plane" fail)))
  (setq spaces (cons (cons "OTHER" 2) spaces) it (cons "OTHER" (cdar flat)))
  (if (kb-lift-p it (cadr flat) (list profile)) (setq fail (cons "other-owner" fail)))
  (setq segs (mapcar '(lambda (s) (list (car s) (cadr s) "OTHER-LAYER")) (cadr flat)))
  (if (kb-lift-p (car flat) segs (list profile)) (setq fail (cons "other-layer" fail)))
  (if fail (strcat "FAIL:" (vl-prin1-to-string (reverse fail))) "PASS"))
((lambda (/ r f)
   (setq r (vl-catch-all-apply 'h3-check nil) f (open "RESULT" "w"))
   (if f (progn (write-line (if (vl-catch-all-error-p r)
     (strcat "ERROR:" (vl-catch-all-error-message r)) r) f) (close f)))))
(princ)
'@
$body = $body.Replace('ROWS',($rows -join ' ')).Replace('SPACES',($spaces -join ' ')).Replace('AXIS',(Num $fixture.Axis)).Replace('RESULT',$result)
$loads = @('src/functions/k98-side.lsp','src/functions/dap-trace.lsp','src/functions/station-roles.lsp') | ForEach-Object { '(load "' + $root + '/' + $_ + '")' }
$lisp = Join-Path $dir 'check.lsp'
$scr = Join-Path $dir 'check.scr'
[IO.File]::WriteAllText($lisp, (($loads -join "`r`n") + "`r`n" + $body), [Text.UTF8Encoding]::new($true))
[IO.File]::WriteAllText($scr, ('(load "' + $lisp.Replace('\','/') + '")' + "`r`n_.QUIT`r`n"), [Text.UTF8Encoding]::new($false))
# A fresh, isolated console never opens the user's DWG; /i is intentionally absent.
$p = Start-Process -FilePath $Console -ArgumentList @('/s',('"'+$scr+'"'),'/isolate','H566LiftCheck',('"'+$dir+'"'),'/l','en-US') -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $dir 'stdout.txt') -RedirectStandardError (Join-Path $dir 'stderr.txt')
if (-not $p.WaitForExit(60000)) { $p.Kill(); throw ('Isolated console timeout; live AutoCAD untouched; evidence=' + $dir) }
if (-not (Test-Path -LiteralPath $result)) { throw ('Native result missing; inspect console output at ' + $dir) }
$r = [IO.File]::ReadAllText($result).Trim()
if ($r -cne 'PASS') { throw ('NATIVE-H3-LIFTS=' + $r + '; evidence=' + $dir) }
Write-Output ('NATIVE-H3-LIFTS=PASS; captured=13; eligible=3; outer=274885B,274885F; isolated-console; evidence=' + $dir)
