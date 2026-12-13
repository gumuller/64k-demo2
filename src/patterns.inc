# RIPTIDE / "Undercurrent"  --  160 BPM in F minor
# Each line of the order list is a four-beat bar:
# chord, drum pattern, bass phrase, instrument and effect switches.
.equ PAD, 1
.equ ARP, 2
.equ LEAD,4
.equ CRASH,8
.equ LIFT,16
.equ FAST,32
.equ EDGE,64
.equ SOLO,128
.equ Fm,0
.equ Db,1
.equ Ab,2
.equ Eb,3
.equ Cm,4
.equ Bbm,5
.equ C7,6
.equ F5,7
.section .rodata
chord_bank:             # bass / four upper voices, in MIDI notes
    .byte 29, 53,56,60,63
    .byte 25, 49,53,56,60
    .byte 32, 51,56,60,63
    .byte 27, 51,55,58,65
    .byte 24, 48,51,55,58
    .byte 34, 53,58,61,65
    .byte 24, 52,55,58,64
    .byte 29, 53,60,65,72
kit:                    # bit 0 is the first 16th. kick/snare/hats/open/ghost
    .short 0,0,0,0,0
    .short 0x0001,0,0,0,0
    .short 0x0101,0x1010,0x4444,0,0
    .short 0x0101,0x1010,0x5555,0x4000,0x0080
    .short 0x0401,0x1010,0x7777,0x0444,0x2080    # rolling break
    .short 0x0481,0x1010,0xdddd,0x4044,0x0140
    .short 0x4201,0x1010,0x77dd,0x4404,0x0840
    .short 0x0905,0x5090,0x7755,0x0444,0x8020
    .short 0x1111,0x1010,0x5555,0x4444,0
    .short 0x1111,0x1010,0xdddd,0x4444,0x8200
    .short 0x0111,0x5510,0x55dd,0x0444,0xa800
    .short 0x0011,0xf510,0x0555,0x0044,0x0a00
    .short 0x0001,0x0100,0x4444,0x4000,0x0080    # half-time
    .short 0x0041,0x0100,0x5555,0x4004,0x0820
    .short 0x0101,0x5555,0x5555,0x4444,0xaaaa
    .short 0x0001,0x0fff,0x0fff,0,0
    .short 0x0401,0x1010,0xdf77,0x4444,0x20c0
    .short 0x4421,0x5010,0x7d77,0x0444,0x8800
    .short 0x0081,0x0010,0x0555,0x0004,0
    .short 0x4111,0x1010,0xffff,0x0444,0x8800
    .short 0x0000,0x5555,0,0,0
basslines:              # high nibble = semitone offset, low = gate length
    .zero 16
    .byte 15,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,0
    .byte 6,0,0,0, 0,0,0xc2,0, 4,0,0,0, 0x72,0,0x22,0
    .byte 3,0,0,0xc3, 0,0,0x72,0, 2,0,4,0, 0,0,0xa2,0
    .byte 6,0,0,0, 0,0,0xc2,0, 0,2,0,0xa3, 0,0,0x72,0
    .byte 2,0,0xc1,1, 0,2,0,0x73, 0,0,2,0, 0,0xc1,2,0
    .byte 0,1,2,0, 0,1,0xc2,0, 0,1,2,0, 0,1,0x72,0
    .byte 0,1,2,0, 0,1,0xc2,0, 0,1,0x71,1, 0,1,0x71,0xa1
    .byte 0,1,2,0, 0,1,0xc2,0, 0,2,0,0, 0,0,0,0
    .byte 3,0,0,0xc3, 0,0,2,0, 0,0,0,0, 0,0,0,0
    .byte 7,0,0,0, 0,0,0,0, 7,0,0,0, 0,0,0,0
