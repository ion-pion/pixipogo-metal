/* metal1.S (= metal0 + rt1: printf si putchar pe portul serial, generate din rt1.c) - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   Pion & Claude, 27.11.2026 */
        .set MB_MAGIC, 0x1BADB002
        .set MB_FLAGS, 0x00010003          /* aliniere, harta memoriei, adrese in antet (merge si cu ELF64) */
        .section .text.boot, "ax"
        .code32
        .align 4
mb_header:
        .long MB_MAGIC
        .long MB_FLAGS
        .long -(MB_MAGIC + MB_FLAGS)
        .long mb_header                    /* header_addr */
        .long __load_start                 /* load_addr */
        .long __load_end                   /* load_end_addr */
        .long __bss_end                    /* bss_end_addr */
        .long _start32                     /* entry_addr */

        .globl _start32
_start32:
        cli
        mov $stack_top, %esp
        mov %ebx, mb_info                  /* adresa structurii multiboot, pentru mai tarziu */
        /* tabele de pagini: primii 4 GB identic, cu pagini de 2 MB */
        mov $pml4, %edi
        mov $pdpt, %eax
        or $3, %eax
        mov %eax, (%edi)
        mov $pdpt, %edi
        mov $pd0, %eax
        mov $0, %ecx
1:      mov %eax, %edx
        or $3, %edx
        mov %edx, (%edi,%ecx,8)
        add $4096, %eax
        inc %ecx
        cmp $4, %ecx
        jne 1b
        mov $pd0, %edi
        mov $0, %ecx
2:      mov %ecx, %eax
        shl $21, %eax
        or $0x83, %eax                     /* prezent, scriere, pagina mare */
        mov %eax, (%edi,%ecx,8)
        movl $0, 4(%edi,%ecx,8)
        inc %ecx
        cmp $2048, %ecx
        jne 2b
        mov $pml4, %eax
        mov %eax, %cr3
        mov %cr4, %eax
        or $0x620, %eax                    /* PAE + OSFXSR + OSXMMEXCPT (SSE) */
        mov %eax, %cr4
        mov $0xC0000080, %ecx
        rdmsr
        or $0x100, %eax                    /* LME */
        wrmsr
        mov %cr0, %eax
        and $0xFFFFFFFB, %eax              /* fara emulare FPU */
        or $0x80000002, %eax               /* paginare + MP */
        mov %eax, %cr0
        lgdt gdt_ptr
        ljmp $0x08, $start64

        .code64
start64:
        mov $0x10, %ax
        mov %ax, %ds
        mov %ax, %es
        mov %ax, %ss
        xor %ax, %ax
        mov %ax, %fs
        mov %ax, %gs
        mov $stack_top, %rsp
        fninit
        call serial_init
        call main
        lea bye(%rip), %rdi
        call metal_puts
        mov $0x501, %dx                    /* iesire din QEMU (isa-debug-exit), apoi oprire */
        mov $0, %al
        out %al, %dx
3:      hlt
        jmp 3b

serial_init:
        mov $0x3F9, %dx; mov $0x00, %al; out %al, %dx
        mov $0x3FB, %dx; mov $0x80, %al; out %al, %dx
        mov $0x3F8, %dx; mov $0x01, %al; out %al, %dx     /* 115200 */
        mov $0x3F9, %dx; mov $0x00, %al; out %al, %dx
        mov $0x3FB, %dx; mov $0x03, %al; out %al, %dx     /* 8N1 */
        mov $0x3FA, %dx; mov $0xC7, %al; out %al, %dx
        ret

        .globl metal_putc                  /* void metal_putc(int c) */
metal_putc:
        mov $0x3FD, %dx
4:      in %dx, %al
        test $0x20, %al
        jz 4b
        mov %dil, %al
        mov $0x3F8, %dx
        out %al, %dx
        ret

        .globl metal_puts                  /* void metal_puts(const char *s) */
metal_puts:
        push %rbx
        mov %rdi, %rbx
5:      movzbl (%rbx), %edi
        test %edi, %edi
        jz 6f
        cmp $10, %edi
        jne 7f
        push %rdi
        mov $13, %edi
        call metal_putc
        pop %rdi
7:      call metal_putc
        inc %rbx
        jmp 5b
6:      pop %rbx
        ret

        .section .rodata
bye:    .asciz "\n[metal0: programul s-a terminat]\n"
        .align 8
gdt:    .quad 0
        .quad 0x00AF9A000000FFFF           /* cod 64 */
        .quad 0x00CF92000000FFFF           /* date */
gdt_ptr:
        .word 23
        .long gdt

        .section .bss
        .align 4096
pml4:   .skip 4096
pdpt:   .skip 4096
pd0:    .skip 4096*4
        .globl mb_info
mb_info: .skip 8
        .align 16
        .skip 65536
stack_top:

/* ---- rt1 ---- */
	.file	"rt1.c"
	.text
	.globl	putchar                         # -- Begin function putchar
	.p2align	4
	.type	putchar,@function
putchar:                                # @putchar
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movl	%edi, %ebx
	cmpl	$10, %edi
	jne	.LBB0_2
# %bb.1:
	movl	$13, %edi
	callq	metal_putc
.LBB0_2:
	movl	%ebx, %edi
	callq	metal_putc
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end0:
	.size	putchar, .Lfunc_end0-putchar
                                        # -- End function
	.globl	vprintf                         # -- Begin function vprintf
	.p2align	4
	.type	vprintf,@function
vprintf:                                # @vprintf
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$40, %rsp
	movq	%rsi, %r13
	movq	%rdi, %r14
	movl	$0, outn(%rip)
	movl	$1, %r15d
	movq	%rsi, -48(%rbp)                 # 8-byte Spill
	jmp	.LBB1_5
.LBB1_45:                               #   in Loop: Header=BB1_5 Depth=1
	movq	16(%r13), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r13)
	movq	(%rdx), %rdi
.LBB1_102:                              #   in Loop: Header=BB1_5 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
.LBB1_121:                              #   in Loop: Header=BB1_5 Depth=1
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB1_4:                                #   in Loop: Header=BB1_5 Depth=1
	pushq	%rax
	callq	unum
	addq	$32, %rsp
	incq	%r14
	.p2align	4
.LBB1_5:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB1_12 Depth 2
                                        #     Child Loop BB1_22 Depth 2
                                        #     Child Loop BB1_31 Depth 2
                                        #     Child Loop BB1_36 Depth 2
                                        #     Child Loop BB1_76 Depth 2
                                        #     Child Loop BB1_81 Depth 2
                                        #     Child Loop BB1_89 Depth 2
                                        #     Child Loop BB1_86 Depth 2
                                        #     Child Loop BB1_99 Depth 2
                                        #     Child Loop BB1_109 Depth 2
	movzbl	(%r14), %ebx
	cmpl	$37, %ebx
	je	.LBB1_11
