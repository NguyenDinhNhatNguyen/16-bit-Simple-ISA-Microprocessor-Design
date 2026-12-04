# 16-bit Simple ISA Microprocessor

Course project for Digital Logic Design (CE118.Q17), University of Information Technology (UIT), VNU-HCM. Instructor: M.Sc. Ta Tri Duc. Group 5, December 2025.

We designed a small 16-bit processor for our own instruction set, in two microarchitectures: a single-cycle CPU and a 5-stage pipeline. The repository holds the project in two forms:

- `schematic/`: the original course version, drawn as block diagrams (`.bdf`) in Intel Quartus.
- `verilog/`: the same two CPUs written in Verilog after the course by Nguyen Dinh Nhat Nguyen alone, with a testbench, an assembler and an instruction-set simulator. It runs in simulation only.

- Final report: [Google Drive](https://drive.google.com/file/d/1gGBJraUPlhSF006yLMsuC_4IYFpdPllr/view?usp=drive_link)
- Slides: [Google Slides](https://docs.google.com/presentation/d/1hUMmPVYDNky4DM_HWBfWwcrabGu8j4-2/edit?usp=drive_link&ouid=111706927544390513706&rtpof=true&sd=true)

<img width="2035" height="1073" alt="Pipelined datapath drawn in Quartus" src="https://github.com/user-attachments/assets/2bffb6b7-3c40-4562-88c4-d973462e404b" />

*Pipelined datapath as drawn in Quartus.*

## Repository layout

```
schematic/single_cycle/    Quartus project, single-cycle CPU
schematic/pipeline/        Quartus project, 5-stage pipeline
verilog/rtl/common/        ALU, control unit, register file, memories
verilog/rtl/single_cycle/  single-cycle top level
verilog/rtl/pipeline/      pipeline top level and hazard unit
verilog/sim/               testbench and test script (Icarus Verilog)
verilog/sw/                assembler, instruction-set simulator, test programs
```

## The instruction set

Every instruction is 16 bits. There are 8 general registers (`r0` to `r7`), a 256-word instruction ROM and a 32-word data memory. The PC counts instructions, and branch targets are absolute addresses.

```
          15    13 12   10 9     7 6     4 3     0
R-type   | opcode |  rA   |  rB   |  rD   | funct |
I-type   | opcode |  rA   |  rB   |     imm7      |
```

`imm7` is zero-extended (the `SIGNEXTEND` block pads with zeros), so immediates and branch targets are 0 to 127.

| Opcode | Instruction        | Operation                    |
|--------|--------------------|------------------------------|
| 000    | R-type             | rD = rA *funct* rB           |
| 001    | `addi rB, rA, imm` | rB = rA + imm                |
| 010    | `subi rB, rA, imm` | rB = rA - imm                |
| 011    | `beq rA, rB, addr` | if rA == rB, PC = addr       |
| 100    | `lw rA, addr`      | rA = DMEM[addr]              |
| 101    | `sw rA, addr`      | DMEM[addr] = rA              |
| 110    | `bnez rA, addr`    | if rA != 0, PC = addr        |
| 111    | `li rA, imm`       | rA = imm                     |

Loads and stores use `imm7[4:0]` as the address directly; there is no base register.

R-type functions:

| funct | Op   | funct | Op   | funct | Op   | funct | Op   |
|-------|------|-------|------|-------|------|-------|------|
| 0000  | ADD  | 0100  | AND  | 1000  | SHL1 | 1100  | SHL3 |
| 0001  | SUB  | 0101  | OR   | 1001  | SHR1 | 1101  | SHR3 |
| 0010  | INC  | 0110  | XOR  | 1010  | SHL2 | 1110  | MUL  |
| 0011  | DEC  | 0111  | NAND | 1011  | SHR2 | 1111  | DIV  |

INC, DEC and the shifts use rA only. Shifts are logical. MUL keeps the low 16 bits of the product. DIV is unsigned and returns `0xFFFF` when dividing by zero.

## Microarchitecture

### Single-cycle CPU

Each instruction finishes in one clock: fetch from the ROM, decode, read registers, run the ALU, access data memory and write back. The register file writes on the rising edge.

### Pipelined CPU

Five stages: IF, ID, EX, MEM, WB, with pipeline registers `IFREG`, `REGEX`, `EXMEM` and `MEMWB`.

- Data hazards are handled by stalling, not forwarding. The stall unit compares the source registers of the instruction in ID with the destination of the instructions in EX and MEM. On a match it holds the PC and IF/ID and sends a bubble into EX. The register file writes on the falling edge, so a value in WB can be read by ID in the same cycle.
- Branches are decided in MEM. When a branch is taken, the PC loads the target and the three instructions behind the branch are cancelled.
- `r0` always reads 0 in the pipeline version.

The stall check looks at both `rA` and `rB` even for instructions that only read `rA`, so a few stalls are not strictly needed.

## Schematic version

Open `schematic/pipeline/project.qpf` or `schematic/single_cycle/project.qpf` in Quartus II 13.0 SP1 (Cyclone II, EP2C35F672C6). The top level is `project.bdf`. The ROM loads `test.hex` from the project folder. Saved waveforms are in `simulation/qsim` and the `.vwf` files.

### Results from the course report

The report compares the two schematic versions on two test programs (Code 1 and Code 2):

| Metric | Pipeline compared with single-cycle |
|--------|------------------------------------|
| Fmax | 51% to 83% higher |
| Execution time, Code 1 | about 23% lower |
| Logic and registers | more |

The ROM contents are fixed at compile time, so Quartus removes the parts of the datapath the program never uses. In the pipeline synthesis report the ALU has no multiplier, divider or shifter left, which means these area and Fmax numbers describe the CPU running that one program.

### Issues found in the schematics

While writing the Verilog version we extracted a netlist from the `.bdf` files and simulated it. The pipeline netlist matches the Quartus waveform in `schematic/pipeline/simulation/qsim` cycle for cycle. It also showed three problems in the original drawings:

1. MUL gives wrong results. In `Mul.bdf` the input `A` of full adder `inst54` (partial product A4·B2) is a wire that is not connected to anything, and Quartus drives an unconnected block input high. The test programs never used MUL, so this was not noticed.
2. In the single-cycle top level, the `ADDRESS` input of the data memory is not connected, so every `lw` and `sw` goes to the same word.
3. An earlier version of this README said the pipeline used forwarding. It does not; it only stalls.

## Verilog version

The Verilog keeps the structure of the schematics. Each module below corresponds to one or more `.bdf` blocks:

| Verilog | Schematic blocks |
|---------|------------------|
| `rtl/common/alu16.v` | `alu`, `au`, `lu`, `Shift_1_2`, `Shift3`, `Mul`, `DIV`, `check_zero` |
| `rtl/common/control_unit.v` | `ControlUnit`, `Alucontrol` |
| `rtl/common/regfile8x16.v` | `registerfile8x16`, `registerfilecell`, `decoder3to8` |
| `rtl/common/data_mem32x16.v` | `Dmem32X16`, `memorycell`, `decoder5to32` |
| `rtl/common/instr_rom.v` | `ONCHIP_ROM.v` |
| `rtl/pipeline/hazard_unit.v` | `Stall` |
| `rtl/pipeline/cpu16_pipeline.v` | pipeline `project`, `PC`, `IFREG`, `REGEX`, `EXMEM`, `MEMWB`, `branch` |
| `rtl/single_cycle/cpu16_single_cycle.v` | single-cycle `project`, `PC` |

It behaves like the schematics cycle for cycle, including the stall rules and the three-instruction branch penalty, with these differences:

- MUL returns the correct product, and the single-cycle CPU addresses data memory with `imm7[4:0]` like the pipeline does (see the issues above).
- Both tops have a synchronous active-high `rst`. The schematics have no reset and rely on registers powering up at 0.
- When `mem_read` is 0 the data memory outputs 0 instead of high impedance.

### Writing programs

`sw/asm16.py` turns assembly into a hex file for the ROM. `sw/iss16.py` runs the same program at the instruction level and writes the expected final registers and memory.

```bash
cd verilog
python3 sw/asm16.py sw/programs/sum_loop.s -o sw/programs/sum_loop.hex
python3 sw/iss16.py sw/programs/sum_loop.hex --trace
```

```asm
; sum 1..10
        li   r1, 10
        li   r2, 0
loop:   add  r2, r2, r1
        subi r1, r1, 1
        bnez r1, loop
        sw   r2, 0        ; DMEM[0] = 55
done:   beq  r0, r0, done
```

### Simulation

With [Icarus Verilog](https://github.com/steveicarus/iverilog):

```bash
cd verilog/sim
./run_tests.sh
```

The script assembles every program in `sw/programs`, builds the expected state with the ISS, and runs both CPUs through `tb_cpu16.v`. The testbench compares all registers and data memory against the expected values and prints `PASS` or `FAIL`, plus the number of stall and flush cycles for the pipeline. To run one program by hand:

```bash
iverilog -g2005 -I ../rtl/common -P tb_cpu16.PIPELINE=1 \
  -P 'tb_cpu16.ROM_FILE="../sw/programs/alu_test.hex"' \
  -P 'tb_cpu16.EXPECT_FILE="../sw/programs/alu_test.expect"' \
  -o tb.vvp tb_cpu16.v ../rtl/common/*.v ../rtl/single_cycle/*.v ../rtl/pipeline/*.v
vvp tb.vvp
```

Test programs: `load_imm` (the original `test.hex`), `alu_test` (every ALU function, ADDI, SUBI, LW, SW), `sum_loop` (BNEZ and BEQ, taken and not taken) and `mul_test`.

## Group 5

| No. | Name | Student ID | Work |
|:---:|------|:----------:|------|
| 1 | Tran Le Minh Dat (leader) | 23520271 | ALU, pipeline |
| 2 | Vo Thanh Toan | 23521611 | Register file, data memory, pipeline |
| 3 | Trinh Nguyen Hoang Long | 24521016 | Datapath, report and slides |
| 4 | Vo Hong Duc | 23520323 | ALU support, main report writer |
| 5 | Tran Hoang Trung Duc | 23520319 | Jump instruction |
| 6 | Ngo Tien Dat | 23520254 | Control unit |
| 7 | Tran Quang Nhat | 23521102 | Register file |
| 8 | Nguyen Thanh Hieu | 23520486 | Register file, data memory support |
| 9 | Nguyen Dinh Nhat Nguyen | 23521043 | Main datapath (schematic and system), slides, report support |
| 10 | Le Hung Phat | 23521139 | Control unit |

The table above covers the course project (the schematic version). The Verilog version in `verilog/` is a personal follow-up by Nguyen Dinh Nhat Nguyen alone, done after the course and not part of the graded group work.
