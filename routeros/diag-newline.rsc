:local c [/file get telegram-cidr.txt contents]
:put ("len=" . [:len $c])
:put ("typeof-find-n=" . [:typeof [:find $c "\n"]])
:put ("find-n=" . [:find $c "\n"])
:put ("typeof-find-r=" . [:typeof [:find $c "\r"]])
:put ("len-escape-n=" . [:len "\n"])
:put ("pick12-18=" . [:pick $c 12 18])
