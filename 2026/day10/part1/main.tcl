#!/usr/bin/env tclsh

proc bfs {rows H W start} {
    set n [expr {$H * $W}]
    set dist [lrepeat $n -1]
    lset dist $start 0
    set q [list $start]
    set head 0

    while {$head < [llength $q]} {
        set v [lindex $q $head]
        incr head
        set r [expr {$v / $W}]
        set c [expr {$v % $W}]
        set d [expr {[lindex $dist $v] + 1}]

        foreach {dr dc} {-1 0 0 1 1 0 0 -1} {
            set nr [expr {$r + $dr}]
            set nc [expr {$c + $dc}]
            if {$nr < 0 || $nr >= $H || $nc < 0 || $nc >= $W} continue

            set u [expr {$nr * $W + $nc}]
            if {[lindex $dist $u] >= 0} continue
            if {[string index [lindex $rows $nr] $nc] eq "#"} continue

            lset dist $u $d
            lappend q $u
        }
    }
    return $dist
}

proc min_assign {costs n} {
    set size [expr {1 << $n}]
    set inf 1000000000
    set dp [lrepeat $size $inf]
    lset dp 0 0

    for {set mask 0} {$mask < $size} {incr mask} {
        set base [lindex $dp $mask]
        if {$base == $inf} continue

        set k 0
        for {set t $mask} {$t} {set t [expr {$t >> 1}]} {
            incr k [expr {$t & 1}]
        }
        if {$k == $n} continue

        set row [lindex $costs $k]
        for {set j 0} {$j < $n} {incr j} {
            if {$mask & (1 << $j)} continue
            set c [lindex $row $j]
            if {$c < 0} continue

            set nm [expr {$mask | (1 << $j)}]
            set val [expr {$base + $c}]
            if {$val < [lindex $dp $nm]} {
                lset dp $nm $val
            }
        }
    }

    return [lindex $dp [expr {$size - 1}]]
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

foreach rows $regions {
    set H [llength $rows]
    set W [string length [lindex $rows 0]]
    set robots {}
    set shelters {}

    for {set r 0} {$r < $H} {incr r} {
        set row [lindex $rows $r]
        for {set c 0} {$c < $W} {incr c} {
            set ch [string index $row $c]
            if {$ch eq "@"} { lappend robots $r $c }
            if {$ch eq "S"} { lappend shelters $r $c }
        }
    }

    set costs {}
    foreach {r c} $robots {
        set dist [bfs $rows $H $W [expr {$r * $W + $c}]]
        set row {}
        foreach {sr sc} $shelters {
            lappend row [lindex $dist [expr {$sr * $W + $sc}]]
        }
        lappend costs $row
    }

    set n [expr {[llength $shelters] / 2}]
    set res [expr {$res * [min_assign $costs $n]}]
}
puts $res
