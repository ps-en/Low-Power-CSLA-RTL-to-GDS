`timescale 1ns / 1ps

module csa_tb;

    reg  [15:0] A, B;
    reg         Cin;
    wire [15:0] Sum;
    wire        Cout;

    csa_top dut (.A(A), .B(B), .Cin(Cin), .Sum(Sum), .Cout(Cout));

    initial begin
        $monitor("Time=%3t | A=%5d | B=%5d | Cin=%b  ==>  Cout=%b | Sum=%5d", $time, A, B, Cin, Cout, Sum);

        // --- Part 1: Basic & Single-Input Cases ---
        // Case 1: All zeros (0 + 0 + 0 = 0)
        A = 0;     B = 0;     Cin = 0; #10;

        // Case 2: Only Cin active (0 + 0 + 1 = 1)
        A = 0;     B = 0;     Cin = 1; #10;

        // Case 3: Only A active (10 + 0 + 0 = 10)
        A = 10;    B = 0;     Cin = 0; #10;

        // Case 4: Only B active (0 + 20 + 0 = 20)
        A = 0;     B = 20;    Cin = 0; #10;

        // Case 5: Both A and B active (10 + 20 + 0 = 30)
        A = 10;    B = 20;    Cin = 0; #10;

        // Case 6: Both active + Cin (10 + 20 + 1 = 31)
        A = 10;    B = 20;    Cin = 1; #10;

        // --- Part 2: Mid-Range & Overflow in the Middle ---
        // Case 7: Mid-range numbers (1200 + 3400 = 4600)
        A = 1200;  B = 3400;  Cin = 0; #10;

        // Case 8 (Middle Overflow #1): 50000 + 20000 = 70000 -> Cout=1, Sum=4464
        A = 50000; B = 20000; Cin = 0; #10;

        // Case 9: Back to normal mid-range (15000 + 25000 + 1 = 40001, Cout=0)
        A = 15000; B = 25000; Cin = 1; #10;

        // --- Part 3: Carry-Select Block Boundaries ---
        // Case 10: 4-bit block boundary (15 + 1 = 16)
        A = 15;    B = 1;     Cin = 0; #10;

        // Case 11: 8-bit block boundary (255 + 1 = 256)
        A = 255;   B = 1;     Cin = 0; #10;

        // Case 12: 12-bit block boundary (4095 + 1 = 4096)
        A = 4095;  B = 1;     Cin = 0; #10;

        // --- Part 4: High-Value & Final Overflows ---
        // Case 13: Just below max limit (65534 + 1 = 65535, Cout=0)
        A = 65534; B = 1;     Cin = 0; #10;

        // Case 14 (End Overflow #2): Exact 16-bit limit (65535 + 1 = 65536 -> Cout=1, Sum=0)
        A = 65535; B = 1;     Cin = 0; #10;

        // Case 15 (End Overflow #3): Maximum possible inputs (65535 + 65535 + 1 = 131071 -> Cout=1, Sum=65535)
        A = 65535; B = 65535; Cin = 1; #10;

        $finish;
    end

endmodule

