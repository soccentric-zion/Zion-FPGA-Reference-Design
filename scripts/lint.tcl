# lint.tcl — cheap static checks for the Tcl/XDC in this repository.
#
# Usage: tclsh scripts/lint.tcl FILE...
#
# There is no way to fully parse these files without Vivado (the commands only
# exist inside it), so this checks what plain Tcl can tell us:
#   - the file is a complete script (`info complete`: braces, brackets and
#     quotes balance), which catches the classic broken edit;
#   - it ends with a newline and uses LF, not CRLF;
#   - it contains no stray tabs (the XDCs are aligned with spaces only).
#
# Exits non-zero on the first file that fails, listing every problem found for it.

if {[llength $argv] == 0} {
    puts stderr "usage: tclsh scripts/lint.tcl FILE..."
    exit 2
}

set failed 0

foreach file $argv {
    if {![file isfile $file]} {
        puts stderr "FAIL $file: no such file"
        set failed 1
        continue
    }

    set fh [open $file r]
    fconfigure $fh -translation binary
    set data [read $fh]
    close $fh

    set problems {}

    # info complete is the only real "syntax" check available here.
    set complete [info complete $data]
    if {!$complete} {
        lappend problems "unbalanced braces/brackets/quotes (info complete returns 0)"
    }

    if {[string first "\r\n" $data] >= 0} {
        lappend problems "CRLF line endings"
    }

    if {$data ne "" && [string index $data end] ne "\n"} {
        lappend problems "missing trailing newline"
    }

    if {[string first "\t" $data] >= 0} {
        lappend problems "contains tab characters (indent with spaces)"
    }

    if {[llength $problems] == 0} {
        puts "ok   $file"
    } else {
        puts stderr "FAIL $file"
        foreach p $problems {
            puts stderr "       - $p"
        }
        set failed 1
    }
}

exit $failed
