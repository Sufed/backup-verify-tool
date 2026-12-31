#    Archiving + rotation (keep only the most recent N copies),
#    Archive integrity check,
#    Log + Telegram notification of the result (success/error),
#    Scheduled execution setup (Task Scheduler/cron).

$SourceFolders = @(
    "C:\Users\YourUsername\Documents",
    "C:\Users\YourUsername\Pictures",
    "C:\Users\YourUsername\Downloads"
)
$BackupDir = "D:\Backups"
$KeepCopies = 5

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
# Create the backup directory if it doesn't exist

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
# Create a timestamp for the backup

foreach ($folder in $SourceFolders) {
    if (-not (Test-Path $folder)) {
        Write-Host "Source folder does not exist: $folder"
        continue
    }

    $safeName = (Split-Path $folder -Leaf) -replace '[\\/:*?"<>|]', '_'
    # Create a safe name for the archive by replacing invalid characters
    $archivePath = Join-Path $BackupDir "${safeName}_$timestamp.zip"

    Compress-Archive -Path $folder -DestinationPath $archivePath -CompressionLevel Optimal -Force
    # Compress the folder into a zip archive
    Write-Host "OK: $folder -> $archivePath"

    # Rotate for each folder: keep only the most recent $KeepCopies copies
    Get-ChildItem -Path $BackupDir -Filter "${safeName}_*.zip" -File |
        Sort-Object LastWriteTime -Descending |
        Select-Object -Skip $KeepCopies |
        Remove-Item -Force
}