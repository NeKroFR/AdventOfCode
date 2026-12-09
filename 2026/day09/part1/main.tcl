#!/usr/bin/env tclsh

proc revise {idx} {
    global dom nbrs conn sup1 sup0 opp

    set bits $dom($idx)
    set new 0
    for {set s 0} {$s < 6} {incr s} {
        if {($bits & (1 << $s)) == 0} continue

        set cm [lindex $conn $s]
        set ok 1
        for {set dir 0} {$dir < 4} {incr dir} {
            set nid [lindex $nbrs($idx) $dir]
            set has [expr {($cm & (1 << $dir)) != 0}]

            if {$nid < 0} {
                if {$has} { set ok 0; break }
            } else {
                set od [lindex $opp $dir]
                set need [expr {$has ? $sup1($od) : $sup0($od)}]
                if {($dom($nid) & $need) == 0} {
                    set ok 0
                    break
                }
            }
        }
        if {$ok} { set new [expr {$new | (1 << $s)}] }
    }

    set changed [expr {$new != $bits}]
    set dom($idx) $new
    return $changed
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set lines {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue
    lappend lines $line
}

set H [llength $lines]
set W [string length [lindex $lines 0]]
set shape_id [dict create | 0 - 1 F 2 7 3 L 4 J 5]

set conn {5 10 6 12 3 9}
set base {2 3 5 7 11 13}
set opp {2 3 0 1}

for {set d 0} {$d < 4} {incr d} {
    set on 0
    set off 0
    for {set s 0} {$s < 6} {incr s} {
        if {[lindex $conn $s] & (1 << $d)} {
            set on [expr {$on | (1 << $s)}]
        } else {
            set off [expr {$off | (1 << $s)}]
        }
    }
    set sup1($d) $on
    set sup0($d) $off
}

array set cell {}
array set dom {}
set idx 0
foreach line $lines {
    foreach ch [split $line ""] {
        set cell($idx) $ch
        if {$ch eq "#"} {
            set dom($idx) 0
        } elseif {$ch eq "."} {
            set dom($idx) 63
        } else {
            set dom($idx) [expr {1 << [dict get $shape_id $ch]}]
        }
        incr idx
    }
}

array set nbrs {}
for {set r 0} {$r < $H} {incr r} {
    for {set c 0} {$c < $W} {incr c} {
        set idx [expr {$r*$W + $c}]
        set nb {}
        foreach {dr dc} {-1 0 0 1 1 0 0 -1} {
            set nr [expr {$r + $dr}]
            set nc [expr {$c + $dc}]
            if {$nr < 0 || $nr >= $H || $nc < 0 || $nc >= $W} {
                lappend nb -1
            } else {
                set nid [expr {$nr*$W + $nc}]
                if {$cell($nid) eq "#"} {
                    lappend nb -1
                } else {
                    lappend nb $nid
                }
            }
        }
        set nbrs($idx) $nb
    }
}

# Arc consistency (remove any shape with no matching neighbour shape)
set queue {}
array set inq {}
for {set idx 0} {$idx < $H*$W} {incr idx} {
    if {$dom($idx) != 0} {
        lappend queue $idx
        set inq($idx) 1
    }
}

set head 0
while {$head < [llength $queue]} {
    set idx [lindex $queue $head]
    incr head
    set inq($idx) 0

    if {[revise $idx]} {
        foreach nid $nbrs($idx) {
            if {$nid >= 0 && !$inq($nid)} {
                lappend queue $nid
                set inq($nid) 1
            }
        }
    }
}

set total 0
for {set r 0} {$r < $H} {incr r} {
    for {set c 0} {$c < $W} {incr c} {
        set d $dom([expr {$r*$W + $c}])
        if {$d != 0 && ($d & ($d - 1)) == 0} {
            for {set s 0} {$s < 6} {incr s} {
                if {$d == (1 << $s)} {
                    incr total [expr {[lindex $base $s] * (1 + $r + 1000*$c)}]
                    break
                }
            }
        }
    }
}
puts $total
