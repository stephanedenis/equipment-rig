// @PROJECT@ — template design: free-running counter / blinky.
// Replace with your experiment; keep the module name `top`.
`default_nettype none

module top #(
    parameter integer DIV = 12  // led toggles every 2**DIV clock cycles
) (
    input  wire clk,
    input  wire rst_n,
    output wire led
);

    reg [23:0] counter;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            counter <= 24'd0;
        else
            counter <= counter + 24'd1;
    end

    assign led = counter[DIV];

endmodule

`default_nettype wire
