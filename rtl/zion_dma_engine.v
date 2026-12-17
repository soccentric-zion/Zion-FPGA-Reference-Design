// zion_dma_engine.v — deterministic word-copy BRAM DMA engine.
//
// Validates descriptor parameters (non-zero length, 4-byte alignment, and
// 33-bit overflow-safe bounds within the on-chip DMA BRAM window) and copies
// 32-bit words deterministically at 2 cycles per word (READ -> WRITE).

`timescale 1ns / 1ps

module zion_dma_engine #(
    parameter integer MEM_WORDS = 1024,
    parameter integer ADDR_BITS = 10
) (
    input  wire                 clk_i,
    input  wire                 rst_n_i,
    input  wire                 start_i,
    input  wire                 clear_status_i,
    input  wire [31:0]          src_addr_i,
    input  wire [31:0]          dst_addr_i,
    input  wire [31:0]          len_bytes_i,
    output reg                  busy_o,
    output reg                  done_o,
    output reg                  error_o,
    output reg                  done_pulse_o,
    output reg                  error_pulse_o,
    output reg                  mem_rd_en_o,
    output reg  [ADDR_BITS-1:0] mem_rd_addr_o,
    input  wire [31:0]          mem_rd_data_i,
    output reg                  mem_wr_en_o,
    output reg  [ADDR_BITS-1:0] mem_wr_addr_o,
    output reg  [31:0]          mem_wr_data_o
);

    localparam [32:0] MEM_BYTES = MEM_WORDS * 4;

    localparam [1:0] ST_IDLE      = 2'd0;
    localparam [1:0] ST_WAIT_RD   = 2'd1;
    localparam [1:0] ST_WRITE     = 2'd2;
    localparam [1:0] ST_FINISH    = 2'd3;

    reg [1:0]           state_q;
    reg [ADDR_BITS-1:0] rd_ptr_q;
    reg [ADDR_BITS-1:0] wr_ptr_q;
    reg [31:0]          words_rem_q;

    wire [32:0] src_end = {1'b0, src_addr_i} + {1'b0, len_bytes_i};
    wire [32:0] dst_end = {1'b0, dst_addr_i} + {1'b0, len_bytes_i};
    wire desc_valid = (len_bytes_i != 32'd0) &&
                      (src_addr_i[1:0] == 2'b00) &&
                      (dst_addr_i[1:0] == 2'b00) &&
                      (len_bytes_i[1:0] == 2'b00) &&
                      (src_end <= MEM_BYTES) &&
                      (dst_end <= MEM_BYTES);

    wire [ADDR_BITS-1:0] next_rd_ptr = rd_ptr_q + {{(ADDR_BITS-1){1'b0}}, 1'b1};
    wire [ADDR_BITS-1:0] next_wr_ptr = wr_ptr_q + {{(ADDR_BITS-1){1'b0}}, 1'b1};

    always @(posedge clk_i) begin
        if (!rst_n_i) begin
            state_q       <= ST_IDLE;
            rd_ptr_q      <= {ADDR_BITS{1'b0}};
            wr_ptr_q      <= {ADDR_BITS{1'b0}};
            words_rem_q   <= 32'd0;
            busy_o        <= 1'b0;
            done_o        <= 1'b0;
            error_o       <= 1'b0;
            done_pulse_o  <= 1'b0;
            error_pulse_o <= 1'b0;
            mem_rd_en_o   <= 1'b0;
            mem_rd_addr_o <= {ADDR_BITS{1'b0}};
            mem_wr_en_o   <= 1'b0;
            mem_wr_addr_o <= {ADDR_BITS{1'b0}};
            mem_wr_data_o <= 32'd0;
        end else begin
            done_pulse_o  <= 1'b0;
            error_pulse_o <= 1'b0;
            mem_rd_en_o   <= 1'b0;
            mem_wr_en_o   <= 1'b0;

            if (clear_status_i && state_q == ST_IDLE) begin
                done_o  <= 1'b0;
                error_o <= 1'b0;
            end

            case (state_q)
                ST_IDLE: begin
                    busy_o <= 1'b0;
                    if (start_i) begin
                        if (!desc_valid) begin
                            done_o        <= 1'b0;
                            error_o       <= 1'b1;
                            error_pulse_o <= 1'b1;
                        end else begin
                            rd_ptr_q      <= src_addr_i[ADDR_BITS+1:2];
                            wr_ptr_q      <= dst_addr_i[ADDR_BITS+1:2];
                            words_rem_q   <= {2'b00, len_bytes_i[31:2]};
                            busy_o        <= 1'b1;
                            done_o        <= 1'b0;
                            error_o       <= 1'b0;
                            mem_rd_en_o   <= 1'b1;
                            mem_rd_addr_o <= src_addr_i[ADDR_BITS+1:2];
                            state_q       <= ST_WAIT_RD;
                        end
                    end
                end

                ST_WAIT_RD: begin
                    // BRAM latches mem_rd_data_i on this clock edge.
                    state_q <= ST_WRITE;
                end

                ST_WRITE: begin
                    mem_wr_en_o   <= 1'b1;
                    mem_wr_addr_o <= wr_ptr_q;
                    mem_wr_data_o <= mem_rd_data_i;
                    rd_ptr_q      <= next_rd_ptr;
                    wr_ptr_q      <= next_wr_ptr;
                    if (words_rem_q <= 32'd1) begin
                        words_rem_q <= 32'd0;
                        state_q     <= ST_FINISH;
                    end else begin
                        words_rem_q   <= words_rem_q - 32'd1;
                        mem_rd_en_o   <= 1'b1;
                        mem_rd_addr_o <= next_rd_ptr;
                        state_q       <= ST_WAIT_RD;
                    end
                end

                ST_FINISH: begin
                    // Final BRAM write commits on this edge before signalling done.
                    busy_o       <= 1'b0;
                    done_o       <= 1'b1;
                    done_pulse_o <= 1'b1;
                    state_q      <= ST_IDLE;
                end

                default: begin
                    state_q <= ST_IDLE;
                    busy_o  <= 1'b0;
                end
            endcase
        end
    end

endmodule
