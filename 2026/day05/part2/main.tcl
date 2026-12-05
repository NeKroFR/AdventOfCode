#!/usr/bin/env tclsh

# Apply a single button (ignore it if the result has more than 4 digits)
proc press {v b} {
    switch -regexp -- $b {
        {^oct$} {
            set nv [format %o $v]
        }
        {^bksp$} {
            if {[string length $v] <= 1} {
                set nv 0
            } else {
                set nv [string range $v 0 end-1]
            }
        }
        {^[*]} {
            set nv [expr {$v * [string range $b 1 end]}]
        }
        {^[/]} {
            set nv [expr {$v / [string range $b 1 end]}]
        }
        {->} {
            set p [string first "->" $b]
            set from [string range $b 0 [expr {$p - 1}]]
            set to [string range $b [expr {$p + 2}] end]
            set nv [string map [list $from $to] $v]
        }
        default {
            if {$v eq "0"} {
                set nv $b
            } else {
                set nv "$v$b"
            }
        }
    }

    if {[string length $nv] > 4} { return $v }
    return $nv
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set buttons {}
foreach {all b} [regexp -all -inline {\[([^]]+)\]} $input] {
    lappend buttons $b
}

# BFS
set seen [dict create 0 1]
set queue {0}
for {set i 0} {$i < [llength $queue]} {incr i} {
    set v [lindex $queue $i]

    foreach b $buttons {
        set nv [press $v $b]
        if {![dict exists $seen $nv]} {
            dict set seen $nv 1
            lappend queue $nv
        }
    }
}

set res 0
dict for {v _} $seen {
    incr res $v
}
puts $res