notes_up: .byte 0,2,1,3, 2,1,3,2, 0,1,2,3, 2,3,1,2
# Power fifths. The same nibble encoding as the bass, one octave higher.
riff:
    .byte    2,0,1,1, 0,0,2,0, 0,1,0x33,0, 0,0,0x21,0
    .byte    3,0,0,1, 0,1,0,1, 1,0,2,0,    0,1,0x22,0
    .byte    3,0,0,0x33, 0,0,1,0, 1,1,0x52,0, 0,1,0x32,0
    .byte    2,0,1,0, 0,1,1,0, 3,0,0,0x21, 0,0,0x22,0
# Pitch increment, pitch ratio, saw level, initial level and rise ratio.
sweeps:
    .float   9400000,1.0000315,0.44,0.00052,1.0000863
    .float  14100000,1.0000189,0.64,0.00033,1.0000913
    .float 107374182,0.9999610,0.73,0.00292,1.0000605
    .float   6734144,1.0000447,0.39,0.00052,1.0000863
    .float  78600000,0.9999650,0.12,0.00238,1.0000605
    .float   7810000,1.0000289,0.16,0.00275,1.0000605
    .float   4800000,1.0000359,0.65,0.00052,1.0000863
    .float 132000000,0.9999560,0.69,0.00052,1.0000863
    .float   9400000,1.0000315,0.48,0.00052,1.0000863
    .float   7900000,1.0000407,0.54,0.00047,1.0000863
    .float   3905000,1.0000289,0.21,0.00289,1.0000605
    .float   9400000,1.0000315,0.03,0.00189,1.0000605
# Eight bars of the lead, followed by the answer in the last drop.
# Each slot is an eighth, with 1 extending the previous note.
melody:
    .byte 72,1,68,72, 0,75,1,77
    .byte 1,1,0,72, 68,1,65,68
    .byte 70,1,67,70, 0,75,1,74
    .byte 1,1,72,1, 67,68,70,0
    .byte 72,1,68,72, 0,75,1,77
    .byte 1,1,80,1, 79,1,75,0
    .byte 73,1,72,70, 1,68,1,65
    .byte 67,1,1,68, 67,64,1,0
    .byte 77,1,72,77, 0,80,1,79
    .byte 1,1,75,1, 72,1,68,0
    .byte 73,1,72,73, 0,77,1,80
    .byte 1,79,1,75, 1,70,1,0
    .byte 72,1,68,72, 0,75,1,77
    .byte 1,1,80,1, 79,1,75,0
    .byte 73,1,72,70, 1,68,1,65
    .byte 67,1,1,68, 67,64,1,0
    .byte 0

