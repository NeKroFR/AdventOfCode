#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set acc 2026

foreach line [split [string trimright $input "\n"] "\n"] {
    if {$line eq ""} continue

    if {[regexp {^acc = acc \+ (-?\d+)(?: if acc ([<>]) (-?\d+))?$} $line -> x op lim]} {
        if {$op eq "" || ($op eq "<" && $acc < $lim) || ($op eq ">" && $acc > $lim)} {
            incr acc $x
        }
    } elseif {[regexp {^acc = (-?\d+) - acc(?: if acc ([<>]) (-?\d+))?$} $line -> x op lim]} {
        if {$op eq "" || ($op eq "<" && $acc < $lim) || ($op eq ">" && $acc > $lim)} {
            set acc [expr {$x - $acc}]
        }
    }
}
puts $acc