# %bb.6:                                #   in Loop: Header=BB1_5 Depth=1
	testl	%ebx, %ebx
	je	.LBB1_122
# %bb.7:                                #   in Loop: Header=BB1_5 Depth=1
	cmpb	$10, %bl
	jne	.LBB1_9
# %bb.8:                                #   in Loop: Header=BB1_5 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB1_9:                                #   in Loop: Header=BB1_5 Depth=1
	movsbl	%bl, %edi
.LBB1_10:                               #   in Loop: Header=BB1_5 Depth=1
	callq	metal_putc
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB1_5
	.p2align	4
.LBB1_11:                               #   in Loop: Header=BB1_5 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	movl	$291, %edi                      # imm = 0x123
	.p2align	4
.LBB1_12:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %edx
	leal	-32(%rdx), %esi
	cmpl	$16, %esi
	ja	.LBB1_20
# %bb.13:                               #   in Loop: Header=BB1_12 Depth=2
	jmpq	*.LJTI1_0(,%rsi,8)
.LBB1_14:                               #   in Loop: Header=BB1_12 Depth=2
	incq	%r14
	jmp	.LBB1_12
.LBB1_15:                               #   in Loop: Header=BB1_12 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB1_12
.LBB1_16:                               #   in Loop: Header=BB1_12 Depth=2
	decq	%r14
	movl	$1, %ecx
	addq	$2, %r14
	jmp	.LBB1_12
.LBB1_17:                               #   in Loop: Header=BB1_12 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB1_12
	.p2align	4
.LBB1_18:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %esi
	cmpq	$40, %rsi
	ja	.LBB1_23
# %bb.19:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rsi, %rdx
	addq	16(%r13), %rdx
	addl	$8, %esi
	movl	%esi, (%r13)
	jmp	.LBB1_24
	.p2align	4
.LBB1_20:                               #   in Loop: Header=BB1_5 Depth=1
	leal	-48(%rdx), %esi
	decq	%r14
	xorl	%r12d, %r12d
	cmpb	$9, %sil
	ja	.LBB1_25
# %bb.21:                               #   in Loop: Header=BB1_5 Depth=1
	xorl	%r12d, %r12d
	.p2align	4
.LBB1_22:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r12,%r12,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r12d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB1_22
	jmp	.LBB1_25
.LBB1_23:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r13)
.LBB1_24:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%rdx), %edx
	movl	%edx, %r12d
	negl	%r12d
	cmovsl	%edx, %r12d
	testl	%edx, %edx
	cmovsl	%r15d, %r9d
	movzbl	(%r14), %edx
.LBB1_25:                               #   in Loop: Header=BB1_5 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %dl
	jne	.LBB1_34
# %bb.26:                               #   in Loop: Header=BB1_5 Depth=1
	movzbl	1(%r14), %edx
	cmpb	$42, %dl
	jne	.LBB1_29
# %bb.27:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %esi
	cmpq	$40, %rsi
	ja	.LBB1_32
# %bb.28:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rsi, %rdx
	addq	16(%r13), %rdx
	addl	$8, %esi
	movl	%esi, (%r13)
	jmp	.LBB1_33
.LBB1_29:                               #   in Loop: Header=BB1_5 Depth=1
	incq	%r14
	leal	-48(%rdx), %esi
	xorl	%r8d, %r8d
	cmpb	$9, %sil
	ja	.LBB1_34
# %bb.30:                               #   in Loop: Header=BB1_5 Depth=1
	xorl	%r8d, %r8d
	.p2align	4
.LBB1_31:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r8d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB1_31
	jmp	.LBB1_34
.LBB1_32:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r13)
.LBB1_33:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%rdx), %r8d
	addq	$2, %r14
.LBB1_34:                               #   in Loop: Header=BB1_5 Depth=1
	xorl	%edx, %edx
	jmp	.LBB1_36
	.p2align	4
.LBB1_35:                               #   in Loop: Header=BB1_36 Depth=2
	incq	%r14
.LBB1_36:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %esi
	cmpq	$122, %rsi
	ja	.LBB1_57
# %bb.37:                               #   in Loop: Header=BB1_36 Depth=2
	jmpq	*.LJTI1_1(,%rsi,8)
.LBB1_38:                               #   in Loop: Header=BB1_36 Depth=2
	addb	$-106, %sil
	rorb	%sil
	cmpb	$8, %sil
	ja	.LBB1_35
# %bb.39:                               #   in Loop: Header=BB1_36 Depth=2
	movzbl	%sil, %esi
	btl	%esi, %edi
	jae	.LBB1_35
# %bb.40:                               #   in Loop: Header=BB1_36 Depth=2
	incl	%edx
	jmp	.LBB1_35
.LBB1_41:                               #   in Loop: Header=BB1_5 Depth=1
	movl	4(%r13), %edx
	cmpq	$160, %rdx
	ja	.LBB1_51
# %bb.42:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rdx, %rax
	addq	16(%r13), %rax
	addl	$16, %edx
	movl	%edx, 4(%r13)
	jmp	.LBB1_52
.LBB1_43:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %ecx
	testl	%edx, %edx
	je	.LBB1_69
# %bb.44:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %ecx
	jbe	.LBB1_45
# %bb.73:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r13)
	movq	(%rcx), %rdi
	jmp	.LBB1_102
.LBB1_46:                               #   in Loop: Header=BB1_5 Depth=1
	movl	4(%r13), %edx
	cmpq	$160, %rdx
	ja	.LBB1_53
# %bb.47:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rdx, %rax
	addq	16(%r13), %rax
	addl	$16, %edx
	movl	%edx, 4(%r13)
	jmp	.LBB1_54
.LBB1_48:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %esi
	movq	%rcx, %r10
	testl	%edx, %edx
	je	.LBB1_71
# %bb.49:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %esi
	ja	.LBB1_50
# %bb.1:                                #   in Loop: Header=BB1_5 Depth=1
	movq	16(%r13), %rcx
	addq	%rsi, %rcx
	addl	$8, %esi
	movl	%esi, (%r13)
	jmp	.LBB1_2
.LBB1_51:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r13)
.LBB1_52:                               #   in Loop: Header=BB1_5 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB1_5
.LBB1_53:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r13)
.LBB1_54:                               #   in Loop: Header=BB1_5 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB1_5
.LBB1_55:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %ecx
	cmpq	$40, %rcx
	ja	.LBB1_74
