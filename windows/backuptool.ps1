#    Archiving + rotation (keep only the most recent N copies),
#    Archive integrity check,
#    Log + Telegram notification of the result (success/error),
#    Scheduled execution setup (Task Scheduler/cron).

$SourceFolders = @(
    "C:\Users\$env:USERNAME\Documents",
    "C:\Users\$env:USERNAME\Pictures",
    "C:\Users\$env:USERNAME\Downloads"
)
$BackupDir = "D:\Backups"
$KeepCopies = 5

$ErrorActionPreference = "Stop"

# Function to test the integrity of a zip file
function Test-ZipIntegrity {
    param(
        [Parameter(Mandatory)]
        # Path to the zip file to test
        [string]$ZipPath
    )

    # .NET assembly for zip file handling for PS 5.1
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    # Check if the zip file exists
    if (-not (Test-Path $ZipPath -Pathtype Leaf)) {
        # Throw an error if the zip file does not exist
        throw "Error: Zip file does not exist: $ZipPath"
    }

    $zipFile = $null

    # Try to open the zip file and read its entries to check integrity
    try {
        # Open the zip file for reading
        $zipFile = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        # Create a buffer to read the contents of the zip entries
        $buffer = New-Object byte[] 8192

        foreach ($entry in $zipFile.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }

            $stream = $entry.Open()

            try {
                $buffer = New-Object byte[] 8192
                while ($stream.Read($buffer, 0, $buffer.Length) -gt 0) { }
            }
            finally {
                $stream.Dispose()
            }
        }

        Write-Host "OK: Archive integrity check passed for $ZipPath"
        return $true
    }
    catch {
        # Log a warning if the zip file is damaged or unreadable
        Write-Warning "Error: Archive damaged or unreadable: $ZipPath ($($_.Exception.Message))"
        return $false
    }
    finally {
        # Dispose of the zip file object to free resources
        if ($zipFile) {
            $zipFile.Dispose()
        }
    }
}

New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
# Create the backup directory if it doesn't exist
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
# Create a timestamp for the backup

foreach ($folder in $SourceFolders) {
    if (-not (Test-Path $folder)) {
        Write-Host "Source folder does not exist: $folder"
        continue
    }

    # Create a safe name for the archive by replacing invalid characters
    $safeName = (Split-Path $folder -Leaf) -replace '[\\/:*?"<>|]', '_'
    $archivePath = Join-Path $BackupDir "${safeName}_$timestamp.zip"

    # Archivation: Compress the folder into a zip archive
    Compress-Archive -Path $folder -DestinationPath $archivePath -CompressionLevel Optimal -Force
    Write-Host "OK: $folder -> $archivePath"

    # Archive integrity check: Verify that the archive was created successfully
    if (-not (Test-ZipIntegrity -ZipPath $archivePath)) {
        Remove-Item -Path $archivePath -Force -ErrorAction SilentlyContinue
        throw "Error: Archive integrity check failed for $archivePath"
    }

    # Log the successful backup operation
    Write-Host "OK: $folder -> $archivePath"

    # Rotation: Remove older backups, keeping only the most recent $KeepCopies copies
    Get-ChildItem -Path $BackupDir -Filter "${safeName}_*.zip" -File |
        Sort-Object LastWriteTime -Descending |
        Select-Object -Skip $KeepCopies |
        Remove-Item -Force
}

#$ScriptPath = "C:\Scripts\backup_folders.ps1"

#$Action  = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`""
#$Trigger = New-ScheduledTaskTrigger -Daily -At 20:00   # Каждый день в 20:00
#$Settings = New-ScheduledTaskSettingsSet -StartWhenAvailable
#Register-ScheduledTask -TaskName "AutoBackupFolders" -Action $Action -Trigger $Trigger -Settings $Settings -Force

# Autolaunch setup (Task Scheduler) is commented out. Uncomment and adjust the script path and schedule as needed.