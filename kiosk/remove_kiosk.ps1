# ==============================================================
#  remove_kiosk.ps1 — ยกเลิกการตั้งค่าจาก setup_kiosk.ps1 (รันด้วยสิทธิ์ Administrator)
# ==============================================================
#Requires -RunAsAdministrator
$Startup = [Environment]::GetFolderPath("CommonStartup")
Remove-Item (Join-Path $Startup "CosmosExplorer Kiosk.lnk") -ErrorAction SilentlyContinue
Remove-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\EdgeUI" -Name AllowEdgeSwipe -ErrorAction SilentlyContinue
Remove-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CurrentVersion\PushNotifications" -Name NoToastApplicationNotification -ErrorAction SilentlyContinue
Remove-ItemProperty "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" -Name NoAutoRebootWithLoggedOnUsers -ErrorAction SilentlyContinue
powercfg /change monitor-timeout-ac 10
powercfg /change standby-timeout-ac 30
Write-Host "ยกเลิกการตั้งค่า Kiosk แล้ว — รีสตาร์ทเครื่องเพื่อให้มีผล"
