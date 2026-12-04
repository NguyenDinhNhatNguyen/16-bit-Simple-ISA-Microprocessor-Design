#!/usr/bin/env python3
"""Instruction-set simulator for the 16-bit Simple ISA (reference model).

Usage:
    python3 iss16.py program.hex [--steps N] [--expect out.expect] [--trace]

Runs N instructions (default 300) and prints the registers and the data
memory. With --expect it writes 40 hex words (r0..r7, then DMEM[0..31])
that the Verilog testbenches compare against.
"""
import argparse

M = 0xFFFF


def alu(a, b, f):
    if f == 0x0: return (a + b) & M
    if f == 0x1: return (a - b) & M
    if f == 0x2: return (a + 1) & M
    if f == 0x3: return (a - 1) & M
    if f == 0x4: return a & b
    if f == 0x5: return a | b
    if f == 0x6: return a ^ b
    if f == 0x7: return ~(a & b) & M
    if f == 0x8: return (a << 1) & M
    if f == 0x9: return a >> 1
    if f == 0xA: return (a << 2) & M
    if f == 0xB: return a >> 2
    if f == 0xC: return (a << 3) & M
    if f == 0xD: return a >> 3
    if f == 0xE: return (a * b) & M
    return M if b == 0 else a // b


def run(program, steps, r0_zero=True, trace=False):
    rom = program + [0] * (256 - len(program))
    regs, mem, pc = [0] * 8, [0] * 32, 0
    for _ in range(steps):
        w = rom[pc]
        op, ra, rb, rd = w >> 13, (w >> 10) & 7, (w >> 7) & 7, (w >> 4) & 7
        imm, funct = w & 0x7F, w & 0xF
        nxt = (pc + 1) & 0xFF
        dst = val = None
        if op == 0:   dst, val = rd, alu(regs[ra], regs[rb], funct)
        elif op == 1: dst, val = rb, (regs[ra] + imm) & M
        elif op == 2: dst, val = rb, (regs[ra] - imm) & M
        elif op == 3: nxt = imm if regs[ra] == regs[rb] else nxt
        elif op == 4: dst, val = ra, mem[imm & 31]
        elif op == 5: mem[imm & 31] = regs[ra]
        elif op == 6: nxt = imm if regs[ra] != 0 else nxt
        else:         dst, val = ra, imm
        if dst is not None and not (r0_zero and dst == 0):
            regs[dst] = val
        if trace:
            print('pc=%02x instr=%04x %s' % (pc, w, '' if dst is None else 'r%d=%04x' % (dst, val)))
        pc = nxt
    return regs, mem


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('hex')
    ap.add_argument('--steps', type=int, default=300)
    ap.add_argument('--expect')
    ap.add_argument('--trace', action='store_true')
    a = ap.parse_args()
    prog = [int(x, 16) for x in open(a.hex).read().split()]
    regs, mem = run(prog, a.steps, trace=a.trace)
    print('regs:', ' '.join('r%d=%04x' % (i, v) for i, v in enumerate(regs)))
    print('dmem:', ' '.join('%04x' % v for v in mem))
    if a.expect:
        with open(a.expect, 'w') as f:
            for v in regs + mem:
                f.write('%04x\n' % v)


if __name__ == '__main__':
    main()
