#!/usr/bin/env tclsh
# Each location is two unknowns (x, y) and every instruction is a linear equation.
# Solve the sparse system because propagation alone gets stuck in cycles.

proc nid {name} {
    global id nn
    if {![dict exists $id $name]} {
        dict set id $name $nn
        incr nn
    }
    return [dict get $id $name]
}

proc addeq {coeffs val} {
    global eqs rhs occ neq
    set d [dict create]
    foreach {v c} $coeffs { dict set d $v $c }
    set eqs($neq) $d
    set rhs($neq) $val
    dict for {v c} $d { lappend occ($v) $neq }
    incr neq
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set id [dict create]
set nn 0
set neq 0
array set eqs {}
array set rhs {}
array set occ {}

# Turn every instruction into an (x, y) equation
foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue

    set p [split $line]
    set t [nid [lindex $p 0]]
    if {[lindex $p 2] eq "between"} {
        set a [nid [lindex $p 3]]
        set b [nid [lindex $p 5]]
        addeq [list [expr {2*$t}] 2 [expr {2*$a}] -1 [expr {2*$b}] -1] 0
        addeq [list [expr {2*$t+1}] 2 [expr {2*$a+1}] -1 [expr {2*$b+1}] -1] 0
    } elseif {[lindex $p 1] eq "is" && [lindex $p 2] eq "at"} {
        lassign [split [lindex $p 3] ","] x y
        addeq [list [expr {2*$t}] 1] $x
        addeq [list [expr {2*$t+1}] 1] $y
    } else {
        set b [nid [lindex $p 4]]
        lassign [split [lindex $p 2] ","] dx dy
        addeq [list [expr {2*$t}] 1 [expr {2*$b}] -1] $dx
        addeq [list [expr {2*$t+1}] 1 [expr {2*$b+1}] -1] $dy
    }
}

# Sparse elimination (direct method): https://courses.csail.mit.edu/18.337/2004/book/Lecture_05-Sparse_Linear_Algebra.pdf
set pv {}
set pe {}
set pr {}
for {set v 0} {$v < 2*$nn} {incr v} {
    set ei -1
    foreach e $occ($v) {
        if {[dict exists $eqs($e) $v]} { set ei $e; break }
    }
    if {$ei < 0} continue

    set d $eqs($ei)
    set a [expr {double([dict get $d $v])}]
    set nd [dict create]
    dict for {k c} $d { dict set nd $k [expr {$c / $a}] }
    set r [expr {$rhs($ei) / $a}]

    foreach e $occ($v) {
        if {$e == $ei || ![dict exists $eqs($e) $v]} continue

        set de $eqs($e)
        set c [dict get $de $v]

        dict for {k val} $nd {
            set old 0.0
            if {[dict exists $de $k]} { set old [dict get $de $k] }
            set nv [expr {$old - $c * $val}]

            if {abs($nv) < 1e-9} {
                if {[dict exists $de $k]} { dict unset de $k }
            } else {
                if {![dict exists $de $k]} { lappend occ($k) $e }
                dict set de $k $nv
            }
        }
        set eqs($e) $de
        set rhs($e) [expr {$rhs($e) - $c * $r}]
    }

    lappend pv $v
    lappend pe $nd
    lappend pr $r
    set eqs($ei) [dict create]
}

# Back-substitute to recover the values
set sol [dict create]
for {set i [expr {[llength $pv] - 1}]} {$i >= 0} {incr i -1} {
    set v [lindex $pv $i]
    set s [lindex $pr $i]

    dict for {k c} [lindex $pe $i] {
        if {$k != $v && [dict exists $sol $k]} {
            set s [expr {$s - $c * [dict get $sol $k]}]
        }
    }
    dict set sol $v $s
}
set ix [dict get $id X]
set x [expr {round([dict get $sol [expr {2*$ix}]])}]
set y [expr {round([dict get $sol [expr {2*$ix+1}]])}]
puts "$x,$y"
