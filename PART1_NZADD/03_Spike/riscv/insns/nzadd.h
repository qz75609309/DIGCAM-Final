require_rv64;
reg_t h = RS1;
reg_t base = RS2;
WRITE_RD(base + ((h != 0) ? 8 : 0));
