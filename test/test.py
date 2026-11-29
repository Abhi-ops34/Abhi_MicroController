import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start 4-Bit Programmable Microcontroller Test")

    clock = Clock(dut.clk, 100, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset directly into Program Mode (uio_in[7] = 1) so PC stays at 0
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0x80
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)

    # Upload a custom 4-instruction program to addresses 0-3:
    # 0: LDI 5 (0x15) -> A = 5
    # 1: ADD 3 (0x23) -> A = 8
    # 2: OUT   (0x70) -> uio_out[3:0] = 8
    # 3: JMP 3 (0x83) -> Halt at 3
    program = [0x15, 0x23, 0x70, 0x83]
    for instr in program:
        dut.ui_in.value = instr
        dut.uio_in.value = 0xC0  # prog_mode=1, prog_we=1
        await ClockCycles(dut.clk, 2)
        dut.uio_in.value = 0x80  # prog_mode=1, prog_we=0
        await ClockCycles(dut.clk, 2)

    # Switch to Run Mode (uio_in[7] = 0) and let the program execute
    dut.ui_in.value = 0
    dut.uio_in.value = 0x00
    await ClockCycles(dut.clk, 8)

    # Verify GPIO output port and 7-segment display both show 8
    assert (int(dut.uio_out.value) & 0x0F) == 8, f"Expected OUT=8, got {int(dut.uio_out.value) & 0x0F}"
    assert (int(dut.uo_out.value) & 0x7F) == 0b1111111, "7-segment display should show '8'"
