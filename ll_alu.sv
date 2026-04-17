module ll_alu #(
    parameter GRAVITY = 16'h5
)(
    input logic [15:0] alt,
    input logic [15:0] vel,
    input logic [15:0] fuel,
    input logic [15:0] thrust,
    output logic [15:0] alt_n,
    output logic [15:0] vel_n,
    output logic [15:0] fuel_n
);
    logic [15:0] fuel_c;
    logic [15:0] vel_minus_grav;
    logic [15:0] vel_c;
    logic [15:0] alt_c;
    logic [15:0] effective_thrust;

    assign effective_thrust = (fuel == 16'h0) ? 16'h0 : thrust;

    bcdaddsub4 sub_fuel (.a(fuel), .b(thrust), .op(1'b1), .s(fuel_c));
    assign fuel_n = (fuel_c[15:12] == 4'h9 || fuel_c == 16'h0) ? 16'h0 : fuel_c;

    bcdaddsub4 sub_grav (.a(vel), .b(GRAVITY), .op(1'b1), .s(vel_minus_grav));
    bcdaddsub4 add_thrust (.a(vel_minus_grav), .b(effective_thrust), .op(1'b0), .s(vel_c));

    bcdaddsub4 add_vel (.a(alt), .b(vel), .op(1'b0), .s(alt_c));

    always_comb begin
        if (alt_c[15:12] == 4'h9 || alt_c == 16'h0) begin
            alt_n = 16'h0;
            vel_n = 16'h0;
        end 
        else begin
            alt_n = alt_c;
            vel_n = vel_c;
        end
    end
endmodule