`include "core_struct.vh"
module controller (
    input CorePack::inst_t inst,
    output ControllerPack::ControllerSignals ctrl_signals
);

    import CorePack::*;
    import ControllerPack::*;
    
    // fill your code
    opcode_t opcode = inst[6:0];
    funct3_t funct3 = inst[14:12];
    funct7_t funct7 = inst[31:25];

    logic is_reg, is_regw, is_imm, is_immw;
    logic is_load, is_store, is_branch, is_jal, is_jalr, is_lui, is_auipc;

    assign is_reg    = (opcode == REG_OPCODE);
    assign is_regw   = (opcode == REGW_OPCODE);
    assign is_imm    = (opcode == IMM_OPCODE);
    assign is_immw   = (opcode == IMMW_OPCODE);
    assign is_load   = (opcode == LOAD_OPCODE);
    assign is_store  = (opcode == STORE_OPCODE);
    assign is_branch = (opcode == BRANCH_OPCODE);
    assign is_jal    = (opcode == JAL_OPCODE);
    assign is_jalr   = (opcode == JALR_OPCODE);
    assign is_lui    = (opcode == LUI_OPCODE);
    assign is_auipc  = (opcode == AUIPC_OPCODE);

    always_comb begin
        // ============================================
        // 全部默认值
        // ============================================
        ctrl_signals.rs1       = inst[19:15];
        ctrl_signals.rs2       = inst[24:20];
        ctrl_signals.rd        = inst[11:7];
        ctrl_signals.we_reg    = 1'b0;
        ctrl_signals.we_mem    = 1'b0;
        ctrl_signals.re_mem    = 1'b0;
        ctrl_signals.npc_sel   = 1'b0;
        ctrl_signals.immgen_op = IMM0;
        ctrl_signals.alu_a_sel = ASEL_REG;
        ctrl_signals.alu_b_sel = BSEL_REG;
        ctrl_signals.wb_sel    = WB_SEL_ALU;
        ctrl_signals.alu_op    = ALU_DEFAULT;
        ctrl_signals.cmp_op    = CMP_NO;
        ctrl_signals.mem_op    = MEM_NO;

        // ============================================
        // 寄存器写使能
        // ============================================
        if (is_reg | is_regw | is_imm | is_immw | is_load
            | is_jal | is_jalr | is_lui | is_auipc)
            ctrl_signals.we_reg = 1'b1;

        // 内存控制
        if (is_store) ctrl_signals.we_mem = 1'b1;
        if (is_load)  ctrl_signals.re_mem = 1'b1;

        // NPC
        if (is_branch | is_jal | is_jalr)
            ctrl_signals.npc_sel = 1'b1;

        // ============================================
        // 立即数类型
        // ============================================
        case (1'b1)
            is_load | is_imm | is_immw | is_jalr: ctrl_signals.immgen_op = I_IMM;
            is_store:                               ctrl_signals.immgen_op = S_IMM;
            is_branch:                              ctrl_signals.immgen_op = B_IMM;
            is_auipc | is_lui:                      ctrl_signals.immgen_op = U_IMM;
            is_jal:                                 ctrl_signals.immgen_op = UJ_IMM;
        endcase

        // ============================================
        // ALU 操作数选择
        // ============================================
        if (is_auipc | is_jal)
            ctrl_signals.alu_a_sel = ASEL_PC;
        else if (is_lui)
            ctrl_signals.alu_a_sel = ASEL0;

        if (is_imm | is_immw | is_load | is_store
            | is_jal | is_jalr | is_lui | is_auipc)
            ctrl_signals.alu_b_sel = BSEL_IMM;

        // ============================================
        // 写回选择
        // ============================================
        if (is_load)
            ctrl_signals.wb_sel = WB_SEL_MEM;
        else if (is_jal | is_jalr)
            ctrl_signals.wb_sel = WB_SEL_PC;

        // ============================================
        // ALU 操作
        // ============================================
        if (is_reg | is_regw) begin
            case (funct3)
                3'b000: ctrl_signals.alu_op = (funct7 == 7'b0100000)
                         ? (is_reg ? ALU_SUB : ALU_SUBW)
                         : (is_reg ? ALU_ADD : ALU_ADDW);
                3'b001: ctrl_signals.alu_op = is_reg ? ALU_SLL : ALU_SLLW;
                3'b010: ctrl_signals.alu_op = ALU_SLT;
                3'b011: ctrl_signals.alu_op = ALU_SLTU;
                3'b100: ctrl_signals.alu_op = ALU_XOR;
                3'b101: ctrl_signals.alu_op = (funct7 == 7'b0100000)
                         ? (is_reg ? ALU_SRA : ALU_SRAW)
                         : (is_reg ? ALU_SRL : ALU_SRLW);
                3'b110: ctrl_signals.alu_op = ALU_OR;
                3'b111: ctrl_signals.alu_op = ALU_AND;
            endcase
        end
        else if (is_imm) begin
            case (funct3)
                3'b000: ctrl_signals.alu_op = ALU_ADD;
                3'b001: ctrl_signals.alu_op = ALU_SLL;
                3'b010: ctrl_signals.alu_op = ALU_SLT;
                3'b011: ctrl_signals.alu_op = ALU_SLTU;
                3'b100: ctrl_signals.alu_op = ALU_XOR;
                3'b101: ctrl_signals.alu_op = inst[30] ? ALU_SRA : ALU_SRL;
                3'b110: ctrl_signals.alu_op = ALU_OR;
                3'b111: ctrl_signals.alu_op = ALU_AND;
            endcase
        end
        else if (is_immw) begin
            case (funct3)
                3'b000: ctrl_signals.alu_op = ALU_ADDW;
                3'b001: ctrl_signals.alu_op = ALU_SLLW;
                3'b101: ctrl_signals.alu_op = inst[30] ? ALU_SRAW : ALU_SRLW;
                default: ctrl_signals.alu_op = ALU_DEFAULT;
            endcase
        end
        else begin
            ctrl_signals.alu_op = ALU_ADD;
        end

        // ============================================
        // 比较器操作
        // ============================================
        if (is_branch) begin
            case (funct3)
                BEQ_FUNCT3:  ctrl_signals.cmp_op = CMP_EQ;
                BNE_FUNCT3:  ctrl_signals.cmp_op = CMP_NE;
                BLT_FUNCT3:  ctrl_signals.cmp_op = CMP_LT;
                BGE_FUNCT3:  ctrl_signals.cmp_op = CMP_GE;
                BLTU_FUNCT3: ctrl_signals.cmp_op = CMP_LTU;
                BGEU_FUNCT3: ctrl_signals.cmp_op = CMP_GEU;
                default:     ctrl_signals.cmp_op = CMP_NO;
            endcase
        end

        // ============================================
        // 内存操作
        // ============================================
        if (is_load) begin
            case (funct3)
                LB_FUNCT3:  ctrl_signals.mem_op = MEM_B;
                LH_FUNCT3:  ctrl_signals.mem_op = MEM_H;
                LW_FUNCT3:  ctrl_signals.mem_op = MEM_W;
                LD_FUNCT3:  ctrl_signals.mem_op = MEM_D;
                LBU_FUNCT3: ctrl_signals.mem_op = MEM_UB;
                LHU_FUNCT3: ctrl_signals.mem_op = MEM_UH;
                LWU_FUNCT3: ctrl_signals.mem_op = MEM_UW;
                default:    ctrl_signals.mem_op = MEM_NO;
            endcase
        end
        else if (is_store) begin
            case (funct3)
                SB_FUNCT3: ctrl_signals.mem_op = MEM_B;
                SH_FUNCT3: ctrl_signals.mem_op = MEM_H;
                SW_FUNCT3: ctrl_signals.mem_op = MEM_W;
                SD_FUNCT3: ctrl_signals.mem_op = MEM_D;
                default:   ctrl_signals.mem_op = MEM_NO;
            endcase
        end
    end
endmodule
