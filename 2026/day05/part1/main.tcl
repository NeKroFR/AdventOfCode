#!/usr/bin/env tclsh

# Apply a single button to the displayed value
proc press {v b} {
    if {$b eq "oct"} {
        return [format %o $v]
    }
    if {$b eq "bksp"} {
        if {[string length $v] <= 1} { return 0 }
        return [string range $v 0 end-1]
    }
    if {[string index $b 0] eq "*"} {
        return [expr {$v * [string range $b 1 end]}]
    }
    if {[string index $b 0] eq "/"} {
        return [expr {$v / [string range $b 1 end]}]
    }
    # A->B: replace every A with B
    set p [string first "->" $b]
    if {$p >= 0} {
        set from [string range $b 0 [expr {$p - 1}]]
        set to [string range $b [expr {$p + 2}] end]
        return [string map [list $from $to] $v]
    }
    if {$v eq "0"} { return $b }
    return "$v$b"
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set buttons {}
foreach {all b} [regexp -all -inline {\[([^]]+)\]} $input] {
    lappend buttons $b
}

set seen [dict create 0 1]
set curr {0}
for {set step 0} {$step < 3} {incr step} {
    set next {}

    foreach v $curr {
        foreach b $buttons {
            set nv [press $v $b]
            if {![dict exists $seen $nv]} {
                dict set seen $nv 1
                lappend next $nv
            }
        }
    }
    set curr $next
}

set res 0
dict for {v _} $seen {
    incr res $v
}
puts $res