# %bb.56:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, %rax
	addq	16(%r13), %rax
	addl	$8, %ecx
	movl	%ecx, (%r13)
	jmp	.LBB1_75
.LBB1_57:                               #   in Loop: Header=BB1_5 Depth=1
	movl	$37, %edi
	callq	metal_putc
	incl	outn(%rip)
	movsbl	(%r14), %r15d
	cmpl	$10, %r15d
	jne	.LBB1_59
# %bb.58:                               #   in Loop: Header=BB1_5 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB1_59:                               #   in Loop: Header=BB1_5 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	incl	outn(%rip)
	jmp	.LBB1_116
.LBB1_60:                               #   in Loop: Header=BB1_5 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB1_5
.LBB1_61:                               #   in Loop: Header=BB1_5 Depth=1
	movl	$37, %edi
	jmp	.LBB1_10
.LBB1_62:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %ecx
	testl	%edx, %edx
	je	.LBB1_105
# %bb.63:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %ecx
	ja	.LBB1_113
# %bb.64:                               #   in Loop: Header=BB1_5 Depth=1
	movq	16(%r13), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r13)
	movq	(%rdx), %rdi
	jmp	.LBB1_120
.LBB1_65:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %ecx
	cmpq	$40, %rcx
	ja	.LBB1_91
# %bb.66:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, %rax
	addq	16(%r13), %rax
	addl	$8, %ecx
	movl	%ecx, (%r13)
	jmp	.LBB1_92
.LBB1_67:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%r13), %ecx
	cmpq	$40, %rcx
	ja	.LBB1_93
# %bb.68:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, %rax
	addq	16(%r13), %rax
	addl	$8, %ecx
	movl	%ecx, (%r13)
	jmp	.LBB1_94
.LBB1_69:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %ecx
	ja	.LBB1_100
# %bb.70:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, %rdx
	addq	16(%r13), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r13)
	jmp	.LBB1_101
.LBB1_71:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %esi
	ja	.LBB1_103
# %bb.72:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rsi, %rcx
	addq	16(%r13), %rcx
	leal	8(%rsi), %edx
	movl	%edx, (%r13)
	jmp	.LBB1_104
.LBB1_50:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r13)
.LBB1_2:                                #   in Loop: Header=BB1_5 Depth=1
	movq	(%rcx), %r11
	jmp	.LBB1_3
.LBB1_74:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r13)
.LBB1_75:                               #   in Loop: Header=BB1_5 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4
.LBB1_76:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %r15
	incq	%r13
	cmpb	$0, (%rcx,%r15)
	je	.LBB1_78
# %bb.77:                               #   in Loop: Header=BB1_76 Depth=2
	cmpq	%rax, %r15
	jb	.LBB1_76
.LBB1_78:                               #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, -72(%rbp)                 # 8-byte Spill
	incl	%r12d
	movq	%r12, %rax
	subq	%r13, %rax
	movq	%rax, -64(%rbp)                 # 8-byte Spill
	movl	%r9d, -52(%rbp)                 # 4-byte Spill
	testl	%r9d, %r9d
	jne	.LBB1_82
# %bb.79:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$0, -64(%rbp)                   # 4-byte Folded Reload
	jle	.LBB1_82
# %bb.80:                               #   in Loop: Header=BB1_5 Depth=1
	movl	%r12d, %ebx
	subl	%r15d, %ebx
	.p2align	4
.LBB1_81:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB1_81
.LBB1_82:                               #   in Loop: Header=BB1_5 Depth=1
	cmpq	$1, %r13
	jne	.LBB1_87
.LBB1_83:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$0, -52(%rbp)                   # 4-byte Folded Reload
	je	.LBB1_115
# %bb.84:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$0, -64(%rbp)                   # 4-byte Folded Reload
	movq	-48(%rbp), %r13                 # 8-byte Reload
	jle	.LBB1_116
# %bb.85:                               #   in Loop: Header=BB1_5 Depth=1
	subl	%r15d, %r12d
	.p2align	4
.LBB1_86:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r12d
	cmpl	$1, %r12d
	ja	.LBB1_86
	jmp	.LBB1_116
.LBB1_87:                               #   in Loop: Header=BB1_5 Depth=1
	xorl	%ebx, %ebx
	jmp	.LBB1_89
	.p2align	4
.LBB1_88:                               #   in Loop: Header=BB1_89 Depth=2
	movl	%r13d, %edi
	callq	metal_putc
	incl	outn(%rip)
	incq	%rbx
	cmpq	%rbx, %r15
	je	.LBB1_83
.LBB1_89:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	-72(%rbp), %rax                 # 8-byte Reload
	movsbl	(%rax,%rbx), %r13d
	cmpl	$10, %r13d
	jne	.LBB1_88
# %bb.90:                               #   in Loop: Header=BB1_89 Depth=2
	movl	$13, %edi
	callq	metal_putc
	jmp	.LBB1_88
.LBB1_91:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r13)
.LBB1_92:                               #   in Loop: Header=BB1_5 Depth=1
	movq	(%rax), %r15
	movl	$48, %edi
	callq	metal_putc
	incl	outn(%rip)
	movl	$120, %edi
	callq	metal_putc
	incl	outn(%rip)
	subq	$8, %rsp
	movq	%r15, %rdi
	movl	$16, %esi
	xorl	%edx, %edx
	xorl	%ecx, %ecx
	movl	$-1, %r8d
	xorl	%r9d, %r9d
	pushq	$0
	pushq	$0
	pushq	$0
	callq	unum
	addq	$32, %rsp
	jmp	.LBB1_116
.LBB1_93:                               #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r13)
.LBB1_94:                               #   in Loop: Header=BB1_5 Depth=1
	movl	(%rax), %r13d
	testl	%r9d, %r9d
	je	.LBB1_107
# %bb.95:                               #   in Loop: Header=BB1_5 Depth=1
	cmpl	$10, %r13d
	jne	.LBB1_97
# %bb.96:                               #   in Loop: Header=BB1_5 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB1_97:                               #   in Loop: Header=BB1_5 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
	incl	outn(%rip)
	cmpl	$2, %r12d
	jl	.LBB1_114
# %bb.98:                               #   in Loop: Header=BB1_5 Depth=1
	incl	%r12d
	movq	-48(%rbp), %r13                 # 8-byte Reload
	.p2align	4
.LBB1_99:                               #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r12d
	cmpl	$2, %r12d
	ja	.LBB1_99
	jmp	.LBB1_117
