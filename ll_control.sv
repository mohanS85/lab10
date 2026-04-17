module ll_control (
    input logic clk,
    input logic rst,
    input logic [15:0] alt,
    input logic [15:0] vel,
    output logic land,
    output logic crash,
    output logic wen
);
    logic [15:0] alt_plus_vel;
    bcdaddsub4 check_ground (.a(alt), .b(vel), .op(1'b0), .s(alt_plus_vel));

    logic ground_reached;
    assign ground_reached = (alt_plus_vel[15:12] == 4'h9) || (alt_plus_vel == 16'h0);

    logic unsafe_speed;
    assign unsafe_speed = (vel[15:12] == 4'h9) && (vel < 16'h9970);

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            wen <= 1'b1;
            land <= 1'b0;
            crash <= 1'b0;
        end else begin
            if (land || crash) begin
                wen <= 1'b0;
            end
            else begin
                if (ground_reached) begin
                    wen <= 1'b0;
                    if (unsafe_speed) crash <= 1'b1;
                    else land <= 1'b1;
                end
                else begin
                    wen <= 1'b1;
                    land <= 1'b0;
                    crash <= 1'b0;
                end
            end
        end
    end
endmodule