# Import helper for RouterOS.
# 1. Edit gateway in telegram-routes-sync.rsc first.
# 2. Upload this file and telegram-routes-sync.rsc to the router.
# 3. /import file-name=install.rsc

:local scriptName "telegram-routes-sync"
:local schedulerName "telegram-routes-sync"
:local scriptFile "telegram-routes-sync.rsc"

:if ([:len [/file find name=$scriptFile]] = 0) do={
  :error "install: telegram-routes-sync.rsc not found on router"
}

:if ([:len [/system script find name=$scriptName]] > 0) do={
  /system script remove [find name=$scriptName]
}
:if ([:len [/system scheduler find name=$schedulerName]] > 0) do={
  /system scheduler remove [find name=$schedulerName]
}

/system script add name=$scriptName policy=ftp,read,write,test source=[/file get $scriptFile contents]
/system scheduler add name=$schedulerName interval=1d start-time=04:15:00 on-event=$scriptName policy=ftp,read,write,test
/system script run $scriptName

:put "install: telegram routes sync installed"
