`timescale 1ns / 1ps
module full_adder(input a, input b, input cin, output sum, output cout);
    assign sum = a ^ b ^ cin;
    assign cout = (a & b) | (b & cin) | (cin & a);
endmodule

module rca_4bit(input [3:0] a, input [3:0] b, input cin, output [3:0] sum, output cout);
    wire c1, c2, c3;
    full_adder fa0 (a[0], b[0], cin, sum[0], c1);
    full_adder fa1 (a[1], b[1], c1, sum[1], c2);
    full_adder fa2 (a[2], b[2], c2, sum[2], c3);
    full_adder fa3 (a[3], b[3], c3, sum[3], cout);
endmodule

module csa_top (
    input [15:0] A,
    input [15:0] B,
    input Cin,
    output [15:0] Sum,
    output Cout
);
    wire c4, c8, c12;
    wire c8_0, c12_0, c16_0;
    wire [3:0] r1, r2, r3;

    rca_4bit rca0 (.a(A[3:0]), .b(B[3:0]), .cin(Cin), .sum(Sum[3:0]), .cout(c4));

    rca_4bit rca1 (.a(A[7:4]), .b(B[7:4]), .cin(1'b0), .sum(r1), .cout(c8_0));
    assign Sum[4] = r1[0] ^ c4;
    assign Sum[5] = r1[1] ^ (c4 & r1[0]);
    assign Sum[6] = r1[2] ^ (c4 & r1[0] & r1[1]);
    assign Sum[7] = r1[3] ^ (c4 & r1[0] & r1[1] & r1[2]);
    assign c8 = c8_0 | (c4 & (&r1));

    rca_4bit rca2 (.a(A[11:8]), .b(B[11:8]), .cin(1'b0), .sum(r2), .cout(c12_0));
    assign Sum[8]  = r2[0] ^ c8;
    assign Sum[9]  = r2[1] ^ (c8 & r2[0]);
    assign Sum[10] = r2[2] ^ (c8 & r2[0] & r2[1]);
    assign Sum[11] = r2[3] ^ (c8 & r2[0] & r2[1] & r2[2]);
    assign c12 = c12_0 | (c8 & (&r2));

    rca_4bit rca3 (.a(A[15:12]), .b(B[15:12]), .cin(1'b0), .sum(r3), .cout(c16_0));
    assign Sum[12] = r3[0] ^ c12;
    assign Sum[13] = r3[1] ^ (c12 & r3[0]);
    assign Sum[14] = r3[2] ^ (c12 & r3[0] & r3[1]);
    assign Sum[15] = r3[3] ^ (c12 & r3[0] & r3[1] & r3[2]);
    assign Cout = c16_0 | (c12 & (&r3));
endmodule
