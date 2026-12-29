# RouterOS script: sync Telegram CIDR prefixes into static routes.
# Edit the config block, then run this script from System -> Scripts.

:local primaryUrl "https://core.telegram.org/resources/cidr.txt"
:local fallbackUrl "https://raw.githubusercontent.com/lucz2022/routeros-telegram-static-routes/main/dist/telegram-cidr.txt"
:local gateway "192.168.2.253"
:local routeComment "telegram-openclash"
:local routingTable "main"
:local distance 1
:local dstFile "telegram-cidr.txt"
:local minIpv4 5
:local syncIpv6 false
:local ipv6Gateway ""

:local logPrefix "telegram-routes-sync"
:local fetched false
:local ipv4Count 0
:local ipv6Count 0
:local added 0
:local updated 0
:local removed 0
:local wanted4 [:toarray ""]
:local wanted6 [:toarray ""]

:if ([:len $gateway] = 0) do={
  :log error "$logPrefix: gateway is empty"
  :error "$logPrefix: gateway is empty"
}

:do {
  /tool fetch url=$primaryUrl dst-path=$dstFile
  :set fetched true
  :log info "$logPrefix: downloaded $primaryUrl"
} on-error={
  :log warning "$logPrefix: primary download failed, trying fallback"
}

:if ($fetched = false) do={
  :do {
    /tool fetch url=$fallbackUrl dst-path=$dstFile
    :set fetched true
    :log info "$logPrefix: downloaded $fallbackUrl"
  } on-error={
    :log error "$logPrefix: fallback download failed"
    :error "$logPrefix: download failed"
  }
}

:if ([:len [/file find name=$dstFile]] = 0) do={
  :log error "$logPrefix: downloaded file missing"
  :error "$logPrefix: downloaded file missing"
}

:local content [/file get $dstFile contents]
:if ([:len $content] = 0) do={
  :log error "$logPrefix: downloaded file is empty"
  :error "$logPrefix: downloaded file is empty"
}

:set content ($content . "\n")

:while ([:len $content] > 0) do={
  :local line ""
  :local pos [:find $content "\n"]
  :if ([:typeof $pos] = "nil") do={
    :set line $content
    :set content ""
  } else={
    :set line [:pick $content 0 $pos]
    :set content [:pick $content ($pos + 1) [:len $content]]
  }

  :if ([:len $line] > 0) do={
    :if ([:pick $line ([:len $line] - 1)] = "\r") do={
      :set line [:pick $line 0 ([:len $line] - 1)]
    }
  }

  :while (([:len $line] > 0) && (([:pick $line 0 1] = " ") || ([:pick $line 0 1] = "\t"))) do={
    :set line [:pick $line 1 [:len $line]]
  }
  :while (([:len $line] > 0) && (([:pick $line ([:len $line] - 1)] = " ") || ([:pick $line ([:len $line] - 1)] = "\t"))) do={
    :set line [:pick $line 0 ([:len $line] - 1)]
  }

  :if (([:len $line] > 0) && ([:pick $line 0 1] != "#") && ([:typeof [:find $line "/"]] != "nil")) do={
    :if ([:typeof [:find $line ":"]] = "nil") do={
      :if ([:typeof [:find $line "."]] != "nil") do={
        :if ([:typeof ($wanted4->$line)] = "nothing") do={
          :set ($wanted4->$line) true
          :set ipv4Count ($ipv4Count + 1)
        }
      }
    } else={
      :if (($syncIpv6 = true) && ([:typeof ($wanted6->$line)] = "nothing")) do={
        :set ($wanted6->$line) true
        :set ipv6Count ($ipv6Count + 1)
      }
    }
  }
}

:if ($ipv4Count < $minIpv4) do={
  :log error "$logPrefix: only $ipv4Count IPv4 prefixes, keeping existing routes"
  :error "$logPrefix: IPv4 list too small"
}

:foreach cidr,flag in=$wanted4 do={
  :if ([:len $cidr] = 0) do={
    :set cidr ""
  } else={
  :local managed [/ip route find dst-address=$cidr comment=$routeComment]
  :if ([:len $managed] = 0) do={
    :local unmanaged [/ip route find dst-address=$cidr]
    :if ([:len $unmanaged] > 0) do={
      :log warning "$logPrefix: skip unmanaged existing route $cidr"
    } else={
      /ip route add dst-address=$cidr gateway=$gateway distance=$distance routing-table=$routingTable comment=$routeComment
      :set added ($added + 1)
      :log info "$logPrefix: added $cidr via $gateway"
    }
  } else={
    :foreach id in=$managed do={
      :local currentGw [/ip route get $id gateway]
      :local currentTable [/ip route get $id routing-table]
      :if (($currentGw != $gateway) || ($currentTable != $routingTable)) do={
        /ip route set $id gateway=$gateway routing-table=$routingTable distance=$distance
        :set updated ($updated + 1)
        :log info "$logPrefix: updated $cidr via $gateway"
      }
    }
  }
  }
}

:foreach id in=[/ip route find comment=$routeComment] do={
  :local dst [/ip route get $id dst-address]
  :if ([:typeof ($wanted4->$dst)] = "nothing") do={
    /ip route remove $id
    :set removed ($removed + 1)
    :log info "$logPrefix: removed stale $dst"
  }
}

:if ($syncIpv6 = true) do={
  :if ([:len $ipv6Gateway] = 0) do={
    :log error "$logPrefix: syncIpv6 is true but ipv6Gateway is empty"
    :error "$logPrefix: ipv6Gateway is empty"
  }
  :foreach cidr,flag in=$wanted6 do={
    :if ([:len $cidr] = 0) do={
      :set cidr ""
    } else={
    :local managed [/ipv6 route find dst-address=$cidr comment=$routeComment]
    :if ([:len $managed] = 0) do={
      :local unmanaged [/ipv6 route find dst-address=$cidr]
      :if ([:len $unmanaged] > 0) do={
        :log warning "$logPrefix: skip unmanaged existing IPv6 route $cidr"
      } else={
        /ipv6 route add dst-address=$cidr gateway=$ipv6Gateway distance=$distance comment=$routeComment
        :set added ($added + 1)
        :log info "$logPrefix: added IPv6 $cidr via $ipv6Gateway"
      }
    } else={
      :foreach id in=$managed do={
        :if ([/ipv6 route get $id gateway] != $ipv6Gateway) do={
          /ipv6 route set $id gateway=$ipv6Gateway distance=$distance
          :set updated ($updated + 1)
        }
      }
    }
    }
  }
  :foreach id in=[/ipv6 route find comment=$routeComment] do={
    :local dst [/ipv6 route get $id dst-address]
    :if ([:typeof ($wanted6->$dst)] = "nothing") do={
      /ipv6 route remove $id
      :set removed ($removed + 1)
      :log info "$logPrefix: removed stale IPv6 $dst"
    }
  }
}

:log info "$logPrefix: done ipv4=$ipv4Count ipv6=$ipv6Count added=$added updated=$updated removed=$removed"
