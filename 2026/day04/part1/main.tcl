#!/usr/bin/env tclsh

proc period {chars} {
    set n [llength $chars]

    for {set k 1} {$k <= $n} {incr k} {
        set pat {}
        set ok 1

        for {set i 0} {$i < $n} {incr i} {
            set ch [lindex $chars $i]
            if {$ch eq "?"} continue

            set p [expr {$i % $k}]
            if {[dict exists $pat $p] && [dict get $pat $p] ne $ch} {
                set ok 0
                break
            }
            dict set pat $p $ch
        }
        if {$ok} { return $k }
    }
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set res 0
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue
    incr res [period [split $line ""]]
}
puts $res
