param([switch]$NoEdit)
Set-Location $PSScriptRoot
if (-not $NoEdit) { Start-Process notepad.exe "$PSScriptRoot\README.md" -Wait }
git add README.md
git commit -m "docs: update NTE RTX 5060 Ti path tracing guide ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
git push
