; MUL (funct 1110). See README: the MUL block of the schematic has an
; unconnected partial-product wire, the RTL implements the intended result.
        li   r1, 123
        li   r2, 45
        mul  r3, r1, r2       ; 5535 = 0x159f
        sw   r3, 0
        li   r4, 127
        mul  r5, r4, r4       ; 16129 = 0x3f01
        sw   r5, 1
done:   beq  r0, r0, done
