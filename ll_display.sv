module ll_display (
    input logic clk, // keyclk
    input logic rst,
    input logic land,
    input logic crash,
    input logic [3:0] disp_ctrl, // control bits for display mode
    input logic [15:0] alt,
    input logic [15:0] vel,
    input logic [15:0] fuel,
    input logic [15:0] thrust,
    output logic [7:0] ss7, ss6, ss5,
    output logic [7:0] ss3, ss2, ss1, ss0,
    output logic red, green
);

    // state encoding
    typedef enum logic [1:0] {
        MODE_ALT = 2'b00,
        MODE_VEL = 2'b01,
        MODE_FUEL = 2'b10, 
        MODE_THR = 2'b11  
    } display_mode_t;

    display_mode_t current_mode;

    // state machine: update mode on keyclk
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            current_mode <= MODE_ALT;
        end 
        else begin
            if (disp_ctrl[3]) current_mode <= MODE_ALT; // button Z
            else if (disp_ctrl[2]) current_mode <= MODE_VEL; // button Y
            else if (disp_ctrl[1]) current_mode <= MODE_FUEL; // button X
            else if (disp_ctrl[0]) current_mode <= MODE_THR; // button W
        end
    end

    logic [15:0] value_to_display;
    logic [23:0] text_msg;
    logic [3:0] d3, d2, d1, d0;
    logic is_negative;
    logic [15:0] neg_calc_res;

    // calculate negative velocity
    bcdaddsub4 neg_converter (
        .a(16'h0),
        .b(vel),
        .op(1'b1),
        .s(neg_calc_res)
    );

    always_comb begin
        // default negative
        is_negative = 1'b0;
        
        case (current_mode)
            MODE_ALT: begin
                value_to_display = alt;
                text_msg = 24'b01110111_00111000_01111000; // ALT
            end
            MODE_VEL: begin
                if (vel[15:12] == 4'h9) begin
                    is_negative = 1'b1;
                    value_to_display = neg_calc_res; // 0 - vel
                end else begin
                    value_to_display = vel;
                end
                text_msg = 24'b00111110_01111001_00111000; // VEL
            end
            MODE_FUEL: begin
                value_to_display = fuel;
                text_msg = 24'b01101111_01110111_01101101; // GAS
            end
            MODE_THR: begin
                value_to_display = thrust;
                text_msg = 24'b01111000_01110110_01010000; // THR
            end
            default: begin
                value_to_display = alt;
                text_msg = 24'b01110111_00111000_01111000;
            end
        endcase
    end

    // assign to display
    assign {ss7, ss6, ss5} = text_msg;

    // extract digits
    assign d3 = value_to_display[15:12];
    assign d2 = value_to_display[11:8];
    assign d1 = value_to_display[7:4];
    assign d0 = value_to_display[3:0];

    logic e3, e2, e1, e0;
    assign e0 = 1'b1; 
    assign e1 = (d3 != 0) || (d2 != 0) || (d1 != 0);
    assign e2 = (d3 != 0) || (d2 != 0);
    assign e3 = (d3 != 0);

    // intermediate 7-bit signals to capture decoder outputs
    logic [6:0] ss3_raw, ss2_raw, ss1_raw, ss0_raw;

    // instantiate decoders
    ssdec s3 (.in(d3), .enable(e3), .out(ss3_raw));
    ssdec s2 (.in(d2), .enable(e2), .out(ss2_raw));
    ssdec s1 (.in(d1), .enable(e1), .out(ss1_raw));
    ssdec s0 (.in(d0), .enable(e0), .out(ss0_raw));

    // convert 7-bit signals to 8-bit
    assign ss3 = is_negative ? {1'b0, 7'b1000000} : {1'b0, ss3_raw};
    assign ss2 = {1'b0, ss2_raw};
    assign ss1 = {1'b0, ss1_raw};
    assign ss0 = {1'b0, ss0_raw};

    assign green = land;
    assign red = crash;

endmodule