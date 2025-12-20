module top #(
    parameter int K = 12
)(
    input  logic        clk,
    input  logic        rst,
    input  logic [7:0]  char_in,
    input  logic [15:0] line_len,
    input  logic        valid,
    input  logic        line_start,
    input  logic        eol,
    output logic [63:0] count 
);
    typedef enum logic { PROCESS, SUMMING } state_t;

    logic [3:0]  stack [0:255]; 
    logic [8:0]  ptr;          
    logic [15:0] to_remove;
    logic [63:0] line_val;
    logic [7:0]  sum_idx;
    logic [7:0]  sum_limit;

    state_t state;

    logic [3:0] d;
    assign d = char_in[3:0];

    logic [8:0] pop_count;
    always_comb begin
        pop_count = 9'd0;
        if (valid && state == PROCESS && to_remove > 0) begin
            for (int i = 1; i <= 256; i++) begin
                if (ptr >= 9'(i) && stack[8'(ptr - 9'(i))] < d && to_remove >= 16'(i))
                    pop_count = 9'(i);
                else
                    break;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            count    <= 64'd0;
            state    <= PROCESS;
            ptr      <= 9'd0;
            line_val <= 64'd0;
        end else begin
            case (state)
                PROCESS: begin
                    if (line_start) begin
                        to_remove <= (line_len > 16'(K)) ? (line_len - 16'(K)) : 16'd0;
                        ptr       <= 9'd0;
                    end else if (valid) begin
                        logic [8:0] next_ptr;
                        next_ptr = ptr - pop_count;
                        if (next_ptr < 9'd256) begin
                            stack[8'(next_ptr)] <= d;
                            ptr <= next_ptr + 9'd1;
                        end
                        to_remove <= to_remove - 16'(pop_count);
                    end else if (eol) begin
                        state     <= SUMMING;
                        sum_idx   <= 8'd0;
                        line_val  <= 64'd0;
                        sum_limit <= (ptr > 9'(K)) ? 8'(K) : 8'(ptr);
                    end
                end

                SUMMING: begin
                    if (sum_idx < sum_limit) begin
                        line_val <= (line_val << 3) + (line_val << 1) + 64'(stack[8'(sum_idx)]);
                        sum_idx  <= sum_idx + 8'd1;
                    end else begin
                        count <= count + line_val;
                        state <= PROCESS;
                    end
                end
            endcase
        end
    end
endmodule