.LBB1_100:                              #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r13)
.LBB1_101:                              #   in Loop: Header=BB1_5 Depth=1
	movl	(%rdx), %edi
	jmp	.LBB1_102
.LBB1_103:                              #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r13)
.LBB1_104:                              #   in Loop: Header=BB1_5 Depth=1
	movslq	(%rcx), %r11
.LBB1_3:                                #   in Loop: Header=BB1_5 Depth=1
	movq	%r11, %rdi
	negq	%rdi
	cmovsq	%r11, %rdi
	shrq	$63, %r11
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	%r10
	pushq	%r11
	jmp	.LBB1_4
.LBB1_105:                              #   in Loop: Header=BB1_5 Depth=1
	cmpl	$40, %ecx
	ja	.LBB1_118
# %bb.106:                              #   in Loop: Header=BB1_5 Depth=1
	movq	%rcx, %rdx
	addq	16(%r13), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r13)
	jmp	.LBB1_119
.LBB1_107:                              #   in Loop: Header=BB1_5 Depth=1
	cmpl	$2, %r12d
	jl	.LBB1_110
# %bb.108:                              #   in Loop: Header=BB1_5 Depth=1
	incl	%r12d
	.p2align	4
.LBB1_109:                              #   Parent Loop BB1_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r12d
	cmpl	$2, %r12d
	ja	.LBB1_109
.LBB1_110:                              #   in Loop: Header=BB1_5 Depth=1
	cmpl	$10, %r13d
	jne	.LBB1_112
# %bb.111:                              #   in Loop: Header=BB1_5 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB1_112:                              #   in Loop: Header=BB1_5 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
	incl	outn(%rip)
	movq	-48(%rbp), %r13                 # 8-byte Reload
	incq	%r14
	jmp	.LBB1_5
.LBB1_113:                              #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r13)
	movq	(%rcx), %rdi
	jmp	.LBB1_120
.LBB1_114:                              #   in Loop: Header=BB1_5 Depth=1
	movq	-48(%rbp), %r13                 # 8-byte Reload
	incq	%r14
	jmp	.LBB1_5
.LBB1_115:                              #   in Loop: Header=BB1_5 Depth=1
	movq	-48(%rbp), %r13                 # 8-byte Reload
.LBB1_116:                              #   in Loop: Header=BB1_5 Depth=1
	movl	$1, %r15d
.LBB1_117:                              #   in Loop: Header=BB1_5 Depth=1
	incq	%r14
	jmp	.LBB1_5
.LBB1_118:                              #   in Loop: Header=BB1_5 Depth=1
	movq	8(%r13), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r13)
.LBB1_119:                              #   in Loop: Header=BB1_5 Depth=1
	movl	(%rdx), %edi
.LBB1_120:                              #   in Loop: Header=BB1_5 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	jmp	.LBB1_121
.LBB1_122:
	movl	outn(%rip), %eax
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end1:
	.size	vprintf, .Lfunc_end1-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI1_0:
	.quad	.LBB1_14
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_14
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_18
	.quad	.LBB1_16
	.quad	.LBB1_20
	.quad	.LBB1_15
	.quad	.LBB1_20
	.quad	.LBB1_20
	.quad	.LBB1_17
.LJTI1_1:
	.quad	.LBB1_60
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_61
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_41
	.quad	.LBB1_46
	.quad	.LBB1_41
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_38
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_43
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_67
	.quad	.LBB1_48
	.quad	.LBB1_41
	.quad	.LBB1_46
	.quad	.LBB1_41
	.quad	.LBB1_38
	.quad	.LBB1_48
	.quad	.LBB1_38
	.quad	.LBB1_57
	.quad	.LBB1_38
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_65
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_55
	.quad	.LBB1_38
	.quad	.LBB1_62
	.quad	.LBB1_57
	.quad	.LBB1_57
	.quad	.LBB1_43
	.quad	.LBB1_57
	.quad	.LBB1_38
                                        # -- End function
	.text
	.p2align	4                               # -- Begin function oc
	.type	oc,@function
oc:                                     # @oc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	cmpl	$10, %edi
	jne	.LBB2_2
# %bb.1:
	movl	%edi, %ebx
	movl	$13, %edi
	callq	metal_putc
	movl	%ebx, %edi
.LBB2_2:
	callq	metal_putc
	incl	outn(%rip)
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end2:
	.size	oc, .Lfunc_end2-oc
                                        # -- End function
	.p2align	4                               # -- Begin function unum
	.type	unum,@function
unum:                                   # @unum
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$56, %rsp
	movl	%r8d, %r15d
	movl	%ecx, %ebx
	movl	32(%rbp), %r13d
	testl	%edx, %edx
	movl	$.L.str.2, %eax
	movl	$.L.str.1, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	setne	%al
	testl	%r8d, %r8d
	sete	%dl
	orb	%al, %dl
	movl	%r9d, -48(%rbp)                 # 4-byte Spill
	jne	.LBB3_2
# %bb.1:
	movb	$48, -96(%rbp)
	movl	$1, %r12d
	jmp	.LBB3_9
.LBB3_2:
	testq	%rdi, %rdi
	je	.LBB3_3
# %bb.4:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB3_5
	.p2align	4
.LBB3_7:                                #   in Loop: Header=BB3_5 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB3_8:                                #   in Loop: Header=BB3_5 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -96(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB3_9
.LBB3_5:                                # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB3_7
# %bb.6:                                #   in Loop: Header=BB3_5 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB3_8
.LBB3_3:
	xorl	%r12d, %r12d
.LBB3_9:
	cmpl	%r15d, %r12d
	movl	%r15d, -44(%rbp)                # 4-byte Spill
	cmovgl	%r12d, %r15d
	movl	%r13d, -52(%rbp)                # 4-byte Spill
	orl	24(%rbp), %r13d
	addl	%r15d, %r13d
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB3_14
# %bb.10:
	cmpl	$0, 16(%rbp)
	setne	%al
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	sets	%cl
	testb	%al, %cl
	jne	.LBB3_14
# %bb.11:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	testl	%r14d, %r14d
	jle	.LBB3_14
# %bb.12:
	incl	%r14d
	.p2align	4
.LBB3_13:                               # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB3_13
.LBB3_14:
	movl	24(%rbp), %ecx
	orl	%ecx, -52(%rbp)                 # 4-byte Folded Spill
	je	.LBB3_16
# %bb.15:
	xorl	%eax, %eax
	testl	%ecx, %ecx
	setne	%al
	leal	43(,%rax,2), %edi
	callq	metal_putc
	incl	outn(%rip)
.LBB3_16:
	subl	%r13d, %ebx
	movl	-48(%rbp), %r13d                # 4-byte Reload
	testl	%r13d, %r13d
	jne	.LBB3_22
