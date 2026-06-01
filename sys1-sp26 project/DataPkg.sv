`include "core_struct.vh"

module DataPkg(
    input CorePack::mem_op_enum mem_op,
    input CorePack::data_t reg_data,
    input CorePack::addr_t dmem_waddr,
    output CorePack::data_t dmem_wdata
);

  import CorePack::*;

  // Data package
  // fill your code
  logic [2:0] offset;
  assign offset = dmem_waddr[2:0]; //取地址的低三位，得到0-7
  
  always_comb begin
    dmem_wdata = reg_data;
    case (mem_op)
      MEM_B: dmem_wdata = {56'b0, reg_data[7:0]} << (offset * 8);  //存字节（8位）
      MEM_H: dmem_wdata = {48'b0, reg_data[15:0]} << (offset * 8); //存半字（16位）
      MEM_W: dmem_wdata = {32'b0, reg_data[31:0]} << (offset * 8); //存字（32位）
      MEM_D: dmem_wdata = reg_data;
      default: dmem_wdata = 64'b0;
    endcase
    
  end

endmodule
