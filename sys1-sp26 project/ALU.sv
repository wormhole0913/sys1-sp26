`include "core_struct.vh"
module ALU (
  input  CorePack::data_t a,
  input  CorePack::data_t b,
  input  CorePack::alu_op_enum  alu_op,
  output CorePack::data_t res
);

  import CorePack::*;

  // fill your code
  /*我们先提前准备好一些32位的中间变量*/
  logic [31:0] sum32;
  logic [31:0] sub32;
  logic [31:0] sll32;
  logic [31:0] srl32;
  logic [31:0] sra32;
  always_comb begin 
    sum32 = a[31:0] + b[31:0];
    sub32 = a[31:0] - b[31:0];
    sll32 = a[31:0] << b[4:0];
    srl32 = a[31:0] >> b[4:0];
    sra32 = $signed(a[31:0]) >>> b[4:0];
    res = '0;
   
    case (alu_op)
      ALU_ADD: res = a + b;
      ALU_SUB: res = a - b;
      ALU_AND: res = a & b;
      ALU_OR: res = a | b;
      ALU_XOR: res = a ^ b;
      ALU_SLL: res = a << b[5:0];     //逻辑左移,a左移的位数由b的低六位决定
      ALU_SRL: res = a >> b[5:0];
      ALU_SRA: res = $signed(a) >>> b[5:0]; //算数右移，剩余高位用原数的符号位补齐
      ALU_SLT: res = ($signed(a) < $signed(b)) ? 64'b1 : 64'b0 ; //有符号数置位：小于置1，大于置0；
      ALU_SLTU: res = (a < b) ? 64'b1 : 64'b0 ; //无符号数置位
      ALU_ADDW: res = { {32{sum32[31]}}, sum32 };
      ALU_SUBW: res = { {32{sub32[31]}}, sub32 };
      ALU_SLLW: res = { {32{sll32[31]}}, sll32 };
      ALU_SRLW: res = { {32{srl32[31]}}, srl32 };
      ALU_SRAW: res = { {32{sra32[31]}}, sra32 };
      ALU_DEFAULT: res = '0;
      default: res = '0;
    endcase
  end

endmodule
