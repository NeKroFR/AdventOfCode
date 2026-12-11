#!/usr/bin/env tclsh
#
# Work backwards from 2026, each instruction maps intervals of inputs to
# intervals of outputs so we just conditionally split the interval at their threshold

proc intersect {S lo hi} {
    set out {}
    foreach {a b} $S {
        if {$a < $lo} { set a $lo }
        if {$b > $hi} { set b $hi }
        if {$a <= $b} { lappend out $a $b }
    }
    return $out
}

proc shift {S x} {
    set out {}
    foreach {a b} $S {
        lappend out [expr {$a - $x}] [expr {$b - $x}]
    }
    return $out
}

proc reflect {S x} {
    set out {}
    for {set i [expr {[llength $S] - 2}]} {$i >= 0} {incr i -2} {
        set a [lindex $S $i]
        set b [lindex $S [expr {$i + 1}]]
        lappend out [expr {$x - $b}] [expr {$x - $a}]
    }
    return $out
}

proc union {A B} {
    set out {}
    set last_hi ""

    set i 0
    set j 0
    set na [llength $A]
    set nb [llength $B]

    while {$i < $na || $j < $nb} {
        if {$j >= $nb || ($i < $na && [lindex $A $i] <= [lindex $B $j])} {
            set lo [lindex $A $i]
            set hi [lindex $A [expr {$i + 1}]]
            incr i 2
        } else {
            set lo [lindex $B $j]
            set hi [lindex $B [expr {$j + 1}]]
            incr j 2
        }

        if {$last_hi ne "" && $lo <= $last_hi + 1} {
            if {$hi > $last_hi} { lset out end $hi }
        } else {
            lappend out $lo $hi
        }
        set last_hi $hi
    }
    return $out
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set prog {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue

    if {[regexp {^acc = acc \+ (-?\d+)(?: if acc ([<>]) (-?\d+))?$} $line -> x op y]} {
        lappend prog [list add $x $op $y]
    } elseif {[regexp {^acc = (-?\d+) - acc(?: if acc ([<>]) (-?\d+))?$} $line -> x op y]} {
        lappend prog [list sub $x $op $y]
    }
}

set INF 1000000000000000000
set S [list 2026 2026]

for {set i [expr {[llength $prog] - 1}]} {$i >= 0} {incr i -1} {
    lassign [lindex $prog $i] typ x op y

    if {$op eq ""} {
        if {$typ eq "add"} {
            set S [shift $S $x]
        } else {
            set S [reflect $S $x]
        }
        continue
    }

    if {$typ eq "add"} {
        set tr [shift $S $x]
    } else {
        set tr [reflect $S $x]
    }

    if {$op eq "<"} {
        set S [union [intersect $S $y $INF] [intersect $tr -$INF [expr {$y - 1}]]]
    } else {
        set S [union [intersect $S -$INF $y] [intersect $tr [expr {$y + 1}] $INF]]
    }
}

set res 0
foreach {a b} $S {
    incr res [expr {$b - $a + 1}]
}
puts $res
