#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set grid {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue
    lappend grid $line
}

set rows [llength $grid]
set cols [string length [lindex $grid 0]]
set res 0

for {set r 0} {$r < $rows} {incr r} {
    set top [lindex $grid $r]
    for {set c 0} {$c < $cols} {incr c} {
        if {[string index $top $c] ne "#"} continue

        set max [expr {min($rows - $r, $cols - $c)}]
        for {set s 1} {$s < $max} {incr s} {
            if {
                [string index $top [expr {$c + $s}]] eq "#" &&
                [string index [lindex $grid [expr {$r + $s}]] $c] eq "#" &&
                [string index [lindex $grid [expr {$r + $s}]] [expr {$c + $s}]] eq "#"
            } {
                incr res
            }
        }
    }
}
puts $res
