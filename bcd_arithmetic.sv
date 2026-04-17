module fa (input logic a, input logic b, input logic ci, output logic s, output logic co);

    assign s = a ^ b ^ ci;
    assign co = (a & b) | (b & ci) | (a & ci);

endmodule

module fa4 (
    input logic [3:0] a,
    input logic [3:0] b,
    input logic ci,
    output logic [3:0] s,
    output logic co
);

    logic c1, c2, c3;

    // Bit 0 (Least Significant Bit)
    fa fa0 (
        .a(a[0]), 
        .b(b[0]), 
        .ci(ci), 
        .s(s[0]), 
        .co(c1)
    );

    // Bit 1
    fa fa1 (
        .a(a[1]), 
        .b(b[1]), 
        .ci(c1), 
        .s(s[1]), 
        .co(c2)
    );

    // Bit 2
    fa fa2 (
        .a(a[2]), 
        .b(b[2]), 
        .ci(c2), 
        .s(s[2]), 
        .co(c3)
    );

    // Bit 3 (Most Significant Bit)
    fa fa3 (
        .a(a[3]), 
        .b(b[3]), 
        .ci(c3), 
        .s(s[3]), 
        .co(co)
    );

endmodule

module bcdadd1 (
    input logic [3:0] a,
    input logic [3:0] b,
    input logic ci,
    output logic [3:0] s,
    output logic co
);

    logic [3:0] sum_temp; // result of first binary addition
    logic co_temp; // carry out from first binary addition
    logic [3:0] correction; // value to add (either 0000 or 0110)
    logic ignored_co; // carry out from  correction adder (unused)

    // first binary addition
    fa4 adder1 (
        .a(a),
        .b(b),
        .ci(ci),
        .s(sum_temp),
        .co(co_temp)
    );

    // correction logic
    assign co = co_temp | (sum_temp[3] & sum_temp[2]) | (sum_temp[3] & sum_temp[1]);

    // create correction vector
    assign correction = {1'b0, co, co, 1'b0};

    // second binary addition
    fa4 adder2 (
        .a(sum_temp),
        .b(correction),
        .ci(1'b0),
        .s(s),
        .co(ignored_co)
    );

endmodule

module bcdadd4 (
    input logic [15:0] a,
    input logic [15:0] b,
    input logic ci,
    output logic [15:0] s,
    output logic co
);

    logic c1, c2, c3;

    // digit 0
    bcdadd1 digit0 (
        .a(a[3:0]),
        .b(b[3:0]),
        .ci(ci),
        .s(s[3:0]),
        .co(c1)
    );

    // digit 1
    bcdadd1 digit1 (
        .a(a[7:4]),
        .b(b[7:4]),
        .ci(c1),
        .s(s[7:4]),
        .co(c2)
    );

    // digit 2
    bcdadd1 digit2 (
        .a(a[11:8]),
        .b(b[11:8]),
        .ci(c2),
        .s(s[11:8]),
        .co(c3)
    );

    // digit 3
    bcdadd1 digit3 (
        .a(a[15:12]),
        .b(b[15:12]),
        .ci(c3),
        .s(s[15:12]),
        .co(co)
    );

endmodule

module bcd9comp1 (
    input logic [3:0] in,
    output logic [3:0] out
);
    always_comb begin
        case (in)
            4'd0: out = 4'd9;
            4'd1: out = 4'd8;
            4'd2: out = 4'd7;
            4'd3: out = 4'd6;
            4'd4: out = 4'd5;
            4'd5: out = 4'd4;
            4'd6: out = 4'd3;
            4'd7: out = 4'd2;
            4'd8: out = 4'd1;
            4'd9: out = 4'd0;
            default: out = 4'd0;
        endcase
    end
endmodule

module bcdaddsub4 (
    input logic [15:0] a,
    input logic [15:0] b,
    input logic op,
    output logic [15:0] s
);

    logic [15:0] b_nines_comp;
    logic [15:0] b_selected;
    logic unused_co;

    // generate 9's complement for all 4 digits of b
    bcd9comp1 comp0 (.in(b[3:0]), .out(b_nines_comp[3:0]));
    bcd9comp1 comp1 (.in(b[7:4]), .out(b_nines_comp[7:4]));
    bcd9comp1 comp2 (.in(b[11:8]), .out(b_nines_comp[11:8]));
    bcd9comp1 comp3 (.in(b[15:12]), .out(b_nines_comp[15:12]));

    // select adder input
    // if op is 1 use the 9's complement
    // if op is 0 use b directly
    assign b_selected = op ? b_nines_comp : b;

    // perform addition/subtraction
    // if op=0: ci=0, compute a + b + 0
    // if op=1: ci=1, compute a + b_nines_comp + 1
    bcdadd4 adder_inst (
        .a(a),
        .b(b_selected),
        .ci(op),
        .s(s),
        .co(unused_co)
    );

endmodule