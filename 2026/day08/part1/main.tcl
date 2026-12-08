#!/usr/bin/env tclsh

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

regexp {Seed: (\S+)} $input -> seed
regexp {Password start: (\d+)} $input -> start
regexp {Password length: (\d+)} $input -> plen

set s $seed
set n 0
while {[string length $s] < $start + $plen - 1} {
    incr n
    set part [string range $s [expr {$n - 1}] [expr {2*$n - 2}]]
    append s [string reverse $part]
}
puts [string range $s [expr {$start - 1}] [expr {$start + $plen - 2}]]
