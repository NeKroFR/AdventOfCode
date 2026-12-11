#!/usr/bin/env tclsh
#
# Each robot is isolated in its own component so it's an independent small automaton.
# A* searches the product of those automata.

proc step {state d} {
    global trans

    set ns {}
    set i 0
    foreach s $state {
        lappend ns [lindex $trans($i) [expr {$s*4 + $d}]]
        incr i
    }
    return $ns
}

proc heur {state} {
    global dist

    set m 0
    set i 0
    foreach s $state {
        set d [lindex $dist($i) $s]
        if {$d > $m} { set m $d }
        incr i
    }
    return $m
}

proc solve {region} {
    global H W grid trans dist start goal nrobots

    set grid $region
    set H [llength $grid]
    set W [string length [lindex $grid 0]]

    array unset seen
    array unset trans
    array unset dist
    array unset start
    array unset goal
    set nrobots 0

    for {set r 0} {$r < $H} {incr r} {
        for {set c 0} {$c < $W} {incr c} {
            set v [expr {$r*$W + $c}]
            if {[string index [lindex $grid $r] $c] eq "#"} continue
            if {[info exists seen($v)]} continue

            set comp {}
            set q [list $v]
            set seen($v) 1
            set head 0
            while {$head < [llength $q]} {
                set x [lindex $q $head]
                incr head
                lappend comp $x
                set xr [expr {$x / $W}]
                set xc [expr {$x % $W}]
                foreach {dr dc} {-1 0 1 0 0 -1 0 1} {
                    set nr [expr {$xr + $dr}]
                    set nc [expr {$xc + $dc}]
                    if {$nr < 0 || $nr >= $H || $nc < 0 || $nc >= $W} continue
                    set u [expr {$nr*$W + $nc}]
                    if {[info exists seen($u)]} continue
                    if {[string index [lindex $grid $nr] $nc] eq "#"} continue
                    set seen($u) 1
                    lappend q $u
                }
            }

            set robot -1
            set shelter -1
            foreach x $comp {
                set ch [string index [lindex $grid [expr {$x / $W}]] [expr {$x % $W}]]
                if {$ch eq "@"} { set robot $x }
                if {$ch eq "S"} { set shelter $x }
            }
            if {$robot < 0} continue

            set rid $nrobots
            set loc [dict create]
            set i 0
            foreach x $comp {
                dict set loc $x $i
                incr i
            }
            set size [llength $comp]

            set tr [lrepeat [expr {$size*4}] 0]
            for {set s 0} {$s < $size} {incr s} {
                set x [lindex $comp $s]
                set xr [expr {$x / $W}]
                set xc [expr {$x % $W}]
                set d 0
                foreach {dr dc} {-1 0 1 0 0 -1 0 1} {
                    set nr [expr {$xr + $dr}]
                    set nc [expr {$xc + $dc}]
                    if {$nr < 0 || $nr >= $H || $nc < 0 || $nc >= $W ||
                        [string index [lindex $grid $nr] $nc] eq "#"} {
                        set t $s
                    } else {
                        set t [dict get $loc [expr {$nr*$W + $nc}]]
                    }
                    lset tr [expr {$s*4 + $d}] $t
                    incr d
                }
            }
            set trans($rid) $tr

            set gl [dict get $loc $shelter]
            set dl [lrepeat $size -1]
            lset dl $gl 0
            set q [list $gl]
            set head 0
            while {$head < [llength $q]} {
                set s [lindex $q $head]
                incr head
                set d [expr {[lindex $dl $s] + 1}]
                for {set k 0} {$k < 4} {incr k} {
                    set t [lindex $tr [expr {$s*4 + $k}]]
                    if {$t != $s && [lindex $dl $t] < 0} {
                        lset dl $t $d
                        lappend q $t
                    }
                }
            }
            set dist($rid) $dl
            set start($rid) [dict get $loc $robot]
            set goal($rid) $gl

            incr nrobots
        }
    }

    set startlist {}
    set goallist {}
    for {set i 0} {$i < $nrobots} {incr i} {
        lappend startlist $start($i)
        lappend goallist $goal($i)
    }

    set start_key $startlist

    set states [list $startlist]
    set gvals [list 0]
    set hvals [list [heur $startlist]]
    set best [dict create $start_key 0]

    array unset buckets
    array unset bhead
    set h0 [heur $startlist]
    set buckets($h0) [list 0]
    set bhead($h0) 0
    set cur_f $h0

    while {1} {
        while {![info exists buckets($cur_f)] ||
               $bhead($cur_f) >= [llength $buckets($cur_f)]} {
            if {[info exists buckets($cur_f)]} {
                unset buckets($cur_f)
                unset bhead($cur_f)
            }
            incr cur_f
        }

        set id [lindex $buckets($cur_f) $bhead($cur_f)]
        incr bhead($cur_f)
        set g [lindex $gvals $id]
        if {$cur_f != $g + [lindex $hvals $id]} continue

        set state [lindex $states $id]
        if {$state eq $goallist} { return $g }

        for {set d 0} {$d < 4} {incr d} {
            set ns [step $state $d]
            set nkey $ns
            set ng [expr {$g + 1}]

            if {[dict exists $best $nkey]} {
                set nid [dict get $best $nkey]
                if {$ng >= [lindex $gvals $nid]} continue
                lset gvals $nid $ng
            } else {
                set nid [llength $states]
                lappend states $ns
                lappend gvals $ng
                dict set best $nkey $nid

                set h 0
                set i 0
                foreach s $ns {
                    set dv [lindex $dist($i) $s]
                    if {$dv > $h} { set h $dv }
                    incr i
                }
                lappend hvals $h
            }

            set nf [expr {$ng + [lindex $hvals $nid]}]
            if {![info exists buckets($nf)]} {
                set buckets($nf) {}
                set bhead($nf) 0
            }
            lappend buckets($nf) $nid
        }
    }
    return -1
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set regions {}
set cur {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} {
        if {[llength $cur]} {
            lappend regions $cur
            set cur {}
        }
    } else {
        lappend cur $line
    }
}
if {[llength $cur]} { lappend regions $cur }

set res 1
foreach region $regions {
    set res [expr {$res * [solve $region]}]
}
puts $res
