:local dstFile "telegram-cidr.txt"
:local content [/file get $dstFile contents]
:put ("content-len=" . [:len $content])
:set content ($content . "\n")
:local ipv4Count 0
:local loops 0
:while (([:len $content] > 0) && ($loops < 20)) do={
  :set loops ($loops + 1)
  :local line ""
  :local pos [:find $content "\n"]
  :put ("loop=" . $loops . " pos-type=" . [:typeof $pos] . " pos=" . $pos . " content-len=" . [:len $content])
  :if ([:typeof $pos] = "nil") do={
    :set line $content
    :set content ""
  } else={
    :set line [:pick $content 0 $pos]
    :set content [:pick $content ($pos + 1) [:len $content]]
  }
  :put ("line=[" . $line . "] line-len=" . [:len $line] . " slash-type=" . [:typeof [:find $line "/"]] . " colon-type=" . [:typeof [:find $line ":"]] . " dot-type=" . [:typeof [:find $line "."]])
  :if (([:len $line] > 0) && ([:pick $line 0 1] != "#") && ([:find $line "/"] != nil)) do={
    :if ([:find $line ":"] = nil) do={
      :if ([:find $line "."] != nil) do={
        :set ipv4Count ($ipv4Count + 1)
      }
    }
  }
}
:put ("ipv4Count=" . $ipv4Count . " loops=" . $loops)
