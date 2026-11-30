# Validate the ROM and pad it to the default ISIZE of 1024 words.
{
    sub(/^[ \t\r\v\f]+/, "")
    sub(/[ \t\r\v\f]+$/, "")
    if ($0 == "") next
    if (length($0) != 8 || $0 ~ /[^0-9a-fA-F]/) {
        print FILENAME ":" FNR ": expected an 8-digit hexadecimal instruction" > "/dev/stderr"
        failed = 1
        exit 1
    }
    if (++count > 1024) {
        print "program exceeds configured memory size (1024)" > "/dev/stderr"
        failed = 1
        exit 1
    }
    print
}
END {
    if (!failed) for (; count < 1024; count++) print "00000013"
}
