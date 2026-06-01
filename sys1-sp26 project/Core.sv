`include "core_struct.vh"
module Core (
    input clk,
    input rst,

    Mem_ift.Master imem_ift,
    Mem_ift.Master dmem_ift,

    output cosim_valid,
    output CorePack::CoreInfo cosim_core_info
);
    import CorePack::*;
    
    // fill your code
    /*1.IF (instruction fetch)*/
    logic [63:0] pc, next_pc, pc_plus4; //next_pc是下一条指令（下个周期）的地址
    logic [31:0] inst;
    /*2.ID (instruction decode)*/
    logic [4:0] rs1, rs2, rd;
    //regfiles读数据
    logic [63:0] read_data_1, read_data_2;
    /*3.EX (execution)*/
    logic [63:0] alu_a, alu_b, alu_res;
    logic br_taken; //分支跳转判断
    alu_op_enum alu_op;
    cmp_op_enum cmp_op;
    /*4.MEM (memory access)*/
    logic [63:0] mem_addr, mem_wdata, mem_rdata;
    logic we_mem, re_mem;
    /*5.WB (write back)*/
    logic we_reg;
    logic [4:0] rd_wb;
    logic [63:0] wb_val;

    ControllerPack::ControllerSignals ctrl;
    logic [63:0] imm;

    always_comb begin
        unique case (ctrl.immgen_op)
            I_IMM:  imm = {{52{inst[31]}}, inst[31:20]};
            S_IMM:  imm = {{52{inst[31]}}, inst[31:25], inst[11:7]};
            B_IMM:  imm = {{52{inst[31]}}, inst[7], inst[30:25], inst[11:8], 1'b0};
            U_IMM:  imm = {{32{inst[31]}}, inst[31:12], 12'b0};
            UJ_IMM: imm = {{44{inst[31]}}, inst[19:12], inst[20], inst[30:21], 1'b0};
            default: imm = 64'b0;
        endcase
    end

    logic [63:0] branch_target;
    assign branch_target = pc + imm;
    //1.IF
    logic is_jal, is_jalr;
    assign is_jal  = (inst[6:0] == JAL_OPCODE);
    assign is_jalr = (inst[6:0] == JALR_OPCODE);

    assign pc_plus4 = pc + 64'd4;
    assign next_pc = (is_jal | is_jalr) ? alu_res
                   : br_taken ? branch_target
                   : pc_plus4;
    always_ff @( posedge clk or posedge rst ) begin
        if(rst) begin
            pc <= 64'b0;
        end else begin
            pc <= next_pc;
        end
    end
    assign imem_ift.r_request_bits.raddr = pc;
    assign imem_ift.r_request_valid = 1'b1;
    assign inst = pc[2] ? imem_ift.r_reply_bits.rdata[63:32] : imem_ift.r_reply_bits.rdata[31:0];

    controller ctrl_inst(
        .inst(inst),
        .ctrl_signals(ctrl)
    );

    //2.ID
    assign rs1 = ctrl.rs1;
    assign rs2 = ctrl.rs2;
    assign rd  = ctrl.rd;
    assign alu_op  = ctrl.alu_op;
    assign cmp_op  = ctrl.cmp_op;
    assign we_reg  = ctrl.we_reg;
    assign we_mem  = ctrl.we_mem;
    assign re_mem  = ctrl.re_mem;
    assign rd_wb   = ctrl.rd;
    //3.EX
    assign alu_a = (ctrl.alu_a_sel == ASEL_PC) ? pc :
                   (ctrl.alu_a_sel == ASEL0)   ? 64'b0 :
                   read_data_1;
    assign alu_b = (ctrl.alu_b_sel == BSEL_IMM) ? imm : read_data_2;
    ALU alu_inst(
        .a(alu_a),
        .b(alu_b),
        .alu_op(alu_op),
        .res(alu_res)
    );  //实例化ALU.sv

    Cmp cmp_inst(
        .a(read_data_1),
        .b(read_data_2),
        .cmp_op(cmp_op),
        .cmp_res(br_taken)
    );  //实例化CMP.sv

    //4.MEM
    logic [63:0] mem_rdata_trunc;
    logic [7:0] mask_val;
    logic [63:0] pkg_data;

    assign dmem_ift.r_request_valid = ctrl.re_mem;
    assign dmem_ift.r_request_bits.raddr = alu_res;
    assign dmem_ift.r_reply_ready = 1'b1;

    assign dmem_ift.w_request_valid = ctrl.we_mem;
    assign dmem_ift.w_request_bits.waddr = alu_res;
    assign dmem_ift.w_request_bits.wmask = mask_val;
    assign dmem_ift.w_request_bits.wdata = pkg_data;
    assign dmem_ift.w_reply_ready = 1'b1;

    DataPkg data_pkg_inst(
        .mem_op(ctrl.mem_op),
        .reg_data(read_data_2),
        .dmem_waddr(alu_res),
        .dmem_wdata(pkg_data)
    );

    MaskGen mask_gen_inst(
        .mem_op(ctrl.mem_op),
        .dmem_waddr(alu_res),
        .dmem_wmask(mask_val)
    );

    DataTrunc data_trunc_inst(
        .dmem_rdata(dmem_ift.r_reply_bits.rdata),
        .mem_op(ctrl.mem_op),
        .dmem_raddr(alu_res),
        .read_data(mem_rdata_trunc)
    );

    //5.WB
    assign wb_val = (ctrl.wb_sel == WB_SEL_MEM) ? mem_rdata_trunc :
                    (ctrl.wb_sel == WB_SEL_PC)  ? pc_plus4 :
                    alu_res;
    
    RegFile regfile_inst(
        .clk(clk),
        .rst(rst),
        .we(we_reg),
        .read_addr_1(rs1),
        .read_addr_2(rs2),
        .write_addr(rd_wb),
        .write_data(wb_val),
        .read_data_1(read_data_1),
        .read_data_2(read_data_2)
    );

    assign cosim_valid = 1'b1;
    assign cosim_core_info.pc        = pc;
    assign cosim_core_info.inst      = {32'b0,inst};   
    assign cosim_core_info.rs1_id    = {59'b0, rs1};
    assign cosim_core_info.rs1_data  = read_data_1;
    assign cosim_core_info.rs2_id    = {59'b0, rs2};
    assign cosim_core_info.rs2_data  = read_data_2;
    assign cosim_core_info.alu       = alu_res;
    assign cosim_core_info.mem_addr  = dmem_ift.r_request_bits.raddr;
    assign cosim_core_info.mem_we    = {63'b0, dmem_ift.w_request_valid};
    assign cosim_core_info.mem_wdata = dmem_ift.w_request_bits.wdata;
    assign cosim_core_info.mem_rdata = dmem_ift.r_reply_bits.rdata;
    assign cosim_core_info.rd_we     = {63'b0, we_reg};
    assign cosim_core_info.rd_id     = {59'b0, rd}; 
    assign cosim_core_info.rd_data   = wb_val;
    assign cosim_core_info.br_taken  = {63'b0, br_taken};
    assign cosim_core_info.npc       = next_pc;

endmodule

module MultiFSM(
    input clk,
    input rst,
    Mem_ift.Master imem_ift,
    Mem_ift.Master dmem_ift,
    input we_mem,
    input re_mem,
    input CorePack::addr_t pc,
    input CorePack::addr_t alu_res,
    input CorePack::data_t data_package,
    input CorePack::mask_t mask_package,
    output stall
);
    import CorePack::*;

    // fill your code for bonus

endmodule