order:
    # I / transmission
    .byte Fm, 1,1,PAD+ARP+CRASH
    .byte Fm, 0,0,PAD+ARP
    .byte Db, 1,1,PAD+ARP
    .byte Eb, 0,0,PAD+ARP
    .byte Fm,12,1,PAD+ARP+CRASH
    .byte Ab,13,1,PAD+ARP
    .byte Db, 2,1,PAD+ARP+FAST
    .byte C7,11,9,PAD+ARP+FAST+LIFT
    # II / swarms
    .byte Fm, 4,3,ARP+EDGE+CRASH
    .byte Fm, 5,4,ARP+EDGE
    .byte Db, 4,3,PAD+ARP+EDGE
    .byte Eb, 6,5,PAD+ARP+EDGE
    .byte Fm, 4,3,ARP+EDGE+FAST+CRASH
    .byte Ab, 5,4,ARP+EDGE+FAST
    .byte Db, 4,3,PAD+ARP+EDGE+FAST
    .byte C7, 7,5,PAD+ARP+EDGE+FAST+LIFT
    # III / solar flare
    .byte Fm,16,5,EDGE+CRASH+SOLO
    .byte Fm, 5,4,EDGE+ARP+FAST
    .byte Db,16,3,EDGE+SOLO
    .byte Eb,17,5,EDGE+ARP+FAST
    .byte Fm,16,5,EDGE+CRASH+SOLO
    .byte Bbm,6,3,EDGE+ARP+FAST
    .byte Db, 4,4,EDGE+PAD+SOLO
    .byte C7,11,9,EDGE+PAD+LIFT
    # IV / recursion
    .byte Fm, 8,6,PAD+ARP+FAST+CRASH
    .byte Db, 8,7,PAD+ARP+FAST
    .byte Eb, 8,6,PAD+ARP+FAST
    .byte Cm, 9,7,PAD+ARP+FAST
    .byte Fm, 8,6,PAD+ARP+FAST+CRASH
    .byte Ab, 9,7,PAD+ARP+FAST
    .byte Db, 9,6,PAD+ARP+FAST
    .byte C7,10,8,PAD+ARP+FAST+LIFT
    # V / overdrive
    .byte Fm, 9,6,PAD+LEAD+CRASH+EDGE
    .byte Db, 9,7,PAD+LEAD+EDGE
    .byte Eb, 9,6,PAD+LEAD+EDGE
    .byte Cm,19,7,PAD+LEAD+EDGE
    .byte Fm, 9,6,PAD+LEAD+ARP+CRASH+EDGE
    .byte Ab, 9,7,PAD+LEAD+ARP+EDGE
    .byte Db,19,6,PAD+LEAD+ARP+EDGE
    .byte C7,18,9,PAD+LEAD+LIFT+EDGE
    # VI / rain
    .byte Db, 1,1,PAD+CRASH
    .byte Eb, 0,0,PAD+ARP
    .byte Fm, 0,1,PAD+ARP
    .byte Cm, 0,0,PAD+ARP
    .byte Db,12,1,PAD+ARP
    .byte Eb,13,1,PAD+ARP
    .byte Ab,12,1,PAD+ARP
    .byte Fm, 0,0,PAD+ARP+LIFT
    # VII / horizon
    .byte Fm, 2,10,PAD+ARP+CRASH
    .byte Db, 3,10,PAD+ARP
    .byte Eb, 2,10,PAD+ARP
    .byte Cm, 3,10,PAD+ARP+LIFT
    .byte Fm, 8, 6,PAD+ARP+FAST+CRASH
    .byte Ab, 9, 7,PAD+ARP+FAST
    .byte Db,14, 6,PAD+ARP+FAST
    .byte C7,15, 8,PAD+ARP+FAST+LIFT
    # VIII / liquid metal
    .byte Fm, 4,3,EDGE+CRASH+LEAD+PAD
    .byte Db, 5,4,EDGE+LEAD+PAD
    .byte Eb,16,3,EDGE+LEAD+PAD
    .byte Cm, 6,5,EDGE+LEAD+PAD
    .byte Fm,16,3,EDGE+LEAD+ARP+CRASH
    .byte Ab, 5,4,EDGE+LEAD+ARP
    .byte Db,16,3,EDGE+LEAD+ARP
    .byte C7, 7,5,EDGE+LEAD+LIFT
    # IX / orbit trap
    .byte Fm,16,5,EDGE+SOLO+CRASH
    .byte Fm,17,4,EDGE+ARP+FAST
    .byte Eb, 4,3,EDGE+SOLO
    .byte Fm,17,5,EDGE+ARP+FAST
    .byte Bbm,16,3,EDGE+SOLO+PAD+CRASH
    .byte Ab, 5,4,EDGE+ARP+FAST+PAD
    .byte Db,14,3,EDGE+ARP+FAST+PAD
    .byte C7,15,9,EDGE+ARP+FAST+PAD+LIFT
    # X / ignition
    .byte Fm, 9,6,EDGE+PAD+LEAD+ARP+CRASH+FAST
    .byte Ab, 9,7,EDGE+PAD+LEAD+ARP+FAST
    .byte Db,19,6,EDGE+PAD+LEAD+ARP+FAST
    .byte Eb, 9,7,EDGE+PAD+LEAD+ARP+FAST
    .byte Fm,16,3,EDGE+PAD+LEAD+ARP+CRASH+FAST
    .byte Ab,17,4,EDGE+PAD+LEAD+ARP+FAST
    .byte Db,16,3,EDGE+PAD+LEAD+ARP+FAST
    .byte C7,11,9,EDGE+PAD+LEAD+LIFT
    # XI / return
    .byte Fm, 4,2,PAD+CRASH+ARP+FAST
    .byte Db, 5,2,PAD+ARP+FAST
    .byte Eb,12,1,PAD+ARP
    .byte Cm,13,1,PAD+ARP
    .byte Db, 1,1,PAD+ARP
    .byte Eb, 0,1,PAD+ARP+LIFT
    .byte F5, 1,1,PAD+CRASH
    .byte F5, 0,0,0
