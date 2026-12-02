#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set prog [regsub -all {\s+} $input ""]
set curr 0
set total 0

foreach c [split $prog ""] {
    switch -- $c {
        r { set target 0 }
        o { set target 1 }
        y { set target 2 }
        g { set target 3 }
        b { set target 4 }
        v { set target 5 }
        default { error }
    }

    # Steps forward to the NEXT waypoint of that color
    set dist [expr {($target - $curr) % 6}]
    if {$dist == 0} {
        set dist 6
    }
    incr total $dist
    set curr $target
}
puts $total
