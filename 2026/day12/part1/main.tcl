#!/usr/bin/env tclsh
#
# Each room has one centered opening per side so every block is a 4-port node.
# We compute a room's 4x4 costs qnd then compose levels 1 through 9.

proc room_bfs {grid start} {
    global N

    set dist [lrepeat [expr {$N*$N}] -1]
    lset dist $start 0
    set q [list $start]
    set head 0

    while {$head < [llength $q]} {
        set v [lindex $q $head]
        incr head
        set r [expr {$v / $N}]
        set c [expr {$v % $N}]
        set d [expr {[lindex $dist $v] + 1}]

        foreach {dr dc} {-1 0 0 1 1 0 0 -1} {
            set nr [expr {$r + $dr}]
            set nc [expr {$c + $dc}]
            if {$nr < 0 || $nr >= $N || $nc < 0 || $nc >= $N} continue

            set u [expr {$nr*$N + $nc}]
            if {[lindex $dist $u] >= 0} continue
            if {[string index [lindex $grid $nr] $nc] eq "#"} continue

            lset dist $u $d
            lappend q $u
        }
    }
    return $dist
}

proc compose {X inName outName} {
    global ntype inter src srcidx N INF SHIFT MASK MULT
    upvar #0 $inName in
    upvar #0 $outName out

    set nt $ntype($X)
    set NN [expr {$N*$N*4}]
    set res [lrepeat 4 [lrepeat 4 $INF]]

    for {set si 0} {$si < 3} {incr si} {
        set s [lindex $src $si]
        set dist [lrepeat $NN $INF]
        lset dist $s 0

        set heap [list $s]
        set hsize 1
        set left [expr {3 - $si}]

        while {$hsize > 0} {
            set top [lindex $heap 0]
            incr hsize -1

            if {$hsize > 0} {
                set last [lindex $heap $hsize]
                set i 0
                while {1} {
                    set l [expr {2*$i + 1}]
                    if {$l >= $hsize} break
                    set r [expr {$l + 1}]
                    set k $l
                    if {$r < $hsize && [lindex $heap $r] < [lindex $heap $l]} { set k $r }
                    if {[lindex $heap $k] >= $last} break
                    lset heap $i [lindex $heap $k]
                    set i $k
                }
                lset heap $i $last
            }

            set d [expr {$top >> $SHIFT}]
            set v [expr {$top & $MASK}]
            if {$d != [lindex $dist $v]} continue

            set ti [lindex $srcidx $v]
            if {$ti > $si} {
                lset res $si $ti $d
                lset res $ti $si $d
                incr left -1
                if {$left == 0} break
            }

            set p [expr {$v & 3}]
            set base [expr {$v & ~3}]
            set row [lindex $in([lindex $nt $v]) $p]

            for {set q 0} {$q < 4} {incr q} {
                set w [lindex $row $q]
                if {$w < $INF} {
                    set nd [expr {$d + $w}]
                    set u [expr {$base + $q}]
                    if {$nd < [lindex $dist $u]} {
                        lset dist $u $nd

                        set code [expr {($nd << $SHIFT) | $u}]
                        if {$hsize < [llength $heap]} {
                            lset heap $hsize $code
                        } else {
                            lappend heap $code
                        }
                        incr hsize

                        set hi [expr {$hsize - 1}]
                        while {$hi > 0} {
                            set hp [expr {($hi - 1) / 2}]
                            set pv [lindex $heap $hp]
                            if {$pv <= $code} break
                            lset heap $hi $pv
                            set hi $hp
                        }
                        lset heap $hi $code
                    }
                }
            }

            set u [lindex $inter $v]
            if {$u >= 0} {
                set nd [expr {$d + 1}]
                if {$nd < [lindex $dist $u]} {
                    lset dist $u $nd

                    set code [expr {($nd << $SHIFT) | $u}]
                    if {$hsize < [llength $heap]} {
                        lset heap $hsize $code
                    } else {
                        lappend heap $code
                    }
                    incr hsize

                    set hi [expr {$hsize - 1}]
                    while {$hi > 0} {
                        set hp [expr {($hi - 1) / 2}]
                        set pv [lindex $heap $hp]
                        if {$pv <= $code} break
                        lset heap $hi $pv
                        set hi $hp
                    }
                    lset heap $hi $code
                }
            }
        }
    }
    set out($X) $res
}

