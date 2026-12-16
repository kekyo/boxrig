# Summarize measure.sh output. Discard one warm-up per mode. Times are us.
function fail(reason) {
    print "Invalid replay: " reason, name, NR > "/dev/stderr"
    invalid = 1
    exit 1
}
function median(a,   i,j,x) {
    for (i=2; i<=5; i++) {
        x = a[i]
        for (j=i; j>1 && a[j-1]>x; j--) a[j]=a[j-1]
        a[j]=x
    }
    return a[3]
}
function finish(   i,reference) {
    if (runs != (paired ? 12 : 6)) fail("incomplete series")
    for (i=1; i<=5; i++) diff[i]=detail[i]-base[i]
    reference=median(base)
    printf "%s %s %d %d %d", name, (paired ? "off" : "plain"), reference, base[1], base[5]
    if (paired) printf " %d %+d", median(detail), median(diff)
    else printf " - -"
    print ""
}
BEGIN { print "case mode median min max on paired_delta" }
$1=="case" && $2=="mode" {next}
{
    if (name != $1) {
        if (runs) finish()
        name=$1
        paired=($2!="plain")
        runs=0
        signature=$3 " " $4 " " $5
    }
    if (NF!=23 || $6 !~ /^[0-9]+$/ || ($3 " " $4 " " $5)!=signature) fail("sample or checksum")
    on=(runs%4==1 || runs%4==2)
    if ($2!=(paired ? (on ? "on" : "off") : "plain")) fail("mode order")
    index_in_mode=int(runs/(paired ? 2 : 1))
    if (paired && on) detail[index_in_mode]=$6+0
    else base[index_in_mode]=$6+0
    runs++
}
END {if (!invalid) finish()}
