#!/usr/bin/env tclsh

# Solve the mainboard as one closed loop:
#   * keep a bitmask of the six possible shapes per tile
#   * use arc consistency to drop shapes that cannot match their neighbours
#   * DFS over the remaining ambiguous tiles
#   * after each assignment, check only the forced-edge components that changed
#     and reject premature closed cycles
#   * fully validate the final candidate as a single loop.

proc revise {idx} {
    global dom nbrs conn sup1 sup0 opp changed

    set bits [lindex $dom $idx]
    set new 0
    for {set s 0} {$s < 6} {incr s} {
        if {($bits & (1 << $s)) == 0} continue

        set cm [lindex $conn $s]
        set ok 1

        for {set dir 0} {$dir < 4} {incr dir} {
            set nid [lindex [lindex $nbrs $idx] $dir]
            set has [expr {($cm & (1 << $dir)) != 0}]

            if {$nid < 0} {
                if {$has} { set ok 0; break }
            } else {
                set od [lindex $opp $dir]
                set need [expr {$has ? $sup1($od) : $sup0($od)}]
                if {([lindex $dom $nid] & $need) == 0} {
                    set ok 0
                    break
                }
            }
        }
        if {$ok} { set new [expr {$new | (1 << $s)}] }
    }

    if {$new != $bits} {
        lset dom $idx $new
        lappend changed $idx
        return 1
    }
    return 0
}

proc propagate {q} {
    global dom nbrs inq changed

    set changed {}
    array unset inq
    set nq {}
    foreach i $q {
        if {$i >= 0 && ![info exists inq($i)]} {
            lappend nq $i
            set inq($i) 1
        }
    }
    set q $nq

    set head 0
    while {$head < [llength $q]} {
        set i [lindex $q $head]
        incr head
        unset inq($i)

        if {[lindex $dom $i] == 0} { return 0 }

        if {[revise $i]} {
            if {[lindex $dom $i] == 0} { return 0 }
            foreach j [lindex $nbrs $i] {
                if {$j >= 0 && ![info exists inq($j)]} {
                    lappend q $j
                    set inq($j) 1
                }
            }
        }
    }
    return 1
}

proc prune {} {
    global dom nbrs must_of may_of pop4 traces

    set ncell [llength $dom]
    set nt [llength $traces]
    set must [lrepeat $ncell 0]
    set may [lrepeat $ncell 0]

    foreach i $traces {
        set d [lindex $dom $i]
        if {$d == 0} { return 0 }
        lset must $i $must_of($d)
        lset may $i $may_of($d)
    }

    set cid [lrepeat $ncell -1]
    set c 0

    foreach i $traces {
        if {[lindex $cid $i] >= 0} continue

        set stack [list $i]
        lset cid $i $c
        set comp {}
        set head 0

        while {$head < [llength $stack]} {
            set x [lindex $stack $head]
            incr head
            lappend comp $x

            set mu [lindex $must $x]
            if {$mu == 0} continue

            set nb [lindex $nbrs $x]
            foreach d {0 1 2 3} {
                if {!($mu & (1 << $d))} continue
                set j [lindex $nb $d]
                if {$j >= 0 && [lindex $cid $j] < 0} {
                    lset cid $j $c
                    lappend stack $j
                }
            }
        }

        if {[llength $comp] == $nt} {
            incr c
            continue
        }

        set req 0
        set boundary 0

        foreach x $comp {
            incr req [expr {2 - [lindex $pop4 [lindex $must $x]]}]

            set ma [lindex $may $x]
            set nb [lindex $nbrs $x]
            foreach d {0 1 2 3} {
                if {!($ma & (1 << $d))} continue
                set j [lindex $nb $d]
                if {$j >= 0 && [lindex $cid $j] != $c} { incr boundary }
            }
        }

        if {$req == 0 || $boundary < $req} { return 0 }
        incr c
    }
    return 1
}

