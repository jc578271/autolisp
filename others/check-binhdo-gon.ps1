[CmdletBinding()]
param([switch]$Static)
$ErrorActionPreference = 'Stop'
$path = Join-Path $PSScriptRoot 'binhdo-gon.lsp'
$raw = [System.IO.File]::ReadAllBytes($path)
if ($raw.Length -lt 4 -or $raw[0] -ne 0xEF -or $raw[1] -ne 0xBB -or $raw[2] -ne 0xBF) { throw 'LSP must start with one UTF-8 BOM.' }
$utf8 = [System.Text.UTF8Encoding]::new($false, $true)
$text = $utf8.GetString($raw, 3, $raw.Length - 3)
if ($text.Contains([char]0xFEFF)) { throw 'LSP contains an embedded BOM.' }
if ($text -match '(?<!\r)\n|\r(?!\n)') { throw 'LSP must use CRLF only.' }
if (($text -replace "`r`n", '').Contains("`n")) { throw 'LSP has a stray LF.' }
if (($text -replace "`r`n", '').Contains("`r")) { throw 'LSP has a stray CR.' }
if ($text -match '(?m)[ \t]+(?=\r?$)') { throw 'LSP has trailing whitespace.' }
$depth = 0; $inString = $false; $escaped = $false; $inComment = $false
foreach ($ch in $text.ToCharArray()) {
  if ($inComment) { if ($ch -eq "`n") { $inComment = $false }; continue }
  if ($inString) {
    if ($escaped) { $escaped = $false; continue }
    if ($ch -eq '\') { $escaped = $true; continue }
    if ($ch -eq '"') { $inString = $false }
    continue
  }
  if ($ch -eq ';') { $inComment = $true; continue }
  if ($ch -eq '"') { $inString = $true; continue }
  if ($ch -eq '(') { $depth++ }
  if ($ch -eq ')') { $depth--; if ($depth -lt 0) { throw 'Unexpected closing parenthesis.' } }
}
if ($inString -or $depth -ne 0) { throw "Unbalanced LISP source (depth=$depth, inString=$inString)." }
$tokens = $null; $errors = $null
[System.Management.Automation.Language.Parser]::ParseFile($PSCommandPath, [ref]$tokens, [ref]$errors) | Out-Null
if ($errors.Count) { throw (($errors | ForEach-Object { $_.Message }) -join '; ') }
Write-Output 'STATIC PASS: strict UTF-8, single BOM, CRLF, balanced parentheses, whitespace, PowerShell syntax.'
