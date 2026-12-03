#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set trees {}
set pts {}

set r 0
foreach row [split [string trimright $input "\n"] "\n"] {
    if {$row eq ""} continue

    set c 0
    foreach ch [split $row ""] {
        if {$ch eq "#"} {
            dict set trees "$r,$c" 1
            lappend pts $r $c
        }
        incr c
    }
    incr r
}
set res 0
set n [llength $pts]

# Each tree pair could be a diagonal so
# we rotate it by 90° to get the other two corners
for {set i 0} {$i < $n} {incr i 2} {
    set r1 [lindex $pts $i]
    set c1 [lindex $pts [expr {$i + 1}]]

    for {set j [expr {$i + 2}]} {$j < $n} {incr j 2} {
        set r2 [lindex $pts $j]
        set c2 [lindex $pts [expr {$j + 1}]]

        set dr [expr {$r2 - $r1}]
        set dc [expr {$c2 - $c1}]

        # Diagonal must have integer midpoint and half-vector
        if {($dr + $dc) % 2} continue

        # Every square is found twice (once per diagonal)
        set r3 [expr {($r1 + $r2 - $dc) / 2}]
        set c3 [expr {($c1 + $c2 + $dr) / 2}]
        set r4 [expr {($r1 + $r2 + $dc) / 2}]
        set c4 [expr {($c1 + $c2 - $dr) / 2}]

        if {[dict exists $trees "$r3,$c3"] && [dict exists $trees "$r4,$c4"]} {
            incr res
        }
    }
}
puts [expr {$res / 2}]