# %bb.17:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	jns	.LBB3_22
# %bb.18:
	cmpl	$0, 16(%rbp)
	je	.LBB3_22
# %bb.19:
	testl	%ebx, %ebx
	jle	.LBB3_22
# %bb.20:
	leal	1(%rbx), %r14d
	.p2align	4
.LBB3_21:                               # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB3_21
.LBB3_22:
	subl	%r12d, %r15d
	jle	.LBB3_25
# %bb.23:
	incl	%r15d
	.p2align	4
.LBB3_24:                               # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r15d
	cmpl	$1, %r15d
	ja	.LBB3_24
.LBB3_25:
	testl	%r12d, %r12d
	je	.LBB3_30
# %bb.26:
	movslq	%r12d, %r14
	jmp	.LBB3_27
	.p2align	4
.LBB3_29:                               #   in Loop: Header=BB3_27 Depth=1
	decq	%r14
	movl	%r15d, %edi
	callq	metal_putc
	incl	outn(%rip)
	testq	%r14, %r14
	je	.LBB3_30
.LBB3_27:                               # =>This Inner Loop Header: Depth=1
	movsbl	-97(%rbp,%r14), %r15d
	cmpl	$10, %r15d
	jne	.LBB3_29
# %bb.28:                               #   in Loop: Header=BB3_27 Depth=1
	movl	$13, %edi
	callq	metal_putc
	jmp	.LBB3_29
.LBB3_30:
	testl	%r13d, %r13d
	je	.LBB3_34
# %bb.31:
	testl	%ebx, %ebx
	jle	.LBB3_34
# %bb.32:
	incl	%ebx
	.p2align	4
.LBB3_33:                               # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB3_33
.LBB3_34:
	addq	$56, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end3:
	.size	unum, .Lfunc_end3-unum
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI4_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI4_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI4_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI4_1:
	.quad	0x4024000000000000              # double 10
.LCPI4_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI4_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI4_4:
	.quad	0x43e0000000000000              # double 9.2233720368547758E+18
	.text
	.p2align	4
	.type	fnum,@function
fnum:                                   # @fnum
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$152, %rsp
	movl	%esi, %ebx
	ucomisd	%xmm0, %xmm0
	jp	.LBB4_120
# %bb.1:
	movl	%ecx, %r15d
	movl	%edx, %r14d
	movapd	.LCPI4_0(%rip), %xmm5           # xmm5 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm5
	maxsd	%xmm0, %xmm5
	testl	%edi, %edi
	movl	$6, %r9d
	cmovnsl	%edi, %r9d
	testl	%r8d, %r8d
	je	.LBB4_9
# %bb.2:
	cmpl	$1, %r9d
	movl	%r9d, %edi
	adcl	$0, %edi
	xorpd	%xmm1, %xmm1
	xorl	%esi, %esi
	ucomisd	%xmm1, %xmm0
	jne	.LBB4_3
	jnp	.LBB4_12
.LBB4_3:
	ucomisd	.LCPI4_1(%rip), %xmm5
	movapd	%xmm5, %xmm1
	jb	.LBB4_6
# %bb.4:
	xorl	%esi, %esi
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm5, %xmm1
	.p2align	4
.LBB4_5:                                # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%esi
	ucomisd	%xmm2, %xmm1
	jae	.LBB4_5
.LBB4_6:
	movsd	.LCPI4_2(%rip), %xmm2           # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB4_13
# %bb.7:
	movsd	.LCPI4_1(%rip), %xmm3           # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_8:                                # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%esi
	ucomisd	%xmm1, %xmm2
	ja	.LBB4_8
	jmp	.LBB4_13
.LBB4_9:
	testl	%r9d, %r9d
	je	.LBB4_21
# %bb.10:
	movl	%r9d, %eax
	andl	$7, %eax
	cmpl	$8, %r9d
	jae	.LBB4_22
# %bb.11:
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB4_25
.LBB4_12:
	movapd	%xmm5, %xmm1
.LBB4_13:
	cmpl	$-4, %esi
	setge	%al
	cmpl	%edi, %esi
	setl	%cl
	testb	%cl, %al
	je	.LBB4_17
# %bb.14:
	movl	%esi, %r8d
	notl	%r8d
	addl	%edi, %r8d
	testl	%r8d, %r8d
	jle	.LBB4_42
# %bb.15:
	movl	%edi, %ecx
	subl	%esi, %ecx
	addl	$-2, %ecx
	movl	%r8d, %eax
	andl	$7, %eax
	cmpl	$7, %ecx
	jae	.LBB4_44
# %bb.16:
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB4_47
.LBB4_17:
	leal	-1(%rdi), %ecx
	cmpl	$2, %r9d
	jb	.LBB4_20
# %bb.18:
	leal	-2(%rdi), %edx
	movl	%ecx, %eax
	andl	$7, %eax
	cmpl	$7, %edx
	jae	.LBB4_70
# %bb.19:
	movsd	.LCPI4_3(%rip), %xmm3           # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB4_73
.LBB4_20:
	movsd	.LCPI4_3(%rip), %xmm3           # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB4_75
.LBB4_21:
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB4_27
.LBB4_22:
	movl	%r9d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_23:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB4_23
# %bb.24:
	testl	%eax, %eax
	je	.LBB4_27
.LBB4_25:
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_26:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB4_26
.LBB4_27:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI4_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %rsi
	andq	%rcx, %rsi
	orq	%rax, %rsi
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rsi, %rcx
	.p2align	4
.LBB4_28:                               # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%r8
	movq	%r12, %rdi
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r10d
	subl	%eax, %r10d
	orb	$48, %r10b
	incq	%r12
	movb	%r10b, -80(%rbp,%rdi)
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB4_28
# %bb.29:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB4_31
# %bb.30:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB4_35
.LBB4_31:
	movslq	%r12d, %r8
	movl	%r12d, %ecx
	andl	$-32, %ecx
	leaq	2(%rcx), %rax
	subq	%rcx, %rdx
	addq	%rbp, %r8
	addq	$-96, %r8
	xorl	%r10d, %r10d
	xorpd	%xmm1, %xmm1
	.p2align	4
