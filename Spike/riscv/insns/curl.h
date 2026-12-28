require_rv64;
const unsigned n = insn.i_imm();
require(n < 32);
const uint32_t x = (uint32_t)RS1;
const uint32_t y =
  (x >> n) | (x << ((32 - n) & 31));
WRITE_RD(zext32(y));