set file [file join [file dirname [info script]] .. input.txt]
set fh [open $file]
set input [read $fh]
close $fh

set lines [split [string trimright $input "\n"] "\n"]
set types {}
set i 0

while {$i < [llength $lines]} {
    if {[regexp {Room "(.)":} [lindex $lines $i] -> name]} {
        incr i
        while {$i < [llength $lines] && [lindex $lines $i] eq ""} { incr i }

        set rlines {}
        while {$i < [llength $lines] && [lindex $lines $i] ne ""} {
            lappend rlines [lindex $lines $i]
            incr i
        }

        while {$i < [llength $lines] && [lindex $lines $i] eq ""} { incr i }

        set mlines {}
        while {$i < [llength $lines] && [lindex $lines $i] ne ""} {
            lappend mlines [lindex $lines $i]
            incr i
        }

        set rec($name) $rlines
        set mun($name) $mlines
        lappend types $name
    } else {
        incr i
    }
}

set N [llength $rec([lindex $types 0])]
set mid [expr {$N/2}]
set INF 1000000000000000000
set pr [list $mid $mid 0 [expr {$N-1}]]
set pc [list 0 [expr {$N-1}] $mid $mid]

foreach name $types {
    set nt {}
    foreach line $rec($name) {
        foreach ch [split $line ""] { lappend nt $ch $ch $ch $ch }
    }
    set ntype($name) $nt

    set mat {}
    for {set a 0} {$a < 4} {incr a} {
        set start [expr {[lindex $pr $a]*$N + [lindex $pc $a]}]
        set dist [room_bfs $mun($name) $start]

        set row {}
        for {set b 0} {$b < 4} {incr b} {
            set val [lindex $dist [expr {[lindex $pr $b]*$N + [lindex $pc $b]}]]
            if {$val < 0} { set val $INF }
            lappend row $val
        }
        lappend mat $row
    }
    set rc($name) $mat
}

set NN [expr {$N*$N*4}]
set SHIFT 0
set MULT 1
while {$MULT < $NN} {
    incr SHIFT
    set MULT [expr {$MULT*2}]
}
set MASK [expr {$MULT-1}]
set inter [lrepeat $NN -1]
for {set b 0} {$b < $N*$N} {incr b} {
    set r [expr {$b / $N}]
    set c [expr {$b % $N}]
    set base [expr {$b*4}]

    if {$c > 0} { lset inter [expr {$base+0}] [expr {($b-1)*4 + 1}] }
    if {$c < $N-1} { lset inter [expr {$base+1}] [expr {($b+1)*4 + 0}] }
    if {$r > 0} { lset inter [expr {$base+2}] [expr {($b-$N)*4 + 3}] }
    if {$r < $N-1} { lset inter [expr {$base+3}] [expr {($b+$N)*4 + 2}] }
}

set src [list \
    [expr {($mid*$N + 0)*4 + 0}] \
    [expr {($mid*$N + $N-1)*4 + 1}] \
    [expr {(0*$N + $mid)*4 + 2}] \
    [expr {(($N-1)*$N + $mid)*4 + 3}]]
set srcidx [lrepeat $NN -1]
for {set si 0} {$si < 4} {incr si} {
    lset srcidx [lindex $src $si] $si
}

set cur rc
set nxt costA
for {set level 1} {$level <= 9} {incr level} {
    foreach X $types { compose $X $cur $nxt }
    set tmp $cur
    set cur $nxt
    set nxt $tmp
}
set ans [set ${cur}(T)]
puts [lindex $ans 0 1]
