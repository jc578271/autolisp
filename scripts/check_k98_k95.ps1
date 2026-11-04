$ErrorActionPreference = "Stop"

# Read-only native check for the K98 bottom clipping helper. Only pure
# computation runs against the open drawing; no entity, layer, command, view,
# document or undo state is changed. A missing result, a changed drawing state
# or a non-idle host is reported, never repaired by drawing commands.

function Get-CadRoot {
  $until = [DateTime]::UtcNow.AddSeconds(30)
  while ($true) {
    try { return [Runtime.InteropServices.Marshal]::GetActiveObject("AutoCAD.Application") }
    catch {
      if ([DateTime]::UtcNow -ge $until) { throw }
      Start-Sleep -Milliseconds 250
    }
  }
}

function Get-ActiveDoc($c) {
  $until = [DateTime]::UtcNow.AddSeconds(30)
  while ($true) {
    $d = $null
    try { $d = $c.ActiveDocument } catch { $d = $null }
    if ($null -ne $d) { return $d }
    if ([DateTime]::UtcNow -ge $until) { return $null }
    Start-Sleep -Milliseconds 250
  }
}

function Get-CadState($d) {
  if ($null -eq $d) { throw "Active drawing unavailable; native verification incomplete" }
  $until = [DateTime]::UtcNow.AddSeconds(30)
  while ($true) {
    try {
      $view = ""
      foreach ($n in @($d.GetVariable("VIEWCTR"))) { $view = $view + [string]$n + "," }
      return @([string]$d.FullName, [string]$d.Name, [int]$d.ModelSpace.Count,
               [bool]$d.Saved, [string]$d.GetVariable("CLAYER"),
               [string]$d.GetVariable("OSMODE"), [string]$d.GetVariable("CMDECHO"),
               [string]$d.GetVariable("UNDOCTL"), [string]$d.GetVariable("VIEWSIZE"), $view,
               [string]$d.GetVariable("LISPSYS"))
    }
    catch {
      if ([DateTime]::UtcNow -ge $until) { throw }
      Start-Sleep -Milliseconds 250
    }
  }
}

$cad = Get-CadRoot
$doc = Get-ActiveDoc $cad
if ($null -eq $doc) { throw "No active drawing; no native verification sent" }
if ([int]$doc.GetVariable("CMDACTIVE") -ne 0 -or -not $cad.GetAcadState().IsQuiescent) {
  throw "AutoCAD is not idle; hand native verification to orchestrator"
}

