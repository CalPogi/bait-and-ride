$root = Resolve-Path "$PSScriptRoot\..\.."; $G = "$root\assets\art\sheets\gen"; $cb = "$PSScriptRoot\cut-boxes.ps1"
& $cb -Src "$G\claimA-gen1.png" -OutDir "$G\claimA-cut1" -Boxes @(,@('cl-frame',0,0,1536,1024))
& $cb -Src "$G\claimB-gen1.png" -OutDir "$G\claimB-cut1" -Boxes @(@('cl-sign',0,0,985,360), @('cl-btn',0,362,860,200), @('cl-sub',0,566,950,110))
& $cb -Src "$G\claimC-gen1.png" -OutDir "$G\claimC-cut1" -Boxes @(@('cl-card',0,0,448,420), @('cl-splash-l',0,430,205,200), @('cl-splash-r',220,430,210,200), @('cl-spark',440,430,190,200))
& $cb -Src "$G\claimD-gen1.png" -OutDir "$G\claimD-cut1" -Boxes @(@('cl-bowl',0,0,478,420), @('cl-dock',480,0,530,420), @('cl-palm',1012,0,450,400), @('cl-bag',0,420,510,400), @('cl-map',510,420,420,300))
