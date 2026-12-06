#!/usr/bin/env tclsh

proc bfs {start name} {
    global adj
    upvar 1 $name d
    array unset d
    set d($start) 0
    set q [list $start]

    for {set i 0} {$i < [llength $q]} {incr i} {
        set v [lindex $q $i]
        set nd [expr {$d($v) + 1}]

        foreach w $adj($v) {
            if {![info exists d($w)]} {
                set d($w) $nd
                lappend q $w
            }
        }
    }
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

array set adj {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue

    lassign [split $line "-"] a rest
    foreach b [split $rest ","] {
        lappend adj($a) $b
        lappend adj($b) $a
    }
}

set corners {}
foreach v [array names adj] {
    if {[llength $adj($v)] == 2} {
        lappend corners $v
    }
}

# Distances to two adjacent corners give every light an (x, y)
set A [lindex $corners 0]
bfs $A da

set maxA 0
foreach v [array names adj] {
    if {$da($v) > $maxA} { set maxA $da($v) }
}
set L [expr {$maxA / 2}]

set B ""
foreach v $corners {
    if {$v ne $A && $da($v) == $L} {
        set B $v
        break
    }
}
bfs $B db

array set cx {}
array set cy {}
foreach v [array names adj] {
    set cx($v) [expr {($da($v) - $db($v) + $L) / 2}]
    set cy($v) [expr {($da($v) + $db($v) - $L) / 2}]
}

set t1 {47 30}
set t2 {29 59}
set t3 {56 35}
set want 2026
lassign $t1 t1x t1y
lassign $t2 t2x t2y
lassign $t3 t3x t3y

# Try all rotations/reflections then translate so ID 1 lands on t1
set transforms {
    {1 0 0 1}
    {0 -1 1 0}
    {-1 0 0 -1}
    {0 1 -1 0}
    {-1 0 0 1}
    {1 0 0 -1}
    {0 1 1 0}
    {0 -1 -1 0}
}

foreach tr $transforms {
    lassign $tr a b c d

    set x1 [expr {$a*$cx(1) + $b*$cy(1)}]
    set y1 [expr {$c*$cx(1) + $d*$cy(1)}]
    set ox [expr {$t1x - $x1}]
    set oy [expr {$t1y - $y1}]

    set x2 [expr {$a*$cx(2) + $b*$cy(2) + $ox}]
    set y2 [expr {$c*$cx(2) + $d*$cy(2) + $oy}]
    if {$x2 != $t2x || $y2 != $t2y} continue

    set x3 [expr {$a*$cx(3) + $b*$cy(3) + $ox}]
    set y3 [expr {$c*$cx(3) + $d*$cy(3) + $oy}]
    if {$x3 != $t3x || $y3 != $t3y} continue

    set x [expr {$a*$cx($want) + $b*$cy($want) + $ox}]
    set y [expr {$c*$cx($want) + $d*$cy($want) + $oy}]
    break
}
puts "$x,$y"
