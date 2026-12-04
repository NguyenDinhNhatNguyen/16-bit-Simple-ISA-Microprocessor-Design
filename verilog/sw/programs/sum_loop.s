; Sum 1..10 with a BNEZ loop, then check the result with BEQ.
; DMEM[0] = 55 and DMEM[1] = 1 when the result is correct.
        li   r1, 10           ; counter
        li   r2, 0            ; sum
loop:   add  r2, r2, r1
        subi r1, r1, 1
        bnez r1, loop
        sw   r2, 0
        li   r3, 55
        li   r4, 0
        beq  r2, r3, ok
        li   r4, 99           ; skipped when the sum is right
ok:     addi r4, r4, 1
        sw   r4, 1
done:   beq  r0, r0, done
