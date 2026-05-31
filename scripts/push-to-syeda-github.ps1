# Push EmotionDetection-BE and EmotionDetection-FE to syedahinamukhtar-dev on GitHub.
# Commits use author: Syeda Hina Mukhtar <288886451+syedahinamukhtar-dev@users.noreply.github.com>
#
# One-time setup (signed in as syedahinamukhtar-dev):
#   & "C:\Program Files\GitHub CLI\gh.exe" auth login
#
# Then run:
#   .\scripts\push-to-syeda-github.ps1
#
# If repos already exist on GitHub, use -GitOnly to skip gh repo create:
#   .\scripts\push-to-syeda-github.ps1 -GitOnly

param(
    [switch]$GitOnly
)

$ErrorActionPreference = "Stop"
$BeRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$FeRoot = (Resolve-Path (Join-Path $BeRoot "..\EmotionDetection-FE")).Path
$Account = "syedahinamukhtar-dev"

# Refresh PATH (new terminals may not see winget-installed gh yet)
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
            [System.Environment]::GetEnvironmentVariable("Path", "User")

function Get-GhExe {
    $candidates = @(
        (Get-Command gh -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
        "${env:ProgramFiles}\GitHub CLI\gh.exe",
        "${env:LocalAppData}\Programs\GitHub CLI\gh.exe"
    ) | Where-Object { $_ -and (Test-Path $_) }
    if (-not $candidates) {
        return $null
    }
    return $candidates[0]
}

$Gh = Get-GhExe

function Ensure-Remote($RepoPath, $RepoName) {
    $url = "https://github.com/$Account/$RepoName.git"
    Push-Location $RepoPath
    git remote remove syeda 2>$null
    git remote add syeda $url

    if (-not $GitOnly -and $Gh) {
        $repoExists = $true
        try {
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            & $Gh repo view "$Account/$RepoName" 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { $repoExists = $false }
            $ErrorActionPreference = $prevEap
        } catch {
            $repoExists = $false
        }
        if (-not $repoExists) {
            Write-Host "Creating $Account/$RepoName ..."
            & $Gh repo create "$Account/$RepoName" --public --description "FER emotion detection - $RepoName"
            if ($LASTEXITCODE -ne 0) {
                Write-Host @"

Could not create the repo (GitHub token may lack 'repo' / createRepository scope).

1. Open https://github.com/new?name=$RepoName&owner=$Account
2. Create a public empty repo (no README)
3. Re-run:  .\scripts\push-to-syeda-github.ps1 -GitOnly

Or refresh login with repo scope:  & `"$Gh`" auth refresh -h github.com -s repo
"@
                exit 1
            }
        }
    } else {
        Write-Host "Ensure this repo exists: https://github.com/$Account/$RepoName"
    }
    Pop-Location
}

if (-not $GitOnly) {
    if (-not $Gh) {
        Write-Host @"
GitHub CLI (gh) not found on PATH.

Install: winget install GitHub.cli
Or create repos manually at https://github.com/new (names: EmotionDetection-BE, EmotionDetection-FE)
Then run:  .\scripts\push-to-syeda-github.ps1 -GitOnly
"@
        exit 1
    }
    & $Gh auth status 2>&1 | Out-String | Write-Host
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Log in as $Account first:"
        Write-Host "  & `"$Gh`" auth login"
        exit 1
    }
}

Ensure-Remote $BeRoot "EmotionDetection-BE"
Ensure-Remote $FeRoot "EmotionDetection-FE"

Write-Host "Pushing BE (main)..."
Push-Location $BeRoot
git push -u syeda main --force
if ($LASTEXITCODE -ne 0) { Pop-Location; throw "BE push failed" }
Pop-Location

Write-Host "Pushing FE (main + hina-dev)..."
Push-Location $FeRoot
git push -u syeda main --force
if ($LASTEXITCODE -ne 0) { Pop-Location; throw "FE main push failed" }
git push -u syeda hina-dev --force
if ($LASTEXITCODE -ne 0) { Pop-Location; throw "FE hina-dev push failed" }
Pop-Location

Write-Host ""
Write-Host "Done."
Write-Host "  https://github.com/$Account/EmotionDetection-BE"
Write-Host "  https://github.com/$Account/EmotionDetection-FE"
