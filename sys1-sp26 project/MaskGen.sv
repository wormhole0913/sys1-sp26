`include "core_struct.vh"

module MaskGen(
    input CorePack::mem_op_enum mem_op,
    input CorePack::addr_t dmem_waddr,
    output CorePack::mask_t dmem_wmask
);

  import CorePack::*;

  // Mask generation
  // fill your code
  logic [2:0] offset;
  assign offset = dmem_waddr[2:0];

  always_comb begin
    case (mem_op)
      MEM_B: dmem_wmask = 8'b00000001 << offset;
      MEM_H: begin
        if(offset != 3'b111) begin
          dmem_wmask = 8'b00000011 << offset;
        end else begin
          dmem_wmask = 8'b10000001;
        end
      end 
      MEM_W: begin
        case (offset)
          3'b000: dmem_wmask = 8'b00001111;
          3'b001: dmem_wmask = 8'b00011110;
          3'b010: dmem_wmask = 8'b00111100;
          3'b011: dmem_wmask = 8'b01111000;
          3'b100: dmem_wmask = 8'b11110000;
          3'b101: dmem_wmask = 8'b11100001;
          3'b110: dmem_wmask = 8'b11000011;
          3'b111: dmem_wmask = 8'b10000111;
          default: dmem_wmask = 8'b00000000;
        endcase
      end
      MEM_D: dmem_wmask = 8'b11111111; 
      default: dmem_wmask = 8'b00000000;
    endcase
  end

endmodule
