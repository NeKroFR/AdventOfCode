#!/usr/bin/env tclsh

proc getchar {seed p} {
    set m [string length $seed]

    # Trace a position back through the step that created it
    while {$p > $m} {
        set lo 1
        set hi 1
        while {$m + $hi*($hi + 1)/2 < $p} {
            set hi [expr {$hi * 2}]
        }

        while {$lo < $hi} {
            set mid [expr {($lo + $hi) / 2}]
            if {$m + $mid*($mid + 1)/2 >= $p} {
                set hi $mid
            } else {
                set lo [expr {$mid + 1}]
            }
        }
        set n $lo
        set before [expr {$m + ($n - 1)*$n/2}]
        set k [expr {$p - $before}]
        set p [expr {2*$n - $k}]
    }

    return [string index $seed [expr {$p - 1}]]
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

regexp {Seed: (\S+)} $input -> seed
regexp {Password start: (\d+)} $input -> start
regexp {Password length: (\d+)} $input -> plen

set start [expr {$start + 100000000000000}]
set pw ""
for {set i 0} {$i < $plen} {incr i} {
    append pw [getchar $seed [expr {$start + $i}]]
}
puts $pw
