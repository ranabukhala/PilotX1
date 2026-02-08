# PilotX1 — Export schema from Supabase into db/export/
# Requires: Supabase CLI (supabase db dump)
# Use either: supabase link first, or -UseDbUrl with SUPABASE_DB_URL in .env

param(
    [switch] $UseDbUrl,
    [string] $OutDir = "db/export",
    [string] $Schema = "public"
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $projectRoot

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outFile = Join-Path $OutDir "schema_$timestamp.sql"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if ($UseDbUrl) {
    $dbUrl = $env:SUPABASE_DB_URL
    if (-not $dbUrl) {
        Write-Error "SUPABASE_DB_URL is not set. Add it to .env (see db/EXPORT_FROM_SUPABASE.md)."
    }
    Write-Host "Dumping schema from SUPABASE_DB_URL to $outFile ..."
    supabase db dump --db-url $dbUrl -f $outFile -s $Schema
} else {
    Write-Host "Dumping schema from linked project to $outFile ..."
    supabase db dump --linked -f $outFile -s $Schema
}

if (Test-Path $outFile) {
    Write-Host "Done. Saved: $outFile"
    $outFile
} else {
    Write-Error "Dump failed or file not created."
}
