// @PROJECT@ — self-checking testbench for the template counter.
`timescale 1ns/1ps

module tb_top;

    localparam integer DIV = 2;

    reg  clk   = 1'b0;
    reg  rst_n = 1'b0;
    wire led;

    top #(.DIV(DIV)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .led(led)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/tb_top.vcd");
        $dumpvars(0, tb_top);

        #20 rst_n = 1'b1;
        repeat (10) @(posedge clk);
        #1;  // let non-blocking assignments settle before sampling
        if (dut.counter !== 24'd10) begin
            $fatal(1, "counter = %0d, expected 10", dut.counter);
        end

        // led = counter[2] must follow bit 2 of the counter.
        if (led !== dut.counter[DIV]) begin
            $fatal(1, "led does not follow counter[%0d]", DIV);
        end

        $display("PASS: counter reached %0d", dut.counter);
        $finish;
    end

endmodule
