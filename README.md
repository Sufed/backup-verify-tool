## Repo structure
```
backup-verify-tool/
├── windows/
│   └── backuptool.ps1
├── linux/
│   └── backuptool.sh
├── .gitignore
└── README.md
```

## Idea for this project: Script for automatically backing up important folders (PowerShell and Bash):
```
    Archiving + rotation (keep only the most recent N copies),
    Archive integrity check,
    Log + Telegram notification of the result (success/error),
    Scheduled execution setup (Task Scheduler/cron).
```