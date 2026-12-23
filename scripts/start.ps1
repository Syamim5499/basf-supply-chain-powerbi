# Run from an extracted project or local clone on Windows with Docker Desktop.
$ErrorActionPreference = "Stop"
Push-Location (Join-Path $PSScriptRoot "..")
$previous = $env:SCM_PASSWORD
try {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw "Docker Desktop is required for this helper. See README for existing PostgreSQL and offline options."
    }
    if (-not $env:SCM_PASSWORD) {
        $password = Read-Host "Choose a local demo password for scm_owner. Reuse the original on later runs" -AsSecureString
        $env:SCM_PASSWORD = [System.Net.NetworkCredential]::new("", $password).Password
    }
    docker compose up --wait --detach db
    if ($LASTEXITCODE -ne 0) { throw "The database did not start. Check Docker and local TCP port 5432." }
    docker compose exec -T db psql -X -U scm_owner -d basf_scm -f sql/load.sql
    if ($LASTEXITCODE -ne 0) { throw "Load failed. PostgreSQL rolled back the snapshot." }
    Write-Host "Load passed. Use Database authentication for scm_owner at localhost:5432, database basf_scm."
    Write-Host "In Power BI Desktop, use Home > Refresh to import the data."
    Start-Process (Resolve-Path "powerbi/SupplyChain.pbip").Path
} finally {
    $env:SCM_PASSWORD = $previous
    Pop-Location
}