.if (. - order) != 4*8*PARTS
.error "wrong song length"
.endif

# Short tom runs are specified in 32nds so the drummer can play across
# the sixteenth-note rows. Each event holds time, pitch, pan and velocity.
.macro fill bar,tick,key,pan,vel
    .short 32*\bar+\tick
    .byte \key,\pan,\vel
.endm
fills:
    fill  3, 18,53,-72, 81
    fill  3, 24,48,  0,104
    fill  3, 30,41, 65,117
    fill 11, 12,55,-73, 92
    fill 11, 14,51,-19, 62
    fill 11, 22,48, 63, 91
    fill 11, 26,43, 82, 98
    fill 15, 24,48,-73,107
    fill 15, 27,43, 30,118
    fill 15, 30,40, 77,115
    fill 19,  6,51, 74, 90
    fill 19, 12,51, 39,102
    fill 19, 18,46,-45, 93
    fill 19, 22,43,-71,112
    fill 23, 24,48,-64,108
    fill 23, 25,48,-20, 69
    fill 23, 27,43, 19,111
    fill 23, 30,40, 58,124
    fill 27, 21,51,-69,112
    fill 27, 24,48,-18, 87
    fill 27, 27,43, 47,101
    fill 27, 30,39, 73,121
    fill 31, 26,48, 65,109
    fill 31, 28,43,  0,111
    fill 31, 30,40,-65,113
    fill 35, 18,55,-84, 99
    fill 35, 21,51,-33,105
    fill 35, 25,48, 24, 97
    fill 35, 28,43, 61,110
    fill 39, 17,48, 32,116
    fill 39, 20,43,-22, 96
    fill 39, 23,40,-73,100
    fill 45, 22,51,-63, 79
    fill 45, 28,46, 60, 84
    fill 46, 19,51,-74, 66
    fill 46, 22,48,-20, 82
    fill 46, 28,44, 71,103
    fill 51, 18,55,-71,102
    fill 51, 21,51,-39, 74
    fill 51, 24,48,  0, 98
    fill 51, 27,43, 36,106
    fill 51, 30,39, 68,122
    fill 55, 24,40,-15,127
    fill 59, 12,55, 79,102
    fill 59, 14,51, 57, 78
    fill 59, 22,48,-23,108
    fill 59, 26,43,-68,112
    fill 63, 20,48, 63,113
    fill 63, 23,43,  6,117
    fill 63, 26,40,-51,124
    fill 67, 10,53,-63, 92
    fill 67, 13,48,-24, 86
    fill 67, 16,44, 33,108
    fill 67, 22,41, 69,121
    fill 71, 24,40, 16,127
    fill 75, 16,55,-69,113
    fill 75, 19,51,-40, 98
    fill 75, 22,46, 12,111
    fill 75, 25,43, 48,106
    fill 75, 28,39, 77,120
    fill 79, 24,55,-69,119
    fill 79, 25,55,-53, 95
    fill 79, 26,52,-31,101
    fill 79, 28,48,  0,117
    fill 79, 29,43, 38,115
    fill 79, 30,40, 72,126
    fill 83, 16,51, 53, 81
    fill 83, 22,48,  0, 98
    fill 83, 28,43,-67,109
fills_end:
