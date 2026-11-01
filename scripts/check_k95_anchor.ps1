$ErrorActionPreference = "Stop"
$cad = [Runtime.InteropServices.Marshal]::GetActiveObject("AutoCAD.Application")
$doc = $cad.ActiveDocument
if ($null -eq $doc) { throw "No active drawing; no native verification sent" }
if ([int]$doc.GetVariable("CMDACTIVE") -ne 0 -or -not $cad.GetAcadState().IsQuiescent) {
  throw "AutoCAD is not idle; hand native verification to orchestrator"
}

function Get-CadState($d) {
  if ($null -eq $d) { throw "Active drawing unavailable; native verification incomplete" }
  $view = ""
  foreach ($n in @($d.GetVariable("VIEWCTR"))) { $view = $view + [string]$n + "," }
  return @([string]$d.FullName, [string]$d.Name, [int]$d.ModelSpace.Count,
           [bool]$d.Saved, [string]$d.GetVariable("CLAYER"),
           [string]$d.GetVariable("OSMODE"), [string]$d.GetVariable("CMDECHO"),
           [string]$d.GetVariable("UNDOCTL"), [string]$d.GetVariable("VIEWSIZE"), $view)
}

$before = Get-CadState $doc
$dir = Join-Path ([IO.Path]::GetTempPath()) ("h566-k95-anchor-" + [Guid]::NewGuid().ToString("N"))
[IO.Directory]::CreateDirectory($dir) | Out-Null
$out = Join-Path $dir "result.txt"
$q = [char]34
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$loads = foreach ($rel in @("src/utils/entities.lsp", "src/functions/bocat-records.lsp",
                            "src/functions/registration-box.lsp", "src/functions/dap-topology.lsp",
                            "src/functions/dap-trace.lsp")) {
  $p = (Resolve-Path -LiteralPath (Join-Path $root $rel)).Path.Replace("\", "/")
  "(load " + $q + $p + $q + ")"
}
$locals = "/ A B C D E F G H I J P Q R U V L M N W X Y Z *CP-DAP-WHY* e1 e2 e3 e4 e5 comps comp ed leftp lr rr lr2 rr2 cr er fr usedok ncomp left-ok right-ok canonical-ok endpoint-ok flat-ok rev-ok used"
$body = @'
(setq A (list 0.0 1.0) B (list 1.0 0.0) C (list 2.0 0.0) D (list 2.0 2.0)
      E (list 4.0 2.0) F (list 4.0 0.0)
      U (list -1.0 2.0) V (list -1.0 3.0)
      G (list 10.0 0.0) H (list 10.0 2.0) I (list 12.0 2.0) J (list 12.0 0.0)
      P (list 30.0 0.0) Q (list 31.0 0.0) R (list 32.0 0.0)
      L (list 40.0 0.0) M (list 40.0 4.0) N (list 46.0 4.0)
      W (list 20.0 0.0) X (list 20.0 2.0) Y (list 22.0 2.0) Z (list 22.0 0.0)
      *CP-DAP-WHY* nil e1 nil e2 nil e3 nil e4 nil e5 nil
      lr nil rr nil lr2 nil rr2 nil cr nil er nil fr nil
      comps nil comp nil ed nil leftp nil usedok T ncomp 0
      left-ok nil right-ok nil canonical-ok nil endpoint-ok nil
      flat-ok nil rev-ok nil)
(setq e1 (cp-dap-trace-add-edge A B nil "L1" 'left-tail e1))
(setq e1 (cp-dap-trace-add-edge B C nil "L1" 'left-tail e1))
(setq e1 (cp-dap-trace-add-edge C D nil "L1" 'left-ring e1))
(setq e1 (cp-dap-trace-add-edge D E nil "L2" 'left-other e1))
(setq e1 (cp-dap-trace-add-edge E F nil "L2" 'left-other e1))
(setq e1 (cp-dap-trace-add-edge F C nil "L2" 'left-other e1))
(setq e1 (cp-dap-trace-add-edge A U nil "L2" 'left-other e1))
(setq e1 (cp-dap-trace-add-edge U V nil "L2" 'left-other e1))
(setq e1 (cp-dap-trace-add-edge G H nil "L1" 'right-ring e1))
(setq e1 (cp-dap-trace-add-edge H I nil "L2" 'right-other e1))
(setq e1 (cp-dap-trace-add-edge I J nil "L2" 'right-other e1))
(setq e1 (cp-dap-trace-add-edge J G nil "L2" 'right-other e1))
(setq e1 (cp-dap-trace-node e1) comps (cp-dap-trace-anchor-components e1 "L1")
      ncomp (length comps))
(foreach comp comps
  (setq leftp nil)
  (foreach ed comp
    (if (or (equal (car ed) A) (equal (cadr ed) A)) (setq leftp T)))
  (if leftp
    (setq lr (cp-dap-trace-pick comp "L1" e1))
    (setq rr (cp-dap-trace-pick comp "L1" e1))))
(setq e2 (cp-dap-trace-add-edge W X nil "L1" 'canonical e2))
(setq e2 (cp-dap-trace-add-edge X Y nil "L1" 'canonical e2))
(setq e2 (cp-dap-trace-add-edge Y Z nil "L1" 'canonical e2))
(setq e2 (cp-dap-trace-add-edge Z W nil "L1" 'canonical e2))
(setq e2 (cp-dap-trace-node e2))
(setq cr (cp-dap-trace-pick (car (cp-dap-trace-anchor-components e2 "L1")) "L1" e2))
(setq e3 (cp-dap-trace-add-edge L M nil "L1" 'open-main e3))
(setq e3 (cp-dap-trace-add-edge M N nil "L1" 'open-main e3))
(setq e3 (cp-dap-trace-node e3))
(setq er (cp-dap-trace-pick (car (cp-dap-trace-anchor-components e3 "L1")) "L1" e3))
(setq e4 (cp-dap-trace-add-edge P Q nil "L1" 'flat e4))
(setq e4 (cp-dap-trace-add-edge Q R nil "L1" 'flat e4))
(setq e4 (cp-dap-trace-node e4))
(setq fr (cp-dap-trace-pick (car (cp-dap-trace-anchor-components e4 "L1")) "L1" e4))
(setq e5 (cp-dap-trace-add-edge G J nil "L2" 'right-other e5))
(setq e5 (cp-dap-trace-add-edge J I nil "L2" 'right-other e5))
(setq e5 (cp-dap-trace-add-edge I H nil "L2" 'right-other e5))
(setq e5 (cp-dap-trace-add-edge H G nil "L1" 'right-ring e5))
(setq e5 (cp-dap-trace-add-edge C F nil "L2" 'left-other e5))
(setq e5 (cp-dap-trace-add-edge F E nil "L2" 'left-other e5))
(setq e5 (cp-dap-trace-add-edge E D nil "L2" 'left-other e5))
(setq e5 (cp-dap-trace-add-edge V U nil "L2" 'left-other e5))
(setq e5 (cp-dap-trace-add-edge U A nil "L2" 'left-other e5))
(setq e5 (cp-dap-trace-add-edge D C nil "L1" 'left-ring e5))
(setq e5 (cp-dap-trace-add-edge C B nil "L1" 'left-tail e5))
(setq e5 (cp-dap-trace-add-edge B A nil "L1" 'left-tail e5))
(setq e5 (cp-dap-trace-node e5) comps (cp-dap-trace-anchor-components e5 "L1"))
(foreach comp comps
  (setq leftp nil)
  (foreach ed comp
    (if (or (equal (car ed) A) (equal (cadr ed) A)) (setq leftp T)))
  (if leftp
    (setq lr2 (cp-dap-trace-pick comp "L1" e5))
    (setq rr2 (cp-dap-trace-pick comp "L1" e5))))
(setq left-ok (and lr (eq (car lr) 'left-ring)
                   (equal (car (cadr lr)) (list C D E F))
                   (< (cp-dap-trace-area (car (cadr lr))) 0.0)
                   (equal (nth 4 (cadr lr)) "source-closed")
                   (null (nth 3 (cadr lr)))
                   (= 4 (length (nth 1 (cadr lr))))))
(if lr
  (foreach used (nth 1 (cadr lr))
    (if (not (member used e1)) (setq usedok nil))))
(setq right-ok (and rr (eq (car rr) 'right-ring)
                     (equal (car (cadr rr)) (list G H I J))
                     (< (cp-dap-trace-area (car (cadr rr))) 0.0)
                     (equal (nth 4 (cadr rr)) "source-closed")
                     (null (nth 3 (cadr rr)))
                     (= 4 (length (nth 1 (cadr rr))))))
(setq canonical-ok (and cr (eq (car cr) 'canonical)
                        (cp-dap-trace-same-ring (car (cadr cr)) (list W X Y Z))
                        (< (cp-dap-trace-area (car (cadr cr))) 0.0)
                        (equal (nth 4 (cadr cr)) "source-closed")))
(setq endpoint-ok (and er (eq (car er) 'open-main)
                       (equal (car (cadr er)) (list L M N))
                       (equal (nth 4 (cadr er)) "endpoint-final-to-first")
                       (car (nth 3 (cadr er)))
                       (= 2 (length (nth 1 (cadr er))))
                       (< (cp-dap-trace-area (car (cadr er))) 0.0)))
(if er
  (foreach used (nth 1 (cadr er))
    (if (not (member used e3)) (setq endpoint-ok nil))))
(setq flat-ok (and e4 (null fr)))
(setq rev-ok (and lr2 rr2 lr rr
                  (eq (car lr2) 'left-ring) (eq (car rr2) 'right-ring)
                  (cp-dap-trace-same-ring (car (cadr lr2)) (car (cadr lr)))
                  (cp-dap-trace-same-ring (car (cadr rr2)) (car (cadr rr)))))
(cond
  ((or (/= ncomp 2) (null rr) (null cr) (null er))
    (strcat "FAIL:control " (vl-prin1-to-string (list ncomp rr cr er *CP-DAP-WHY*))))
  ((not right-ok) "FAIL:right-wrong")
  ((not canonical-ok) "FAIL:canonical-wrong")
  ((not endpoint-ok) "FAIL:endpoint-wrong")
  ((null lr) "FAIL:left-ring-missing")
  ((nth 3 (cadr lr)) "FAIL:left-generated")
  ((or (not left-ok) (not usedok)) "FAIL:left-wrong")
  ((not flat-ok) "FAIL:flat-ring")
  ((not rev-ok) "FAIL:reversed")
  (T "PASS"))
'@
$inner = "(function (lambda (" + $locals + ") " + ($loads -join " ") + " " + $body + "))"
$lisp = "((lambda (/ r f) (setq r (vl-catch-all-apply " + $inner + " nil)) (setq f (open " +
        $q + $out.Replace("\", "/") + $q + " " + $q + "w" + $q + ")) (if f (progn (write-line (if (vl-catch-all-error-p r) (strcat " +
        $q + "ERROR: " + $q + " (vl-catch-all-error-message r)) r) f) (close f))))) (princ)"

try {
  $doc.SendCommand($lisp + [char]10)
  $until = [DateTime]::UtcNow.AddSeconds(30)
  while ((-not (Test-Path -LiteralPath $out) -or (Get-Item -LiteralPath $out).Length -eq 0) -and [DateTime]::UtcNow -lt $until) {
    Start-Sleep -Milliseconds 100
  }
  if (-not (Test-Path -LiteralPath $out) -or (Get-Item -LiteralPath $out).Length -eq 0) {
    throw "Native result missing; do not cancel AutoCAD or substitute another runtime"
  }
  $result = [IO.File]::ReadAllText($out).Trim()
} finally {
  $active = $cad.ActiveDocument
  $after = Get-CadState $active
  if ([int]$active.GetVariable("CMDACTIVE") -ne 0) {
    throw "AutoCAD is still busy; native verification incomplete"
  }
  for ($i = 0; $i -lt $before.Count; $i++) {
    if ($before[$i] -cne $after[$i]) {
      throw "Drawing state changed; stop and report without saving or restoring by commands"
    }
  }
}

$expected = if ($env:H566_EXPECT_DEMO) { $env:H566_EXPECT_DEMO } else { "PASS" }
if ($result -cne $expected) {
  throw ("Unexpected native K95 anchor result: " + $result + "; expected " + $expected)
}
Write-Output ("NATIVE-K95-ANCHOR=" + $result + "; CAD-STATE=UNCHANGED; evidence=" + $out)