.LBB4_32:                               # =>This Inner Loop Header: Depth=1
	movdqu	-16(%r8), %xmm2
	movdqu	(%r8), %xmm3
	movdqa	%xmm3, %xmm4
	punpcklbw	%xmm1, %xmm4            # xmm4 = xmm4[0],xmm1[0],xmm4[1],xmm1[1],xmm4[2],xmm1[2],xmm4[3],xmm1[3],xmm4[4],xmm1[4],xmm4[5],xmm1[5],xmm4[6],xmm1[6],xmm4[7],xmm1[7]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm1, %xmm3            # xmm3 = xmm3[8],xmm1[8],xmm3[9],xmm1[9],xmm3[10],xmm1[10],xmm3[11],xmm1[11],xmm3[12],xmm1[12],xmm3[13],xmm1[13],xmm3[14],xmm1[14],xmm3[15],xmm1[15]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	packuswb	%xmm4, %xmm3
	movdqa	%xmm2, %xmm4
	punpcklbw	%xmm1, %xmm4            # xmm4 = xmm4[0],xmm1[0],xmm4[1],xmm1[1],xmm4[2],xmm1[2],xmm4[3],xmm1[3],xmm4[4],xmm1[4],xmm4[5],xmm1[5],xmm4[6],xmm1[6],xmm4[7],xmm1[7]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm1, %xmm2            # xmm2 = xmm2[8],xmm1[8],xmm2[9],xmm1[9],xmm2[10],xmm1[10],xmm2[11],xmm1[11],xmm2[12],xmm1[12],xmm2[13],xmm1[13],xmm2[14],xmm1[14],xmm2[15],xmm1[15]
	pshufd	$78, %xmm2, %xmm2               # xmm2 = xmm2[2,3,0,1]
	pshuflw	$27, %xmm2, %xmm2               # xmm2 = xmm2[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm2, %xmm2               # xmm2 = xmm2[0,1,2,3,7,6,5,4]
	packuswb	%xmm4, %xmm2
	movdqa	%xmm3, -144(%rbp,%r10)
	movdqa	%xmm2, -128(%rbp,%r10)
	addq	$32, %r10
	addq	$-32, %r8
	cmpq	%r10, %rcx
	jne	.LBB4_32
# %bb.33:
	cmpq	%rcx, %r12
	jne	.LBB4_35
# %bb.34:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB4_37
.LBB4_35:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4
.LBB4_36:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB4_36
.LBB4_37:
	testl	%r9d, %r9d
	je	.LBB4_104
# %bb.38:
	movb	$46, -144(%rbp,%r12)
	cmpq	$57, %rcx
	ja	.LBB4_43
# %bb.39:
	movq	%rsi, %xmm1
	punpckldq	.LCPI4_5(%rip), %xmm1   # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI4_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	movl	$1, %ecx
	movsd	.LCPI4_1(%rip), %xmm1           # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_40:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%r9d, %ecx
	jae	.LBB4_104
# %bb.41:                               #   in Loop: Header=BB4_40 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB4_40
	jmp	.LBB4_104
.LBB4_42:
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB4_49
.LBB4_43:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB4_104
.LBB4_44:
	movl	%r8d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI4_3(%rip), %xmm1           # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_45:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB4_45
# %bb.46:
	testl	%eax, %eax
	je	.LBB4_49
.LBB4_47:
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_48:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB4_48
.LBB4_49:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI4_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %r10
	andq	%rcx, %r10
	orq	%rax, %r10
	xorl	%r9d, %r9d
	movabsq	$-3689348814741910323, %r11     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%r10, %rcx
	.p2align	4
.LBB4_50:                               # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%r11
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r12d
	subl	%eax, %r12d
	orb	$48, %r12b
	movb	%r12b, -192(%rbp,%r9)
	incq	%r9
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB4_50
# %bb.51:
	movslq	%r9d, %rcx
	cmpl	$32, %ecx
	jae	.LBB4_53
# %bb.52:
	movl	$2, %eax
	xorl	%r12d, %r12d
	jmp	.LBB4_58
.LBB4_53:
	movslq	%r9d, %rdx
	movl	%r9d, %r12d
	andl	$-32, %r12d
	leaq	2(%r12), %rax
	subq	%r12, %rcx
	addq	%rbp, %rdx
	addq	$-208, %rdx
	xorl	%r11d, %r11d
	xorpd	%xmm1, %xmm1
	.p2align	4
.LBB4_54:                               # =>This Inner Loop Header: Depth=1
	movdqu	-16(%rdx), %xmm2
	movdqu	(%rdx), %xmm3
	movdqa	%xmm3, %xmm4
	punpcklbw	%xmm1, %xmm4            # xmm4 = xmm4[0],xmm1[0],xmm4[1],xmm1[1],xmm4[2],xmm1[2],xmm4[3],xmm1[3],xmm4[4],xmm1[4],xmm4[5],xmm1[5],xmm4[6],xmm1[6],xmm4[7],xmm1[7]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm1, %xmm3            # xmm3 = xmm3[8],xmm1[8],xmm3[9],xmm1[9],xmm3[10],xmm1[10],xmm3[11],xmm1[11],xmm3[12],xmm1[12],xmm3[13],xmm1[13],xmm3[14],xmm1[14],xmm3[15],xmm1[15]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	packuswb	%xmm4, %xmm3
	movdqa	%xmm2, %xmm4
	punpcklbw	%xmm1, %xmm4            # xmm4 = xmm4[0],xmm1[0],xmm4[1],xmm1[1],xmm4[2],xmm1[2],xmm4[3],xmm1[3],xmm4[4],xmm1[4],xmm4[5],xmm1[5],xmm4[6],xmm1[6],xmm4[7],xmm1[7]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm1, %xmm2            # xmm2 = xmm2[8],xmm1[8],xmm2[9],xmm1[9],xmm2[10],xmm1[10],xmm2[11],xmm1[11],xmm2[12],xmm1[12],xmm2[13],xmm1[13],xmm2[14],xmm1[14],xmm2[15],xmm1[15]
	pshufd	$78, %xmm2, %xmm2               # xmm2 = xmm2[2,3,0,1]
	pshuflw	$27, %xmm2, %xmm2               # xmm2 = xmm2[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm2, %xmm2               # xmm2 = xmm2[0,1,2,3,7,6,5,4]
	packuswb	%xmm4, %xmm2
	movdqa	%xmm3, -144(%rbp,%r11)
	movdqa	%xmm2, -128(%rbp,%r11)
	addq	$32, %r11
	addq	$-32, %rdx
	cmpq	%r11, %r12
	jne	.LBB4_54
# %bb.55:
	cmpq	%r12, %r9
	jne	.LBB4_58
# %bb.56:
	orq	$1, %r12
	testl	%r8d, %r8d
	jg	.LBB4_61
	jmp	.LBB4_57
.LBB4_58:
	leaq	-192(%rbp), %rdx
	addq	%rcx, %rdx
	decq	%rdx
	leaq	(%r12,%rbp), %r11
	addq	$-144, %r11
	subq	%r9, %r12
	xorl	%ecx, %ecx
	.p2align	4
