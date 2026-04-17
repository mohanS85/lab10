module lunarlander #(
  parameter FUEL = 16'h800,
  parameter ALTITUDE = 16'h4500,
  parameter VELOCITY = 16'h0,
  parameter THRUST = 16'h5,
  parameter GRAVITY = 16'h5
)(
  input logic hz100, reset,
  input logic [19:0] in,
  output logic [7:0] ss7, ss6, ss5, 
  output logic [7:0] ss3, ss2, ss1, ss0,
  output logic red, green
);

  // internal signals
  logic clk; // slow clock from prescaler
  logic keyclk; // keypad strobe
  logic [4:0] key_idx; // keypad value
  logic [3:0] disp_ctrl_in; // display mode selector
  
  // state signals
  logic [15:0] alt, vel, fuel, thrust; // current outputs from memory
  logic [15:0] alt_n, vel_n, fuel_n; // next state from ALU
  logic [15:0] thrust_n; // next thrust value from register
  
  logic land, crash, write_en;

  // clock prescaler
  // limits physics clock to run slower than hz100
  clock_psc psc (
    .clk(hz100),
    .rst(reset),
    .lim(8'd24),
    .hzX(clk) 
  );

  // keysync
  keysync ks (
    .clk(hz100),
    .rst(reset),
    .keyin(in),
    .keyout(key_idx),
    .keyclk(keyclk)
  );

  // thrust control logic
  // register holds the *next* thrust value to be written to memory
  // gets clocked by keyclk because it updates on button presses
  always_ff @(posedge keyclk or posedge reset) begin
    if (reset) begin
      thrust_n <= THRUST; // reset to default parameter value
    end 
    else begin
      // only update if a numeric key is pressed
      if (~key_idx[4]) begin
        thrust_n <= {12'b0, key_idx[3:0]};
      end
    end
  end

  // display control logic
  assign disp_ctrl_in = {
    (key_idx == 5'd19), // Z
    (key_idx == 5'd18), // Y
    (key_idx == 5'd17), // X
    (key_idx == 5'd16)  // W
  };

  // arithmetic logic unit
  ll_alu #(
    .GRAVITY(GRAVITY)
  ) alu (
    .alt(alt), .vel(vel), .fuel(fuel), .thrust(thrust),
    .alt_n(alt_n), .vel_n(vel_n), .fuel_n(fuel_n)
  );

  // memory unit
  ll_memory #(
    .FUEL(FUEL), .ALTITUDE(ALTITUDE), .VELOCITY(VELOCITY), .THRUST(THRUST)
  ) mem (
    .clk(clk), .rst(reset), .wen(write_en),
    .alt_n(alt_n), .vel_n(vel_n), .fuel_n(fuel_n), 
    .thrust_n(thrust_n),
    .alt(alt), .vel(vel), .fuel(fuel), .thrust(thrust)
  );

  // control unit
  ll_control ctrl (
    .clk(clk), .rst(reset),
    .alt(alt), .vel(vel),
    .land(land), .crash(crash), .wen(write_en)
  );

  // display unit
  ll_display display (
    .clk(keyclk), .rst(reset),
    .land(land), .crash(crash),
    .disp_ctrl(disp_ctrl_in), 
    .alt(alt), .vel(vel), .fuel(fuel), .thrust(thrust),
    .ss7(ss7), .ss6(ss6), .ss5(ss5),
    .ss3(ss3), .ss2(ss2), .ss1(ss1), .ss0(ss0),
    .red(red), .green(green)
  );

endmodule