; Exercise every ALU function, ADDI/SUBI and LW/SW.
; Results are stored to data memory 0..17 so the testbench can check them.
        li   r1, 100          ; r1 = 100
        li   r2, 7            ; r2 = 7
        add  r3, r1, r2       ; 107
        sw   r3, 0
        sub  r3, r1, r2       ; 93
        sw   r3, 1
        inc  r3, r1           ; 101
        sw   r3, 2
        dec  r3, r1           ; 99
        sw   r3, 3
        and  r3, r1, r2       ; 100 & 7 = 4
        sw   r3, 4
        or   r3, r1, r2       ; 103
        sw   r3, 5
        xor  r3, r1, r2       ; 99
        sw   r3, 6
        nand r3, r1, r2       ; 0xfffb
        sw   r3, 7
        shl1 r3, r1           ; 200
        sw   r3, 8
        shr1 r3, r1           ; 50
        sw   r3, 9
        shl2 r3, r1           ; 400
        sw   r3, 10
        shr2 r3, r1           ; 25
        sw   r3, 11
        shl3 r3, r1           ; 800
        sw   r3, 12
        shr3 r3, r1           ; 12
        sw   r3, 13
        div  r3, r1, r2       ; 14
        sw   r3, 14
        addi r4, r1, 27       ; 127
        sw   r4, 15
        subi r5, r1, 1        ; 99
        sw   r5, 16
        lw   r6, 15           ; r6 = 127
        add  r7, r6, r5       ; 226
        sw   r7, 17
done:   beq  r0, r0, done     ; stop here
