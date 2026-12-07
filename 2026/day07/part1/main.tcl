#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set pos [dict create]
set rel {}
set mids {}
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue

    set p [split $line]
    set name [lindex $p 0]

    if {[lindex $p 2] eq "between"} {
        lappend mids [list $name [lindex $p 3] [lindex $p 5]]
    } elseif {[lindex $p 1] eq "is" && [lindex $p 2] eq "at"} {
        lassign [split [lindex $p 3] ","] x y
        dict set pos $name [list $x $y]
    } else {
        lassign [split [lindex $p 2] ","] dx dy
        lappend rel [list $name [lindex $p 4] $dx $dy]
    }
}

# Follow instructions forward until SHOVEL is known
set changed 1
while {$changed && ![dict exists $pos SHOVEL]} {
    set changed 0

    foreach r $rel {
        lassign $r t b dx dy
        if {[dict exists $pos $b] && ![dict exists $pos $t]} {
            lassign [dict get $pos $b] x y
            dict set pos $t [list [expr {$x + $dx}] [expr {$y + $dy}]]
            set changed 1
        }
    }

    foreach m $mids {
        lassign $m t a b
        if {[dict exists $pos $a] && [dict exists $pos $b] && ![dict exists $pos $t]} {
            lassign [dict get $pos $a] ax ay
            lassign [dict get $pos $b] bx by
            dict set pos $t [list [expr {($ax + $bx) / 2}] [expr {($ay + $by) / 2}]]
            set changed 1
        }
    }
}

lassign [dict get $pos SHOVEL] x y
puts "$x,$y"
