////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

module PWM_w_Int #(
    // Users to add parameters here
    parameter integer PWM_PERIOD = 20,
    // User parameters ends
    // Do not modify the parameters beyond this line

    // Parameters of Axi Slave Bus Interface S00_AXI
    parameter integer C_S00_AXI_DATA_WIDTH = 32,
    parameter integer C_S00_AXI_ADDR_WIDTH = 4
) (
    // Users to add ports here
    output logic [0:0] PWM_out,
    output logic Interrupt_Out,
    output logic [PWM_PERIOD-1:0] PWM_Counter,
    output logic [31:0] DutyCycle,
    // User ports ends
    // Do not modify the ports beyond this line

    // Ports of Axi Slave Bus Interface S00_AXI
    input  logic s00_axi_aclk,
    input  logic s00_axi_aresetn,
    input  logic [C_S00_AXI_ADDR_WIDTH-1:0] s00_axi_awaddr,
    input  logic [2:0] s00_axi_awprot,
    input  logic s00_axi_awvalid,
    output logic s00_axi_awready,
    input  logic [C_S00_AXI_DATA_WIDTH-1:0] s00_axi_wdata,
    input  logic [(C_S00_AXI_DATA_WIDTH/8)-1:0] s00_axi_wstrb,
    input  logic s00_axi_wvalid,
    output logic s00_axi_wready,
    output logic [1:0] s00_axi_bresp,
    output logic s00_axi_bvalid,
    input  logic s00_axi_bready,
    input  logic [C_S00_AXI_ADDR_WIDTH-1:0] s00_axi_araddr,
    input  logic [2:0] s00_axi_arprot,
    input  logic s00_axi_arvalid,
    output logic s00_axi_arready,
    output logic [C_S00_AXI_DATA_WIDTH-1:0] s00_axi_rdata,
    output logic [1:0] s00_axi_rresp,
    output logic s00_axi_rvalid,
    input  logic s00_axi_rready
);

    // component declaration
    // PWM_Controller_Int (
    //     generic period : integer := 20;
    //     port (
    //         Clk : in std_logic;
    //         DutyCycle : in std_logic_vector(31 downto 0);
    //         Reset : in std_logic;
    //         PWM_out : out std_logic_vector(0 downto 0);
    //         Interrupt : out std_logic;
    //         count : out std_logic_vector(period-1 downto 0)
    //     );
    // );

    // PWM_w_Int_S00_AXI (
    //     generic C_S_AXI_DATA_WIDTH : integer := 32;
    //             C_S_AXI_ADDR_WIDTH : integer := 4;
    //     port (
    //         slave_reg0 : out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
    //         S_AXI_ACLK : in std_logic;
    //         S_AXI_ARESETN : in std_logic;
    //         S_AXI_AWADDR : in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
    //         S_AXI_AWPROT : in std_logic_vector(2 downto 0);
    //         S_AXI_AWVALID : in std_logic;
    //         S_AXI_AWREADY : out std_logic;
    //         S_AXI_WDATA : in std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
    //         S_AXI_WSTRB : in std_logic_vector((C_S_AXI_DATA_WIDTH/8)-1 downto 0);
    //         S_AXI_WVALID : in std_logic;
    //         S_AXI_WREADY : out std_logic;
    //         S_AXI_BRESP : out std_logic_vector(1 downto 0);
    //         S_AXI_BVALID : out std_logic;
    //         S_AXI_BREADY : in std_logic;
    //         S_AXI_ARADDR : in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
    //         S_AXI_ARPROT : in std_logic_vector(2 downto 0);
    //         S_AXI_ARVALID : in std_logic;
    //         S_AXI_ARREADY : out std_logic;
    //         S_AXI_RDATA : out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
    //         S_AXI_RRESP : out std_logic_vector(1 downto 0);
    //         S_AXI_RVALID : out std_logic;
    //         S_AXI_RREADY : in std_logic
    //     );
    // );

    logic [31:0] DutyCycle_int;

    assign DutyCycle = DutyCycle_int;

    // Instantiation of Axi Bus Interface S00_AXI
    PWM_w_Int_S00_AXI #(
        .C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
        .C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
    ) PWM_w_Int_S00_AXI_inst (
        .slave_reg0  (DutyCycle_int),
        .S_AXI_ACLK  (s00_axi_aclk),
        .S_AXI_ARESETN (s00_axi_aresetn),
        .S_AXI_AWADDR  (s00_axi_awaddr),
        .S_AXI_AWPROT  (s00_axi_awprot),
        .S_AXI_AWVALID (s00_axi_awvalid),
        .S_AXI_AWREADY (s00_axi_awready),
        .S_AXI_WDATA   (s00_axi_wdata),
        .S_AXI_WSTRB   (s00_axi_wstrb),
        .S_AXI_WVALID  (s00_axi_wvalid),
        .S_AXI_WREADY  (s00_axi_wready),
        .S_AXI_BRESP   (s00_axi_bresp),
        .S_AXI_BVALID  (s00_axi_bvalid),
        .S_AXI_BREADY  (s00_axi_bready),
        .S_AXI_ARADDR  (s00_axi_araddr),
        .S_AXI_ARPROT  (s00_axi_arprot),
        .S_AXI_ARVALID (s00_axi_arvalid),
        .S_AXI_ARREADY (s00_axi_arready),
        .S_AXI_RDATA   (s00_axi_rdata),
        .S_AXI_RRESP   (s00_axi_rresp),
        .S_AXI_RVALID  (s00_axi_rvalid),
        .S_AXI_RREADY  (s00_axi_rready)
    );

    // Add user logic here
    PWM_Controller_Int #(
        .period(PWM_PERIOD)
    ) PWM_Controller_Int_Inst (
        .Clk       (s00_axi_aclk),
        .DutyCycle (DutyCycle_int),
        .Reset     (s00_axi_aresetn),
        .PWM_out   (PWM_out),
        .Interrupt (Interrupt_Out),
        .count     (PWM_Counter)
    );
    // User logic ends

endmodule