proc local_check {} {
    global dom nbrs must_of pop4 changed mark gen nt

    incr gen

    foreach st $changed {
        if {[lindex $mark $st] == $gen} continue

        set stack [list $st]
        lset mark $st $gen
        set comp 0
        set closed 1
        set head 0

        while {$head < [llength $stack]} {
            set x [lindex $stack $head]
            incr head
            incr comp

            set mu $must_of([lindex $dom $x])
            if {[lindex $pop4 $mu] != 2} { set closed 0 }

            foreach d {0 1 2 3} {
                if {!($mu & (1 << $d))} continue
                set j [lindex [lindex $nbrs $x] $d]
                if {$j >= 0 && [lindex $mark $j] != $gen} {
                    lset mark $j $gen
                    lappend stack $j
                }
            }
        }

        if {$closed && $comp < $nt} { return 0 }
    }
    return 1
}

proc dfs {} {
    global dom nbrs pop6 amb

    set best -1
    set best_c 7

    foreach i $amb {
        set c $pop6([lindex $dom $i])
        if {$c > 1 && $c < $best_c} {
            set best_c $c
            set best $i
            if {$c == 2} break
        }
    }

    if {$best < 0} { return [prune] }

    set old $dom
    set bits [lindex $dom $best]

    for {set s 0} {$s < 6} {incr s} {
        if {($bits & (1 << $s)) == 0} continue

        set nd $dom
        lset nd $best [expr {1 << $s}]
        set dom $nd

        set q {}
        foreach j [lindex $nbrs $best] {
            if {$j >= 0} { lappend q $j }
        }

        if {[propagate $q] && [local_check] && [dfs]} { return 1 }

        set dom $old
    }
    return 0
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

for {set mask 0} {$mask < 64} {incr mask} {
    set mu 15
    set ma 0
    set pc 0
    for {set s 0} {$s < 6} {incr s} {
        if {$mask & (1 << $s)} {
            set mu [expr {$mu & [lindex $conn $s]}]
            set ma [expr {$ma | [lindex $conn $s]}]
            incr pc
        }
    }
    set must_of($mask) $mu
    set may_of($mask) $ma
    set pop6($mask) $pc
}

set pop4 {0 1 1 2 1 2 2 3 1 2 2 3 2 3 3 4}

array set cell {}
set dom {}
set traces {}
set idx 0
foreach line $lines {
    foreach ch [split $line ""] {
        set cell($idx) $ch
        if {$ch eq "#"} {
            lappend dom 0
        } elseif {$ch eq "."} {
            lappend dom 63
            lappend traces $idx
        } else {
            lappend dom [expr {1 << [dict get $shape_id $ch]}]
            lappend traces $idx
        }
        incr idx
    }
}

set n $idx
set nt [llength $traces]
set nbrs [lrepeat $n {}]
for {set r 0} {$r < $H} {incr r} {
    for {set c 0} {$c < $W} {incr c} {
        set i [expr {$r*$W + $c}]
        set nb {}
        foreach {dr dc} {-1 0 0 1 1 0 0 -1} {
            set nr [expr {$r + $dr}]
            set nc [expr {$c + $dc}]
            if {$nr < 0 || $nr >= $H || $nc < 0 || $nc >= $W} {
                lappend nb -1
            } else {
                set j [expr {$nr*$W + $nc}]
                if {$cell($j) eq "#"} {
                    lappend nb -1
                } else {
                    lappend nb $j
                }
            }
        }
        lset nbrs $i $nb
    }
}

set q {}
for {set i 0} {$i < $n} {incr i} {
    if {[lindex $dom $i] != 0} { lappend q $i }
}
propagate $q

set amb {}
foreach i $traces {
    if {$pop6([lindex $dom $i]) > 1} { lappend amb $i }
}

set mark [lrepeat $n 0]
set gen 0

if {[prune]} { dfs }

set total 0
for {set r 0} {$r < $H} {incr r} {
    for {set c 0} {$c < $W} {incr c} {
        set i [expr {$r*$W + $c}]
        set d [lindex $dom $i]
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