$before = Get-CadState $doc
$dir = Join-Path ([IO.Path]::GetTempPath()) ("h566-k98-k95-" + [Guid]::NewGuid().ToString("N"))
[IO.Directory]::CreateDirectory($dir) | Out-Null
$out = Join-Path $dir "result.txt"
$q = [char]34
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
# Bottom candidates must use the K95-bounded ray and existing clipper, never
# the deleted native first-target copy reader or obsolete pick-pair payload.
$action = [IO.File]::ReadAllText((Join-Path $root "src/actions/bienk98.lsp"))
$action = [regex]::Replace($action, '\s+', ' ')
if (-not $action.Contains('(kb-bottom-k95-ray ') -or
    -not $action.Contains('(kb-bottom-k95-parts ') -or
    $action.Contains('(kb-bottom-copy ') -or
    $action.Contains('(list (list (cadr sb) (car sb)))')) {
  throw "Bottom source must use ray clipping without native pick/copy contracts"
}
if ($action.Contains('(or k95why ') -or
    -not $action.Contains('nbot side sp src *CP-DAP-WHY*')) {
  throw "Bottom refusal reason must be a string and working variables must be local"
}
$loads = foreach ($rel in @("src/utils/entities.lsp", "src/functions/geometry-core.lsp",
                            "src/functions/trim-select.lsp", "src/functions/trim-weld.lsp",
                            "src/functions/dap-trace.lsp", "src/functions/k98-side.lsp",
                            "src/actions/bienk98.lsp")) {
  $p = (Resolve-Path -LiteralPath (Join-Path $root $rel)).Path.Replace("\", "/")
  "(load " + $q + $p + $q + ")"
}
$locals = "/ A B A2 B2 A3 RAY R11 R12 CEN TX SIDE Z SP R R2 R3 R4 R5 R6 R7 R8 R9 R10 ED DATA fails GOT WANT *CP-K98-WHY* *CP-DAP-WHY*"
$body = @'
(setq A (list 2.0 0.0 0.0) B (list 12.0 0.0 0.0)
      A2 (list -2.0 0.0 0.0) B2 (list -12.0 0.0 0.0) A3 (list -12.0 0.0 0.0)
      CEN (list 0.0 0.0) TX 0.0 SIDE 1.0 Z 0.0 SP (quote owner-a)
      R  (list CEN SP Z (list (list 5.0 -1.0 0.0) (list 9.0 -1.0 0.0)
                              (list 9.0 1.0 0.0) (list 5.0 1.0 0.0)))
      R2 (list CEN SP Z (list (list 3.0 -1.0 0.0) (list 5.0 -1.0 0.0)
                              (list 5.0 1.0 0.0) (list 3.0 1.0 0.0)))
      R3 (list CEN SP Z (list (list 7.0 -1.0 0.0) (list 9.0 -1.0 0.0)
                              (list 9.0 1.0 0.0) (list 7.0 1.0 0.0)))
      R4 (list CEN SP Z (list (list 5.0000005 -1.0 0.0) (list 9.0 -1.0 0.0)
                              (list 9.0 1.0 0.0) (list 5.0000005 1.0 0.0)))
      R5 (list CEN SP Z (list (list 3.0 -1.0 0.0) (list 5.0 -1.0 0.0)
                              (list 5.0 0.5 0.0) (list 7.0 0.5 0.0)
                              (list 7.0 -1.0 0.0) (list 9.0 -1.0 0.0)
                              (list 9.0 1.0 0.0) (list 3.0 1.0 0.0)))
      R6 (list CEN SP Z (list (list 5.0 0.0 0.0) (list 6.0 1.0 0.0)
                              (list 4.0 1.0 0.0)))
      R7 (list CEN SP Z (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0)
                              (list 9.0 1.0 0.0) (list 5.0 1.0 0.0)))
      R8 (list CEN SP Z (list (list -9.0 -1.0 0.0) (list -5.0 -1.0 0.0)
                              (list -5.0 1.0 0.0) (list -9.0 1.0 0.0)))
      R9 (list CEN SP Z (list (list -5.0 -1.0 0.0) (list 9.0 -1.0 0.0)
                              (list 9.0 1.0 0.0) (list -5.0 1.0 0.0)))
      R10 (list CEN SP Z (list (list -5.0 -1.0 0.0) (list 5.0 -1.0 0.0)
                               (list 5.0 1.0 0.0) (list -5.0 1.0 0.0)))
      R11 (list CEN SP Z (list (list 4.0 6.0 0.0) (list 6.0 4.0 0.0)
                               (list 10.0 8.0 0.0) (list 8.0 10.0 0.0)))
      R12 (list CEN SP Z (list (list 14.0 -1.0 0.0) (list 18.0 -1.0 0.0)
                               (list 18.0 1.0 0.0) (list 14.0 1.0 0.0)))
      fails nil GOT nil WANT nil)
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R)))
(setq WANT (list (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "tracer-right-fill" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z nil))
(if (not (null GOT)) (setq fails (cons "tracer-no-fill" fails)))
(setq GOT (kb-bottom-k95-parts A3 B CEN TX SIDE SP Z (list R8)))
(if (not (null GOT)) (setq fails (cons "opposite-side-only" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX -1.0 SP Z (list R)))
(if (not (null GOT)) (setq fails (cons "wrong-side-sign" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z
            (list (list (list 100.0 0.0) SP Z (cadddr R)))))
(if (not (null GOT)) (setq fails (cons "wrong-station" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z
            (list (list CEN (quote owner-b) Z (cadddr R)))))
(if (not (null GOT)) (setq fails (cons "wrong-space" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z
            (list (list CEN SP 1.0 (cadddr R)))))
(if (not (null GOT)) (setq fails (cons "wrong-elevation" fails)))
(setq GOT (kb-bottom-k95-parts A2 B2 CEN TX -1.0 SP Z (list R8)))
(setq WANT (list (list (list -5.0 0.0 0.0) (list -9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "mirrored-left" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R2 R3)))
(setq WANT (list (list (list 3.0 0.0 0.0) (list 5.0 0.0 0.0))
                 (list (list 7.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "disjoint-regions" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R2 R4)))
(setq WANT (list (list (list 3.0 0.0 0.0) (list 5.0 0.0 0.0))
                 (list (list 5.0000005 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "sub-tolerance-gap" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R5)))
(setq WANT (list (list (list 3.0 0.0 0.0) (list 5.0 0.0 0.0))
                 (list (list 7.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "concave-reentry" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R6)))
(if (not (null GOT)) (setq fails (cons "tangency-vertex" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R7)))
(if (not (null GOT)) (setq fails (cons "boundary-collinear" fails)))
(setq GOT (kb-bottom-k95-parts A A CEN TX SIDE SP Z (list R)))
(if (not (null GOT)) (setq fails (cons "unchanged-candidate" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R R)))
(setq WANT (list (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "overlapping-rings" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z
            (list (list CEN SP Z (reverse (cadddr R))))))
(setq WANT (list (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "reversed-ring" fails)))
(setq GOT (kb-bottom-k95-parts B A CEN TX SIDE SP Z (list R)))
(setq WANT (list (list (list 9.0 0.0 0.0) (list 5.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "reversed-candidate" fails)))
(setq GOT (kb-bottom-k95-parts A2 B CEN TX SIDE SP Z (list R9)))
(setq WANT (list (list (list 0.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "axis-clip" fails)))
(setq GOT (kb-bottom-k95-parts A B CEN TX SIDE SP Z (list R10)))
(setq WANT (list (list (list 2.0 0.0 0.0) (list 5.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "same-side-portion" fails)))
(setq ED (list (cons 67 1) (cons 410 "fixture-layout"))
      DATA (kb-bottom-data ED (list A B) 7.0))
(if (not (and (equal (assoc 67 DATA) (assoc 67 ED))
              (equal (assoc 410 DATA) (assoc 410 ED))
              (equal (cdr (assoc 38 DATA)) 7.0)
              (equal (cdr (assoc 210 DATA)) (list 0.0 0.0 1.0))
              (equal (cdr (assoc 8 DATA)) "H566_dayk98")
              (= (cdr (assoc 62 DATA)) 6) (= (cdr (assoc 70 DATA)) 0)))
  (setq fails (cons "output-space-plane-data" fails)))
;; The intervening x=3 obstacle is deliberately absent from the ray inputs.
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                               CEN TX SIDE SP Z (list R R12))))
(if (not (equal RAY (list 18.0 0.0 0.0) 1e-9))
  (setq fails (cons "obstacle-before-fill-full-disjoint-ray" fails)))
(setq GOT (if RAY (kb-bottom-k95-parts (list 2.0 0.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R R12))))
(setq WANT (list (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0))
                 (list (list 14.0 0.0 0.0) (list 18.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "obstacle-before-fill-full-disjoint-parts" fails)))
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list 5.0 0.0 0.0) (list 6.0 0.0 0.0)
                               CEN TX SIDE SP Z (list R R12))))
(setq GOT (if RAY (kb-bottom-k95-parts (list 6.0 0.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R R12))))
(setq WANT (list (list (list 6.0 0.0 0.0) (list 9.0 0.0 0.0))
                 (list (list 14.0 0.0 0.0) (list 18.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "start-inside-no-original-floor" fails)))
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list -1.0 0.0 0.0) (list -2.0 0.0 0.0)
                               CEN TX -1.0 SP Z (list R8))))
(setq GOT (if RAY (kb-bottom-k95-parts (list -2.0 0.0 0.0) RAY
                                        CEN TX -1.0 SP Z (list R8))))
(setq WANT (list (list (list -5.0 0.0 0.0) (list -9.0 0.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "mirrored-left-ray" fails)))
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list 1.0 1.0 0.0) (list 2.0 2.0 0.0)
                               CEN TX SIDE SP Z (list R11))))
