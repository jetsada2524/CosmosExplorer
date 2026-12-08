# ==============================================================
#  setup_kiosk.ps1 — ตั้งค่าเครื่อง Windows ให้เป็นตู้เกม (รันด้วยสิทธิ์ Administrator)
#  คลิกขวา > "Run with PowerShell" หรือ:
#    powershell -ExecutionPolicy Bypass -File setup_kiosk.ps1
#  ยกเลิกทั้งหมดได้ด้วย remove_kiosk.ps1
# ==============================================================
#Requires -RunAsAdministrator
$ErrorActionPreference = "Stop"
$GameDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Bat     = Join-Path $GameDir "start_game.bat"
if (-not (Test-Path (Join-Path $GameDir "CosmosExplorer.exe"))) {
    Write-Warning "ไม่พบ CosmosExplorer.exe ในโฟลเดอร์ $GameDir — วางสคริปต์นี้ไว้กับไฟล์เกม"
    exit 1
}

# 1) เปิดเกมอัตโนมัติเมื่อผู้ใช้ล็อกอิน (shortcut ใน Startup ของผู้ใช้ทุกคน)
$Startup = [Environment]::GetFolderPath("CommonStartup")
$Shell   = New-Object -ComObject WScript.Shell
$Lnk     = $Shell.CreateShortcut((Join-Path $Startup "CosmosExplorer Kiosk.lnk"))
$Lnk.TargetPath       = $Bat
$Lnk.WorkingDirectory = $GameDir
$Lnk.WindowStyle      = 7   # minimized (ซ่อนหน้าต่าง cmd)
$Lnk.Save()
Write-Host "✔ เพิ่มการเปิดเกมอัตโนมัติ: $Startup"

# 2) ไม่ให้จอดับ/เครื่องหลับ ขณะเสียบไฟ
powercfg /change monitor-timeout-ac 0
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
Write-Host "✔ ปิดการพักหน้าจอ/สลีป (เมื่อเสียบไฟ)"

# 3) ปิดการปัดขอบจอ (edge swipe) บนจอสัมผัส — กันเปิด Action Center/Task View
$EdgeUI = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\EdgeUI"
New-Item -Path $EdgeUI -Force | Out-Null
Set-ItemProperty -Path $EdgeUI -Name AllowEdgeSwipe -Type DWord -Value 0
Write-Host "✔ ปิด edge swipe"

# 4) ปิดการแจ้งเตือน (toast) ที่อาจเด้งทับเกม
$Push = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\PushNotifications"
New-Item -Path $Push -Force | Out-Null
Set-ItemProperty -Path $Push -Name NoToastApplicationNotification -Type DWord -Value 1
Write-Host "✔ ปิดการแจ้งเตือน"

# 5) ไม่ให้ Windows Update รีสตาร์ทเครื่องเองระหว่างที่มีผู้ใช้ล็อกอิน
$WU = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
New-Item -Path $WU -Force | Out-Null
Set-ItemProperty -Path $WU -Name NoAutoRebootWithLoggedOnUsers -Type DWord -Value 1
Write-Host "✔ ปิดการรีสตาร์ทอัตโนมัติจาก Windows Update"

Write-Host ""
Write-Host "เสร็จแล้ว — รีสตาร์ทเครื่องเพื่อให้ค่าทั้งหมดมีผล"
Write-Host "แนะนำเพิ่ม: ตั้งให้ล็อกอินอัตโนมัติ (ดู docs/INSTALL_KIOSK.md ข้อ 4)"
