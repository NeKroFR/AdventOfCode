#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set prog [regsub -all {\s+} $input ""]
set curr 0
set total 0
set left {}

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
    dict incr left $target
}

# Use the furthest available instruction each time
while {[dict size $left] > 0} {
    for {set k 0} {$k < 6} {incr k} {

        set target [expr {($curr - $k + 6) % 6}]
        
        if {[dict exists $left $target]} {
            incr total [expr {6 - $k}]
            set curr $target

            dict incr left $target -1
            if {[dict get $left $target] == 0} {
                dict unset left $target
            }
            break
        }
    }
}
puts $total