(setq GOT (if RAY (kb-bottom-k95-parts (list 2.0 2.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R11))))
(setq WANT (list (list (list 5.0 5.0 0.0) (list 9.0 9.0 0.0))))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "sloped-ray-interior" fails)))
(if (and (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
         (or (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX -1.0 SP Z (list R))
             (kb-bottom-k95-ray (list 2.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z (list R))
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z nil)
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z (list (list (list 100.0 0.0) SP Z (cadddr R))))
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z (list (list CEN (quote owner-b) Z (cadddr R))))
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z (list (list CEN SP 1.0 (cadddr R))))
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN "0" SIDE SP Z (list R))
             (kb-bottom-k95-ray (list "bad" 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z (list R))
             (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                                CEN TX SIDE SP Z
                                (list (list CEN SP Z (list (list 4.0 0.0) (list "bad" 1.0) (list 5.0 0.0)))))))
  (setq fails (cons "ray-rejects-direction-and-unowned-fill" fails)))
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list 2.0 0.0 0.0) (list 3.0 0.0 0.0)
                               CEN TX SIDE SP Z (list R6))))
(setq GOT (if RAY (kb-bottom-k95-parts (list 3.0 0.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R6))))
(if (not (null GOT)) (setq fails (cons "ray-tangent-no-interior" fails)))
(setq RAY (if (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
            (kb-bottom-k95-ray (list 2.0 0.0 0.0) (list 3.0 0.0 0.0)
                               CEN TX SIDE SP Z (list R7))))
(setq GOT (if RAY (kb-bottom-k95-parts (list 3.0 0.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R7))))
(if (not (null GOT)) (setq fails (cons "ray-boundary-collinear-no-interior" fails)))
(if (and (member "KB-BOTTOM-K95-RAY" (atoms-family 1))
         (kb-bottom-k95-ray (list 1.0 0.0 0.0) (list 2.0 0.0 0.0)
                            CEN TX SIDE SP Z (list R8)))
  (setq fails (cons "ray-rejects-no-positive-extent" fails)))
(setq RAY (kb-bottom-k95-ray (list 2.0 0.0 0.0) (list 3.0 0.0 0.0)
                             CEN TX SIDE SP Z (list R)))
(setq GOT (if RAY (kb-bottom-k95-parts (list 3.0 0.0 0.0) RAY
                                        CEN TX SIDE SP Z (list R))))
(setq WANT (list (list (list 5.0 0.0 0.0) (list 9.0 0.0 0.0))))
(if (null GOT) (setq fails (cons "ray-output-path-parts-missing" fails)))
(if (not (equal GOT WANT 1e-9)) (setq fails (cons "ray-output-path-parts" fails)))
(setq DATA (kb-bottom-data ED (car GOT) Z))
(if (not (and (equal (assoc 67 DATA) (assoc 67 ED))
              (equal (assoc 410 DATA) (assoc 410 ED))
              (= (cdr (assoc 38 DATA)) Z)
              (= (cdr (assoc 90 DATA)) 2)
              (equal (cdr (assoc 8 DATA)) "H566_dayk98")
              (= (cdr (assoc 62 DATA)) 6)
              (member (cons 10 (list 5.0 0.0)) DATA)
              (member (cons 10 (list 9.0 0.0)) DATA)))
  (setq fails (cons "ray-parts-output-data" fails)))
(if fails (strcat "FAIL:" (vl-prin1-to-string (reverse fails))) "PASS")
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
  $active = Get-ActiveDoc $cad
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
  throw ("Unexpected native K98-K95 result: " + $result + "; expected " + $expected)
}
Write-Output ("NATIVE-K98-K95=" + $result + "; CAD-STATE=UNCHANGED; evidence=" + $out)
