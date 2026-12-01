#!/usr/bin/env tclsh

proc getprod {list {n 3}} {
    foreach val $list {dict incr h $val}
    set h [lsort -stride 2 -integer -index 1 -increasing $h]

    set prod 1
    foreach {val count} [lrange $h 0 [expr {2*$n - 1}]] {
        set prod [expr {$prod * $val}]
    }
    return $prod
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set values [regexp -all -inline {[^\s,]+} $input]
puts [getprod $values]
