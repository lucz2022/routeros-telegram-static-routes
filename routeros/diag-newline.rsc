:local c [/file get telegram-cidr.txt contents]
:put ("file-len=" . [:len $c])
:put ("file-size-print-start")
:put $c
:put ("file-size-print-end")
:local line "91.108.4.0/22"
:put ("find-slash-type=" . [:typeof [:find $line "/"]])
:put ("find-slash=" . [:find $line "/"])
:put ("find-colon-type=" . [:typeof [:find $line ":"]])
:local ipv6 "2001:b28:f23d::/48"
:put ("ipv6-colon-type=" . [:typeof [:find $ipv6 ":"]])
:local wanted [:toarray ""]
:set ($wanted->"91.108.4.0/22") true
:put ("wanted-type=" . [:typeof ($wanted->"91.108.4.0/22")])
:put ("missing-type=" . [:typeof ($wanted->"1.2.3.0/24")])
/log print where message~"telegram-routes-sync"