.LBB4_59:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rcx), %r13d
	movb	%r13b, (%r11)
	decq	%rcx
	incq	%r11
	cmpq	%rcx, %r12
	jne	.LBB4_59
# %bb.60:
	notq	%rcx
	addq	%rax, %rcx
	movq	%rcx, %r12
	testl	%r8d, %r8d
	jle	.LBB4_57
.LBB4_61:
	movq	%r10, %xmm1
	punpckldq	.LCPI4_5(%rip), %xmm1   # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI4_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	xorl	%ecx, %ecx
	movsd	.LCPI4_1(%rip), %xmm1           # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_62:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	leaq	1(%rcx), %rax
	movb	%dl, -80(%rbp,%rcx)
	cmpl	%eax, %r8d
	jbe	.LBB4_64
# %bb.63:                               #   in Loop: Header=BB4_62 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	cmpq	$29, %rcx
	movq	%rax, %rcx
	jb	.LBB4_62
.LBB4_64:
	subl	%esi, %edi
	addl	$-2, %edi
	cmpl	$29, %edi
	movl	$29, %ecx
	cmovbl	%edi, %ecx
	incl	%ecx
	.p2align	4
.LBB4_65:                               # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rax)
	jne	.LBB4_68
# %bb.66:                               #   in Loop: Header=BB4_65 Depth=1
	decq	%rax
	decl	%ecx
	leal	1(%rax), %edx
	cmpl	$1, %edx
	jg	.LBB4_65
.LBB4_57:
	movl	%r9d, %r12d
	jmp	.LBB4_104
.LBB4_68:
	movb	$46, -144(%rbp,%r9)
	cmpl	$32, %ecx
	jae	.LBB4_87
# %bb.69:
	xorl	%edx, %edx
	jmp	.LBB4_90
.LBB4_70:
	movl	%ecx, %edx
	andl	$-8, %edx
	movsd	.LCPI4_3(%rip), %xmm3           # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_71:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edx
	jne	.LBB4_71
# %bb.72:
	testl	%eax, %eax
	je	.LBB4_75
.LBB4_73:
	movsd	.LCPI4_1(%rip), %xmm2           # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB4_74:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%eax
	jne	.LBB4_74
.LBB4_75:
	addsd	%xmm3, %xmm1
	movsd	.LCPI4_1(%rip), %xmm3           # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %esi
	ucomisd	%xmm3, %xmm1
	jb	.LBB4_77
# %bb.76:
	divsd	%xmm3, %xmm1
.LBB4_77:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %eax
	movb	%al, -144(%rbp)
	movl	$1, %eax
	cmpl	$2, %r9d
	jb	.LBB4_101
# %bb.78:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB4_80
# %bb.79:
	xorl	%r8d, %r8d
	jmp	.LBB4_83
.LBB4_80:
	movl	%edx, %r9d
	andl	$2147483646, %r9d               # imm = 0x7FFFFFFE
	xorl	%r8d, %r8d
	.p2align	4
.LBB4_81:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	cvttsd2si	%xmm1, %r10d
	addb	$48, %r10b
	cvttpd2dq	%xmm1, %xmm2
	movb	%r10b, -80(%rbp,%r8)
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm1
	mulsd	%xmm3, %xmm1
	cvttsd2si	%xmm1, %r10d
	addb	$48, %r10b
	movb	%r10b, -79(%rbp,%r8)
	addq	$2, %r8
	cvttpd2dq	%xmm1, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm1
	cmpq	%r8, %r9
	jne	.LBB4_81
# %bb.82:
	testb	$1, %dl
	je	.LBB4_84
.LBB4_83:
	mulsd	.LCPI4_1(%rip), %xmm1
	cvttsd2si	%xmm1, %r9d
	addb	$48, %r9b
	movb	%r9b, -80(%rbp,%r8)
.LBB4_84:
	testl	%ecx, %ecx
	je	.LBB4_101
	.p2align	4
.LBB4_85:                               # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rdx)
	jne	.LBB4_93
# %bb.86:                               #   in Loop: Header=BB4_85 Depth=1
	decq	%rdx
	decl	%edi
	cmpl	$1, %edi
	jg	.LBB4_85
	jmp	.LBB4_101
.LBB4_87:
	movl	%ecx, %esi
	movl	%esi, %edx
	andl	$-32, %edx
	leaq	-144(%rbp), %rdi
	addq	%r12, %rdi
	addq	$16, %rdi
	addq	%rdx, %r12
	andl	$-32, %ecx
	xorl	%r8d, %r8d
	.p2align	4
.LBB4_88:                               # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rcx
	jne	.LBB4_88
# %bb.89:
	cmpl	%esi, %edx
	je	.LBB4_104
.LBB4_90:
	leaq	(%rdx,%rbp), %rcx
	addq	$-80, %rcx
	subq	%rdx, %rax
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%edx, %edx
	.p2align	4
.LBB4_91:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx,%rdx), %edi
	movb	%dil, (%rsi,%rdx)
	incq	%rdx
	cmpq	%rdx, %rax
	jne	.LBB4_91
# %bb.92:
	addq	%rdx, %r12
	jmp	.LBB4_104
.LBB4_93:
	movb	$46, -143(%rbp)
	cmpl	$32, %edx
	jae	.LBB4_95
# %bb.94:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB4_98
.LBB4_95:
	movl	%edx, %ecx
	andl	$2147483616, %ecx               # imm = 0x7FFFFFE0
	leaq	2(%rcx), %rax
	xorl	%edi, %edi
	.p2align	4
.LBB4_96:                               # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%rdi), %xmm2
	movapd	-64(%rbp,%rdi), %xmm1
	movupd	%xmm2, -142(%rbp,%rdi)
	movupd	%xmm1, -126(%rbp,%rdi)
	addq	$32, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB4_96
# %bb.97:
	cmpq	%rcx, %rdx
	je	.LBB4_101
.LBB4_98:
	leaq	(%rcx,%rbp), %rdi
	addq	$-80, %rdi
	subq	%rcx, %rdx
	leaq	(%rax,%rbp), %r8
	addq	$-144, %r8
	xorl	%ecx, %ecx
	.p2align	4
.LBB4_99:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rcx), %r9d
	movb	%r9b, (%r8,%rcx)
	incq	%rcx
	cmpq	%rcx, %rdx
	jne	.LBB4_99
# %bb.100:
	addq	%rcx, %rax
