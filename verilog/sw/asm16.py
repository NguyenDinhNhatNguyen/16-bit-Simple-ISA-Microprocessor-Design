#!/usr/bin/env python3
"""Small assembler for the 16-bit Simple ISA.

Usage:  python3 asm16.py program.s -o program.hex

Syntax (one instruction per line, ';' or '#' starts a comment):
    label:
    add  rD, rA, rB        ; R-type: rD = rA op rB
    sub/and/or/xor/nand/mul/div rD, rA, rB
    inc/dec/shl1/shr1/shl2/shr2/shl3/shr3 rD, rA
    addi rB, rA, imm       ; rB = rA + imm   (imm 0..127)
    subi rB, rA, imm       ; rB = rA - imm
    li   rA, imm           ; rA = imm
    lw   rA, addr          ; rA = DMEM[addr] (addr 0..31)
    sw   rA, addr          ; DMEM[addr] = rA
    beq  rA, rB, target    ; if rA == rB goto target (absolute, 0..127)
    bnez rA, target        ; if rA != 0 goto target
    nop                    ; addi r0, r0, 0
    .word 0x1234           ; raw 16-bit value
"""
import re
import sys

OPC = {'rtype': 0, 'addi': 1, 'subi': 2, 'beq': 3, 'lw': 4, 'sw': 5, 'bnez': 6, 'li': 7}
FUNCT = {'add': 0, 'sub': 1, 'inc': 2, 'dec': 3, 'and': 4, 'or': 5, 'xor': 6, 'nand': 7,
         'shl1': 8, 'shr1': 9, 'shl2': 10, 'shr2': 11, 'shl3': 12, 'shr3': 13,
         'mul': 14, 'div': 15}
UNARY = {'inc', 'dec', 'shl1', 'shr1', 'shl2', 'shr2', 'shl3', 'shr3'}


def reg(tok):
    m = re.fullmatch(r'[rR]([0-7])', tok)
    if not m:
        raise ValueError('bad register %r' % tok)
    return int(m.group(1))


def num(tok, labels, lo, hi):
    if tok in labels:
        v = labels[tok]
    else:
        v = int(tok, 0)
    if not lo <= v <= hi:
        raise ValueError('value %s out of range %d..%d' % (tok, lo, hi))
    return v


def enc(op, ra=0, rb=0, low7=0):
    return (op << 13) | (ra << 10) | (rb << 7) | (low7 & 0x7F)


def assemble(text):
    lines = []
    labels = {}
    for raw in text.splitlines():
        line = re.split(r'[;#]', raw, maxsplit=1)[0].strip()
        while ':' in line:
            lab, line = line.split(':', 1)
            labels[lab.strip()] = len(lines)
            line = line.strip()
        if line:
            lines.append((raw, line))
    words = []
    for raw, line in lines:
        parts = line.replace(',', ' ').split()
        m, a = parts[0].lower(), parts[1:]
        try:
            if m == '.word':
                w = int(a[0], 0) & 0xFFFF
            elif m == 'nop':
                w = enc(OPC['addi'])
            elif m in FUNCT:
                rd, ra = reg(a[0]), reg(a[1])
                rb = 0 if m in UNARY else reg(a[2])
                w = enc(0, ra, rb, (rd << 4) | FUNCT[m])
            elif m in ('addi', 'subi'):
                w = enc(OPC[m], reg(a[1]), reg(a[0]), num(a[2], labels, 0, 127))
            elif m == 'li':
                w = enc(OPC['li'], reg(a[0]), 0, num(a[1], labels, 0, 127))
            elif m in ('lw', 'sw'):
                w = enc(OPC[m], reg(a[0]), 0, num(a[1], labels, 0, 31))
            elif m == 'beq':
                w = enc(OPC['beq'], reg(a[0]), reg(a[1]), num(a[2], labels, 0, 127))
            elif m == 'bnez':
                w = enc(OPC['bnez'], reg(a[0]), 0, num(a[1], labels, 0, 127))
            else:
                raise ValueError('unknown instruction %r' % m)
        except (ValueError, IndexError) as e:
            raise SystemExit('error in line %r: %s' % (raw.strip(), e))
        words.append(w)
    return words


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    src = sys.argv[1]
    out = sys.argv[sys.argv.index('-o') + 1] if '-o' in sys.argv else re.sub(r'\.\w+$', '', src) + '.hex'
    words = assemble(open(src).read())
    with open(out, 'w') as f:
        for w in words:
            f.write('%04x\n' % w)
    print('%s: %d words -> %s' % (src, len(words), out))


if __name__ == '__main__':
    main()
