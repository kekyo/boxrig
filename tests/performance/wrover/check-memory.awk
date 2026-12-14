# Check one or more complete USB reports from the Wi-Fi memory build.
# The minima cover the lifetime of the task / heap regions.
BEGIN {split("lcd terminal ready closed", stage)}
$1 == "MEM" {
    sub(/\r$/, "")
    if (NF != 12 || $2 != stage[1 + n%4]) exit 1
    for (i=3; i<=12; i++) if ($i !~ /^[0-9]+$/) exit 1
    if (!$4 || $4 > $3 || (n && $4 > stack)) exit 1
    stack = $4
    for (i=5; i<=9; i+=4) {
        if (!$(i+1) || !$(i+2) || !$(i+3) || $(i+2) > $(i+1) || $(i+3) > $(i+1)) exit 1
        if (n && $(i+2) > low[i]) exit 1
        low[i] = $(i+2)
    }
    n++
    if (n%4 == 0) {
        print "PASS Wi-Fi loop stack and both heaps"
        stack = 0
        n = 0
        reports++
    }
}
END {if (!reports || n) exit 1}
