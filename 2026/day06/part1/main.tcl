#!/usr/bin/env tclsh

proc bfs {start} {
    global adj maxd
    array unset dist
    set dist($start) 0
    set q [list $start]

    for {set i 0} {$i < [llength $q]} {incr i} {
        set v [lindex $q $i]
        set d $dist($v)
        if {$d > $maxd($v)} { set maxd($v) $d }

        foreach w $adj($v) {
            if {![info exists dist($w)]} {
                set dist($w) [expr {$d + 1}]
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

# Corners are the degree-2 lights, the middle
# minimizes its farthest corner
array set maxd {}
set corners {}
foreach id [array names adj] {
    set maxd($id) 0
    if {[llength $adj($id)] == 2} {
        lappend corners $id
    }
}

foreach c $corners {
    bfs $c
}

set best 1000000
set res ""
foreach id [array names adj] {
    if {$maxd($id) < $best} {
        set best $maxd($id)
        set res $id
    }
}
puts $res
