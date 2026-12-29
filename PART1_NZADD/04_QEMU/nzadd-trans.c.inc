static bool trans_nzadd(DisasContext *ctx, arg_nzadd *a)
{
    if (get_xl(ctx) != MXL_RV64) {
        return false;
    }

    TCGv h = get_gpr(ctx, a->rs1, EXT_NONE);
    TCGv base = get_gpr(ctx, a->rs2, EXT_NONE);
    TCGv dst = dest_gpr(ctx, a->rd);
    TCGv offset = tcg_temp_new();

    tcg_gen_setcondi_tl(TCG_COND_NE, offset, h, 0);
    tcg_gen_shli_tl(offset, offset, 3);
    tcg_gen_add_tl(dst, base, offset);

    gen_set_gpr(ctx, a->rd, dst);

    return true;
}