.LBB4_101:
	movl	%eax, %edx
	movb	$101, -144(%rbp,%rdx)
	movl	%esi, %ecx
	shrl	$31, %ecx
	addb	%cl, %cl
	addb	$43, %cl
	movb	%cl, -143(%rbp,%rdx)
	addq	$2, %rdx
	movl	%esi, %ecx
	negl	%ecx
	cmovsl	%esi, %ecx
	movl	%ecx, %esi
	cmpl	$100, %ecx
	jb	.LBB4_103
# %bb.102:
	imulq	$1374389535, %rsi, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %eax
	movb	%dil, -144(%rbp,%rdx)
	movl	%eax, %edx
.LBB4_103:
	movl	$3435973837, %eax               # imm = 0xCCCCCCCD
	imulq	%rsi, %rax
	shrq	$35, %rax
	imulq	$429496730, %rax, %rsi          # imm = 0x1999999A
	shrq	$32, %rsi
	addl	%esi, %esi
	leal	(%rsi,%rsi,4), %esi
	movl	%eax, %edi
	subl	%esi, %edi
	orb	$48, %dil
	movslq	%edx, %rdx
	movb	%dil, -144(%rbp,%rdx)
	addl	%eax, %eax
	leal	(%rax,%rax,4), %eax
	subl	%eax, %ecx
	orb	$48, %cl
	leal	2(%rdx), %r12d
	movb	%cl, -143(%rbp,%rdx)
.LBB4_104:
	xorpd	%xmm1, %xmm1
	movapd	%xmm0, -160(%rbp)               # 16-byte Spill
	ucomisd	%xmm0, %xmm1
	seta	%al
	testl	%r15d, %r15d
	setne	%cl
	orb	%al, %cl
	movzbl	%cl, %eax
	addl	%r12d, %eax
	subl	%eax, %ebx
	testl	%r14d, %r14d
	jne	.LBB4_108
# %bb.105:
	testl	%ebx, %ebx
	jle	.LBB4_108
# %bb.106:
	leal	1(%rbx), %r13d
	.p2align	4
.LBB4_107:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%r13d
	cmpl	$1, %r13d
	ja	.LBB4_107
.LBB4_108:
	testl	%r15d, %r15d
	sete	%al
	movapd	-160(%rbp), %xmm1               # 16-byte Reload
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm1, %xmm0
	setbe	%cl
	testb	%al, %cl
	jne	.LBB4_110
# %bb.109:
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm0
	seta	%al
	leal	43(,%rax,2), %edi
	callq	metal_putc
	incl	outn(%rip)
.LBB4_110:
	testl	%r12d, %r12d
	jle	.LBB4_115
# %bb.111:
	movl	%r12d, %r12d
	xorl	%r13d, %r13d
	jmp	.LBB4_113
	.p2align	4
.LBB4_112:                              #   in Loop: Header=BB4_113 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	incl	outn(%rip)
	incq	%r13
	cmpq	%r13, %r12
	je	.LBB4_115
.LBB4_113:                              # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r13), %r15d
	cmpl	$10, %r15d
	jne	.LBB4_112
# %bb.114:                              #   in Loop: Header=BB4_113 Depth=1
	movl	$13, %edi
	callq	metal_putc
	jmp	.LBB4_112
.LBB4_115:
	testl	%r14d, %r14d
	je	.LBB4_119
# %bb.116:
	testl	%ebx, %ebx
	jle	.LBB4_119
# %bb.117:
	incl	%ebx
	.p2align	4
.LBB4_118:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB4_118
.LBB4_119:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB4_120:
	cmpl	$4, %ebx
	jl	.LBB4_123
# %bb.121:
	addl	$-2, %ebx
.LBB4_122:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	metal_putc
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB4_122
.LBB4_123:
	movl	$110, %edi
	callq	oc
	movl	$97, %edi
	callq	oc
	movl	$110, %edi
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	jmp	oc                              # TAILCALL
.Lfunc_end4:
	.size	fnum, .Lfunc_end4-fnum
                                        # -- End function
	.globl	printf                          # -- Begin function printf
	.p2align	4
	.type	printf,@function
printf:                                 # @printf
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$208, %rsp
	movq	%rsi, -200(%rbp)
	movq	%rdx, -192(%rbp)
	movq	%rcx, -184(%rbp)
	movq	%r8, -176(%rbp)
	movq	%r9, -168(%rbp)
	testb	%al, %al
	je	.LBB5_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB5_2:
	leaq	-208(%rbp), %rax
	movq	%rax, -16(%rbp)
	leaq	16(%rbp), %rax
	movq	%rax, -24(%rbp)
	movabsq	$206158430216, %rax             # imm = 0x3000000008
	movq	%rax, -32(%rbp)
	leaq	-32(%rbp), %rsi
	callq	vprintf
	addq	$208, %rsp
	popq	%rbp
	retq
.Lfunc_end5:
	.size	printf, .Lfunc_end5-printf
                                        # -- End function
	.globl	puts                            # -- Begin function puts
	.p2align	4
	.type	puts,@function
puts:                                   # @puts
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movzbl	(%rdi), %r14d
	testb	%r14b, %r14b
	je	.LBB6_5
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	jmp	.LBB6_2
	.p2align	4
.LBB6_4:                                #   in Loop: Header=BB6_2 Depth=1
	movsbl	%r14b, %edi
	callq	metal_putc
	movzbl	(%rbx), %r14d
	incq	%rbx
	testb	%r14b, %r14b
	je	.LBB6_5
.LBB6_2:                                # =>This Inner Loop Header: Depth=1
	cmpb	$10, %r14b
	jne	.LBB6_4
# %bb.3:                                #   in Loop: Header=BB6_2 Depth=1
	movl	$13, %edi
	callq	metal_putc
	jmp	.LBB6_4
.LBB6_5:
	movl	$13, %edi
	callq	metal_putc
	movl	$10, %edi
	callq	metal_putc
	xorl	%eax, %eax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end6:
	.size	puts, .Lfunc_end6-puts
                                        # -- End function
	.globl	fflush                          # -- Begin function fflush
	.p2align	4
	.type	fflush,@function
fflush:                                 # @fflush
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end7:
	.size	fflush, .Lfunc_end7-fflush
                                        # -- End function
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str,@object                  # @.str
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str:
	.asciz	"(null)"
	.size	.L.str, 7

	.type	.L.str.1,@object                # @.str.1
.L.str.1:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.1, 17

	.type	.L.str.2,@object                # @.str.2
.L.str.2:
	.asciz	"0123456789abcdef"
	.size	.L.str.2, 17

	.ident	"clang version 22.1.8"
	.section	".note.GNU-stack","",@progbits
	.addrsig
