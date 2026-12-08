# rtl/firmware.hex (1 byte per baris) -> build/firmware32.hex
# (1 word 32-bit per baris, little-endian). firmware.hex tidak diubah.
# Dijalankan dari folder utama proyek.
file mkdir build
set fh [open "rtl/firmware.hex" r]
set fw_bytes [regexp -all -inline {\S+} [read $fh]]
close $fh
set fh [open "build/firmware32.hex" w]
foreach {b0 b1 b2 b3} $fw_bytes {
    set word ""
    foreach b [list $b3 $b2 $b1 $b0] {
        if {$b eq ""} { set b "00" }
        append word $b
    }
    puts $fh $word
}
close $fh
