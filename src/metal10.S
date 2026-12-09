/* metal0.S - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   metal0v (metal10): cere placa video de la incarcator (Limine/GRUB) si mapeaza 64 GB.
   Pion & Claude, 27.11.2026 */
        .set MB_MAGIC, 0x1BADB002
        .set MB_FLAGS, 0x00010007          /* aliniere, harta memoriei, adrese in antet (merge si cu ELF64) */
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
        .long 0, 0, 0, 32                  /* video: liniar, rezolutia ecranului, 32 biti */

        .globl _start32
_start32:
        cli
        mov $stack_top, %esp
        mov %ebx, mb_info                  /* adresa structurii multiboot, pentru mai tarziu */
        /* tabele de pagini: primii 64 GB identic, cu pagini de 2 MB */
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
        cmp $64, %ecx
        jne 1b
        mov $pd0, %edi
        mov $0, %ecx
2:      mov %ecx, %eax
        shl $21, %eax
        or $0x83, %eax                     /* prezent, scriere, pagina mare */
        mov %eax, (%edi,%ecx,8)
        mov %ecx, %eax
        shr $11, %eax                      /* partea de sus a adresei (peste 4 GB) */
        mov %eax, 4(%edi,%ecx,8)
        inc %ecx
        cmp $32768, %ecx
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
        call metal_porneste                /* metal10: fereastra pentru controlerul USB peste 4 GB */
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
        .globl pd0
pd0:    .skip 4096*64
        .globl mb_info
mb_info: .skip 8
        .align 16
        .skip 65536
stack_top:
	.text
	.file	"rt10all.c"
	.globl	memset                          # -- Begin function memset
	.p2align	4, 0x90
	.type	memset,@function
memset:                                 # @memset
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdx, %rcx
	movl	%esi, %eax
	movq	%rdi, %rdx
	#APP
	rep		stosb	%al, %es:(%rdi)
	#NO_APP
	movq	%rdx, %rax
	popq	%rbp
	retq
.Lfunc_end0:
	.size	memset, .Lfunc_end0-memset
                                        # -- End function
	.globl	malloc                          # -- Begin function malloc
	.p2align	4, 0x90
	.type	malloc,@function
malloc:                                 # @malloc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movq	%rdi, %rbx
	movq	heap(%rip), %rax
	testq	%rax, %rax
	jne	.LBB1_23
# %bb.1:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB1_2
# %bb.3:
	movl	(%rax), %ecx
	movl	$__bss_end, %esi
	testb	$8, %cl
	je	.LBB1_13
# %bb.4:
	movl	20(%rax), %edx
	testq	%rdx, %rdx
	je	.LBB1_13
# %bb.5:
	movl	24(%rax), %esi
	cmpl	$1, %edx
	jne	.LBB1_7
# %bb.6:
	movl	$1, %r8d
	xorl	%edi, %edi
	jmp	.LBB1_10
.LBB1_2:
	movl	$__bss_end, %esi
	jmp	.LBB1_14
.LBB1_7:
	movl	%edx, %r9d
	andl	$-2, %r9d
	xorl	%r8d, %r8d
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB1_8:                                # =>This Inner Loop Header: Depth=1
	movl	%r8d, %r10d
	andl	$-8, %r10d
	movl	4(%rsi,%r10,4), %r11d
	movl	20(%rsi,%r10,4), %r10d
	cmpq	%r11, %rdi
	cmovbeq	%r11, %rdi
	cmpq	%r10, %rdi
	cmovbeq	%r10, %rdi
	addq	$8, %r8
	addq	$-2, %r9
	jne	.LBB1_8
# %bb.9:
	andl	$-8, %r8d
	orq	$1, %r8
.LBB1_10:
	testb	$1, %dl
	je	.LBB1_12
# %bb.11:
	movl	(%rsi,%r8,4), %edx
	cmpq	%rdx, %rdi
	cmovbeq	%rdx, %rdi
.LBB1_12:
	movl	$__bss_end, %esi
	cmpq	$__bss_end, %rdi
	cmovaq	%rdi, %rsi
.LBB1_13:
	testb	$64, %cl
	je	.LBB1_14
# %bb.15:
	movl	44(%rax), %edx
	testq	%rdx, %rdx
	je	.LBB1_14
# %bb.16:
	movl	48(%rax), %edi
	addq	%rdi, %rdx
	xorl	%ecx, %ecx
	movabsq	$4294967296, %r8                # imm = 0x100000000
	xorl	%eax, %eax
	jmp	.LBB1_17
	.p2align	4, 0x90
.LBB1_21:                               #   in Loop: Header=BB1_17 Depth=1
	movl	(%rdi), %r9d
	addl	$4, %r9d
	addq	%r9, %rdi
	cmpq	%rdx, %rdi
	jae	.LBB1_22
.LBB1_17:                               # =>This Inner Loop Header: Depth=1
	cmpl	$1, 20(%rdi)
	jne	.LBB1_21
# %bb.18:                               #   in Loop: Header=BB1_17 Depth=1
	movq	4(%rdi), %r11
	cmpq	$1048576, %r11                  # imm = 0x100000
	jb	.LBB1_21
# %bb.19:                               #   in Loop: Header=BB1_17 Depth=1
	movq	12(%rdi), %r9
	addq	%r11, %r9
	cmpq	%r8, %r9
	cmovaeq	%r8, %r9
	cmpq	%r11, %rsi
	movq	%r11, %r14
	cmovaq	%rsi, %r14
	cmpq	%r9, %rsi
	movq	%r11, %r10
	cmovbq	%r14, %r10
	cmpq	%r11, %rsi
	cmovaq	%r9, %r10
	cmpq	%r9, %rsi
	cmovbq	%r14, %r10
	movq	%r9, %r11
	subq	%r10, %r11
	jbe	.LBB1_21
# %bb.20:                               #   in Loop: Header=BB1_17 Depth=1
	movq	%rax, %r14
	subq	%rcx, %r14
	cmpq	%r14, %r11
	cmovaq	%r9, %rax
	cmovaq	%r10, %rcx
	jmp	.LBB1_21
.LBB1_14:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
.LBB1_22:
	movq	%rax, %rdx
	subq	%rcx, %rdx
	cmpq	$16777216, %rdx                 # imm = 0x1000000
	movl	$0, %edx
	cmovaeq	%rax, %rdx
	cmovaeq	%rcx, %rsi
	addq	$4095, %rsi                     # imm = 0xFFF
	andq	$-4096, %rsi                    # imm = 0xF000
	movq	%rsi, heap(%rip)
	movq	%rdx, heap_cap(%rip)
	movq	%rdx, %rax
	subq	%rsi, %rax
	shrq	$20, %rax
	cmpq	$1, %rdx
	movl	$0, %edx
	sbbl	%edx, %edx
	orl	%eax, %edx
	movl	$.L.str.4, %edi
	xorl	%eax, %eax
	callq	printf
	movq	heap(%rip), %rax
.LBB1_23:
	addq	$15, %rbx
	andq	$-16, %rbx
	addq	%rax, %rbx
	movq	%rbx, heap(%rip)
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end1:
	.size	malloc, .Lfunc_end1-malloc
                                        # -- End function
	.globl	calloc                          # -- Begin function calloc
	.p2align	4, 0x90
	.type	calloc,@function
calloc:                                 # @calloc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movq	%rdi, %rbx
	imulq	%rsi, %rbx
	movq	%rbx, %rdi
	callq	malloc
	movq	%rax, %rdx
	xorl	%eax, %eax
	movq	%rdx, %rdi
	movq	%rbx, %rcx
	#APP
	rep		stosb	%al, %es:(%rdi)
	#NO_APP
	movq	%rdx, %rax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end2:
	.size	calloc, .Lfunc_end2-calloc
                                        # -- End function
	.globl	free                            # -- Begin function free
	.p2align	4, 0x90
	.type	free,@function
free:                                   # @free
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	popq	%rbp
	retq
.Lfunc_end3:
	.size	free, .Lfunc_end3-free
                                        # -- End function
	.globl	realloc                         # -- Begin function realloc
	.p2align	4, 0x90
	.type	realloc,@function
realloc:                                # @realloc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movq	%rsi, %rbx
	movq	%rdi, %r14
	movq	%rsi, %rdi
	callq	malloc
	testq	%r14, %r14
	je	.LBB4_2
# %bb.1:
	movq	%rax, %rdi
	movq	%r14, %rsi
	movq	%rbx, %rdx
	movq	%rax, %rbx
	callq	memcpy
	movq	%rbx, %rax
.LBB4_2:
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end4:
	.size	realloc, .Lfunc_end4-realloc
                                        # -- End function
	.globl	memcpy                          # -- Begin function memcpy
	.p2align	4, 0x90
	.type	memcpy,@function
memcpy:                                 # @memcpy
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r12
	pushq	%rbx
	movq	%rdi, %rbx
	cmpq	$fbhdr+32, %rdi
	jne	.LBB5_56
# %bb.1:
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	je	.LBB5_56
# %bb.2:
	cmpl	$3361863, (%rsi)                # imm = 0x334C47
	jne	.LBB5_23
# %bb.3:
	movq	glpix(%rip), %rax
	testq	%rax, %rax
	je	.LBB5_5
# %bb.4:
	movq	glz(%rip), %rdx
	jmp	.LBB5_6
.LBB5_56:
	movq	%rbx, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
.LBB5_57:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r12
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB5_23:
	movl	lat(%rip), %eax
	cmpl	%eax, pas(%rip)
	jne	.LBB5_37
# %bb.24:
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_57
# %bb.25:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	movslq	lat(%rip), %rdx
	movslq	ina(%rip), %rsi
	movq	%rcx, %rdi
	imulq	%rdx, %rdi
	shlq	$2, %rdi
	addq	lfb(%rip), %rdi
	leaq	(,%rdx,4), %r8
	xorl	%r9d, %r9d
	jmp	.LBB5_26
	.p2align	4, 0x90
.LBB5_36:                               #   in Loop: Header=BB5_26 Depth=1
	incq	%r9
	addq	%r8, %rdi
	cmpq	$17, %r9
	je	.LBB5_57
.LBB5_26:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_28 Depth 2
	movq	sageata.f(,%r9,8), %r10
	movzbl	(%r10), %r15d
	testb	%r15b, %r15b
	je	.LBB5_36
# %bb.27:                               #   in Loop: Header=BB5_26 Depth=1
	leaq	(%r9,%rcx), %r11
	incq	%r10
	movq	%rax, %r14
	jmp	.LBB5_28
.LBB5_31:                               #   in Loop: Header=BB5_28 Depth=2
	xorl	%r15d, %r15d
.LBB5_34:                               #   in Loop: Header=BB5_28 Depth=2
	movl	%r15d, (%rdi,%r14,4)
.LBB5_35:                               #   in Loop: Header=BB5_28 Depth=2
	movzbl	(%r10), %r15d
	incq	%r10
	incq	%r14
	testb	%r15b, %r15b
	je	.LBB5_36
.LBB5_28:                               #   Parent Loop BB5_26 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %r14
	jge	.LBB5_35
# %bb.29:                               #   in Loop: Header=BB5_28 Depth=2
	cmpq	%rsi, %r11
	jge	.LBB5_35
# %bb.30:                               #   in Loop: Header=BB5_28 Depth=2
	cmpb	$88, %r15b
	je	.LBB5_31
# %bb.32:                               #   in Loop: Header=BB5_28 Depth=2
	movzbl	%r15b, %r15d
	cmpl	$79, %r15d
	jne	.LBB5_35
# %bb.33:                               #   in Loop: Header=BB5_28 Depth=2
	movl	$16777215, %r15d                # imm = 0xFFFFFF
	jmp	.LBB5_34
.LBB5_37:
	movq	glpix(%rip), %rdi
	testq	%rdi, %rdi
	jne	.LBB5_39
# %bb.38:
	cltq
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	movq	%rsi, %r14
	callq	malloc
	movq	%rax, glpix(%rip)
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%r14, %rsi
	movq	%rax, glz(%rip)
	movq	glpix(%rip), %rdi
	movl	lat(%rip), %eax
.LBB5_39:
	cltq
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movq	glpix(%rip), %rax
	movslq	lat(%rip), %rcx
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_52
# %bb.40:
	movslq	mx(%rip), %rdx
	movslq	my(%rip), %rsi
	movslq	ina(%rip), %rdi
	movq	%rsi, %r8
	imulq	%rcx, %r8
	leaq	(%rax,%r8,4), %r8
	leaq	(,%rcx,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_41
	.p2align	4, 0x90
.LBB5_51:                               #   in Loop: Header=BB5_41 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_52
.LBB5_41:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_43 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r12d
	testb	%r12b, %r12b
	je	.LBB5_51
# %bb.42:                               #   in Loop: Header=BB5_41 Depth=1
	leaq	(%r10,%rsi), %r14
	incq	%r11
	movq	%rdx, %r15
	jmp	.LBB5_43
.LBB5_46:                               #   in Loop: Header=BB5_43 Depth=2
	xorl	%r12d, %r12d
.LBB5_49:                               #   in Loop: Header=BB5_43 Depth=2
	movl	%r12d, (%r8,%r15,4)
.LBB5_50:                               #   in Loop: Header=BB5_43 Depth=2
	movzbl	(%r11), %r12d
	incq	%r11
	incq	%r15
	testb	%r12b, %r12b
	je	.LBB5_51
.LBB5_43:                               #   Parent Loop BB5_41 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rcx, %r15
	jge	.LBB5_50
# %bb.44:                               #   in Loop: Header=BB5_43 Depth=2
	cmpq	%rdi, %r14
	jge	.LBB5_50
# %bb.45:                               #   in Loop: Header=BB5_43 Depth=2
	cmpb	$88, %r12b
	je	.LBB5_46
# %bb.47:                               #   in Loop: Header=BB5_43 Depth=2
	movzbl	%r12b, %r12d
	cmpl	$79, %r12d
	jne	.LBB5_50
# %bb.48:                               #   in Loop: Header=BB5_43 Depth=2
	movl	$16777215, %r12d                # imm = 0xFFFFFF
	jmp	.LBB5_49
.LBB5_52:
	cmpl	%ecx, pas(%rip)
	jne	.LBB5_53
# %bb.59:
	movq	lfb(%rip), %rdi
	movslq	ina(%rip), %rdx
	imulq	%rdx, %rcx
	shlq	$2, %rcx
	movq	%rax, %rsi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB5_57
.LBB5_5:
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	movq	%rsi, %r14
	callq	malloc
	movq	%rax, glpix(%rip)
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%r14, %rsi
	movq	%rax, %rdx
	movq	%rax, glz(%rip)
	movq	glpix(%rip), %rax
.LBB5_6:
	movl	lat(%rip), %ecx
	movl	ina(%rip), %r8d
	movq	%rsi, %rdi
	movq	%rax, %rsi
	callq	gl_deseneaza
	movq	glpix(%rip), %rax
	movslq	lat(%rip), %rcx
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_19
# %bb.7:
	movslq	mx(%rip), %rdx
	movslq	my(%rip), %rsi
	movslq	ina(%rip), %rdi
	movq	%rsi, %r8
	imulq	%rcx, %r8
	leaq	(%rax,%r8,4), %r8
	leaq	(,%rcx,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_8
	.p2align	4, 0x90
.LBB5_18:                               #   in Loop: Header=BB5_8 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_19
.LBB5_8:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_10 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r12d
	testb	%r12b, %r12b
	je	.LBB5_18
# %bb.9:                                #   in Loop: Header=BB5_8 Depth=1
	leaq	(%r10,%rsi), %r14
	incq	%r11
	movq	%rdx, %r15
	jmp	.LBB5_10
.LBB5_13:                               #   in Loop: Header=BB5_10 Depth=2
	xorl	%r12d, %r12d
.LBB5_16:                               #   in Loop: Header=BB5_10 Depth=2
	movl	%r12d, (%r8,%r15,4)
.LBB5_17:                               #   in Loop: Header=BB5_10 Depth=2
	movzbl	(%r11), %r12d
	incq	%r11
	incq	%r15
	testb	%r12b, %r12b
	je	.LBB5_18
.LBB5_10:                               #   Parent Loop BB5_8 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rcx, %r15
	jge	.LBB5_17
# %bb.11:                               #   in Loop: Header=BB5_10 Depth=2
	cmpq	%rdi, %r14
	jge	.LBB5_17
# %bb.12:                               #   in Loop: Header=BB5_10 Depth=2
	cmpb	$88, %r12b
	je	.LBB5_13
# %bb.14:                               #   in Loop: Header=BB5_10 Depth=2
	movzbl	%r12b, %r12d
	cmpl	$79, %r12d
	jne	.LBB5_17
# %bb.15:                               #   in Loop: Header=BB5_10 Depth=2
	movl	$16777215, %r12d                # imm = 0xFFFFFF
	jmp	.LBB5_16
.LBB5_19:
	cmpl	%ecx, pas(%rip)
	jne	.LBB5_20
# %bb.58:
	movq	lfb(%rip), %rdi
	movslq	ina(%rip), %rdx
	imulq	%rdx, %rcx
	shlq	$2, %rcx
	movq	%rax, %rsi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB5_57
.LBB5_20:
	cmpl	$0, ina(%rip)
	jle	.LBB5_57
# %bb.21:
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB5_22:                               # =>This Inner Loop Header: Depth=1
	movslq	pas(%rip), %rdi
	imulq	%rdx, %rdi
	shlq	$2, %rdi
	addq	lfb(%rip), %rdi
	movslq	lat(%rip), %rcx
	movq	%rdx, %rsi
	imulq	%rcx, %rsi
	leaq	(%rax,%rsi,4), %rsi
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	incq	%rdx
	movslq	ina(%rip), %rcx
	cmpq	%rcx, %rdx
	jl	.LBB5_22
	jmp	.LBB5_57
.LBB5_53:
	cmpl	$0, ina(%rip)
	jle	.LBB5_57
# %bb.54:
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB5_55:                               # =>This Inner Loop Header: Depth=1
	movslq	pas(%rip), %rdi
	imulq	%rdx, %rdi
	shlq	$2, %rdi
	addq	lfb(%rip), %rdi
	movslq	lat(%rip), %rcx
	movq	%rdx, %rsi
	imulq	%rcx, %rsi
	leaq	(%rax,%rsi,4), %rsi
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	incq	%rdx
	movslq	ina(%rip), %rcx
	cmpq	%rcx, %rdx
	jl	.LBB5_55
	jmp	.LBB5_57
.Lfunc_end5:
	.size	memcpy, .Lfunc_end5-memcpy
                                        # -- End function
	.globl	strlen                          # -- Begin function strlen
	.p2align	4, 0x90
	.type	strlen,@function
strlen:                                 # @strlen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	.p2align	4, 0x90
.LBB6_1:                                # =>This Inner Loop Header: Depth=1
	cmpb	$0, 1(%rdi,%rax)
	leaq	1(%rax), %rax
	jne	.LBB6_1
# %bb.2:
	popq	%rbp
	retq
.Lfunc_end6:
	.size	strlen, .Lfunc_end6-strlen
                                        # -- End function
	.globl	strcpy                          # -- Begin function strcpy
	.p2align	4, 0x90
	.type	strcpy,@function
strcpy:                                 # @strcpy
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdi, %rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB7_1:                                # =>This Inner Loop Header: Depth=1
	movzbl	(%rsi,%rcx), %edx
	movb	%dl, (%rax,%rcx)
	incq	%rcx
	testb	%dl, %dl
	jne	.LBB7_1
# %bb.2:
	popq	%rbp
	retq
.Lfunc_end7:
	.size	strcpy, .Lfunc_end7-strcpy
                                        # -- End function
	.globl	strcat                          # -- Begin function strcat
	.p2align	4, 0x90
	.type	strcat,@function
strcat:                                 # @strcat
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdi, %rax
	movq	%rdi, %rcx
	.p2align	4, 0x90
.LBB8_1:                                # =>This Inner Loop Header: Depth=1
	cmpb	$0, (%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB8_1
# %bb.2:
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB8_3:                                # =>This Inner Loop Header: Depth=1
	movzbl	(%rsi,%rdx), %edi
	movb	%dil, -1(%rcx,%rdx)
	incq	%rdx
	testb	%dil, %dil
	jne	.LBB8_3
# %bb.4:
	popq	%rbp
	retq
.Lfunc_end8:
	.size	strcat, .Lfunc_end8-strcat
                                        # -- End function
	.globl	strcmp                          # -- Begin function strcmp
	.p2align	4, 0x90
	.type	strcmp,@function
strcmp:                                 # @strcmp
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movzbl	(%rdi), %eax
	testb	%al, %al
	je	.LBB9_1
# %bb.2:
	incq	%rdi
	.p2align	4, 0x90
.LBB9_3:                                # =>This Inner Loop Header: Depth=1
	cmpb	(%rsi), %al
	jne	.LBB9_6
# %bb.4:                                #   in Loop: Header=BB9_3 Depth=1
	incq	%rsi
	movzbl	(%rdi), %eax
	incq	%rdi
	testb	%al, %al
	jne	.LBB9_3
# %bb.5:
	xorl	%eax, %eax
.LBB9_6:
	movzbl	%al, %eax
	jmp	.LBB9_7
.LBB9_1:
	xorl	%eax, %eax
.LBB9_7:
	movzbl	(%rsi), %ecx
	subl	%ecx, %eax
	popq	%rbp
	retq
.Lfunc_end9:
	.size	strcmp, .Lfunc_end9-strcmp
                                        # -- End function
	.globl	getenv                          # -- Begin function getenv
	.p2align	4, 0x90
	.type	getenv,@function
getenv:                                 # @getenv
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpb	$69, (%rdi)
	jne	.LBB10_4
# %bb.1:
	cmpb	$85, 1(%rdi)
	jne	.LBB10_4
# %bb.2:
	xorl	%eax, %eax
	cmpb	$69, 5(%rdi)
	movl	$.L.str, %ecx
	cmoveq	%rcx, %rax
	popq	%rbp
	retq
.LBB10_4:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end10:
	.size	getenv, .Lfunc_end10-getenv
                                        # -- End function
	.globl	open                            # -- Begin function open
	.p2align	4, 0x90
	.type	open,@function
open:                                   # @open
# %bb.0:
	movq	$-1, %rcx
	.p2align	4, 0x90
.LBB11_1:                               # =>This Inner Loop Header: Depth=1
	cmpb	$0, 1(%rdi,%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB11_1
# %bb.2:
	cmpq	$4, %rcx
	jb	.LBB11_40
# %bb.3:
	cmpb	$46, -3(%rdi,%rcx)
	jne	.LBB11_40
# %bb.4:
	movzbl	-2(%rdi,%rcx), %eax
	cmpl	$105, %eax
	je	.LBB11_39
# %bb.5:
	cmpl	$102, %eax
	jne	.LBB11_40
# %bb.6:
	cmpb	$98, -1(%rdi,%rcx)
	jne	.LBB11_40
# %bb.7:
	movl	$3, %eax
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB11_41
# %bb.8:
	pushq	%rbp
	movq	%rsp, %rbp
	callq	video_porneste
	testl	%eax, %eax
	popq	%rbp
	je	.LBB11_40
# %bb.9:
	movb	$1, ecran_activ(%rip)
	cmpb	$0, ps2_gata(%rip)
	jne	.LBB11_34
# %bb.10:
	movb	$1, ps2_gata(%rip)
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB11_11:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_13
# %bb.12:                               #   in Loop: Header=BB11_11 Depth=1
	testb	%dl, %dl
	je	.LBB11_11
.LBB11_13:
	movb	$-88, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	lat(%rip), %eax
	movl	%eax, %ecx
	shrl	$31, %ecx
	addl	%eax, %ecx
	sarl	%ecx
	movl	%ecx, mx(%rip)
	movl	ina(%rip), %eax
	movl	%eax, %ecx
	shrl	$31, %ecx
	addl	%eax, %ecx
	sarl	%ecx
	movl	%ecx, my(%rip)
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB11_14:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_16
# %bb.15:                               #   in Loop: Header=BB11_14 Depth=1
	testb	%dl, %dl
	je	.LBB11_14
.LBB11_16:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB11_17:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_19
# %bb.18:                               #   in Loop: Header=BB11_17 Depth=1
	testb	%dl, %dl
	je	.LBB11_17
.LBB11_19:
	movb	$-10, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB11_21:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB11_22
# %bb.20:                               #   in Loop: Header=BB11_21 Depth=1
	decl	%ecx
	jne	.LBB11_21
	jmp	.LBB11_23
.LBB11_39:
	movl	$4, %eax
	cmpb	$110, -1(%rdi,%rcx)
	je	.LBB11_41
.LBB11_40:
	movl	$-1, %eax
.LBB11_41:
	retq
.LBB11_22:
	#APP
	inb	$96, %al
	#NO_APP
.LBB11_23:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB11_24:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_26
# %bb.25:                               #   in Loop: Header=BB11_24 Depth=1
	testb	%dl, %dl
	je	.LBB11_24
.LBB11_26:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB11_27:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_29
# %bb.28:                               #   in Loop: Header=BB11_27 Depth=1
	testb	%dl, %dl
	je	.LBB11_27
.LBB11_29:
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB11_31:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB11_32
# %bb.30:                               #   in Loop: Header=BB11_31 Depth=1
	decl	%ecx
	jne	.LBB11_31
	jmp	.LBB11_33
.LBB11_32:
	#APP
	inb	$96, %al
	#NO_APP
.LBB11_33:
	movl	mx(%rip), %eax
	movl	%eax, inbuf+4(%rip)
	movl	my(%rip), %eax
	movl	%eax, inbuf+8(%rip)
.LBB11_34:
	cmpq	$0, tsc_ms(%rip)
	movl	$3, %eax
	jne	.LBB11_38
# %bb.35:
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	orb	$1, %al
	#APP
	outb	%al, $97
	#NO_APP
	movb	$-80, %al
	#APP
	outb	%al, $67
	#NO_APP
	movb	$-100, %al
	#APP
	outb	%al, $66
	#NO_APP
	movb	$46, %al
	#APP
	outb	%al, $66
	#NO_APP
	#APP
	rdtsc
	#NO_APP
	movl	%eax, %esi
	movl	%edx, %ecx
	negl	%ecx
.LBB11_36:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB11_36
# %bb.37:
	shlq	$32, %rcx
	movl	%esi, %esi
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %edi
	orq	%rdx, %rdi
	subq	%rsi, %rcx
	addq	%rdi, %rcx
	movabsq	$-3689348814741910323, %rdx     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rcx, %rax
	mulq	%rdx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	movl	$1000, %eax                     # imm = 0x3E8
	cmovaeq	%rdx, %rax
	movq	%rax, tsc_ms(%rip)
	movq	%rdi, tsc0(%rip)
	movl	$3, %eax
.LBB11_38:
	movl	lat(%rip), %ecx
	movl	%ecx, fbhdr+4(%rip)
	movl	ina(%rip), %ecx
	movl	%ecx, fbhdr+8(%rip)
	movabsq	$4294967296, %rcx               # imm = 0x100000000
	movq	%rcx, fbhdr+12(%rip)
	movl	$0, fbhdr+20(%rip)
	retq
.Lfunc_end11:
	.size	open, .Lfunc_end11-open
                                        # -- End function
	.globl	lseek                           # -- Begin function lseek
	.p2align	4, 0x90
	.type	lseek,@function
lseek:                                  # @lseek
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpl	$4, %edi
	je	.LBB12_1
# %bb.2:
	cmpl	$3, %edi
	jne	.LBB12_4
# %bb.3:
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	leaq	32(,%rcx,4), %rax
	popq	%rbp
	retq
.LBB12_1:
	movl	$4096, %eax                     # imm = 0x1000
	popq	%rbp
	retq
.LBB12_4:
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end12:
	.size	lseek, .Lfunc_end12-lseek
                                        # -- End function
	.globl	mmap                            # -- Begin function mmap
	.p2align	4, 0x90
	.type	mmap,@function
mmap:                                   # @mmap
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpl	$3, %r8d
	je	.LBB13_1
# %bb.2:
	cmpl	$4, %r8d
	jne	.LBB13_4
# %bb.3:
	movl	$inbuf, %eax
	popq	%rbp
	retq
.LBB13_1:
	movl	$fbhdr, %eax
	popq	%rbp
	retq
.LBB13_4:
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end13:
	.size	mmap, .Lfunc_end13-mmap
                                        # -- End function
	.globl	munmap                          # -- Begin function munmap
	.p2align	4, 0x90
	.type	munmap,@function
munmap:                                 # @munmap
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end14:
	.size	munmap, .Lfunc_end14-munmap
                                        # -- End function
	.globl	close                           # -- Begin function close
	.p2align	4, 0x90
	.type	close,@function
close:                                  # @close
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end15:
	.size	close, .Lfunc_end15-close
                                        # -- End function
	.globl	usleep                          # -- Begin function usleep
	.p2align	4, 0x90
	.type	usleep,@function
usleep:                                 # @usleep
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%rbx
	pushq	%rax
	cmpq	$0, tsc_ms(%rip)
	movabsq	$-3689348814741910323, %rbx     # imm = 0xCCCCCCCCCCCCCCCD
	jne	.LBB16_4
# %bb.1:
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	orb	$1, %al
	#APP
	outb	%al, $97
	#NO_APP
	movb	$-80, %al
	#APP
	outb	%al, $67
	#NO_APP
	movb	$-100, %al
	#APP
	outb	%al, $66
	#NO_APP
	movb	$46, %al
	#APP
	outb	%al, $66
	#NO_APP
	#APP
	rdtsc
	#NO_APP
	movl	%eax, %esi
	movl	%edx, %ecx
	negl	%ecx
	.p2align	4, 0x90
.LBB16_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB16_2
# %bb.3:
	shlq	$32, %rcx
	movl	%esi, %esi
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %r8d
	orq	%rdx, %r8
	subq	%rsi, %rcx
	addq	%r8, %rcx
	movq	%rcx, %rax
	mulq	%rbx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	movl	$1000, %eax                     # imm = 0x3E8
	cmovaeq	%rdx, %rax
	movq	%rax, tsc_ms(%rip)
	movq	%r8, tsc0(%rip)
.LBB16_4:
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	subq	tsc0(%rip), %rax
	addq	%rdx, %rax
	imulq	$1000, %rax, %rax               # imm = 0x3E8
	movq	tsc_ms(%rip), %rcx
	movq	%rax, %rdx
	orq	%rcx, %rdx
	shrq	$32, %rdx
	je	.LBB16_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	jmp	.LBB16_7
.LBB16_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
.LBB16_7:
	movl	%edi, %r14d
	addq	%rax, %r14
	movl	$1000, %r15d                    # imm = 0x3E8
	jmp	.LBB16_8
	.p2align	4, 0x90
.LBB16_13:                              #   in Loop: Header=BB16_8 Depth=1
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
	cmpq	%r14, %rax
	jae	.LBB16_16
.LBB16_8:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB16_10 Depth 2
	callq	intrare
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB16_12
# %bb.9:                                #   in Loop: Header=BB16_8 Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	orb	$1, %al
	#APP
	outb	%al, $97
	#NO_APP
	movb	$-80, %al
	#APP
	outb	%al, $67
	#NO_APP
	movb	$-100, %al
	#APP
	outb	%al, $66
	#NO_APP
	movb	$46, %al
	#APP
	outb	%al, $66
	#NO_APP
	#APP
	rdtsc
	#NO_APP
	movl	%eax, %esi
	movl	%edx, %ecx
	negl	%ecx
	.p2align	4, 0x90
.LBB16_10:                              #   Parent Loop BB16_8 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB16_10
# %bb.11:                               #   in Loop: Header=BB16_8 Depth=1
	shlq	$32, %rcx
	movl	%esi, %esi
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %edi
	orq	%rdx, %rdi
	subq	%rsi, %rcx
	addq	%rdi, %rcx
	movq	%rcx, %rax
	mulq	%rbx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	cmovbq	%r15, %rdx
	movq	%rdx, tsc_ms(%rip)
	movq	%rdi, tsc0(%rip)
.LBB16_12:                              #   in Loop: Header=BB16_8 Depth=1
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	subq	tsc0(%rip), %rax
	addq	%rdx, %rax
	imulq	$1000, %rax, %rax               # imm = 0x3E8
	movq	tsc_ms(%rip), %rcx
	movq	%rax, %rdx
	orq	%rcx, %rdx
	shrq	$32, %rdx
	je	.LBB16_13
# %bb.14:                               #   in Loop: Header=BB16_8 Depth=1
	xorl	%edx, %edx
	divq	%rcx
	cmpq	%r14, %rax
	jb	.LBB16_8
.LBB16_16:
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end16:
	.size	usleep, .Lfunc_end16-usleep
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function intrare
	.type	intrare,@function
intrare:                                # @intrare
# %bb.0:
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB17_44
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$64, %edx
	movl	$kb_mic, %esi
	jmp	.LBB17_2
	.p2align	4, 0x90
.LBB17_5:                               #   in Loop: Header=BB17_2 Depth=1
	movb	$1, kb_e0(%rip)
.LBB17_42:                              #   in Loop: Header=BB17_2 Depth=1
	decl	%edx
	je	.LBB17_43
.LBB17_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB17_43
# %bb.3:                                #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	jne	.LBB17_27
# %bb.4:                                #   in Loop: Header=BB17_2 Depth=1
	cmpb	$-32, %al
	je	.LBB17_5
# %bb.6:                                #   in Loop: Header=BB17_2 Depth=1
	movzbl	%al, %edi
	movl	%edi, %ecx
	andl	$127, %ecx
	cmpb	$0, kb_e0(%rip)
	movb	$0, kb_e0(%rip)
	je	.LBB17_7
# %bb.10:                               #   in Loop: Header=BB17_2 Depth=1
	testb	%al, %al
	js	.LBB17_42
# %bb.11:                               #   in Loop: Header=BB17_2 Depth=1
	leal	-28(%rcx), %eax
	cmpl	$55, %eax
	ja	.LBB17_42
# %bb.12:                               #   in Loop: Header=BB17_2 Depth=1
	jmpq	*.LJTI17_0(,%rax,8)
.LBB17_15:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1019, inbuf+60(%rip)           # imm = 0x3FB
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
	.p2align	4, 0x90
.LBB17_27:                              #   in Loop: Header=BB17_2 Depth=1
	movslq	mn(%rip), %rcx
	testq	%rcx, %rcx
	jne	.LBB17_29
# %bb.28:                               #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, %edi
	andb	$8, %dil
	je	.LBB17_42
.LBB17_29:                              #   in Loop: Header=BB17_2 Depth=1
	movzbl	%al, %eax
	leal	1(%rcx), %edi
	movl	%edi, mn(%rip)
	movl	%eax, mpkt(,%rcx,4)
	cmpl	$3, %edi
	jne	.LBB17_42
# %bb.30:                               #   in Loop: Header=BB17_2 Depth=1
	movl	$0, mn(%rip)
	movl	mpkt+4(%rip), %ecx
	movl	mpkt(%rip), %eax
	movl	%eax, %edi
	andl	$16, %edi
	shll	$4, %edi
	subl	%edi, %ecx
	movl	%eax, %edi
	andl	$32, %edi
	shll	$3, %edi
	subl	mpkt+8(%rip), %edi
	addl	my(%rip), %edi
	addl	mx(%rip), %ecx
	movl	%ecx, mx(%rip)
	movl	%edi, my(%rip)
	js	.LBB17_31
# %bb.32:                               #   in Loop: Header=BB17_2 Depth=1
	testl	%edi, %edi
	js	.LBB17_33
.LBB17_34:                              #   in Loop: Header=BB17_2 Depth=1
	movl	lat(%rip), %r8d
	cmpl	%r8d, %ecx
	jl	.LBB17_36
# %bb.35:                               #   in Loop: Header=BB17_2 Depth=1
	decl	%r8d
	movl	%r8d, mx(%rip)
	movl	%r8d, %ecx
.LBB17_36:                              #   in Loop: Header=BB17_2 Depth=1
	movl	ina(%rip), %r8d
	cmpl	%r8d, %edi
	jl	.LBB17_38
# %bb.37:                               #   in Loop: Header=BB17_2 Depth=1
	decl	%r8d
	movl	%r8d, my(%rip)
	movl	%r8d, %edi
.LBB17_38:                              #   in Loop: Header=BB17_2 Depth=1
	andl	$1, %eax
	je	.LBB17_41
# %bb.39:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$0, mjos(%rip)
	jne	.LBB17_41
# %bb.40:                               #   in Loop: Header=BB17_2 Depth=1
	incl	inbuf+12(%rip)
.LBB17_41:                              #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, mjos(%rip)
	movl	%eax, inbuf(%rip)
	movl	%ecx, inbuf+4(%rip)
	movl	%edi, inbuf+8(%rip)
	jmp	.LBB17_42
.LBB17_7:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$54, %ecx
	je	.LBB17_9
# %bb.8:                                #   in Loop: Header=BB17_2 Depth=1
	cmpl	$42, %ecx
	jne	.LBB17_17
.LBB17_9:                               #   in Loop: Header=BB17_2 Depth=1
	shrl	$7, %edi
	xorl	$1, %edi
	movl	%edi, kb_shift(%rip)
	jmp	.LBB17_42
.LBB17_31:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$0, mx(%rip)
	xorl	%ecx, %ecx
	testl	%edi, %edi
	jns	.LBB17_34
.LBB17_33:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$0, my(%rip)
	xorl	%edi, %edi
	jmp	.LBB17_34
.LBB17_17:                              #   in Loop: Header=BB17_2 Depth=1
	testb	%al, %al
	js	.LBB17_42
# %bb.18:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$28, %ecx
	je	.LBB17_23
# %bb.19:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$14, %ecx
	je	.LBB17_22
# %bb.20:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$1, %ecx
	jne	.LBB17_24
# %bb.21:                               #   in Loop: Header=BB17_2 Depth=1
	movl	$1111, inbuf+60(%rip)           # imm = 0x457
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_22:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1067, inbuf+60(%rip)           # imm = 0x42B
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_23:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1066, inbuf+60(%rip)           # imm = 0x42A
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_13:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1021, inbuf+60(%rip)           # imm = 0x3FD
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_14:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1022, inbuf+60(%rip)           # imm = 0x3FE
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_16:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1020, inbuf+60(%rip)           # imm = 0x3FC
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_24:                              #   in Loop: Header=BB17_2 Depth=1
	cmpl	$57, %ecx
	ja	.LBB17_42
# %bb.25:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$0, kb_shift(%rip)
	movl	$kb_mare, %eax
	cmoveq	%rsi, %rax
	movzbl	(%rax,%rcx), %eax
	leal	-32(%rax), %ecx
	cmpb	$94, %cl
	ja	.LBB17_42
# %bb.26:                               #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, inbuf+60(%rip)
	incl	inbuf+64(%rip)
	jmp	.LBB17_42
.LBB17_43:
	popq	%rbp
.LBB17_44:
	retq
.Lfunc_end17:
	.size	intrare, .Lfunc_end17-intrare
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI17_0:
	.quad	.LBB17_23
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_15
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_13
	.quad	.LBB17_42
	.quad	.LBB17_14
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_16
	.quad	.LBB17_42
	.quad	.LBB17_42
	.quad	.LBB17_22
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function gl_deseneaza
.LCPI18_0:
	.quad	0x408f400000000000              # double 1000
	.quad	0x408f400000000000              # double 1000
.LCPI18_3:
	.zero	8
	.quad	0x408f400000000000              # double 1000
.LCPI18_6:
	.quad	0xbfef5c28f5c28f5c              # double -0.97999999999999998
	.quad	0x3ff0000000000000              # double 1
.LCPI18_18:
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
.LCPI18_20:
	.quad	0x4008000000000000              # double 3
	.zero	8
.LCPI18_21:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI18_22:
	.quad	0x406fe00000000000              # double 255
	.quad	0x406fe00000000000              # double 255
.LCPI18_25:
	.quad	0x3ff0000000000000              # double 1
	.quad	0x3ff0000000000000              # double 1
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI18_1:
	.quad	0x3d719799812dea11              # double 9.9999999999999998E-13
.LCPI18_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI18_4:
	.quad	0x400921fb54442d11              # double 3.14159265358979
.LCPI18_5:
	.quad	0x3fef5c28f5c28f5c              # double 0.97999999999999998
.LCPI18_7:
	.quad	0xbff0000000000000              # double -1
.LCPI18_8:
	.quad	0x8000000000000000              # double -0
.LCPI18_9:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI18_10:
	.quad	0x4076800000000000              # double 360
.LCPI18_11:
	.quad	0x3fe0c152382d7361              # double 0.52359877559829837
.LCPI18_12:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI18_13:
	.quad	0x408f400000000000              # double 1000
.LCPI18_14:
	.quad	0x3fd6666666666666              # double 0.34999999999999998
.LCPI18_15:
	.quad	0x3feee147ae147ae2              # double 0.96500000000000008
.LCPI18_16:
	.quad	0x3fe999999999999a              # double 0.80000000000000004
.LCPI18_17:
	.quad	0x3fdccccccccccccd              # double 0.45000000000000001
.LCPI18_19:
	.quad	0x4008000000000000              # double 3
.LCPI18_23:
	.quad	0x406fe00000000000              # double 255
.LCPI18_24:
	.quad	0xbfa999999999999a              # double -0.050000000000000003
	.text
	.globl	gl_deseneaza
	.p2align	4, 0x90
	.type	gl_deseneaza,@function
gl_deseneaza:                           # @gl_deseneaza
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$840, %rsp                      # imm = 0x348
	movl	%r8d, %r14d
	movq	%rdi, %rbx
	movl	%ecx, GW(%rip)
	movl	%r8d, GH(%rip)
	movq	%rsi, GP(%rip)
	movq	%rdx, GZ(%rip)
	movl	8(%rdi), %eax
	movq	%rax, -152(%rbp)                # 8-byte Spill
	movl	12(%rdi), %eax
	movq	%rax, -248(%rbp)                # 8-byte Spill
	movl	16(%rdi), %edi
	movzbl	%dil, %eax
	shll	$16, %eax
	movl	%edi, %r15d
	andl	$65280, %r15d                   # imm = 0xFF00
	orl	%eax, %r15d
	movl	%edi, -96(%rbp)                 # 4-byte Spill
	movl	%edi, %eax
	shrl	$16, %eax
	movzbl	%al, %r13d
	orl	%r13d, %r15d
	movl	%r8d, %edi
	movl	%ecx, %r12d
	imull	%ecx, %edi
	testl	%edi, %edi
	jle	.LBB18_7
# %bb.1:
	movl	%edi, %eax
	cmpl	$8, %edi
	jae	.LBB18_3
# %bb.2:
	xorl	%ecx, %ecx
	jmp	.LBB18_6
.LBB18_3:
	movl	%eax, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movd	%r15d, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	xorl	%edi, %edi
	xorps	%xmm1, %xmm1
	.p2align	4, 0x90
.LBB18_4:                               # =>This Inner Loop Header: Depth=1
	movdqu	%xmm0, (%rsi,%rdi,4)
	movdqu	%xmm0, 16(%rsi,%rdi,4)
	movups	%xmm1, (%rdx,%rdi,4)
	movups	%xmm1, 16(%rdx,%rdi,4)
	addq	$8, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB18_4
# %bb.5:
	cmpq	%rax, %rcx
	je	.LBB18_7
	.p2align	4, 0x90
.LBB18_6:                               # =>This Inner Loop Header: Depth=1
	movl	%r15d, (%rsi,%rcx,4)
	movl	$0, (%rdx,%rcx,4)
	incq	%rcx
	cmpq	%rcx, %rax
	jne	.LBB18_6
.LBB18_7:
	cvtsi2sdl	20(%rbx), %xmm2
	movss	24(%rbx), %xmm0                 # xmm0 = mem[0],zero,zero,zero
	movss	36(%rbx), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm0, %xmm1                    # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	cvtdq2pd	%xmm1, %xmm8
	movapd	.LCPI18_0(%rip), %xmm6          # xmm6 = [1.0E+3,1.0E+3]
	divpd	%xmm6, %xmm8
	movapd	%xmm8, %xmm3
	unpckhpd	%xmm8, %xmm3                    # xmm3 = xmm3[1],xmm8[1]
	movss	28(%rbx), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	movss	32(%rbx), %xmm4                 # xmm4 = mem[0],zero,zero,zero
	movhpd	%xmm8, Cpos.0(%rip)
	movss	40(%rbx), %xmm5                 # xmm5 = mem[0],zero,zero,zero
	unpcklps	%xmm1, %xmm5                    # xmm5 = xmm5[0],xmm1[0],xmm5[1],xmm1[1]
	cvtdq2pd	%xmm5, %xmm0
	divpd	%xmm6, %xmm0
	movapd	%xmm0, %xmm5
	unpckhpd	%xmm0, %xmm5                    # xmm5 = xmm5[1],xmm0[1]
	movhpd	%xmm0, Cpos.1(%rip)
	movss	44(%rbx), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm4, %xmm1                    # xmm1 = xmm1[0],xmm4[0],xmm1[1],xmm4[1]
	cvtdq2pd	%xmm1, %xmm1
	divpd	%xmm6, %xmm1
	movapd	%xmm1, %xmm4
	unpckhpd	%xmm1, %xmm4                    # xmm4 = xmm4[1],xmm1[1]
	movhpd	%xmm1, Cpos.2(%rip)
	subsd	%xmm3, %xmm8
	subsd	%xmm5, %xmm0
	subsd	%xmm4, %xmm1
	movapd	%xmm0, %xmm3
	mulsd	%xmm0, %xmm3
	movapd	%xmm8, %xmm4
	mulsd	%xmm8, %xmm4
	addsd	%xmm3, %xmm4
	movapd	%xmm1, %xmm3
	mulsd	%xmm1, %xmm3
	addsd	%xmm4, %xmm3
	#APP
	sqrtsd	%xmm3, %xmm3
	#NO_APP
	movapd	%xmm3, %xmm4
	cmpltsd	.LCPI18_1(%rip), %xmm4
	movapd	%xmm4, %xmm5
	andnpd	%xmm3, %xmm5
	movsd	.LCPI18_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	andpd	%xmm3, %xmm4
	orpd	%xmm5, %xmm4
	divsd	%xmm4, %xmm8
	divsd	%xmm4, %xmm1
	movsd	%xmm8, Cf.0(%rip)
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	movapd	.LCPI18_3(%rip), %xmm2          # xmm2 = [u,1.0E+3]
	movsd	%xmm4, %xmm2                    # xmm2 = xmm4[0],xmm2[1]
	divpd	%xmm2, %xmm0
	ucomisd	.LCPI18_5(%rip), %xmm0
	movsd	%xmm1, Cf.2(%rip)
	movlpd	%xmm0, Cf.1(%rip)
	seta	%cl
	movapd	%xmm0, %xmm2
	cmpltpd	.LCPI18_6(%rip), %xmm2
	movmskpd	%xmm2, %eax
	orb	%al, %cl
	xorpd	%xmm6, %xmm6
	xorpd	%xmm3, %xmm3
	testb	$1, %cl
	jne	.LBB18_9
# %bb.8:
	movsd	.LCPI18_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
.LBB18_9:
	jne	.LBB18_11
# %bb.10:
	xorpd	%xmm4, %xmm4
	jmp	.LBB18_12
.LBB18_11:
	movsd	.LCPI18_7(%rip), %xmm4          # xmm4 = [-1.0E+0,0.0E+0]
.LBB18_12:
	movapd	%xmm8, %xmm5
	mulsd	%xmm3, %xmm5
	mulsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	mulsd	%xmm4, %xmm2
	subsd	%xmm3, %xmm2
	mulsd	%xmm8, %xmm4
	movapd	%xmm1, %xmm3
	mulsd	%xmm6, %xmm3
	subsd	%xmm4, %xmm3
	movsd	.LCPI18_8(%rip), %xmm4          # xmm4 = [-0.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm4
	addsd	%xmm5, %xmm4
	movapd	%xmm3, %xmm5
	mulsd	%xmm3, %xmm5
	movapd	%xmm2, %xmm6
	mulsd	%xmm2, %xmm6
	addsd	%xmm5, %xmm6
	movapd	%xmm4, %xmm5
	mulsd	%xmm4, %xmm5
	addsd	%xmm6, %xmm5
	#APP
	sqrtsd	%xmm5, %xmm5
	#NO_APP
	movapd	%xmm5, %xmm6
	cmpltsd	.LCPI18_1(%rip), %xmm6
	movapd	%xmm6, %xmm7
	andnpd	%xmm5, %xmm7
	movsd	.LCPI18_2(%rip), %xmm5          # xmm5 = [1.0E+0,0.0E+0]
	andpd	%xmm5, %xmm6
	orpd	%xmm7, %xmm6
	divsd	%xmm6, %xmm2
	divsd	%xmm6, %xmm3
	divsd	%xmm6, %xmm4
	movsd	%xmm2, Cr.0(%rip)
	movsd	%xmm3, Cr.1(%rip)
	movsd	%xmm4, Cr.2(%rip)
	movapd	%xmm0, %xmm5
	mulsd	%xmm4, %xmm5
	movapd	%xmm3, %xmm6
	mulsd	%xmm1, %xmm6
	subsd	%xmm5, %xmm6
	mulsd	%xmm2, %xmm1
	mulsd	%xmm8, %xmm4
	subsd	%xmm1, %xmm4
	mulsd	%xmm8, %xmm3
	mulsd	%xmm0, %xmm2
	subsd	%xmm3, %xmm2
	movsd	%xmm6, Cu.0(%rip)
	movsd	%xmm4, Cu.1(%rip)
	xorps	%xmm1, %xmm1
	cvtsi2sd	%r14d, %xmm1
	movsd	%xmm2, Cu.2(%rip)
	mulsd	.LCPI18_9(%rip), %xmm1
	movsd	%xmm1, -64(%rbp)                # 8-byte Spill
	testb	$2, %al
	jne	.LBB18_14
# %bb.13:
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	mulsd	.LCPI18_4(%rip), %xmm0
	divsd	.LCPI18_10(%rip), %xmm0
	jmp	.LBB18_15
.LBB18_14:
	movsd	.LCPI18_11(%rip), %xmm0         # xmm0 = [5.2359877559829837E-1,0.0E+0]
.LBB18_15:
	movapd	%xmm0, -128(%rbp)               # 16-byte Spill
	callq	sin
	movsd	%xmm0, -144(%rbp)               # 8-byte Spill
	movapd	-128(%rbp), %xmm0               # 16-byte Reload
	addsd	.LCPI18_12(%rip), %xmm0
	callq	sin
	movsd	-144(%rbp), %xmm2               # 8-byte Reload
                                        # xmm2 = mem[0],zero
	divsd	%xmm0, %xmm2
	movsd	-64(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm2, %xmm1
	xorl	%eax, %eax
	cmpl	%r14d, %r12d
	setg	%al
	shll	$6, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm1, Cfoc(%rip)
	movsd	%xmm0, Csus(%rip)
	movsd	.LCPI18_14(%rip), %xmm0         # xmm0 = [3.4999999999999998E-1,0.0E+0]
	movsd	.LCPI18_15(%rip), %xmm1         # xmm1 = [9.6500000000000008E-1,0.0E+0]
	#APP
	sqrtsd	%xmm1, %xmm2
	#NO_APP
	movsd	.LCPI18_1(%rip), %xmm1          # xmm1 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm2, %xmm1
	movsd	.LCPI18_16(%rip), %xmm1         # xmm1 = [8.0000000000000004E-1,0.0E+0]
	movl	%r15d, -164(%rbp)               # 4-byte Spill
	ja	.LBB18_17
# %bb.16:
	movapd	%xmm0, %xmm3
	divsd	%xmm2, %xmm3
	movapd	%xmm3, -288(%rbp)               # 16-byte Spill
	movapd	%xmm2, %xmm4
	divsd	%xmm2, %xmm1
	movsd	%xmm1, -80(%rbp)                # 8-byte Spill
	jmp	.LBB18_18
.LBB18_17:
	movsd	%xmm1, -80(%rbp)                # 8-byte Spill
	movapd	%xmm2, %xmm4
	movapd	%xmm0, -288(%rbp)               # 16-byte Spill
.LBB18_18:
	movq	-152(%rbp), %rsi                # 8-byte Reload
	xorpd	%xmm3, %xmm3
	testl	%esi, %esi
	jle	.LBB18_47
# %bb.19:
	movsd	.LCPI18_13(%rip), %xmm5         # xmm5 = [1.0E+3,0.0E+0]
	xorps	%xmm1, %xmm1
	cvtsi2sdl	56(%rbx), %xmm1
	divsd	%xmm5, %xmm1
	movapd	%xmm1, %xmm2
	cmpnlesd	%xmm3, %xmm2
	andpd	%xmm2, %xmm1
	andnpd	%xmm0, %xmm2
	orpd	%xmm1, %xmm2
	movsd	.LCPI18_17(%rip), %xmm0         # xmm0 = [4.5000000000000001E-1,0.0E+0]
	xorps	%xmm6, %xmm6
	cvtsi2sdl	48(%rbx), %xmm6
	cvtsi2sdl	64(%rbx), %xmm7
	cvtsi2sdl	68(%rbx), %xmm8
	cvtsi2sdl	72(%rbx), %xmm9
	cvtsi2sdl	76(%rbx), %xmm11
	movapd	%xmm0, %xmm1
	divsd	%xmm4, %xmm1
	divsd	%xmm5, %xmm6
	movsd	.LCPI18_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	minsd	%xmm2, %xmm3
	divsd	%xmm5, %xmm7
	movsd	%xmm7, -544(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm8
	movsd	%xmm8, -536(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm9
	movsd	%xmm9, -528(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm11
	cmpltsd	.LCPI18_1(%rip), %xmm4
	movapd	%xmm4, %xmm2
	andnpd	%xmm1, %xmm2
	andpd	%xmm0, %xmm4
	orpd	%xmm2, %xmm4
	movapd	%xmm4, -464(%rbp)               # 16-byte Spill
	movl	84(%rbx), %eax
	movl	%eax, %ecx
	shrl	$16, %ecx
	movzbl	%cl, %ecx
	xorps	%xmm2, %xmm2
	cvtsi2sdl	80(%rbx), %xmm2
	divsd	%xmm5, %xmm2
	xorps	%xmm4, %xmm4
	cvtsi2sdl	52(%rbx), %xmm4
	divsd	%xmm5, %xmm4
	movsd	.LCPI18_2(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	movapd	%xmm3, -480(%rbp)               # 16-byte Spill
	subsd	%xmm3, %xmm0
	movsd	%xmm0, -160(%rbp)               # 8-byte Spill
	movd	%eax, %xmm0
	shrl	$8, %eax
	movd	%eax, %xmm1
	punpckldq	%xmm0, %xmm1            # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	pand	.LCPI18_18(%rip), %xmm1
	cvtdq2pd	%xmm1, %xmm0
	movaps	%xmm0, -656(%rbp)               # 16-byte Spill
	xorps	%xmm0, %xmm0
	cvtsi2sd	%ecx, %xmm0
	movsd	%xmm0, -512(%rbp)               # 8-byte Spill
	mulsd	%xmm11, %xmm2
	movsd	%xmm2, -520(%rbp)               # 8-byte Spill
	xorpd	%xmm0, %xmm0
	cmpltpd	%xmm4, %xmm0
	movapd	%xmm6, %xmm1
	cmpltpd	%xmm4, %xmm1
	andpd	%xmm0, %xmm1
	movd	%xmm1, %r12d
	movl	-96(%rbp), %ecx                 # 4-byte Reload
	movzbl	%cl, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm0, -504(%rbp)               # 8-byte Spill
	movzbl	%ch, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm0, -496(%rbp)               # 8-byte Spill
	xorps	%xmm0, %xmm0
	cvtsi2sd	%r13d, %xmm0
	movsd	%xmm0, -488(%rbp)               # 8-byte Spill
	movapd	%xmm6, -688(%rbp)               # 16-byte Spill
	subsd	%xmm6, %xmm4
	movapd	%xmm4, -672(%rbp)               # 16-byte Spill
	leaq	-752(%rbp), %rdi
	xorl	%r13d, %r13d
	movl	$255, %r9d
	movsd	%xmm11, -72(%rbp)               # 8-byte Spill
	jmp	.LBB18_22
	.p2align	4, 0x90
.LBB18_20:                              #   in Loop: Header=BB18_22 Depth=1
	movq	-152(%rbp), %rsi                # 8-byte Reload
	leaq	-752(%rbp), %rdi
	movl	$255, %r9d
.LBB18_21:                              #   in Loop: Header=BB18_22 Depth=1
	incq	%r13
	cmpq	%rsi, %r13
	je	.LBB18_47
.LBB18_22:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB18_36 Depth 2
                                        #     Child Loop BB18_41 Depth 2
                                        #     Child Loop BB18_44 Depth 2
	leaq	(,%r13,4), %rax
	addq	%r13, %rax
	cvtdq2pd	256(%rbx,%rax,8), %xmm3
	cvtdq2pd	264(%rbx,%rax,8), %xmm4
	cvtdq2pd	272(%rbx,%rax,8), %xmm5
	movapd	.LCPI18_0(%rip), %xmm0          # xmm0 = [1.0E+3,1.0E+3]
	divpd	%xmm0, %xmm3
	cvtdq2pd	280(%rbx,%rax,8), %xmm1
	divpd	%xmm0, %xmm4
	divpd	%xmm0, %xmm5
	xorps	%xmm2, %xmm2
	cvtsi2sdl	288(%rbx,%rax,8), %xmm2
	divpd	%xmm0, %xmm1
	divsd	.LCPI18_13(%rip), %xmm2
	movapd	%xmm4, %xmm12
	unpckhpd	%xmm4, %xmm12                   # xmm12 = xmm12[1],xmm4[1]
	movapd	%xmm12, %xmm7
	subsd	%xmm3, %xmm7
	movapd	%xmm3, %xmm13
	unpckhpd	%xmm3, %xmm13                   # xmm13 = xmm13[1],xmm3[1]
	movapd	%xmm5, %xmm9
	subsd	%xmm13, %xmm9
	movapd	%xmm5, %xmm11
	unpckhpd	%xmm5, %xmm11                   # xmm11 = xmm11[1],xmm5[1]
	movapd	%xmm11, %xmm0
	subsd	%xmm4, %xmm0
	movapd	%xmm1, %xmm10
	subsd	%xmm3, %xmm10
	movapd	%xmm1, %xmm6
	unpckhpd	%xmm1, %xmm6                    # xmm6 = xmm6[1],xmm1[1]
	movapd	%xmm6, %xmm8
	subsd	%xmm13, %xmm8
	movapd	%xmm2, %xmm14
	subsd	%xmm4, %xmm14
	movapd	%xmm8, %xmm15
	mulsd	%xmm0, %xmm15
	mulsd	%xmm10, %xmm0
	mulsd	%xmm9, %xmm10
	mulsd	%xmm14, %xmm9
	subsd	%xmm15, %xmm9
	xorpd	%xmm15, %xmm15
	mulsd	%xmm7, %xmm14
	subsd	%xmm14, %xmm0
	mulsd	%xmm7, %xmm8
	subsd	%xmm10, %xmm8
	addsd	%xmm5, %xmm13
	addsd	%xmm6, %xmm13
	unpcklpd	%xmm0, %xmm13                   # xmm13 = xmm13[0],xmm0[0]
	mulsd	%xmm0, %xmm0
	movapd	%xmm9, %xmm6
	mulsd	%xmm9, %xmm6
	addsd	%xmm0, %xmm6
	movapd	%xmm8, %xmm0
	mulsd	%xmm8, %xmm0
	addsd	%xmm6, %xmm0
	#APP
	sqrtsd	%xmm0, %xmm0
	#NO_APP
	movapd	%xmm0, %xmm6
	cmpltsd	.LCPI18_1(%rip), %xmm6
	movapd	%xmm6, %xmm7
	andnpd	%xmm0, %xmm7
	movsd	.LCPI18_2(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	andpd	%xmm0, %xmm6
	orpd	%xmm7, %xmm6
	divsd	%xmm6, %xmm9
	divsd	%xmm6, %xmm8
	addsd	%xmm3, %xmm12
	addsd	%xmm1, %xmm12
	movsd	.LCPI18_19(%rip), %xmm7         # xmm7 = [3.0E+0,0.0E+0]
	divsd	%xmm7, %xmm12
	movapd	.LCPI18_20(%rip), %xmm0         # xmm0 = [3.0E+0,u]
	unpcklpd	%xmm6, %xmm0                    # xmm0 = xmm0[0],xmm6[0]
	divpd	%xmm0, %xmm13
	addsd	%xmm4, %xmm11
	addsd	%xmm2, %xmm11
	divsd	%xmm7, %xmm11
	movsd	Cpos.0(%rip), %xmm7             # xmm7 = mem[0],zero
	movsd	Cpos.1(%rip), %xmm6             # xmm6 = mem[0],zero
	movsd	Cpos.2(%rip), %xmm10            # xmm10 = mem[0],zero
	movapd	%xmm7, -224(%rbp)               # 16-byte Spill
	subsd	%xmm12, %xmm7
	movapd	%xmm6, -192(%rbp)               # 16-byte Spill
	subsd	%xmm13, %xmm6
	movapd	%xmm13, %xmm0
	unpckhpd	%xmm13, %xmm0                   # xmm0 = xmm0[1],xmm13[1]
	mulsd	%xmm0, %xmm6
	mulsd	%xmm9, %xmm7
	addsd	%xmm6, %xmm7
	movapd	%xmm10, -64(%rbp)               # 16-byte Spill
	movapd	%xmm10, %xmm6
	subsd	%xmm11, %xmm6
	mulsd	%xmm8, %xmm6
	addsd	%xmm7, %xmm6
	ucomisd	%xmm6, %xmm15
	ja	.LBB18_24
# %bb.23:                               #   in Loop: Header=BB18_22 Depth=1
	movsd	-72(%rbp), %xmm14               # 8-byte Reload
                                        # xmm14 = mem[0],zero
	movapd	.LCPI18_21(%rip), %xmm10        # xmm10 = [-0.0E+0,-0.0E+0]
	jmp	.LBB18_25
	.p2align	4, 0x90
.LBB18_24:                              #   in Loop: Header=BB18_22 Depth=1
	movapd	.LCPI18_21(%rip), %xmm10        # xmm10 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm10, %xmm0
	xorpd	%xmm10, %xmm8
	movsd	-72(%rbp), %xmm14               # 8-byte Reload
                                        # xmm14 = mem[0],zero
.LBB18_25:                              #   in Loop: Header=BB18_22 Depth=1
	mulsd	-80(%rbp), %xmm0                # 8-byte Folded Reload
	movl	292(%rbx,%rax,8), %ecx
	movl	%ecx, %eax
	movapd	%xmm9, %xmm7
	xorpd	%xmm10, %xmm7
	cmpltsd	%xmm15, %xmm6
	andpd	%xmm6, %xmm7
	andnpd	%xmm9, %xmm6
	movd	%ecx, %xmm9
	shrl	$16, %ecx
	shrl	$8, %eax
	ucomisd	%xmm15, %xmm14
	orpd	%xmm7, %xmm6
	mulsd	-288(%rbp), %xmm6               # 16-byte Folded Reload
	addsd	%xmm0, %xmm6
	mulsd	-464(%rbp), %xmm8               # 16-byte Folded Reload
	addsd	%xmm6, %xmm8
	xorpd	%xmm10, %xmm10
	maxsd	%xmm8, %xmm10
	mulsd	-160(%rbp), %xmm10              # 8-byte Folded Reload
	addsd	-480(%rbp), %xmm10              # 16-byte Folded Reload
	movd	%eax, %xmm0
	punpckldq	%xmm9, %xmm0            # xmm0 = xmm0[0],xmm9[0],xmm0[1],xmm9[1]
	pand	.LCPI18_18(%rip), %xmm0
	cvtdq2pd	%xmm0, %xmm7
	movzbl	%cl, %eax
	movapd	%xmm10, %xmm0
	unpcklpd	%xmm10, %xmm0                   # xmm0 = xmm0[0],xmm10[0]
	mulpd	%xmm7, %xmm0
	cvttpd2dq	%xmm0, %xmm0
	xorps	%xmm6, %xmm6
	cvtsi2sd	%eax, %xmm6
	mulsd	%xmm6, %xmm10
	cvttsd2si	%xmm10, %eax
	jbe	.LBB18_27
# %bb.26:                               #   in Loop: Header=BB18_22 Depth=1
	movsd	-544(%rbp), %xmm8               # 8-byte Reload
                                        # xmm8 = mem[0],zero
	subsd	%xmm12, %xmm8
	movsd	-536(%rbp), %xmm9               # 8-byte Reload
                                        # xmm9 = mem[0],zero
	subsd	%xmm13, %xmm9
	mulsd	%xmm9, %xmm9
	mulsd	%xmm8, %xmm8
	addsd	%xmm9, %xmm8
	movsd	-528(%rbp), %xmm9               # 8-byte Reload
                                        # xmm9 = mem[0],zero
	subsd	%xmm11, %xmm9
	mulsd	%xmm9, %xmm9
	addsd	%xmm8, %xmm9
	#APP
	sqrtsd	%xmm9, %xmm8
	#NO_APP
	addsd	%xmm14, %xmm8
	movsd	-520(%rbp), %xmm9               # 8-byte Reload
                                        # xmm9 = mem[0],zero
	divsd	%xmm8, %xmm9
	movapd	%xmm9, %xmm8
	unpcklpd	%xmm9, %xmm8                    # xmm8 = xmm8[0],xmm9[0]
	mulpd	-656(%rbp), %xmm8               # 16-byte Folded Reload
	mulpd	%xmm7, %xmm8
	divpd	.LCPI18_22(%rip), %xmm8
	cvttpd2dq	%xmm8, %xmm7
	paddd	%xmm7, %xmm0
	mulsd	-512(%rbp), %xmm9               # 8-byte Folded Reload
	mulsd	%xmm6, %xmm9
	divsd	.LCPI18_23(%rip), %xmm9
	cvttsd2si	%xmm9, %ecx
	addl	%ecx, %eax
.LBB18_27:                              #   in Loop: Header=BB18_22 Depth=1
	movdqa	.LCPI18_18(%rip), %xmm7         # xmm7 = [255,0,0,0,255,0,0,0,0,0,0,0,0,0,0,0]
	movdqa	%xmm7, %xmm6
	pcmpgtd	%xmm0, %xmm6
	pand	%xmm6, %xmm0
	pandn	%xmm7, %xmm6
	por	%xmm0, %xmm6
	cmpl	$255, %eax
	cmovgel	%r9d, %eax
	pshufd	$85, %xmm6, %xmm0               # xmm0 = xmm6[1,1,1,1]
	pslld	$8, %xmm6
	pslld	$16, %xmm0
	por	%xmm6, %xmm0
	movd	%xmm0, %ecx
	orl	%eax, %ecx
	movsd	Cf.0(%rip), %xmm8               # xmm8 = mem[0],zero
	movsd	Cf.1(%rip), %xmm10              # xmm10 = mem[0],zero
	movsd	Cf.2(%rip), %xmm9               # xmm9 = mem[0],zero
	testb	$1, %r12b
	je	.LBB18_32
# %bb.28:                               #   in Loop: Header=BB18_22 Depth=1
	subsd	-224(%rbp), %xmm12              # 16-byte Folded Reload
	subsd	-192(%rbp), %xmm13              # 16-byte Folded Reload
	subsd	-64(%rbp), %xmm11               # 16-byte Folded Reload
	mulsd	%xmm10, %xmm13
	mulsd	%xmm8, %xmm12
	addsd	%xmm13, %xmm12
	mulsd	%xmm9, %xmm11
	addsd	%xmm12, %xmm11
	subsd	-688(%rbp), %xmm11              # 16-byte Folded Reload
	divsd	-672(%rbp), %xmm11              # 16-byte Folded Reload
	ucomisd	%xmm11, %xmm15
	jae	.LBB18_32
# %bb.29:                               #   in Loop: Header=BB18_22 Depth=1
	ucomisd	.LCPI18_2(%rip), %xmm11
	movl	-164(%rbp), %r14d               # 4-byte Reload
	jae	.LBB18_33
# %bb.30:                               #   in Loop: Header=BB18_22 Depth=1
	movl	%ecx, %edx
	shrl	$16, %edx
	movzbl	%dl, %edx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%edx, %xmm0
	movsd	.LCPI18_2(%rip), %xmm6          # xmm6 = [1.0E+0,0.0E+0]
	subsd	%xmm11, %xmm6
	movapd	%xmm11, %xmm7
	mulsd	-504(%rbp), %xmm7               # 8-byte Folded Reload
	mulsd	%xmm6, %xmm0
	addsd	%xmm7, %xmm0
	cvttsd2si	%xmm0, %edx
	movzbl	%ch, %ecx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%ecx, %xmm0
	movapd	%xmm11, %xmm7
	mulsd	-496(%rbp), %xmm7               # 8-byte Folded Reload
	mulsd	%xmm6, %xmm0
	addsd	%xmm7, %xmm0
	cvttsd2si	%xmm0, %r14d
	movzbl	%al, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	mulsd	-488(%rbp), %xmm11              # 8-byte Folded Reload
	mulsd	%xmm6, %xmm0
	addsd	%xmm11, %xmm0
	cvttsd2si	%xmm0, %eax
	shll	$16, %edx
	shll	$8, %r14d
	orl	%eax, %r14d
	orl	%edx, %r14d
	jmp	.LBB18_33
	.p2align	4, 0x90
.LBB18_32:                              #   in Loop: Header=BB18_22 Depth=1
	movl	%ecx, %r14d
.LBB18_33:                              #   in Loop: Header=BB18_22 Depth=1
	movapd	%xmm3, -768(%rbp)
	movapd	%xmm4, -752(%rbp)
	movapd	%xmm5, -736(%rbp)
	movapd	%xmm1, -720(%rbp)
	movsd	%xmm2, -704(%rbp)
	xorl	%r15d, %r15d
	movl	$1, %eax
	movq	%rdi, %rcx
	movsd	.LCPI18_24(%rip), %xmm11        # xmm11 = [-5.0000000000000003E-2,0.0E+0]
	movapd	-224(%rbp), %xmm12              # 16-byte Reload
	movapd	-192(%rbp), %xmm13              # 16-byte Reload
	jmp	.LBB18_36
	.p2align	4, 0x90
.LBB18_34:                              #   in Loop: Header=BB18_36 Depth=2
	movapd	%xmm4, %xmm6
	subsd	%xmm5, %xmm6
	divsd	%xmm6, %xmm4
	movslq	%r15d, %rdx
	incl	%r15d
	leaq	(%rdx,%rdx,2), %rdx
	subpd	%xmm1, %xmm3
	subsd	%xmm0, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm0, %xmm2
	unpcklpd	%xmm4, %xmm4                    # xmm4 = xmm4[0,0]
	mulpd	%xmm3, %xmm4
	addpd	%xmm1, %xmm4
	movupd	%xmm4, -864(%rbp,%rdx,8)
	movsd	%xmm2, -848(%rbp,%rdx,8)
.LBB18_35:                              #   in Loop: Header=BB18_36 Depth=2
	incq	%rax
	addq	$24, %rcx
	cmpq	$4, %rax
	je	.LBB18_39
.LBB18_36:                              #   Parent Loop BB18_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	cmpq	$3, %rax
	movl	$0, %edx
	cmovneq	%rax, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movupd	-16(%rcx), %xmm1
	movupd	-768(%rbp,%rdx,8), %xmm3
	movsd	-752(%rbp,%rdx,8), %xmm2        # xmm2 = mem[0],zero
	movapd	%xmm1, %xmm5
	subsd	%xmm12, %xmm5
	movapd	%xmm1, %xmm6
	unpckhpd	%xmm1, %xmm6                    # xmm6 = xmm6[1],xmm1[1]
	subsd	%xmm13, %xmm6
	movapd	%xmm0, %xmm4
	movapd	-64(%rbp), %xmm14               # 16-byte Reload
	subsd	%xmm14, %xmm4
	mulsd	%xmm10, %xmm6
	mulsd	%xmm8, %xmm5
	addsd	%xmm6, %xmm5
	mulsd	%xmm9, %xmm4
	addsd	%xmm5, %xmm4
	addsd	%xmm11, %xmm4
	movapd	%xmm3, %xmm6
	subsd	%xmm12, %xmm6
	movapd	%xmm3, %xmm7
	unpckhpd	%xmm3, %xmm7                    # xmm7 = xmm7[1],xmm3[1]
	subsd	%xmm13, %xmm7
	movapd	%xmm2, %xmm5
	subsd	%xmm14, %xmm5
	mulsd	%xmm10, %xmm7
	mulsd	%xmm8, %xmm6
	addsd	%xmm7, %xmm6
	mulsd	%xmm9, %xmm5
	addsd	%xmm6, %xmm5
	addsd	%xmm11, %xmm5
	ucomisd	%xmm15, %xmm4
	jae	.LBB18_38
# %bb.37:                               #   in Loop: Header=BB18_36 Depth=2
	ucomisd	%xmm15, %xmm5
	jae	.LBB18_34
	jmp	.LBB18_35
	.p2align	4, 0x90
.LBB18_38:                              #   in Loop: Header=BB18_36 Depth=2
	movslq	%r15d, %rdx
	incl	%r15d
	leaq	(%rdx,%rdx,2), %rdx
	movupd	%xmm1, -864(%rbp,%rdx,8)
	movsd	%xmm0, -848(%rbp,%rdx,8)
	ucomisd	%xmm15, %xmm5
	jae	.LBB18_35
	jmp	.LBB18_34
	.p2align	4, 0x90
.LBB18_39:                              #   in Loop: Header=BB18_22 Depth=1
	cmpl	$3, %r15d
	jl	.LBB18_21
# %bb.40:                               #   in Loop: Header=BB18_22 Depth=1
	movsd	Cr.0(%rip), %xmm1               # xmm1 = mem[0],zero
	movsd	Cr.1(%rip), %xmm2               # xmm2 = mem[0],zero
	movsd	Cr.2(%rip), %xmm3               # xmm3 = mem[0],zero
	movsd	Cu.0(%rip), %xmm4               # xmm4 = mem[0],zero
	movsd	Cu.1(%rip), %xmm5               # xmm5 = mem[0],zero
	movsd	Cu.2(%rip), %xmm6               # xmm6 = mem[0],zero
	cvtsi2sdl	GW(%rip), %xmm15
	xorps	%xmm11, %xmm11
	cvtsi2sdl	GH(%rip), %xmm11
	movsd	.LCPI18_9(%rip), %xmm0          # xmm0 = [5.0E-1,0.0E+0]
	mulsd	%xmm0, %xmm15
	mulsd	%xmm0, %xmm11
	subsd	Csus(%rip), %xmm11
	movl	%r15d, %eax
	movl	%eax, %ecx
	andl	$2147483646, %ecx               # imm = 0x7FFFFFFE
	unpcklpd	%xmm12, %xmm12                  # xmm12 = xmm12[0,0]
	movapd	%xmm12, -144(%rbp)              # 16-byte Spill
	unpcklpd	%xmm13, %xmm13                  # xmm13 = xmm13[0,0]
	movapd	%xmm13, -128(%rbp)              # 16-byte Spill
	movaps	-64(%rbp), %xmm0                # 16-byte Reload
	movlhps	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	movaps	%xmm0, -96(%rbp)                # 16-byte Spill
	movaps	%xmm2, -432(%rbp)               # 16-byte Spill
	movlhps	%xmm2, %xmm2                    # xmm2 = xmm2[0,0]
	movaps	%xmm2, -112(%rbp)               # 16-byte Spill
	movaps	%xmm1, -448(%rbp)               # 16-byte Spill
	movlhps	%xmm1, %xmm1                    # xmm1 = xmm1[0,0]
	movaps	%xmm1, -240(%rbp)               # 16-byte Spill
	movaps	%xmm3, -272(%rbp)               # 16-byte Spill
	movlhps	%xmm3, %xmm3                    # xmm3 = xmm3[0,0]
	movaps	%xmm3, -208(%rbp)               # 16-byte Spill
	movaps	%xmm5, -400(%rbp)               # 16-byte Spill
	movlhps	%xmm5, %xmm5                    # xmm5 = xmm5[0,0]
	movaps	%xmm5, -320(%rbp)               # 16-byte Spill
	movaps	%xmm4, -416(%rbp)               # 16-byte Spill
	movlhps	%xmm4, %xmm4                    # xmm4 = xmm4[0,0]
	movaps	%xmm4, -304(%rbp)               # 16-byte Spill
	movapd	%xmm6, -384(%rbp)               # 16-byte Spill
	movapd	%xmm6, %xmm13
	unpcklpd	%xmm6, %xmm13                   # xmm13 = xmm13[0],xmm6[0]
	movapd	%xmm10, %xmm14
	unpcklpd	%xmm10, %xmm14                  # xmm14 = xmm14[0],xmm10[0]
	movapd	%xmm8, %xmm0
	unpcklpd	%xmm8, %xmm0                    # xmm0 = xmm0[0],xmm8[0]
	movapd	%xmm9, %xmm6
	unpcklpd	%xmm9, %xmm6                    # xmm6 = xmm6[0],xmm9[0]
	movsd	Cfoc(%rip), %xmm7               # xmm7 = mem[0],zero
	movapd	%xmm7, -336(%rbp)               # 16-byte Spill
	unpcklpd	%xmm7, %xmm7                    # xmm7 = xmm7[0,0]
	movapd	%xmm15, -368(%rbp)              # 16-byte Spill
	unpcklpd	%xmm15, %xmm15                  # xmm15 = xmm15[0,0]
	movapd	%xmm11, -352(%rbp)              # 16-byte Spill
	movapd	%xmm11, %xmm1
	unpcklpd	%xmm11, %xmm1                   # xmm1 = xmm1[0],xmm11[0]
	movl	%r15d, %edx
	shrl	%edx
	andl	$1073741823, %edx               # imm = 0x3FFFFFFF
	shlq	$4, %rdx
	xorl	%esi, %esi
	leaq	-824(%rbp), %rdi
	.p2align	4, 0x90
.LBB18_41:                              #   Parent Loop BB18_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	-40(%rdi), %xmm12               # xmm12 = mem[0],zero
	movhpd	-16(%rdi), %xmm12               # xmm12 = xmm12[0],mem[0]
	movsd	-32(%rdi), %xmm3                # xmm3 = mem[0],zero
	movsd	-24(%rdi), %xmm2                # xmm2 = mem[0],zero
	movhpd	-8(%rdi), %xmm3                 # xmm3 = xmm3[0],mem[0]
	subpd	-144(%rbp), %xmm12              # 16-byte Folded Reload
	subpd	-128(%rbp), %xmm3               # 16-byte Folded Reload
	movhpd	(%rdi), %xmm2                   # xmm2 = xmm2[0],mem[0]
	subpd	-96(%rbp), %xmm2                # 16-byte Folded Reload
	movapd	-112(%rbp), %xmm5               # 16-byte Reload
	mulpd	%xmm3, %xmm5
	movapd	%xmm12, %xmm4
	mulpd	-240(%rbp), %xmm4               # 16-byte Folded Reload
	addpd	%xmm5, %xmm4
	movapd	%xmm2, %xmm5
	mulpd	-208(%rbp), %xmm5               # 16-byte Folded Reload
	addpd	%xmm4, %xmm5
	movapd	-320(%rbp), %xmm4               # 16-byte Reload
	mulpd	%xmm3, %xmm4
	movapd	%xmm12, %xmm11
	mulpd	-304(%rbp), %xmm11              # 16-byte Folded Reload
	addpd	%xmm4, %xmm11
	movapd	%xmm2, %xmm4
	mulpd	%xmm13, %xmm4
	addpd	%xmm11, %xmm4
	mulpd	%xmm14, %xmm3
	mulpd	%xmm0, %xmm12
	addpd	%xmm3, %xmm12
	mulpd	%xmm6, %xmm2
	addpd	%xmm12, %xmm2
	divpd	%xmm2, %xmm5
	mulpd	%xmm7, %xmm5
	addpd	%xmm15, %xmm5
	movapd	%xmm5, -640(%rbp,%rsi)
	divpd	%xmm2, %xmm4
	movapd	%xmm1, %xmm3
	mulpd	%xmm7, %xmm4
	subpd	%xmm4, %xmm3
	movapd	.LCPI18_25(%rip), %xmm4         # xmm4 = [1.0E+0,1.0E+0]
	divpd	%xmm2, %xmm4
	movapd	%xmm3, -608(%rbp,%rsi)
	movapd	%xmm4, -576(%rbp,%rsi)
	addq	$48, %rdi
	addq	$16, %rsi
	cmpq	%rsi, %rdx
	jne	.LBB18_41
# %bb.42:                               #   in Loop: Header=BB18_22 Depth=1
	cmpq	%rax, %rcx
	movsd	.LCPI18_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	movapd	-224(%rbp), %xmm1               # 16-byte Reload
	movapd	-448(%rbp), %xmm11              # 16-byte Reload
	movapd	-432(%rbp), %xmm12              # 16-byte Reload
	movapd	-272(%rbp), %xmm13              # 16-byte Reload
	movapd	-416(%rbp), %xmm14              # 16-byte Reload
	movapd	-400(%rbp), %xmm15              # 16-byte Reload
	movapd	-384(%rbp), %xmm4               # 16-byte Reload
	movapd	-368(%rbp), %xmm5               # 16-byte Reload
	movapd	-352(%rbp), %xmm6               # 16-byte Reload
	movapd	-336(%rbp), %xmm7               # 16-byte Reload
	je	.LBB18_45
# %bb.43:                               #   in Loop: Header=BB18_22 Depth=1
	unpcklpd	%xmm10, %xmm12                  # xmm12 = xmm12[0],xmm10[0]
	unpcklpd	%xmm8, %xmm11                   # xmm11 = xmm11[0],xmm8[0]
	unpcklpd	%xmm9, %xmm13                   # xmm13 = xmm13[0],xmm9[0]
	movl	%eax, %edx
	shrl	%edx
	andl	$1073741823, %edx               # imm = 0x3FFFFFFF
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$4, %rdx
	leaq	-848(%rbp), %rsi
	addq	%rsi, %rdx
	.p2align	4, 0x90
.LBB18_44:                              #   Parent Loop BB18_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	-16(%rdx), %xmm0                # xmm0 = mem[0],zero
	movsd	-8(%rdx), %xmm2                 # xmm2 = mem[0],zero
	subsd	%xmm1, %xmm0
	subsd	-192(%rbp), %xmm2               # 16-byte Folded Reload
	movapd	%xmm1, %xmm9
	movapd	%xmm15, %xmm1
	mulsd	%xmm2, %xmm1
	movapd	%xmm3, %xmm8
	movapd	%xmm0, %xmm3
	mulsd	%xmm14, %xmm3
	addsd	%xmm1, %xmm3
	movsd	(%rdx), %xmm1                   # xmm1 = mem[0],zero
	subsd	-64(%rbp), %xmm1                # 16-byte Folded Reload
	unpcklpd	%xmm2, %xmm2                    # xmm2 = xmm2[0,0]
	mulpd	%xmm12, %xmm2
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	mulpd	%xmm11, %xmm0
	addpd	%xmm2, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm3, %xmm2
	movapd	%xmm8, %xmm3
	unpcklpd	%xmm1, %xmm1                    # xmm1 = xmm1[0,0]
	mulpd	%xmm13, %xmm1
	addpd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	unpckhpd	%xmm1, %xmm0                    # xmm0 = xmm0[1],xmm1[1]
	divsd	%xmm0, %xmm1
	mulsd	%xmm7, %xmm1
	addsd	%xmm5, %xmm1
	movsd	%xmm1, -640(%rbp,%rcx,8)
	divsd	%xmm0, %xmm2
	movapd	%xmm6, %xmm1
	mulsd	%xmm7, %xmm2
	subsd	%xmm2, %xmm1
	movapd	%xmm8, %xmm2
	divsd	%xmm0, %xmm2
	movsd	%xmm1, -608(%rbp,%rcx,8)
	movapd	%xmm9, %xmm1
	movsd	%xmm2, -576(%rbp,%rcx,8)
	incq	%rcx
	addq	$24, %rdx
	cmpq	%rcx, %rax
	jne	.LBB18_44
.LBB18_45:                              #   in Loop: Header=BB18_22 Depth=1
	movsd	-640(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	-632(%rbp), %xmm3               # xmm3 = mem[0],zero
	movsd	-608(%rbp), %xmm1               # xmm1 = mem[0],zero
	movsd	-600(%rbp), %xmm4               # xmm4 = mem[0],zero
	movsd	-576(%rbp), %xmm2               # xmm2 = mem[0],zero
	movsd	-568(%rbp), %xmm5               # xmm5 = mem[0],zero
	movsd	-624(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-592(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-560(%rbp), %xmm8               # xmm8 = mem[0],zero
	movsd	%xmm8, -240(%rbp)               # 8-byte Spill
	movsd	%xmm8, (%rsp)
	movsd	%xmm0, -64(%rbp)                # 8-byte Spill
	movsd	%xmm1, -144(%rbp)               # 8-byte Spill
	movsd	%xmm2, -128(%rbp)               # 8-byte Spill
	movsd	%xmm6, -96(%rbp)                # 8-byte Spill
	movsd	%xmm7, -112(%rbp)               # 8-byte Spill
	movl	%r14d, %edi
	callq	tri3s
	cmpl	$4, %r15d
	jne	.LBB18_20
# %bb.46:                               #   in Loop: Header=BB18_22 Depth=1
	movsd	-616(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-584(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-552(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	%xmm0, (%rsp)
	movsd	-64(%rbp), %xmm0                # 8-byte Reload
                                        # xmm0 = mem[0],zero
	movsd	-144(%rbp), %xmm1               # 8-byte Reload
                                        # xmm1 = mem[0],zero
	movsd	-128(%rbp), %xmm2               # 8-byte Reload
                                        # xmm2 = mem[0],zero
	movsd	-96(%rbp), %xmm3                # 8-byte Reload
                                        # xmm3 = mem[0],zero
	movsd	-112(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	movsd	-240(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	movl	%r14d, %edi
	callq	tri3s
	jmp	.LBB18_20
.LBB18_47:
	cmpl	$0, -248(%rbp)                  # 4-byte Folded Reload
	jle	.LBB18_66
# %bb.48:
	movslq	%esi, %rax
	leaq	(%rax,%rax,4), %rax
	leaq	(%rbx,%rax,8), %rax
	addq	$256, %rax                      # imm = 0x100
	movq	%rax, -272(%rbp)                # 8-byte Spill
	movslq	GW(%rip), %rcx
	leal	-1(%rcx), %eax
	movl	%eax, -400(%rbp)                # 4-byte Spill
	movl	GH(%rip), %eax
	movq	%rax, -384(%rbp)                # 8-byte Spill
	decl	%eax
	movl	%eax, -368(%rbp)                # 4-byte Spill
	movq	GP(%rip), %rax
	movq	%rax, -336(%rbp)                # 8-byte Spill
	movq	%rcx, %rax
	movq	%rcx, -416(%rbp)                # 8-byte Spill
	shlq	$2, %rcx
	movq	%rcx, -192(%rbp)                # 8-byte Spill
	movsd	.LCPI18_23(%rip), %xmm0         # xmm0 = [2.55E+2,0.0E+0]
	movsd	.LCPI18_2(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	xorpd	%xmm2, %xmm2
	xorl	%edx, %edx
	jmp	.LBB18_50
	.p2align	4, 0x90
.LBB18_49:                              #   in Loop: Header=BB18_50 Depth=1
	movq	-432(%rbp), %rdx                # 8-byte Reload
	incq	%rdx
	cmpq	-248(%rbp), %rdx                # 8-byte Folded Reload
	je	.LBB18_66
.LBB18_50:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB18_56 Depth 2
                                        #       Child Loop BB18_60 Depth 3
	leaq	(%rdx,%rdx,8), %rax
	leaq	(%rax,%rax,2), %rcx
	movq	%rdx, -432(%rbp)                # 8-byte Spill
	addq	%rdx, %rcx
	movq	-272(%rbp), %rax                # 8-byte Reload
	movslq	(%rax,%rcx), %rbx
	movslq	4(%rax,%rcx), %r10
	movl	8(%rax,%rcx), %r8d
	movl	12(%rax,%rcx), %r9d
	movl	16(%rax,%rcx), %edi
	movl	20(%rax,%rcx), %esi
	movl	%r8d, %eax
	subl	%ebx, %eax
	movslq	%eax, %rdx
	movl	%esi, %eax
	subl	%r10d, %eax
	cltq
	imulq	%rdx, %rax
	movl	%r9d, %edx
	movq	%r10, %r14
	subl	%r10d, %edx
	movslq	%edx, %rdx
	movl	%edi, %r10d
	subl	%ebx, %r10d
	movslq	%r10d, %r10
	imulq	%rdx, %r10
	cmpq	%r10, %rax
	je	.LBB18_49
# %bb.51:                               #   in Loop: Header=BB18_50 Depth=1
	cmpl	%r8d, %ebx
	movl	%r8d, %r15d
	cmovll	%ebx, %r15d
	movl	%r8d, %r12d
	cmovgl	%ebx, %r12d
	cmpl	%edi, %r15d
	cmovgel	%edi, %r15d
	cmpl	%edi, %r12d
	cmovlel	%edi, %r12d
	movq	%r14, %r11
	cmpl	%r9d, %r11d
	movl	%r9d, %edx
	cmovll	%r11d, %edx
	movl	%r9d, %r13d
	cmovgl	%r11d, %r13d
	cmpl	%esi, %edx
	cmovgel	%esi, %edx
	cmpl	%esi, %r13d
	cmovlel	%esi, %r13d
	testl	%r15d, %r15d
	movl	$0, %r11d
	cmovlel	%r11d, %r15d
	movl	%r15d, -320(%rbp)               # 4-byte Spill
	testl	%edx, %edx
	cmovlel	%r11d, %edx
	cmpl	-416(%rbp), %r12d               # 4-byte Folded Reload
	cmovgel	-400(%rbp), %r12d               # 4-byte Folded Reload
	movq	%r12, -304(%rbp)                # 8-byte Spill
	cmpl	-384(%rbp), %r13d               # 4-byte Folded Reload
	cmovgel	-368(%rbp), %r13d               # 4-byte Folded Reload
	movq	%r13, -208(%rbp)                # 8-byte Spill
	cmpq	%r10, %rax
	jge	.LBB18_53
# %bb.52:                               #   in Loop: Header=BB18_50 Depth=1
	movl	%r9d, %r10d
	movl	%r8d, %r11d
	cmpl	-208(%rbp), %edx                # 4-byte Folded Reload
	jg	.LBB18_49
	jmp	.LBB18_54
	.p2align	4, 0x90
.LBB18_53:                              #   in Loop: Header=BB18_50 Depth=1
	movl	%esi, %r10d
	movl	%edi, %r11d
	movl	%r9d, %esi
	movl	%r8d, %edi
	cmpl	-208(%rbp), %edx                # 4-byte Folded Reload
	jg	.LBB18_49
.LBB18_54:                              #   in Loop: Header=BB18_50 Depth=1
	movq	-272(%rbp), %rax                # 8-byte Reload
	movl	24(%rax,%rcx), %eax
	movzbl	%al, %ecx
	shll	$16, %ecx
	movl	%eax, %r8d
	andl	$65280, %r8d                    # imm = 0xFF00
	orl	%ecx, %r8d
	movl	%eax, %ecx
	shrl	$16, %ecx
	movzbl	%cl, %ecx
	movl	%ecx, -64(%rbp)                 # 4-byte Spill
	orl	%ecx, %r8d
	movl	%r8d, -352(%rbp)                # 4-byte Spill
	movzbl	%ah, %ecx
	cvtsi2sd	%ecx, %xmm3
	movl	%eax, %ecx
	shrl	$24, %ecx
	addl	%edi, %edi
	addq	%rbx, %rbx
	movl	%edi, %r8d
	subl	%ebx, %r8d
	movq	%r14, %r12
	addq	%r14, %r12
	addl	%esi, %esi
	movslq	%esi, %r13
	subl	%r12d, %esi
	addl	%r11d, %r11d
	movl	%r11d, %r14d
	subl	%edi, %r14d
	addl	%r10d, %r10d
	movzbl	%al, %r15d
	movl	%eax, %r9d
	cvtsi2sd	%r15d, %xmm4
	movslq	%r10d, %rax
	movq	%r13, -80(%rbp)                 # 8-byte Spill
	subl	%r13d, %r10d
	movl	%ebx, %r15d
	subl	%r11d, %r15d
	movq	%r12, -224(%rbp)                # 8-byte Spill
                                        # kill: def $r12d killed $r12d killed $r12
	movq	%rax, -288(%rbp)                # 8-byte Spill
	subl	%eax, %r12d
	cmpl	$255, %ecx
	sete	%r13b
	cmpl	$16777216, %r9d                 # imm = 0x1000000
	cvtsi2sdl	-64(%rbp), %xmm5        # 4-byte Folded Reload
	setb	%r9b
	orb	%r13b, %r9b
	movslq	%r8d, %rax
	movq	%rax, -480(%rbp)                # 8-byte Spill
	movslq	%esi, %rsi
	movslq	%r14d, %rax
	movq	%rax, -464(%rbp)                # 8-byte Spill
	movslq	%r10d, %rax
	movslq	%edi, %rdi
	movq	%rdi, -96(%rbp)                 # 8-byte Spill
	movq	%rax, %rdi
	movslq	%r15d, %rax
	movq	%rax, -72(%rbp)                 # 8-byte Spill
	movslq	%r12d, %rax
	movq	%rax, -64(%rbp)                 # 8-byte Spill
	movslq	%r11d, %rax
	movq	%rax, -144(%rbp)                # 8-byte Spill
	movl	-352(%rbp), %r10d               # 4-byte Reload
	cvtsi2sd	%ecx, %xmm6
	divsd	%xmm0, %xmm6
	movapd	%xmm1, %xmm7
	subsd	%xmm6, %xmm7
	mulsd	%xmm6, %xmm4
	mulsd	%xmm6, %xmm3
	mulsd	%xmm6, %xmm5
	movl	%edx, %ecx
	movq	-208(%rbp), %rax                # 8-byte Reload
	incl	%eax
	movq	%rax, -208(%rbp)                # 8-byte Spill
	movapd	%xmm1, %xmm8
	cmplepd	%xmm6, %xmm8
	movapd	%xmm6, %xmm9
	cmplepd	%xmm2, %xmm9
	orpd	%xmm8, %xmm9
	movq	-192(%rbp), %r11                # 8-byte Reload
	movq	%rcx, %rax
	movq	%rcx, -112(%rbp)                # 8-byte Spill
	imulq	%rcx, %r11
	addq	-336(%rbp), %r11                # 8-byte Folded Reload
	movl	-320(%rbp), %ecx                # 4-byte Reload
	movq	-304(%rbp), %rax                # 8-byte Reload
	incl	%eax
	subq	%rcx, %rax
	movq	%rax, -448(%rbp)                # 8-byte Spill
	addq	%rcx, %rcx
	movq	%rcx, -160(%rbp)                # 8-byte Spill
	movss	%xmm9, -128(%rbp)               # 4-byte Spill
	movq	%rdi, -240(%rbp)                # 8-byte Spill
	jmp	.LBB18_56
	.p2align	4, 0x90
.LBB18_55:                              #   in Loop: Header=BB18_56 Depth=2
	movq	-112(%rbp), %rcx                # 8-byte Reload
	incq	%rcx
	addq	-192(%rbp), %r11                # 8-byte Folded Reload
	movq	%rcx, %rax
	movq	%rcx, -112(%rbp)                # 8-byte Spill
	cmpq	-208(%rbp), %rcx                # 8-byte Folded Reload
	je	.LBB18_49
.LBB18_56:                              #   Parent Loop BB18_50 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB18_60 Depth 3
	movq	-304(%rbp), %rax                # 8-byte Reload
	cmpl	%eax, -320(%rbp)                # 4-byte Folded Reload
	movq	-96(%rbp), %rax                 # 8-byte Reload
	jg	.LBB18_55
# %bb.57:                               #   in Loop: Header=BB18_56 Depth=2
	movq	-112(%rbp), %rcx                # 8-byte Reload
	leaq	1(,%rcx,2), %r13
	movq	%r13, %r12
	subq	-224(%rbp), %r12                # 8-byte Folded Reload
	imulq	-480(%rbp), %r12                # 8-byte Folded Reload
	movq	%r13, %r15
	subq	-80(%rbp), %r15                 # 8-byte Folded Reload
	imulq	-464(%rbp), %r15                # 8-byte Folded Reload
	subq	-288(%rbp), %r13                # 8-byte Folded Reload
	imulq	-72(%rbp), %r13                 # 8-byte Folded Reload
	movq	-448(%rbp), %r14                # 8-byte Reload
	movq	-160(%rbp), %rcx                # 8-byte Reload
	jmp	.LBB18_60
	.p2align	4, 0x90
.LBB18_58:                              #   in Loop: Header=BB18_60 Depth=3
	movl	%r8d, (%r11,%rcx,2)
.LBB18_59:                              #   in Loop: Header=BB18_60 Depth=3
	addq	$2, %rcx
	decq	%r14
	je	.LBB18_55
.LBB18_60:                              #   Parent Loop BB18_50 Depth=1
                                        #     Parent Loop BB18_56 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	%ecx, %edx
	orl	$1, %edx
	movq	%rbx, %r8
	subq	%rdx, %r8
	imulq	%rsi, %r8
	addq	%r12, %r8
	js	.LBB18_59
# %bb.61:                               #   in Loop: Header=BB18_60 Depth=3
	movq	%rax, %r8
	subq	%rdx, %r8
	imulq	%rdi, %r8
	addq	%r15, %r8
	js	.LBB18_59
# %bb.62:                               #   in Loop: Header=BB18_60 Depth=3
	movq	-144(%rbp), %r8                 # 8-byte Reload
	subq	%rdx, %r8
	imulq	-64(%rbp), %r8                  # 8-byte Folded Reload
	addq	%r13, %r8
	js	.LBB18_59
# %bb.63:                               #   in Loop: Header=BB18_60 Depth=3
	movl	%r10d, %r8d
	testb	%r9b, %r9b
	jne	.LBB18_58
# %bb.64:                               #   in Loop: Header=BB18_60 Depth=3
	ucomisd	%xmm6, %xmm2
	movl	(%r11,%rcx,2), %edx
	movl	%r10d, %r8d
	cmovael	%edx, %r8d
	testb	$1, -128(%rbp)                  # 1-byte Folded Reload
	jne	.LBB18_58
# %bb.65:                               #   in Loop: Header=BB18_60 Depth=3
	movl	%edx, %r8d
	shrl	$16, %r8d
	movzbl	%r8b, %r8d
	xorps	%xmm8, %xmm8
	cvtsi2sd	%r8d, %xmm8
	mulsd	%xmm7, %xmm8
	addsd	%xmm4, %xmm8
	movl	%r9d, %edi
	movl	%r10d, %r9d
	movq	%rbx, %r10
	cvttsd2si	%xmm8, %ebx
	movzbl	%dh, %eax
	xorps	%xmm8, %xmm8
	cvtsi2sd	%eax, %xmm8
	mulsd	%xmm7, %xmm8
	addsd	%xmm3, %xmm8
	cvttsd2si	%xmm8, %r8d
	movzbl	%dl, %eax
	xorps	%xmm8, %xmm8
	cvtsi2sd	%eax, %xmm8
	mulsd	%xmm7, %xmm8
	addsd	%xmm5, %xmm8
	cvttsd2si	%xmm8, %eax
	shll	$16, %ebx
	shll	$8, %r8d
	orl	%eax, %r8d
	movq	-96(%rbp), %rax                 # 8-byte Reload
	orl	%ebx, %r8d
	movq	%r10, %rbx
	movl	%r9d, %r10d
	movl	%edi, %r9d
	movq	-240(%rbp), %rdi                # 8-byte Reload
	jmp	.LBB18_58
.LBB18_66:
	addq	$840, %rsp                      # imm = 0x348
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end18:
	.size	gl_deseneaza, .Lfunc_end18-gl_deseneaza
                                        # -- End function
	.globl	memmove                         # -- Begin function memmove
	.p2align	4, 0x90
	.type	memmove,@function
memmove:                                # @memmove
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movq	%rdi, %rbx
	cmpq	%rsi, %rdi
	jbe	.LBB19_1
# %bb.3:
	testq	%rdx, %rdx
	je	.LBB19_2
# %bb.4:
	leaq	(%rsi,%rdx), %r8
	leaq	(%rbx,%rdx), %rdi
	cmpq	$4, %rdx
	jb	.LBB19_5
# %bb.6:
	subq	%rbx, %rsi
	cmpq	$16, %rsi
	jb	.LBB19_5
# %bb.7:
	cmpq	$16, %rdx
	jae	.LBB19_19
# %bb.8:
	xorl	%r9d, %r9d
	jmp	.LBB19_9
.LBB19_1:
	movq	%rbx, %rdi
	callq	memcpy
.LBB19_2:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB19_19:
	movq	%rdx, %r9
	andq	$-16, %r9
	movq	%r9, %rax
	negq	%rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB19_20:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r8,%rcx), %xmm0
	movups	%xmm0, -16(%rdi,%rcx)
	addq	$-16, %rcx
	cmpq	%rcx, %rax
	jne	.LBB19_20
# %bb.21:
	cmpq	%rdx, %r9
	je	.LBB19_2
# %bb.22:
	testb	$12, %dl
	je	.LBB19_23
.LBB19_9:
	movq	%rdx, %r10
	andq	$-4, %r10
	movq	%r10, %r11
	negq	%r11
	movq	%r8, %rax
	subq	%r10, %rax
	movq	%rdi, %rcx
	subq	%r10, %rcx
	movl	%edx, %esi
	andl	$3, %esi
	negq	%r9
	.p2align	4, 0x90
.LBB19_10:                              # =>This Inner Loop Header: Depth=1
	movl	-4(%r8,%r9), %r14d
	movl	%r14d, -4(%rdi,%r9)
	addq	$-4, %r9
	cmpq	%r9, %r11
	jne	.LBB19_10
# %bb.11:
	cmpq	%rdx, %r10
	je	.LBB19_2
	jmp	.LBB19_12
.LBB19_23:
	andl	$15, %edx
	subq	%r9, %rdi
	subq	%r9, %r8
.LBB19_5:
	movq	%r8, %rax
	movq	%rdi, %rcx
	movq	%rdx, %rsi
.LBB19_12:
	leaq	-1(%rsi), %rdx
	movq	%rsi, %rdi
	andq	$7, %rdi
	je	.LBB19_16
# %bb.13:
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB19_14:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %r9d
	decq	%rax
	movb	%r9b, -1(%rcx)
	decq	%rcx
	incq	%r8
	cmpq	%r8, %rdi
	jne	.LBB19_14
# %bb.15:
	subq	%r8, %rsi
.LBB19_16:
	cmpq	$7, %rdx
	jb	.LBB19_2
# %bb.17:
	negq	%rsi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB19_18:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax,%rdx), %edi
	movb	%dil, -1(%rcx,%rdx)
	movzbl	-2(%rax,%rdx), %edi
	movb	%dil, -2(%rcx,%rdx)
	movzbl	-3(%rax,%rdx), %edi
	movb	%dil, -3(%rcx,%rdx)
	movzbl	-4(%rax,%rdx), %edi
	movb	%dil, -4(%rcx,%rdx)
	movzbl	-5(%rax,%rdx), %edi
	movb	%dil, -5(%rcx,%rdx)
	movzbl	-6(%rax,%rdx), %edi
	movb	%dil, -6(%rcx,%rdx)
	movzbl	-7(%rax,%rdx), %edi
	movb	%dil, -7(%rcx,%rdx)
	movzbl	-8(%rax,%rdx), %edi
	movb	%dil, -8(%rcx,%rdx)
	addq	$-8, %rdx
	cmpq	%rdx, %rsi
	jne	.LBB19_18
	jmp	.LBB19_2
.Lfunc_end19:
	.size	memmove, .Lfunc_end19-memmove
                                        # -- End function
	.globl	fopen                           # -- Begin function fopen
	.p2align	4, 0x90
	.type	fopen,@function
fopen:                                  # @fopen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$56, %rsp
	movq	%rsi, %r15
	movq	%rdi, %r14
	callq	fis_porneste
	cmpb	$114, (%r15)
	jne	.LBB20_61
# %bb.1:
	leaq	1(%r14), %rcx
	movq	%r14, %rax
	jmp	.LBB20_2
	.p2align	4, 0x90
.LBB20_8:                               #   in Loop: Header=BB20_2 Depth=1
	movq	%rcx, %rax
.LBB20_9:                               #   in Loop: Header=BB20_2 Depth=1
	incq	%rcx
.LBB20_2:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB20_8
# %bb.3:                                #   in Loop: Header=BB20_2 Depth=1
	testl	%edx, %edx
	jne	.LBB20_9
# %bb.4:
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB20_5:                               # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.1(%rcx), %esi
	testb	$-33, %sil
	je	.LBB20_11
# %bb.6:                                #   in Loop: Header=BB20_5 Depth=1
	movzbl	(%rax,%rcx), %edx
	cmpb	%dl, %sil
	jne	.LBB20_10
# %bb.7:                                #   in Loop: Header=BB20_5 Depth=1
	incq	%rcx
	jmp	.LBB20_5
.LBB20_11:
	movzbl	(%rax,%rcx), %edx
.LBB20_12:
	testb	%dl, %dl
	jne	.LBB20_61
# %bb.13:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB20_14:                              # =>This Inner Loop Header: Depth=1
	movb	$10, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	%al, %al
	jns	.LBB20_16
# %bb.15:                               #   in Loop: Header=BB20_14 Depth=1
	testb	%dl, %dl
	je	.LBB20_14
.LBB20_16:
	xorl	%eax, %eax
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %ecx
	movb	$2, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %edx
	movb	$4, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %edi
	movb	$7, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %esi
	movb	$8, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r8d
	movb	$9, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r9d
	movb	$11, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	testb	$4, %al
	jne	.LBB20_18
# %bb.17:
	movl	%ecx, %r10d
	andl	$15, %r10d
	shrl	$4, %ecx
	leal	(%rcx,%rcx,4), %ecx
	leal	(%r10,%rcx,2), %ecx
	movl	%edx, %r10d
	andl	$15, %r10d
	shrl	$4, %edx
	leal	(%rdx,%rdx,4), %edx
	leal	(%r10,%rdx,2), %edx
	movl	%edi, %r10d
	andl	$15, %r10d
	movl	%edi, %r11d
	shrl	$4, %r11d
	andl	$7, %r11d
	leal	(%r11,%r11,4), %r11d
	leal	(%r10,%r11,2), %r10d
	andl	$-128, %edi
	orl	%r10d, %edi
	movl	%esi, %r10d
	andl	$15, %r10d
	shrl	$4, %esi
	leal	(%rsi,%rsi,4), %esi
	leal	(%r10,%rsi,2), %esi
	movl	%r8d, %r10d
	andl	$15, %r10d
	shrl	$4, %r8d
	leal	(%r8,%r8,4), %r8d
	leal	(%r10,%r8,2), %r8d
	movl	%r9d, %r10d
	andl	$15, %r10d
	shrl	$4, %r9d
	leal	(%r9,%r9,4), %r9d
	leal	(%r10,%r9,2), %r9d
.LBB20_18:
	testb	$2, %al
	movq	%r15, -48(%rbp)                 # 8-byte Spill
	jne	.LBB20_21
# %bb.19:
	movl	%edi, %eax
	andl	$-128, %eax
	je	.LBB20_21
# %bb.20:
	andb	$127, %dil
	addb	$12, %dil
	movzbl	%dil, %eax
	imull	$171, %eax, %edi
	shrl	$9, %edi
	andl	$-8, %edi
	leal	(%rdi,%rdi,2), %edi
	subb	%dil, %al
	movzbl	%al, %edi
	jmp	.LBB20_22
.LBB20_10:
	testb	%sil, %sil
	jne	.LBB20_61
	jmp	.LBB20_12
.LBB20_21:
	andl	$127, %edi
.LBB20_22:
	addl	$2000, %r9d                     # imm = 0x7D0
	cmpl	$3, %r8d
	movl	%r9d, %eax
	sbbl	$0, %eax
	movl	%eax, %r10d
	shrl	$2, %r10d
	movzwl	%ax, %ebx
	movl	%ebx, %r11d
	shrl	$2, %r11d
	imull	$5243, %r11d, %r11d             # imm = 0x147B
	shrl	$17, %r11d
	shrl	$4, %ebx
	imull	$2622, %ebx, %ebx               # imm = 0xA3E
	shrl	$16, %ebx
	leal	-1(%r8), %r15d
	imull	$10923, %r15d, %r15d            # imm = 0x2AAB
	movl	%r15d, %r12d
	shrl	$31, %r12d
	sarl	$17, %r15d
	addl	%r12d, %r15d
	shll	$2, %r15d
	leal	(%r15,%r15,2), %r15d
	negl	%r15d
	addl	%r8d, %r15d
	decl	%r15d
	movswq	%r15w, %r15
	addl	%esi, %eax
	addl	%r10d, %eax
	subl	%r11d, %eax
	addl	%ebx, %eax
	addl	ceas_text.t(,%r15,4), %eax
	cltq
	imulq	$-1840700269, %rax, %r10        # imm = 0x92492493
	shrq	$32, %r10
	addl	%eax, %r10d
	movl	%r10d, %r11d
	shrl	$31, %r11d
	sarl	$2, %r10d
	addl	%r11d, %r10d
	leal	(,%r10,8), %r11d
	subl	%r11d, %r10d
	leal	(%rax,%r10), %r11d
	addl	$6, %r11d
	addl	%r10d, %eax
	decl	%eax
	cmpl	$7, %r11d
	cmovbl	%r11d, %eax
	movl	%r9d, -80(%rbp)
	movl	%r8d, -76(%rbp)
	movl	%esi, -72(%rbp)
	movl	%edi, -68(%rbp)
	movl	%edx, -64(%rbp)
	movl	%ecx, -60(%rbp)
	movl	%eax, -56(%rbp)
	xorl	%edx, %edx
	leaq	-93(%rbp), %rsi
	movl	$10, %edi
	pxor	%xmm0, %xmm0
	xorl	%ecx, %ecx
	jmp	.LBB20_23
	.p2align	4, 0x90
.LBB20_32:                              #   in Loop: Header=BB20_23 Depth=1
	leaq	(%r12,%r13), %rcx
	decq	%rcx
.LBB20_33:                              #   in Loop: Header=BB20_23 Depth=1
	addq	%r9, %r10
	cmpq	$6, %rdx
	movl	$32, %eax
	cmovel	%edi, %eax
	addl	$2, %ecx
	movslq	%r10d, %r8
	movb	%al, ceasbuf(%r8)
	incq	%rdx
	cmpq	$7, %rdx
	je	.LBB20_34
.LBB20_23:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_24 Depth 2
                                        #     Child Loop BB20_30 Depth 2
                                        #     Child Loop BB20_28 Depth 2
	movl	-80(%rbp,%rdx,4), %r10d
	movl	$1, %eax
	movl	$1, %r15d
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB20_24:                              #   Parent Loop BB20_23 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r9, %r8
	movl	%eax, %ebx
	movq	%r15, %r11
	movslq	%r10d, %r12
	imulq	$1717986919, %r12, %r10         # imm = 0x66666667
	movq	%r10, %rax
	shrq	$63, %rax
	sarq	$34, %r10
	addl	%eax, %r10d
	leal	(%r10,%r10), %eax
	leal	(%rax,%rax,4), %eax
	movl	%r12d, %r15d
	subl	%eax, %r15d
	addb	$48, %r15b
	incq	%r9
	movb	%r15b, -92(%rbp,%r8)
	addl	$9, %r12d
	leal	1(%rbx), %eax
	leaq	1(%r11), %r15
	cmpl	$18, %r12d
	ja	.LBB20_24
# %bb.25:                               #   in Loop: Header=BB20_23 Depth=1
	movslq	%r9d, %r15
	movslq	%ecx, %r12
	movl	%r12d, %r10d
	cmpq	$32, %r9
	jae	.LBB20_29
# %bb.26:                               #   in Loop: Header=BB20_23 Depth=1
	movq	%r12, %rcx
	jmp	.LBB20_27
	.p2align	4, 0x90
.LBB20_29:                              #   in Loop: Header=BB20_23 Depth=1
	movq	%r9, %r13
	andq	$-32, %r13
	leaq	(%r12,%r13), %rcx
	subq	%r13, %r15
	movslq	%ebx, %rbx
	leaq	-108(%rbp), %rax
	addq	%rax, %rbx
	andq	$-32, %r11
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB20_30:                              #   Parent Loop BB20_23 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	-16(%rbx), %xmm1
	movdqu	(%rbx), %xmm2
	movdqa	%xmm2, %xmm3
	punpcklbw	%xmm0, %xmm3            # xmm3 = xmm3[0],xmm0[0],xmm3[1],xmm0[1],xmm3[2],xmm0[2],xmm3[3],xmm0[3],xmm3[4],xmm0[4],xmm3[5],xmm0[5],xmm3[6],xmm0[6],xmm3[7],xmm0[7]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm0, %xmm2            # xmm2 = xmm2[8],xmm0[8],xmm2[9],xmm0[9],xmm2[10],xmm0[10],xmm2[11],xmm0[11],xmm2[12],xmm0[12],xmm2[13],xmm0[13],xmm2[14],xmm0[14],xmm2[15],xmm0[15]
	pshufd	$78, %xmm2, %xmm2               # xmm2 = xmm2[2,3,0,1]
	pshuflw	$27, %xmm2, %xmm2               # xmm2 = xmm2[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm2, %xmm2               # xmm2 = xmm2[0,1,2,3,7,6,5,4]
	packuswb	%xmm3, %xmm2
	movdqa	%xmm1, %xmm3
	punpcklbw	%xmm0, %xmm3            # xmm3 = xmm3[0],xmm0[0],xmm3[1],xmm0[1],xmm3[2],xmm0[2],xmm3[3],xmm0[3],xmm3[4],xmm0[4],xmm3[5],xmm0[5],xmm3[6],xmm0[6],xmm3[7],xmm0[7]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm0, %xmm1            # xmm1 = xmm1[8],xmm0[8],xmm1[9],xmm0[9],xmm1[10],xmm0[10],xmm1[11],xmm0[11],xmm1[12],xmm0[12],xmm1[13],xmm0[13],xmm1[14],xmm0[14],xmm1[15],xmm0[15]
	pshufd	$78, %xmm1, %xmm1               # xmm1 = xmm1[2,3,0,1]
	pshuflw	$27, %xmm1, %xmm1               # xmm1 = xmm1[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm1, %xmm1               # xmm1 = xmm1[0,1,2,3,7,6,5,4]
	packuswb	%xmm3, %xmm1
	movdqu	%xmm2, ceasbuf(%r12,%rax)
	movdqu	%xmm1, ceasbuf+16(%r12,%rax)
	addq	$32, %rax
	addq	$-32, %rbx
	cmpq	%rax, %r11
	jne	.LBB20_30
# %bb.31:                               #   in Loop: Header=BB20_23 Depth=1
	cmpq	%r13, %r9
	je	.LBB20_32
.LBB20_27:                              #   in Loop: Header=BB20_23 Depth=1
	addq	%rsi, %r15
	decq	%rcx
	addq	%r10, %r8
	.p2align	4, 0x90
.LBB20_28:                              #   Parent Loop BB20_23 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r15), %eax
	movb	%al, ceasbuf+1(%rcx)
	incq	%rcx
	decq	%r15
	cmpl	%ecx, %r8d
	jne	.LBB20_28
	jmp	.LBB20_33
.LBB20_34:
	movl	$.L.str.1, %edx
	movl	$.L.str.1+1, %eax
	movq	-48(%rbp), %r15                 # 8-byte Reload
	jmp	.LBB20_35
	.p2align	4, 0x90
.LBB20_43:                              #   in Loop: Header=BB20_35 Depth=1
	movq	%rax, %rdx
.LBB20_44:                              #   in Loop: Header=BB20_35 Depth=1
	incq	%rax
.LBB20_35:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %esi
	cmpl	$47, %esi
	je	.LBB20_43
# %bb.36:                               #   in Loop: Header=BB20_35 Depth=1
	testl	%esi, %esi
	jne	.LBB20_44
# %bb.37:
	movl	$fis, %esi
	xorl	%eax, %eax
	jmp	.LBB20_38
	.p2align	4, 0x90
.LBB20_45:                              #   in Loop: Header=BB20_38 Depth=1
	testb	%r9b, %r9b
	je	.LBB20_47
	.p2align	4, 0x90
.LBB20_48:                              #   in Loop: Header=BB20_38 Depth=1
	incq	%rax
	addq	$96, %rsi
	cmpq	$128, %rax
	je	.LBB20_50
.LBB20_38:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_40 Depth 2
	leaq	(%rax,%rax,2), %rdi
	shlq	$5, %rdi
	cmpl	$0, fis+88(%rdi)
	je	.LBB20_48
# %bb.39:                               #   in Loop: Header=BB20_38 Depth=1
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB20_40:                              #   Parent Loop BB20_38 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rsi,%rdi), %r9d
	testb	$-33, %r9b
	je	.LBB20_46
# %bb.41:                               #   in Loop: Header=BB20_40 Depth=2
	movzbl	(%rdx,%rdi), %r8d
	cmpb	%r8b, %r9b
	jne	.LBB20_45
# %bb.42:                               #   in Loop: Header=BB20_40 Depth=2
	incq	%rdi
	jmp	.LBB20_40
	.p2align	4, 0x90
.LBB20_46:                              #   in Loop: Header=BB20_38 Depth=1
	movzbl	(%rdx,%rdi), %r8d
.LBB20_47:                              #   in Loop: Header=BB20_38 Depth=1
	testb	%r8b, %r8b
	jne	.LBB20_48
# %bb.49:
	testl	%eax, %eax
	js	.LBB20_50
# %bb.123:
	andl	$2147483647, %eax               # imm = 0x7FFFFFFF
	jmp	.LBB20_60
.LBB20_50:
	movl	$fis+88, %esi
	xorl	%eax, %eax
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB20_51:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rsi)
	je	.LBB20_59
# %bb.52:                               #   in Loop: Header=BB20_51 Depth=1
	cmpl	$0, 96(%rsi)
	je	.LBB20_56
# %bb.53:                               #   in Loop: Header=BB20_51 Depth=1
	cmpl	$0, 192(%rsi)
	je	.LBB20_57
# %bb.54:                               #   in Loop: Header=BB20_51 Depth=1
	cmpl	$0, 288(%rsi)
	je	.LBB20_58
# %bb.55:                               #   in Loop: Header=BB20_51 Depth=1
	addq	$4, %rdx
	addq	$384, %rsi                      # imm = 0x180
	cmpq	$128, %rdx
	jne	.LBB20_51
	jmp	.LBB20_122
.LBB20_56:
	incq	%rdx
	jmp	.LBB20_59
.LBB20_57:
	addq	$2, %rdx
	jmp	.LBB20_59
.LBB20_58:
	addq	$3, %rdx
.LBB20_59:
	movl	%edx, %eax
	movq	%rax, %rdx
	shlq	$5, %rdx
	movabsq	$8679613420614413411, %rsi      # imm = 0x78742E6B636F6C63
	movq	%rsi, fis(%rdx,%rdx,2)
	movw	$116, fis+8(%rdx,%rdx,2)
	movl	$1, fis+88(%rdx,%rdx,2)
.LBB20_60:
	shlq	$5, %rax
	movq	$ceasbuf, fis+64(%rax,%rax,2)
	movslq	%ecx, %rcx
	movq	%rcx, fis+72(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
.LBB20_61:
	leaq	1(%r14), %rcx
	movq	%r14, %rax
	jmp	.LBB20_62
	.p2align	4, 0x90
.LBB20_70:                              #   in Loop: Header=BB20_62 Depth=1
	movq	%rcx, %rax
.LBB20_71:                              #   in Loop: Header=BB20_62 Depth=1
	incq	%rcx
.LBB20_62:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB20_70
# %bb.63:                               #   in Loop: Header=BB20_62 Depth=1
	testl	%edx, %edx
	jne	.LBB20_71
# %bb.64:
	movl	$fis, %ecx
	xorl	%r12d, %r12d
	jmp	.LBB20_65
	.p2align	4, 0x90
.LBB20_72:                              #   in Loop: Header=BB20_65 Depth=1
	testb	%dil, %dil
	je	.LBB20_74
	.p2align	4, 0x90
.LBB20_75:                              #   in Loop: Header=BB20_65 Depth=1
	incq	%r12
	addq	$96, %rcx
	cmpq	$128, %r12
	je	.LBB20_76
.LBB20_65:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_67 Depth 2
	leaq	(%r12,%r12,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB20_75
# %bb.66:                               #   in Loop: Header=BB20_65 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB20_67:                              #   Parent Loop BB20_65 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %edi
	testb	$-33, %dil
	je	.LBB20_73
# %bb.68:                               #   in Loop: Header=BB20_67 Depth=2
	movzbl	(%rax,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB20_72
# %bb.69:                               #   in Loop: Header=BB20_67 Depth=2
	incq	%rdx
	jmp	.LBB20_67
	.p2align	4, 0x90
.LBB20_73:                              #   in Loop: Header=BB20_65 Depth=1
	movzbl	(%rax,%rdx), %esi
.LBB20_74:                              #   in Loop: Header=BB20_65 Depth=1
	testb	%sil, %sil
	jne	.LBB20_75
	jmp	.LBB20_77
.LBB20_76:
	movl	$-1, %r12d
.LBB20_77:
	movzbl	(%r15), %eax
	cmpl	$119, %eax
	je	.LBB20_79
# %bb.78:
	cmpl	$97, %eax
	jne	.LBB20_107
.LBB20_79:
	testl	%r12d, %r12d
	jns	.LBB20_100
# %bb.80:
	movl	$fis+88, %ecx
	xorl	%eax, %eax
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB20_81:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rcx)
	je	.LBB20_89
# %bb.82:                               #   in Loop: Header=BB20_81 Depth=1
	cmpl	$0, 96(%rcx)
	je	.LBB20_86
# %bb.83:                               #   in Loop: Header=BB20_81 Depth=1
	cmpl	$0, 192(%rcx)
	je	.LBB20_87
# %bb.84:                               #   in Loop: Header=BB20_81 Depth=1
	cmpl	$0, 288(%rcx)
	je	.LBB20_88
# %bb.85:                               #   in Loop: Header=BB20_81 Depth=1
	addq	$4, %r12
	addq	$384, %rcx                      # imm = 0x180
	cmpq	$128, %r12
	jne	.LBB20_81
	jmp	.LBB20_122
.LBB20_107:
	testl	%r12d, %r12d
	jns	.LBB20_106
# %bb.108:
	xorl	%eax, %eax
	jmp	.LBB20_122
.LBB20_86:
	incq	%r12
	jmp	.LBB20_89
.LBB20_87:
	addq	$2, %r12
	jmp	.LBB20_89
.LBB20_88:
	addq	$3, %r12
.LBB20_89:
	leaq	1(%r14), %rax
	jmp	.LBB20_90
	.p2align	4, 0x90
.LBB20_94:                              #   in Loop: Header=BB20_90 Depth=1
	movq	%rax, %r14
.LBB20_95:                              #   in Loop: Header=BB20_90 Depth=1
	incq	%rax
.LBB20_90:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB20_94
# %bb.91:                               #   in Loop: Header=BB20_90 Depth=1
	testl	%ecx, %ecx
	jne	.LBB20_95
# %bb.92:
	movzbl	(%r14), %ecx
	movl	%r12d, %eax
	testb	%cl, %cl
	je	.LBB20_93
# %bb.96:
	leaq	(%rax,%rax,2), %rdx
	shlq	$5, %rdx
	leaq	fis(%rdx), %rsi
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB20_97:                              # =>This Inner Loop Header: Depth=1
	movb	%cl, (%rsi,%rdi)
	leaq	1(%rdi), %rdx
	cmpq	$61, %rdi
	ja	.LBB20_99
# %bb.98:                               #   in Loop: Header=BB20_97 Depth=1
	movzbl	1(%r14,%rdi), %ecx
	movq	%rdx, %rdi
	testb	%cl, %cl
	jne	.LBB20_97
	jmp	.LBB20_99
.LBB20_93:
	xorl	%edx, %edx
.LBB20_99:
	shlq	$5, %rax
	leaq	(%rax,%rax,2), %rcx
	movb	$0, fis(%rdx,%rcx)
	movl	$1, fis+88(%rax,%rax,2)
	pxor	%xmm0, %xmm0
	movdqa	%xmm0, fis+64(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
	movzbl	(%r15), %eax
.LBB20_100:
	movl	%r12d, %ecx
	leaq	(%rcx,%rcx,2), %rbx
	cmpb	$119, %al
	jne	.LBB20_102
# %bb.101:
	movq	%rbx, %rax
	shlq	$5, %rax
	movq	$0, fis+72(%rax)
.LBB20_102:
	shlq	$5, %rbx
	cmpq	$0, fis+80(%rbx)
	jne	.LBB20_106
# %bb.103:
	movq	%r15, -48(%rbp)                 # 8-byte Spill
	leaq	fis+80(%rbx), %r13
	movl	$4096, %r14d                    # imm = 0x1000
	addq	fis+72(%rbx), %r14
	movq	%r14, %rdi
	callq	malloc
	movq	%rax, %r15
	movq	fis+72(%rbx), %rdx
	testq	%rdx, %rdx
	je	.LBB20_105
# %bb.104:
	movq	fis+64(%rbx), %rsi
	movq	%r15, %rdi
	callq	memcpy
.LBB20_105:
	movq	%r15, fis+64(%rbx)
	movq	%r14, (%r13)
	movq	-48(%rbp), %r15                 # 8-byte Reload
.LBB20_106:
	movl	$3, %ecx
	xorl	%eax, %eax
	xorl	%esi, %esi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB20_113:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, man(%rsi)
	je	.LBB20_114
# %bb.109:                              #   in Loop: Header=BB20_113 Depth=1
	cmpl	$0, man+24(%rsi)
	je	.LBB20_115
# %bb.110:                              #   in Loop: Header=BB20_113 Depth=1
	cmpl	$0, man+48(%rsi)
	je	.LBB20_116
# %bb.111:                              #   in Loop: Header=BB20_113 Depth=1
	cmpl	$0, man+72(%rsi)
	je	.LBB20_117
# %bb.112:                              #   in Loop: Header=BB20_113 Depth=1
	addq	$4, %rdx
	addq	$4, %rcx
	addq	$96, %rsi
	cmpq	$768, %rsi                      # imm = 0x300
	jne	.LBB20_113
	jmp	.LBB20_122
.LBB20_114:
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-3, %rcx
	jmp	.LBB20_118
.LBB20_115:
	orq	$1, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-2, %rcx
	jmp	.LBB20_118
.LBB20_116:
	orq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	decq	%rcx
	jmp	.LBB20_118
.LBB20_117:
	leaq	man+72(%rsi), %rax
.LBB20_118:
	leal	1(%r12), %edx
	movl	%edx, (%rax)
	cmpb	$97, (%r15)
	jne	.LBB20_119
# %bb.120:
	movslq	%r12d, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$5, %rdx
	movq	fis+72(%rdx), %rdx
	jmp	.LBB20_121
.LBB20_119:
	xorl	%edx, %edx
.LBB20_121:
	shlq	$3, %rcx
	movq	%rdx, man+8(%rcx,%rcx,2)
	xorl	%edx, %edx
	cmpb	$114, (%r15)
	setne	%dl
	movl	%edx, man+16(%rcx,%rcx,2)
.LBB20_122:
	addq	$56, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end20:
	.size	fopen, .Lfunc_end20-fopen
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fis_porneste
	.type	fis_porneste,@function
fis_porneste:                           # @fis_porneste
# %bb.0:
	cmpb	$0, fis_gata(%rip)
	jne	.LBB21_14
# %bb.1:
	movb	$1, fis_gata(%rip)
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB21_14
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$8, (%rax)
	je	.LBB21_13
# %bb.3:
	movl	20(%rax), %edx
	testl	%edx, %edx
	je	.LBB21_13
# %bb.4:
	movl	24(%rax), %eax
	cmpl	$128, %edx
	movl	$128, %ecx
	cmovbl	%edx, %ecx
	movl	$fis, %edx
	xorl	%esi, %esi
	jmp	.LBB21_5
	.p2align	4, 0x90
.LBB21_12:                              #   in Loop: Header=BB21_5 Depth=1
	leaq	(,%rsi,4), %rdi
	movq	%rsi, %r9
	shlq	$5, %r9
	leaq	(%r9,%r9,2), %r10
	movb	$0, fis(%r8,%r10)
	movl	(%rax,%rdi,4), %r8d
	movq	%r8, fis+64(%r9,%r9,2)
	movl	4(%rax,%rdi,4), %edi
	subl	%r8d, %edi
	movq	%rdi, fis+72(%r9,%r9,2)
	movq	$0, fis+80(%r9,%r9,2)
	movl	$1, fis+88(%r9,%r9,2)
	incq	%rsi
	addq	$96, %rdx
	cmpq	%rcx, %rsi
	je	.LBB21_13
.LBB21_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB21_16 Depth 2
                                        #     Child Loop BB21_9 Depth 2
	movq	%rsi, %rdi
	shlq	$4, %rdi
	movl	8(%rax,%rdi), %edi
	testq	%rdi, %rdi
	je	.LBB21_6
# %bb.15:                               #   in Loop: Header=BB21_5 Depth=1
	movq	%rdi, %r8
	jmp	.LBB21_16
	.p2align	4, 0x90
.LBB21_18:                              #   in Loop: Header=BB21_16 Depth=2
	movq	%r8, %rdi
.LBB21_16:                              #   Parent Loop BB21_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	incq	%r8
	movzbl	-1(%r8), %r9d
	cmpl	$47, %r9d
	je	.LBB21_18
# %bb.17:                               #   in Loop: Header=BB21_16 Depth=2
	testl	%r9d, %r9d
	jne	.LBB21_16
	jmp	.LBB21_7
	.p2align	4, 0x90
.LBB21_6:                               #   in Loop: Header=BB21_5 Depth=1
	movl	$.L.str.22, %edi
.LBB21_7:                               #   in Loop: Header=BB21_5 Depth=1
	movzbl	(%rdi), %r9d
	xorl	%r8d, %r8d
	testb	%r9b, %r9b
	je	.LBB21_12
	.p2align	4, 0x90
.LBB21_9:                               #   Parent Loop BB21_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	$62, %r8
	ja	.LBB21_12
# %bb.10:                               #   in Loop: Header=BB21_9 Depth=2
	cmpb	$32, %r9b
	je	.LBB21_12
# %bb.11:                               #   in Loop: Header=BB21_9 Depth=2
	movb	%r9b, (%rdx,%r8)
	movzbl	1(%rdi,%r8), %r9d
	incq	%r8
	testb	%r9b, %r9b
	jne	.LBB21_9
	jmp	.LBB21_12
.LBB21_13:
	popq	%rbp
.LBB21_14:
	retq
.Lfunc_end21:
	.size	fis_porneste, .Lfunc_end21-fis_porneste
                                        # -- End function
	.globl	fclose                          # -- Begin function fclose
	.p2align	4, 0x90
	.type	fclose,@function
fclose:                                 # @fclose
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	testq	%rdi, %rdi
	je	.LBB22_2
# %bb.1:
	movl	$0, (%rdi)
.LBB22_2:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end22:
	.size	fclose, .Lfunc_end22-fclose
                                        # -- End function
	.globl	fgetc                           # -- Begin function fgetc
	.p2align	4, 0x90
	.type	fgetc,@function
fgetc:                                  # @fgetc
# %bb.0:
	movl	$-1, %eax
	testq	%rdi, %rdi
	je	.LBB23_4
# %bb.1:
	movslq	(%rdi), %rdx
	testq	%rdx, %rdx
	je	.LBB23_4
# %bb.2:
	decq	%rdx
	movq	8(%rdi), %rcx
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$5, %rdx
	cmpq	fis+72(%rdx), %rcx
	jae	.LBB23_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	fis+64(%rdx), %rax
	leaq	1(%rcx), %rdx
	movq	%rdx, 8(%rdi)
	movzbl	(%rax,%rcx), %eax
	popq	%rbp
.LBB23_4:
	retq
.Lfunc_end23:
	.size	fgetc, .Lfunc_end23-fgetc
                                        # -- End function
	.globl	fputc                           # -- Begin function fputc
	.p2align	4, 0x90
	.type	fputc,@function
fputc:                                  # @fputc
# %bb.0:
	movl	$-1, %eax
	testq	%rsi, %rsi
	je	.LBB24_10
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$24, %rsp
	movslq	(%rsi), %r12
	testq	%r12, %r12
	je	.LBB24_9
# %bb.2:
	cmpl	$0, 16(%rsi)
	je	.LBB24_9
# %bb.3:
	decq	%r12
	movq	8(%rsi), %rax
	leaq	(%r12,%r12,2), %r15
	shlq	$5, %r15
	movq	fis+80(%r15), %rcx
	cmpq	%rcx, %rax
	jae	.LBB24_5
# %bb.4:
	movq	fis+64(%r15), %rbx
	jmp	.LBB24_6
.LBB24_5:
	leaq	fis+80(%r15), %rax
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	leaq	4096(,%rcx,2), %r14
	movl	%edi, -44(%rbp)                 # 4-byte Spill
	movq	%r14, %rdi
	movq	%rsi, %r13
	callq	malloc
	movq	%rax, %rbx
	shlq	$5, %r12
	movq	fis+64(%r12,%r12,2), %rsi
	movq	fis+72(%r12,%r12,2), %rdx
	movq	%rax, %rdi
	callq	memcpy
	movq	%r13, %rsi
	movl	-44(%rbp), %edi                 # 4-byte Reload
	movq	%rbx, fis+64(%r12,%r12,2)
	movq	-56(%rbp), %rax                 # 8-byte Reload
	movq	%r14, (%rax)
	movq	8(%r13), %rax
.LBB24_6:
	leaq	1(%rax), %rcx
	movq	%rcx, 8(%rsi)
	movb	%dil, (%rbx,%rax)
	movq	8(%rsi), %rax
	cmpq	fis+72(%r15), %rax
	jbe	.LBB24_8
# %bb.7:
	leaq	fis+72(%r15), %rcx
	movq	%rax, (%rcx)
.LBB24_8:
	movl	%edi, %eax
.LBB24_9:
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB24_10:
	retq
.Lfunc_end24:
	.size	fputc, .Lfunc_end24-fputc
                                        # -- End function
	.globl	remove                          # -- Begin function remove
	.p2align	4, 0x90
	.type	remove,@function
remove:                                 # @remove
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movq	%rdi, %rbx
	callq	fis_porneste
	leaq	1(%rbx), %rax
	jmp	.LBB25_1
	.p2align	4, 0x90
.LBB25_9:                               #   in Loop: Header=BB25_1 Depth=1
	movq	%rax, %rbx
.LBB25_10:                              #   in Loop: Header=BB25_1 Depth=1
	incq	%rax
.LBB25_1:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB25_9
# %bb.2:                                #   in Loop: Header=BB25_1 Depth=1
	testl	%ecx, %ecx
	jne	.LBB25_10
# %bb.3:
	movl	$fis, %eax
	xorl	%ecx, %ecx
	jmp	.LBB25_4
	.p2align	4, 0x90
.LBB25_11:                              #   in Loop: Header=BB25_4 Depth=1
	testb	%dil, %dil
	je	.LBB25_13
	.p2align	4, 0x90
.LBB25_14:                              #   in Loop: Header=BB25_4 Depth=1
	incq	%rcx
	addq	$96, %rax
	cmpq	$128, %rcx
	je	.LBB25_15
.LBB25_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB25_6 Depth 2
	leaq	(%rcx,%rcx,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB25_14
# %bb.5:                                #   in Loop: Header=BB25_4 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB25_6:                               #   Parent Loop BB25_4 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rax,%rdx), %edi
	testb	$-33, %dil
	je	.LBB25_12
# %bb.7:                                #   in Loop: Header=BB25_6 Depth=2
	movzbl	(%rbx,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB25_11
# %bb.8:                                #   in Loop: Header=BB25_6 Depth=2
	incq	%rdx
	jmp	.LBB25_6
	.p2align	4, 0x90
.LBB25_12:                              #   in Loop: Header=BB25_4 Depth=1
	movzbl	(%rbx,%rdx), %esi
.LBB25_13:                              #   in Loop: Header=BB25_4 Depth=1
	testb	%sil, %sil
	jne	.LBB25_14
# %bb.16:
	movl	$-1, %eax
	testl	%ecx, %ecx
	js	.LBB25_18
# %bb.17:
	andl	$2147483647, %ecx               # imm = 0x7FFFFFFF
	leaq	(%rcx,%rcx,2), %rax
	shlq	$5, %rax
	movl	$0, fis+88(%rax)
	xorl	%eax, %eax
	jmp	.LBB25_18
.LBB25_15:
	movl	$-1, %eax
.LBB25_18:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end25:
	.size	remove, .Lfunc_end25-remove
                                        # -- End function
	.globl	clock_gettime                   # -- Begin function clock_gettime
	.p2align	4, 0x90
	.type	clock_gettime,@function
clock_gettime:                          # @clock_gettime
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movq	%rsi, %rbx
	callq	intrare
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB26_4
# %bb.1:
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	orb	$1, %al
	#APP
	outb	%al, $97
	#NO_APP
	movb	$-80, %al
	#APP
	outb	%al, $67
	#NO_APP
	movb	$-100, %al
	#APP
	outb	%al, $66
	#NO_APP
	movb	$46, %al
	#APP
	outb	%al, $66
	#NO_APP
	#APP
	rdtsc
	#NO_APP
	movl	%eax, %esi
	movl	%edx, %ecx
	negl	%ecx
	.p2align	4, 0x90
.LBB26_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB26_2
# %bb.3:
	shlq	$32, %rcx
	movl	%esi, %esi
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %edi
	orq	%rdx, %rdi
	subq	%rsi, %rcx
	addq	%rdi, %rcx
	movabsq	$-3689348814741910323, %rdx     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rcx, %rax
	mulq	%rdx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	movl	$1000, %eax                     # imm = 0x3E8
	cmovaeq	%rdx, %rax
	movq	%rax, tsc_ms(%rip)
	movq	%rdi, tsc0(%rip)
.LBB26_4:
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	subq	tsc0(%rip), %rax
	addq	%rdx, %rax
	imulq	$1000, %rax, %rax               # imm = 0x3E8
	movq	tsc_ms(%rip), %rcx
	movq	%rax, %rdx
	orq	%rcx, %rdx
	shrq	$32, %rdx
	je	.LBB26_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	movq	%rax, %rcx
	jmp	.LBB26_7
.LBB26_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
	movl	%eax, %ecx
.LBB26_7:
	movabsq	$4835703278458516699, %rdx      # imm = 0x431BDE82D7B634DB
	movq	%rcx, %rax
	mulq	%rdx
	shrq	$18, %rdx
	movq	%rdx, (%rbx)
	imulq	$1000000, %rdx, %rax            # imm = 0xF4240
	subq	%rax, %rcx
	imulq	$1000, %rcx, %rax               # imm = 0x3E8
	movq	%rax, 8(%rbx)
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end26:
	.size	clock_gettime, .Lfunc_end26-clock_gettime
                                        # -- End function
	.globl	socket                          # -- Begin function socket
	.p2align	4, 0x90
	.type	socket,@function
socket:                                 # @socket
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end27:
	.size	socket, .Lfunc_end27-socket
                                        # -- End function
	.globl	setsockopt                      # -- Begin function setsockopt
	.p2align	4, 0x90
	.type	setsockopt,@function
setsockopt:                             # @setsockopt
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end28:
	.size	setsockopt, .Lfunc_end28-setsockopt
                                        # -- End function
	.globl	bind                            # -- Begin function bind
	.p2align	4, 0x90
	.type	bind,@function
bind:                                   # @bind
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end29:
	.size	bind, .Lfunc_end29-bind
                                        # -- End function
	.globl	listen                          # -- Begin function listen
	.p2align	4, 0x90
	.type	listen,@function
listen:                                 # @listen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end30:
	.size	listen, .Lfunc_end30-listen
                                        # -- End function
	.globl	accept4                         # -- Begin function accept4
	.p2align	4, 0x90
	.type	accept4,@function
accept4:                                # @accept4
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end31:
	.size	accept4, .Lfunc_end31-accept4
                                        # -- End function
	.globl	recv                            # -- Begin function recv
	.p2align	4, 0x90
	.type	recv,@function
recv:                                   # @recv
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end32:
	.size	recv, .Lfunc_end32-recv
                                        # -- End function
	.globl	send                            # -- Begin function send
	.p2align	4, 0x90
	.type	send,@function
send:                                   # @send
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end33:
	.size	send, .Lfunc_end33-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4, 0x90
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4, 0x90
.LBB34_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB34_1
.Lfunc_end34:
	.size	abort, .Lfunc_end34-abort
                                        # -- End function
	.globl	metal_porneste                  # -- Begin function metal_porneste
	.p2align	4, 0x90
	.type	metal_porneste,@function
metal_porneste:                         # @metal_porneste
# %bb.0:
	xorl	%esi, %esi
	movl	$-2147483648, %edi              # imm = 0x80000000
.LBB35_1:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB35_2 Depth 2
                                        #       Child Loop BB35_3 Depth 3
	movl	%edi, %r8d
	xorl	%r9d, %r9d
	jmp	.LBB35_2
	.p2align	4, 0x90
.LBB35_9:                               #   in Loop: Header=BB35_2 Depth=2
	incl	%r9d
	addl	$2048, %r8d                     # imm = 0x800
	cmpl	$32, %r9d
	je	.LBB35_10
.LBB35_2:                               #   Parent Loop BB35_1 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB35_3 Depth 3
	movl	$8, %r10d
	movl	%r8d, %ecx
	jmp	.LBB35_3
	.p2align	4, 0x90
.LBB35_8:                               #   in Loop: Header=BB35_3 Depth=3
	addl	$256, %ecx                      # imm = 0x100
	decl	%r10d
	je	.LBB35_9
.LBB35_3:                               #   Parent Loop BB35_1 Depth=1
                                        #     Parent Loop BB35_2 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	%ecx, %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
	cmpw	$-1, %ax
	je	.LBB35_8
# %bb.4:                                #   in Loop: Header=BB35_3 Depth=3
	leal	8(%rcx), %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
	andl	$-256, %eax
	cmpl	$201535488, %eax                # imm = 0xC033000
	jne	.LBB35_8
	jmp	.LBB35_5
.LBB35_10:                              #   in Loop: Header=BB35_1 Depth=1
	incl	%esi
	addl	$65536, %edi                    # imm = 0x10000
	cmpl	$8, %esi
	jne	.LBB35_1
	jmp	.LBB35_11
.LBB35_5:
	leal	16(%rcx), %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
	movl	%eax, %r8d
	andl	$6, %eax
	cmpl	$4, %eax
	jne	.LBB35_11
# %bb.6:
	addl	$20, %ecx
	movl	%ecx, %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
                                        # kill: def $eax killed $eax def $rax
	testl	%eax, %eax
	je	.LBB35_11
# %bb.7:
	pushq	%rbp
	movq	%rsp, %rbp
	shlq	$32, %rax
	movl	%r8d, %esi
	andl	$-16, %esi
	orq	%rax, %rsi
	movq	%rsi, %rax
	andq	$-2097152, %rax                 # imm = 0xFFE00000
	leaq	155(%rax), %rcx
	movq	%rcx, pd0+16368(%rip)
	addq	$2097307, %rax                  # imm = 0x20009B
	movq	%rax, pd0+16376(%rip)
	movl	$4290772992, %eax               # imm = 0xFFC00000
	#APP
	invlpg	(%rax)
	#NO_APP
	movl	$4292870144, %eax               # imm = 0xFFE00000
	#APP
	invlpg	(%rax)
	#NO_APP
	andl	$2097136, %r8d                  # imm = 0x1FFFF0
	orl	$-4194304, %r8d                 # imm = 0xFFC00000
	movl	$.L.str.2, %edi
	movl	%r8d, %edx
	xorl	%eax, %eax
	popq	%rbp
	jmp	printf                          # TAILCALL
.LBB35_11:
	retq
.Lfunc_end35:
	.size	metal_porneste, .Lfunc_end35-metal_porneste
                                        # -- End function
	.globl	printf                          # -- Begin function printf
	.p2align	4, 0x90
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
	je	.LBB36_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB36_2:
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
.Lfunc_end36:
	.size	printf, .Lfunc_end36-printf
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function putchar
.LCPI37_0:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
.LCPI37_1:
	.long	1                               # 0x1
	.long	2                               # 0x2
	.zero	4
	.zero	4
.LCPI37_2:
	.long	15789306                        # 0xf0ecfa
	.long	15789306                        # 0xf0ecfa
	.zero	4
	.zero	4
.LCPI37_3:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.zero	4
	.zero	4
.LCPI37_4:
	.long	4                               # 0x4
	.long	8                               # 0x8
	.zero	4
	.zero	4
.LCPI37_5:
	.long	16                              # 0x10
	.long	32                              # 0x20
	.zero	4
	.zero	4
	.text
	.globl	putchar
	.p2align	4, 0x90
	.type	putchar,@function
putchar:                                # @putchar
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	pushq	%rax
	movl	%edi, %ebx
	cmpl	$27, %edi
	jne	.LBB37_2
# %bb.1:
	movb	$1, skip_osc(%rip)
.LBB37_45:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB37_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB37_45
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_45
.LBB37_5:
	cmpl	$10, %ebx
	jne	.LBB37_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB37_7:
	movl	%ebx, %edi
	callq	metal_putc
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB37_45
# %bb.8:
	movl	cinit(%rip), %eax
	testl	%eax, %eax
	jne	.LBB37_19
# %bb.9:
	movl	$1, cinit(%rip)
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB37_44
# %bb.10:
	movl	ina(%rip), %eax
	testl	%eax, %eax
	jle	.LBB37_18
# %bb.11:
	movl	lat(%rip), %ecx
	movq	lfb(%rip), %rdx
	movslq	pas(%rip), %rsi
	movl	%ecx, %edi
	andl	$2147483640, %edi               # imm = 0x7FFFFFF8
	leaq	16(%rdx), %r8
	shlq	$2, %rsi
	movl	%ecx, %r9d
	shrl	$3, %r9d
	andl	$268435455, %r9d                # imm = 0xFFFFFFF
	shlq	$5, %r9
	xorl	%r10d, %r10d
	movdqa	.LCPI37_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB37_12
	.p2align	4, 0x90
.LBB37_17:                              #   in Loop: Header=BB37_12 Depth=1
	incq	%r10
	addq	%rsi, %r8
	addq	%rsi, %rdx
	cmpq	%rax, %r10
	je	.LBB37_18
.LBB37_12:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB37_15 Depth 2
                                        #     Child Loop BB37_14 Depth 2
	testl	%ecx, %ecx
	jle	.LBB37_17
# %bb.13:                               #   in Loop: Header=BB37_12 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB37_14
	.p2align	4, 0x90
.LBB37_15:                              #   Parent Loop BB37_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r8,%r11)
	movdqu	%xmm0, (%r8,%r11)
	addq	$32, %r11
	cmpq	%r11, %r9
	jne	.LBB37_15
# %bb.16:                               #   in Loop: Header=BB37_12 Depth=1
	movq	%rdi, %r11
	cmpq	%rcx, %rdi
	je	.LBB37_17
	.p2align	4, 0x90
.LBB37_14:                              #   Parent Loop BB37_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%rdx,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB37_14
	jmp	.LBB37_17
.LBB37_18:
	movl	cinit(%rip), %eax
.LBB37_19:
	cmpl	$1, %eax
	jne	.LBB37_45
# %bb.20:
	movl	lat(%rip), %eax
	leal	15(%rax), %edx
	testl	%eax, %eax
	cmovnsl	%eax, %edx
	movslq	ina(%rip), %rax
	cmpl	$10, %ebx
	je	.LBB37_23
# %bb.21:
	cmpl	$13, %ebx
	jne	.LBB37_24
# %bb.22:
	movl	$0, cx(%rip)
	jmp	.LBB37_45
.LBB37_23:
	movl	$0, cx(%rip)
	movl	cy(%rip), %ecx
.LBB37_29:
	incl	%ecx
	movl	%ecx, cy(%rip)
	jmp	.LBB37_30
.LBB37_24:
	leal	-32(%rbx), %esi
	movl	cy(%rip), %ecx
	cmpl	$94, %esi
	ja	.LBB37_30
# %bb.25:
	sarl	$4, %edx
	movl	%ebx, %esi
	leal	(%rcx,%rcx), %edi
	leal	(%rdi,%rdi,8), %r8d
	movslq	pas(%rip), %r9
	movslq	cx(%rip), %rdi
	movq	%rdi, %r10
	shlq	$6, %r10
	addq	lfb(%rip), %r10
	orq	$1, %r8
	xorl	%r12d, %r12d
	movdqa	.LCPI37_1(%rip), %xmm0          # xmm0 = [1,2,u,u]
	pxor	%xmm1, %xmm1
	movdqa	.LCPI37_2(%rip), %xmm2          # xmm2 = [15789306,15789306,u,u]
	movdqa	.LCPI37_3(%rip), %xmm3          # xmm3 = [1313828,1313828,u,u]
	movdqa	.LCPI37_4(%rip), %xmm4          # xmm4 = [4,8,u,u]
	movdqa	.LCPI37_5(%rip), %xmm5          # xmm5 = [16,32,u,u]
	movl	$1313828, %r11d                 # imm = 0x140C24
	.p2align	4, 0x90
.LBB37_26:                              # =>This Inner Loop Header: Depth=1
	leaq	1(%r12), %r14
	leal	(%r8,%r12), %r15d
	movslq	%r15d, %r15
	imulq	%r9, %r15
	shrl	%r12d
	movzbl	font8(%r12,%rsi,8), %r12d
	movd	%r12d, %xmm6
	pshufd	$80, %xmm6, %xmm6               # xmm6 = xmm6[0,0,1,1]
	movdqa	%xmm6, %xmm7
	pand	%xmm0, %xmm7
	pcmpeqd	%xmm1, %xmm7
	movdqa	%xmm7, %xmm8
	pandn	%xmm2, %xmm8
	pand	%xmm3, %xmm7
	por	%xmm8, %xmm7
	pshufd	$80, %xmm7, %xmm7               # xmm7 = xmm7[0,0,1,1]
	movdqu	%xmm7, (%r10,%r15,4)
	movdqa	%xmm6, %xmm7
	pand	%xmm4, %xmm7
	pcmpeqd	%xmm1, %xmm7
	movdqa	%xmm7, %xmm8
	pandn	%xmm2, %xmm8
	pand	%xmm3, %xmm7
	por	%xmm8, %xmm7
	pshufd	$80, %xmm7, %xmm7               # xmm7 = xmm7[0,0,1,1]
	movdqu	%xmm7, 16(%r10,%r15,4)
	pand	%xmm5, %xmm6
	pcmpeqd	%xmm1, %xmm6
	movdqa	%xmm6, %xmm7
	pandn	%xmm2, %xmm7
	pand	%xmm3, %xmm6
	por	%xmm7, %xmm6
	pshufd	$80, %xmm6, %xmm6               # xmm6 = xmm6[0,0,1,1]
	movdqu	%xmm6, 32(%r10,%r15,4)
	testb	$64, %r12b
	movl	$15789306, %r13d                # imm = 0xF0ECFA
	cmovel	%r11d, %r13d
	movl	%r13d, 48(%r10,%r15,4)
	movl	%r13d, 52(%r10,%r15,4)
	testb	%r12b, %r12b
	movl	$15789306, %r12d                # imm = 0xF0ECFA
	cmovnsl	%r11d, %r12d
	movl	%r12d, 56(%r10,%r15,4)
	movl	%r12d, 60(%r10,%r15,4)
	movq	%r14, %r12
	cmpq	$16, %r14
	jne	.LBB37_26
# %bb.27:
	leal	1(%rdi), %esi
	movl	%esi, cx(%rip)
	cmpl	%edx, %esi
	jge	.LBB37_28
.LBB37_30:
	imulq	$954437177, %rax, %rdx          # imm = 0x38E38E39
	movq	%rdx, %rsi
	shrq	$63, %rsi
	sarq	$34, %rdx
	addl	%esi, %edx
	cmpl	%edx, %ecx
	jl	.LBB37_45
# %bb.31:
	leal	-2(,%rdx,2), %ecx
	leal	(%rcx,%rcx,8), %r8d
	cmpl	$36, %eax
	jl	.LBB37_35
# %bb.32:
	cmpl	$2, %r8d
	movl	$1, %eax
	cmovgel	%r8d, %eax
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB37_33:                              # =>This Inner Loop Header: Depth=1
	movq	lfb(%rip), %rcx
	movslq	pas(%rip), %rsi
	movq	%r9, %rdi
	imulq	%rsi, %rdi
	leaq	(%rcx,%rdi,4), %rdi
	leaq	18(%r9), %r10
	imulq	%rsi, %r10
	leaq	(%rcx,%r10,4), %rsi
	movslq	lat(%rip), %rcx
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	incq	%r9
	cmpq	%r9, %rax
	jne	.LBB37_33
# %bb.34:
	movl	ina(%rip), %eax
.LBB37_35:
	decl	%edx
	cmpl	%eax, %r8d
	jge	.LBB37_43
# %bb.36:
	movl	lat(%rip), %ecx
	movq	lfb(%rip), %r10
	movslq	pas(%rip), %rsi
	movslq	%r8d, %rdi
	cltq
	movl	%ecx, %r8d
	andl	$2147483640, %r8d               # imm = 0x7FFFFFF8
	movq	%rsi, %r11
	imulq	%rdi, %r11
	leaq	(%r10,%r11,4), %r9
	addq	$16, %r9
	shlq	$2, %rsi
	leaq	(%r10,%r11,4), %r10
	movdqa	.LCPI37_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB37_37
	.p2align	4, 0x90
.LBB37_42:                              #   in Loop: Header=BB37_37 Depth=1
	incq	%rdi
	addq	%rsi, %r9
	addq	%rsi, %r10
	cmpq	%rax, %rdi
	je	.LBB37_43
.LBB37_37:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB37_40 Depth 2
                                        #     Child Loop BB37_39 Depth 2
	testl	%ecx, %ecx
	jle	.LBB37_42
# %bb.38:                               #   in Loop: Header=BB37_37 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB37_39
	.p2align	4, 0x90
.LBB37_40:                              #   Parent Loop BB37_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r9,%r11,4)
	movdqu	%xmm0, (%r9,%r11,4)
	addq	$8, %r11
	cmpq	%r11, %r8
	jne	.LBB37_40
# %bb.41:                               #   in Loop: Header=BB37_37 Depth=1
	movq	%r8, %r11
	cmpq	%rcx, %r8
	je	.LBB37_42
	.p2align	4, 0x90
.LBB37_39:                              #   Parent Loop BB37_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%r10,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB37_39
	jmp	.LBB37_42
.LBB37_43:
	movl	%edx, cy(%rip)
	jmp	.LBB37_45
.LBB37_44:
	movl	$2, cinit(%rip)
	jmp	.LBB37_45
.LBB37_28:
	movl	$0, cx(%rip)
	jmp	.LBB37_29
.Lfunc_end37:
	.size	putchar, .Lfunc_end37-putchar
                                        # -- End function
	.globl	fflush                          # -- Begin function fflush
	.p2align	4, 0x90
	.type	fflush,@function
fflush:                                 # @fflush
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end38:
	.size	fflush, .Lfunc_end38-fflush
                                        # -- End function
	.globl	puts                            # -- Begin function puts
	.p2align	4, 0x90
	.type	puts,@function
puts:                                   # @puts
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movzbl	(%rdi), %eax
	testb	%al, %al
	je	.LBB39_3
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	.p2align	4, 0x90
.LBB39_2:                               # =>This Inner Loop Header: Depth=1
	movsbl	%al, %edi
	callq	putchar
	movzbl	(%rbx), %eax
	incq	%rbx
	testb	%al, %al
	jne	.LBB39_2
.LBB39_3:
	movl	$10, %edi
	callq	putchar
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end39:
	.size	puts, .Lfunc_end39-puts
                                        # -- End function
	.globl	vprintf                         # -- Begin function vprintf
	.p2align	4, 0x90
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
	movq	%rsi, %rbx
	movq	%rdi, %r14
	movl	$0, outn(%rip)
	movl	$1, %r13d
	movl	$291, %r15d                     # imm = 0x123
	movq	%rsi, -64(%rbp)                 # 8-byte Spill
	jmp	.LBB40_5
.LBB40_44:                              #   in Loop: Header=BB40_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
.LBB40_95:                              #   in Loop: Header=BB40_5 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
.LBB40_109:                             #   in Loop: Header=BB40_5 Depth=1
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB40_4:                               #   in Loop: Header=BB40_5 Depth=1
	pushq	%r10
	callq	unum
	addq	$32, %rsp
	incq	%r14
	.p2align	4, 0x90
.LBB40_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB40_11 Depth 2
                                        #     Child Loop BB40_21 Depth 2
                                        #     Child Loop BB40_30 Depth 2
                                        #     Child Loop BB40_35 Depth 2
                                        #     Child Loop BB40_73 Depth 2
                                        #     Child Loop BB40_78 Depth 2
                                        #     Child Loop BB40_81 Depth 2
                                        #     Child Loop BB40_85 Depth 2
                                        #     Child Loop BB40_92 Depth 2
                                        #     Child Loop BB40_101 Depth 2
	movzbl	(%r14), %eax
	cmpl	$37, %eax
	je	.LBB40_10
# %bb.6:                                #   in Loop: Header=BB40_5 Depth=1
	testl	%eax, %eax
	je	.LBB40_110
# %bb.7:                                #   in Loop: Header=BB40_5 Depth=1
	movsbl	%al, %edi
.LBB40_8:                               #   in Loop: Header=BB40_5 Depth=1
	callq	putchar
	incl	outn(%rip)
.LBB40_9:                               #   in Loop: Header=BB40_5 Depth=1
	incq	%r14
	jmp	.LBB40_5
	.p2align	4, 0x90
.LBB40_10:                              #   in Loop: Header=BB40_5 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%eax, %eax
	xorl	%r10d, %r10d
	.p2align	4, 0x90
.LBB40_11:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %ecx
	leal	-32(%rcx), %edx
	cmpl	$16, %edx
	ja	.LBB40_19
# %bb.12:                               #   in Loop: Header=BB40_11 Depth=2
	jmpq	*.LJTI40_0(,%rdx,8)
.LBB40_13:                              #   in Loop: Header=BB40_11 Depth=2
	incq	%r14
	jmp	.LBB40_11
.LBB40_14:                              #   in Loop: Header=BB40_11 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB40_11
.LBB40_15:                              #   in Loop: Header=BB40_11 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB40_11
.LBB40_16:                              #   in Loop: Header=BB40_11 Depth=2
	decq	%r14
	movl	$1, %r10d
	addq	$2, %r14
	jmp	.LBB40_11
	.p2align	4, 0x90
.LBB40_17:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB40_22
# %bb.18:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB40_23
	.p2align	4, 0x90
.LBB40_19:                              #   in Loop: Header=BB40_5 Depth=1
	leal	-48(%rcx), %edx
	decq	%r14
	xorl	%r12d, %r12d
	cmpb	$9, %dl
	ja	.LBB40_24
# %bb.20:                               #   in Loop: Header=BB40_5 Depth=1
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB40_21:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r12,%r12,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r12d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB40_21
	jmp	.LBB40_24
.LBB40_22:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_23:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rcx), %ecx
	movl	%ecx, %r12d
	negl	%r12d
	cmovsl	%ecx, %r12d
	testl	%ecx, %ecx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %ecx
.LBB40_24:                              #   in Loop: Header=BB40_5 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %cl
	jne	.LBB40_33
# %bb.25:                               #   in Loop: Header=BB40_5 Depth=1
	movzbl	1(%r14), %ecx
	cmpb	$42, %cl
	jne	.LBB40_28
# %bb.26:                               #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB40_31
# %bb.27:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB40_32
.LBB40_28:                              #   in Loop: Header=BB40_5 Depth=1
	incq	%r14
	leal	-48(%rcx), %edx
	xorl	%r8d, %r8d
	cmpb	$9, %dl
	ja	.LBB40_33
# %bb.29:                               #   in Loop: Header=BB40_5 Depth=1
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB40_30:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r8d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB40_30
	jmp	.LBB40_33
.LBB40_31:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_32:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rcx), %r8d
	addq	$2, %r14
.LBB40_33:                              #   in Loop: Header=BB40_5 Depth=1
	xorl	%ecx, %ecx
	jmp	.LBB40_35
	.p2align	4, 0x90
.LBB40_34:                              #   in Loop: Header=BB40_35 Depth=2
	incq	%r14
.LBB40_35:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %edx
	cmpq	$122, %rdx
	ja	.LBB40_56
# %bb.36:                               #   in Loop: Header=BB40_35 Depth=2
	jmpq	*.LJTI40_1(,%rdx,8)
.LBB40_37:                              #   in Loop: Header=BB40_35 Depth=2
	addb	$-106, %dl
	rorb	%dl
	cmpb	$8, %dl
	ja	.LBB40_34
# %bb.38:                               #   in Loop: Header=BB40_35 Depth=2
	movzbl	%dl, %edx
	btl	%edx, %r15d
	jae	.LBB40_34
# %bb.39:                               #   in Loop: Header=BB40_35 Depth=2
	incl	%ecx
	jmp	.LBB40_34
.LBB40_40:                              #   in Loop: Header=BB40_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB40_50
# %bb.41:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB40_51
.LBB40_42:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB40_66
# %bb.43:                               #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %eax
	jbe	.LBB40_44
# %bb.70:                               #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB40_95
.LBB40_45:                              #   in Loop: Header=BB40_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB40_52
# %bb.46:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB40_53
.LBB40_47:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %edx
	testl	%ecx, %ecx
	je	.LBB40_68
# %bb.48:                               #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB40_49
# %bb.1:                                #   in Loop: Header=BB40_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rdx, %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB40_2
.LBB40_50:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_51:                              #   in Loop: Header=BB40_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB40_5
.LBB40_52:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_53:                              #   in Loop: Header=BB40_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB40_5
.LBB40_54:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB40_71
# %bb.55:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB40_72
.LBB40_56:                              #   in Loop: Header=BB40_5 Depth=1
	movl	$37, %edi
	callq	putchar
	incl	outn(%rip)
	movsbl	(%r14), %edi
	jmp	.LBB40_8
.LBB40_57:                              #   in Loop: Header=BB40_5 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB40_5
.LBB40_58:                              #   in Loop: Header=BB40_5 Depth=1
	movl	$37, %edi
	jmp	.LBB40_8
.LBB40_59:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB40_98
# %bb.60:                               #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB40_103
# %bb.61:                               #   in Loop: Header=BB40_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
	jmp	.LBB40_108
.LBB40_62:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB40_87
# %bb.63:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB40_88
.LBB40_64:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB40_89
# %bb.65:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB40_90
.LBB40_66:                              #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB40_93
# %bb.67:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB40_94
.LBB40_68:                              #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB40_96
# %bb.69:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB40_97
.LBB40_49:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_2:                               #   in Loop: Header=BB40_5 Depth=1
	movq	(%rcx), %r11
	jmp	.LBB40_3
.LBB40_71:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB40_72:                              #   in Loop: Header=BB40_5 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.3, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4, 0x90
.LBB40_73:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %r15
	incq	%r13
	cmpb	$0, (%rcx,%r15)
	je	.LBB40_75
# %bb.74:                               #   in Loop: Header=BB40_73 Depth=2
	cmpq	%rax, %r15
	jb	.LBB40_73
.LBB40_75:                              #   in Loop: Header=BB40_5 Depth=1
	movq	%rcx, -72(%rbp)                 # 8-byte Spill
	incl	%r12d
	movq	%r12, %rax
	subq	%r13, %rax
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	testl	%r9d, %r9d
	jne	.LBB40_79
# %bb.76:                               #   in Loop: Header=BB40_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB40_79
# %bb.77:                               #   in Loop: Header=BB40_5 Depth=1
	movl	%r12d, %ebx
	subl	%r15d, %ebx
	.p2align	4, 0x90
.LBB40_78:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB40_78
.LBB40_79:                              #   in Loop: Header=BB40_5 Depth=1
	cmpl	$1, %r13d
	movq	-72(%rbp), %r13                 # 8-byte Reload
	je	.LBB40_82
# %bb.80:                               #   in Loop: Header=BB40_5 Depth=1
	xorl	%ebx, %ebx
	.p2align	4, 0x90
.LBB40_81:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%r13,%rbx), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%rbx
	cmpq	%rbx, %r15
	jne	.LBB40_81
.LBB40_82:                              #   in Loop: Header=BB40_5 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	movl	$1, %r13d
	je	.LBB40_105
# %bb.83:                               #   in Loop: Header=BB40_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB40_104
# %bb.84:                               #   in Loop: Header=BB40_5 Depth=1
	subl	%r15d, %r12d
	.p2align	4, 0x90
.LBB40_85:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r12d
	cmpl	$1, %r12d
	ja	.LBB40_85
# %bb.86:                               #   in Loop: Header=BB40_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB40_5
.LBB40_87:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB40_88:                              #   in Loop: Header=BB40_5 Depth=1
	movq	(%rax), %r15
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$120, %edi
	callq	putchar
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
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB40_5
.LBB40_89:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB40_90:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rax), %edi
	testl	%r9d, %r9d
	je	.LBB40_100
# %bb.91:                               #   in Loop: Header=BB40_5 Depth=1
	callq	putchar
	incl	outn(%rip)
	cmpl	$2, %r12d
	jl	.LBB40_9
	.p2align	4, 0x90
.LBB40_92:                              #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB40_92
	jmp	.LBB40_9
.LBB40_93:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB40_94:                              #   in Loop: Header=BB40_5 Depth=1
	movl	(%rcx), %edi
	jmp	.LBB40_95
.LBB40_96:                              #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB40_97:                              #   in Loop: Header=BB40_5 Depth=1
	movslq	(%rcx), %r11
.LBB40_3:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%r11, %rdi
	negq	%rdi
	cmovsq	%r11, %rdi
	shrq	$63, %r11
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	%rax
	pushq	%r11
	jmp	.LBB40_4
.LBB40_98:                              #   in Loop: Header=BB40_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB40_106
# %bb.99:                               #   in Loop: Header=BB40_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB40_107
.LBB40_100:                             #   in Loop: Header=BB40_5 Depth=1
	movl	%edi, %r13d
	cmpl	$2, %r12d
	jl	.LBB40_102
	.p2align	4, 0x90
.LBB40_101:                             #   Parent Loop BB40_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB40_101
.LBB40_102:                             #   in Loop: Header=BB40_5 Depth=1
	movl	%r13d, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB40_5
.LBB40_103:                             #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB40_108
.LBB40_104:                             #   in Loop: Header=BB40_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB40_5
.LBB40_105:                             #   in Loop: Header=BB40_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB40_5
.LBB40_106:                             #   in Loop: Header=BB40_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB40_107:                             #   in Loop: Header=BB40_5 Depth=1
	movl	(%rcx), %edi
.LBB40_108:                             #   in Loop: Header=BB40_5 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	jmp	.LBB40_109
.LBB40_110:
	movl	outn(%rip), %eax
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end40:
	.size	vprintf, .Lfunc_end40-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI40_0:
	.quad	.LBB40_13
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_13
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_17
	.quad	.LBB40_15
	.quad	.LBB40_19
	.quad	.LBB40_14
	.quad	.LBB40_19
	.quad	.LBB40_19
	.quad	.LBB40_16
.LJTI40_1:
	.quad	.LBB40_57
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_58
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_40
	.quad	.LBB40_45
	.quad	.LBB40_40
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_37
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_42
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_64
	.quad	.LBB40_47
	.quad	.LBB40_40
	.quad	.LBB40_45
	.quad	.LBB40_40
	.quad	.LBB40_37
	.quad	.LBB40_47
	.quad	.LBB40_37
	.quad	.LBB40_56
	.quad	.LBB40_37
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_62
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_54
	.quad	.LBB40_37
	.quad	.LBB40_59
	.quad	.LBB40_56
	.quad	.LBB40_56
	.quad	.LBB40_42
	.quad	.LBB40_56
	.quad	.LBB40_37
                                        # -- End function
	.text
	.p2align	4, 0x90                         # -- Begin function unum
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
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	movl	%r8d, %r15d
	movl	%ecx, %ebx
	movl	32(%rbp), %r9d
	testl	%edx, %edx
	movl	$.L.str.24, %eax
	movl	$.L.str.23, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	jne	.LBB41_3
# %bb.1:
	testl	%r15d, %r15d
	je	.LBB41_3
# %bb.2:
	movb	$48, -96(%rbp)
	movl	$1, %r12d
	jmp	.LBB41_10
.LBB41_3:
	testq	%rdi, %rdi
	je	.LBB41_4
# %bb.5:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB41_6
	.p2align	4, 0x90
.LBB41_8:                               #   in Loop: Header=BB41_6 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB41_9:                               #   in Loop: Header=BB41_6 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -96(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB41_10
.LBB41_6:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB41_8
# %bb.7:                                #   in Loop: Header=BB41_6 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB41_9
.LBB41_4:
	xorl	%r12d, %r12d
.LBB41_10:
	cmpl	%r15d, %r12d
	movl	%r15d, -48(%rbp)                # 4-byte Spill
	cmovgl	%r12d, %r15d
	xorl	%r13d, %r13d
	movl	%r9d, -52(%rbp)                 # 4-byte Spill
	movl	%r9d, %eax
	orl	24(%rbp), %eax
	setne	%r13b
	addl	%r15d, %r13d
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	jne	.LBB41_15
# %bb.11:
	cmpl	$0, 16(%rbp)
	setne	%al
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	sets	%cl
	testb	%al, %cl
	jne	.LBB41_15
# %bb.12:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	testl	%r14d, %r14d
	jle	.LBB41_15
# %bb.13:
	incl	%r14d
	.p2align	4, 0x90
.LBB41_14:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB41_14
.LBB41_15:
	movl	24(%rbp), %ecx
	orl	%ecx, -52(%rbp)                 # 4-byte Folded Spill
	je	.LBB41_17
# %bb.16:
	xorl	%eax, %eax
	testl	%ecx, %ecx
	setne	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB41_17:
	subl	%r13d, %ebx
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	jne	.LBB41_23
# %bb.18:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jns	.LBB41_23
# %bb.19:
	cmpl	$0, 16(%rbp)
	je	.LBB41_23
# %bb.20:
	testl	%ebx, %ebx
	jle	.LBB41_23
# %bb.21:
	leal	1(%rbx), %r14d
	.p2align	4, 0x90
.LBB41_22:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB41_22
.LBB41_23:
	subl	%r12d, %r15d
	jle	.LBB41_26
# %bb.24:
	incl	%r15d
	.p2align	4, 0x90
.LBB41_25:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r15d
	cmpl	$1, %r15d
	ja	.LBB41_25
.LBB41_26:
	testl	%r12d, %r12d
	je	.LBB41_29
# %bb.27:
	movslq	%r12d, %r14
	decq	%r14
	movq	%r14, %r15
	.p2align	4, 0x90
.LBB41_28:                              # =>This Inner Loop Header: Depth=1
	movsbl	-96(%rbp,%r14), %edi
	callq	putchar
	incl	outn(%rip)
	decq	%r15
	testl	%r14d, %r14d
	movq	%r15, %r14
	jne	.LBB41_28
.LBB41_29:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB41_33
# %bb.30:
	testl	%ebx, %ebx
	jle	.LBB41_33
# %bb.31:
	incl	%ebx
	.p2align	4, 0x90
.LBB41_32:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB41_32
.LBB41_33:
	addq	$56, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end41:
	.size	unum, .Lfunc_end41-unum
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI42_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI42_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI42_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI42_1:
	.quad	0x4024000000000000              # double 10
.LCPI42_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI42_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI42_4:
	.quad	0x43e0000000000000              # double 9.2233720368547758E+18
.LCPI42_7:
	.quad	0x0000000000000000              # double 0
	.text
	.p2align	4, 0x90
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
	jp	.LBB42_1
# %bb.5:
	movl	%ecx, %r15d
	movl	%edx, %r14d
	movapd	.LCPI42_0(%rip), %xmm6          # xmm6 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm6
	maxsd	%xmm0, %xmm6
	testl	%edi, %edi
	movl	$6, %esi
	cmovnsl	%edi, %esi
	testl	%r8d, %r8d
	je	.LBB42_6
# %bb.19:
	cmpl	$1, %esi
	adcl	$0, %esi
	xorpd	%xmm1, %xmm1
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm6
	jne	.LBB42_21
	jnp	.LBB42_20
.LBB42_21:
	ucomisd	.LCPI42_1(%rip), %xmm6
	movapd	%xmm6, %xmm1
	jb	.LBB42_24
# %bb.22:
	xorl	%eax, %eax
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm6, %xmm1
	.p2align	4, 0x90
.LBB42_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%eax
	ucomisd	%xmm2, %xmm1
	jae	.LBB42_23
.LBB42_24:
	movsd	.LCPI42_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB42_27
# %bb.25:
	movsd	.LCPI42_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_26:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%eax
	ucomisd	%xmm1, %xmm2
	ja	.LBB42_26
.LBB42_27:
	cmpl	$-4, %eax
	jge	.LBB42_28
	jmp	.LBB42_29
.LBB42_6:
	testl	%esi, %esi
	je	.LBB42_7
# %bb.8:
	movl	%esi, %eax
	andl	$7, %eax
	cmpl	$8, %esi
	jae	.LBB42_103
# %bb.9:
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB42_10
.LBB42_20:
	movapd	%xmm6, %xmm1
	cmpl	$-4, %eax
	jl	.LBB42_29
.LBB42_28:
	cmpl	%esi, %eax
	jge	.LBB42_29
# %bb.65:
	movl	%eax, %edi
	notl	%edi
	addl	%esi, %edi
	testl	%edi, %edi
	jle	.LBB42_66
# %bb.67:
	subl	%eax, %esi
	addl	$-2, %esi
	movl	%edi, %eax
	andl	$7, %eax
	cmpl	$7, %esi
	jae	.LBB42_78
# %bb.68:
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB42_69
.LBB42_29:
	leal	-1(%rsi), %ecx
	cmpl	$2, %esi
	jl	.LBB42_30
# %bb.31:
	leal	-2(%rsi), %edi
	movl	%ecx, %edx
	andl	$7, %edx
	cmpl	$7, %edi
	jae	.LBB42_47
# %bb.32:
	movsd	.LCPI42_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB42_33
.LBB42_30:
	movsd	.LCPI42_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB42_36
.LBB42_7:
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB42_13
.LBB42_103:
	movl	%esi, %ecx
	andl	$-8, %ecx
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_104:                             # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB42_104
.LBB42_10:
	testl	%eax, %eax
	je	.LBB42_13
# %bb.11:
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_12:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB42_12
.LBB42_13:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI42_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI42_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI42_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB42_14:                              # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%r8
	movq	%r12, %rdi
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r9d
	subl	%eax, %r9d
	orb	$48, %r9b
	incq	%r12
	movb	%r9b, -80(%rbp,%rdi)
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB42_14
# %bb.15:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB42_105
# %bb.16:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB42_17
.LBB42_105:
	movslq	%r12d, %r8
	movl	%r12d, %ecx
	andl	$-32, %ecx
	leaq	2(%rcx), %rax
	subq	%rcx, %rdx
	addq	%rbp, %r8
	addq	$-96, %r8
	xorl	%r9d, %r9d
	xorpd	%xmm2, %xmm2
	.p2align	4, 0x90
.LBB42_106:                             # =>This Inner Loop Header: Depth=1
	movdqu	-16(%r8), %xmm3
	movdqu	(%r8), %xmm4
	movdqa	%xmm4, %xmm5
	punpcklbw	%xmm2, %xmm5            # xmm5 = xmm5[0],xmm2[0],xmm5[1],xmm2[1],xmm5[2],xmm2[2],xmm5[3],xmm2[3],xmm5[4],xmm2[4],xmm5[5],xmm2[5],xmm5[6],xmm2[6],xmm5[7],xmm2[7]
	pshufd	$78, %xmm5, %xmm5               # xmm5 = xmm5[2,3,0,1]
	pshuflw	$27, %xmm5, %xmm5               # xmm5 = xmm5[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm5, %xmm5               # xmm5 = xmm5[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm2, %xmm4            # xmm4 = xmm4[8],xmm2[8],xmm4[9],xmm2[9],xmm4[10],xmm2[10],xmm4[11],xmm2[11],xmm4[12],xmm2[12],xmm4[13],xmm2[13],xmm4[14],xmm2[14],xmm4[15],xmm2[15]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	packuswb	%xmm5, %xmm4
	movdqa	%xmm3, %xmm5
	punpcklbw	%xmm2, %xmm5            # xmm5 = xmm5[0],xmm2[0],xmm5[1],xmm2[1],xmm5[2],xmm2[2],xmm5[3],xmm2[3],xmm5[4],xmm2[4],xmm5[5],xmm2[5],xmm5[6],xmm2[6],xmm5[7],xmm2[7]
	pshufd	$78, %xmm5, %xmm5               # xmm5 = xmm5[2,3,0,1]
	pshuflw	$27, %xmm5, %xmm5               # xmm5 = xmm5[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm5, %xmm5               # xmm5 = xmm5[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm2, %xmm3            # xmm3 = xmm3[8],xmm2[8],xmm3[9],xmm2[9],xmm3[10],xmm2[10],xmm3[11],xmm2[11],xmm3[12],xmm2[12],xmm3[13],xmm2[13],xmm3[14],xmm2[14],xmm3[15],xmm2[15]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	packuswb	%xmm5, %xmm3
	movdqa	%xmm4, -144(%rbp,%r9)
	movdqa	%xmm3, -128(%rbp,%r9)
	addq	$32, %r9
	addq	$-32, %r8
	cmpq	%r9, %rcx
	jne	.LBB42_106
# %bb.107:
	cmpq	%rcx, %r12
	jne	.LBB42_17
# %bb.108:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB42_109
.LBB42_17:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4, 0x90
.LBB42_18:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB42_18
.LBB42_109:
	testl	%esi, %esi
	je	.LBB42_115
# %bb.110:
	movb	$46, -144(%rbp,%r12)
	cmpl	$57, %ecx
	ja	.LBB42_111
# %bb.112:
	subsd	%xmm1, %xmm6
	movl	$1, %ecx
	movsd	.LCPI42_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_113:                             # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%esi, %ecx
	jge	.LBB42_115
# %bb.114:                              #   in Loop: Header=BB42_113 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB42_113
	jmp	.LBB42_115
.LBB42_111:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB42_115
.LBB42_66:
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB42_72
.LBB42_78:
	movl	%edi, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI42_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_79:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB42_79
.LBB42_69:
	testl	%eax, %eax
	je	.LBB42_72
# %bb.70:
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_71:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB42_71
.LBB42_72:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI42_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI42_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI42_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%esi, %esi
	movabsq	$-3689348814741910323, %r9      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB42_73:                              # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%r9
	movq	%rsi, %r8
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r10d
	subl	%eax, %r10d
	orb	$48, %r10b
	incq	%rsi
	movb	%r10b, -192(%rbp,%r8)
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB42_73
# %bb.74:
	movslq	%esi, %rcx
	cmpl	$32, %ecx
	jae	.LBB42_80
# %bb.75:
	movl	$2, %r12d
	xorl	%eax, %eax
	jmp	.LBB42_76
.LBB42_80:
	movslq	%esi, %rdx
	movl	%esi, %eax
	andl	$-32, %eax
	leaq	2(%rax), %r12
	subq	%rax, %rcx
	addq	%rbp, %rdx
	addq	$-208, %rdx
	xorl	%r9d, %r9d
	xorpd	%xmm2, %xmm2
	.p2align	4, 0x90
.LBB42_81:                              # =>This Inner Loop Header: Depth=1
	movdqu	-16(%rdx), %xmm3
	movdqu	(%rdx), %xmm4
	movdqa	%xmm4, %xmm5
	punpcklbw	%xmm2, %xmm5            # xmm5 = xmm5[0],xmm2[0],xmm5[1],xmm2[1],xmm5[2],xmm2[2],xmm5[3],xmm2[3],xmm5[4],xmm2[4],xmm5[5],xmm2[5],xmm5[6],xmm2[6],xmm5[7],xmm2[7]
	pshufd	$78, %xmm5, %xmm5               # xmm5 = xmm5[2,3,0,1]
	pshuflw	$27, %xmm5, %xmm5               # xmm5 = xmm5[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm5, %xmm5               # xmm5 = xmm5[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm2, %xmm4            # xmm4 = xmm4[8],xmm2[8],xmm4[9],xmm2[9],xmm4[10],xmm2[10],xmm4[11],xmm2[11],xmm4[12],xmm2[12],xmm4[13],xmm2[13],xmm4[14],xmm2[14],xmm4[15],xmm2[15]
	pshufd	$78, %xmm4, %xmm4               # xmm4 = xmm4[2,3,0,1]
	pshuflw	$27, %xmm4, %xmm4               # xmm4 = xmm4[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm4, %xmm4               # xmm4 = xmm4[0,1,2,3,7,6,5,4]
	packuswb	%xmm5, %xmm4
	movdqa	%xmm3, %xmm5
	punpcklbw	%xmm2, %xmm5            # xmm5 = xmm5[0],xmm2[0],xmm5[1],xmm2[1],xmm5[2],xmm2[2],xmm5[3],xmm2[3],xmm5[4],xmm2[4],xmm5[5],xmm2[5],xmm5[6],xmm2[6],xmm5[7],xmm2[7]
	pshufd	$78, %xmm5, %xmm5               # xmm5 = xmm5[2,3,0,1]
	pshuflw	$27, %xmm5, %xmm5               # xmm5 = xmm5[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm5, %xmm5               # xmm5 = xmm5[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm2, %xmm3            # xmm3 = xmm3[8],xmm2[8],xmm3[9],xmm2[9],xmm3[10],xmm2[10],xmm3[11],xmm2[11],xmm3[12],xmm2[12],xmm3[13],xmm2[13],xmm3[14],xmm2[14],xmm3[15],xmm2[15]
	pshufd	$78, %xmm3, %xmm3               # xmm3 = xmm3[2,3,0,1]
	pshuflw	$27, %xmm3, %xmm3               # xmm3 = xmm3[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm3, %xmm3               # xmm3 = xmm3[0,1,2,3,7,6,5,4]
	packuswb	%xmm5, %xmm3
	movdqa	%xmm4, -144(%rbp,%r9)
	movdqa	%xmm3, -128(%rbp,%r9)
	addq	$32, %r9
	addq	$-32, %rdx
	cmpq	%r9, %rax
	jne	.LBB42_81
# %bb.82:
	cmpq	%rax, %rsi
	jne	.LBB42_76
# %bb.83:
	movq	%rax, %r12
	orq	$1, %r12
	decq	%rax
	jmp	.LBB42_84
.LBB42_76:
	leaq	-192(%rbp), %rdx
	addq	%rdx, %rcx
	decq	%rcx
	subq	%rax, %r12
	decq	%rax
	addq	%r8, %r12
	.p2align	4, 0x90
.LBB42_77:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx), %edx
	movb	%dl, -143(%rbp,%rax)
	decq	%rcx
	incq	%rax
	cmpq	%rax, %r8
	jne	.LBB42_77
.LBB42_84:
	testl	%edi, %edi
	jle	.LBB42_85
# %bb.86:
	subsd	%xmm1, %xmm6
	xorl	%ecx, %ecx
	movsd	.LCPI42_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_87:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %r8d
	addb	$48, %r8b
	leaq	1(%rcx), %rdx
	movb	%r8b, -80(%rbp,%rcx)
	cmpl	%edx, %edi
	jbe	.LBB42_89
# %bb.88:                               #   in Loop: Header=BB42_87 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	cmpq	$29, %rcx
	movq	%rdx, %rcx
	jb	.LBB42_87
	jmp	.LBB42_89
.LBB42_85:
	xorl	%edx, %edx
.LBB42_89:
	incq	%rdx
	.p2align	4, 0x90
.LBB42_90:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rcx
	testq	%rcx, %rcx
	jle	.LBB42_102
# %bb.91:                               #   in Loop: Header=BB42_90 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rcx, %rdx
	je	.LBB42_90
# %bb.92:
	movb	$46, -144(%rbp,%rsi)
	testl	%ecx, %ecx
	jle	.LBB42_93
# %bb.94:
	movl	%ecx, %eax
	cmpq	$32, %rax
	jae	.LBB42_96
# %bb.95:
	xorl	%eax, %eax
	jmp	.LBB42_99
.LBB42_102:
	movl	%esi, %r12d
	jmp	.LBB42_115
.LBB42_47:
	movl	%ecx, %edi
	andl	$-8, %edi
	movsd	.LCPI42_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edi
	jne	.LBB42_48
.LBB42_33:
	testl	%edx, %edx
	je	.LBB42_36
# %bb.34:
	movsd	.LCPI42_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB42_35:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%edx
	jne	.LBB42_35
.LBB42_36:
	addsd	%xmm3, %xmm1
	movsd	.LCPI42_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %eax
	ucomisd	%xmm3, %xmm1
	jb	.LBB42_38
# %bb.37:
	divsd	%xmm3, %xmm1
.LBB42_38:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %edi
	movb	%dil, -144(%rbp)
	cmpl	$2, %esi
	jl	.LBB42_39
# %bb.43:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB42_49
# %bb.44:
	xorl	%ecx, %ecx
	jmp	.LBB42_45
.LBB42_39:
	xorl	%edx, %edx
	jmp	.LBB42_40
.LBB42_49:
	movl	%edx, %esi
	andl	$2147483646, %esi               # imm = 0x7FFFFFFE
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB42_50:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	cvttsd2si	%xmm1, %edi
	addb	$48, %dil
	cvttpd2dq	%xmm1, %xmm2
	movb	%dil, -80(%rbp,%rcx)
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm1
	mulsd	%xmm3, %xmm1
	cvttsd2si	%xmm1, %edi
	addb	$48, %dil
	movb	%dil, -79(%rbp,%rcx)
	addq	$2, %rcx
	cvttpd2dq	%xmm1, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm1
	cmpq	%rcx, %rsi
	jne	.LBB42_50
.LBB42_45:
	testb	$1, %dl
	je	.LBB42_40
# %bb.46:
	mulsd	.LCPI42_1(%rip), %xmm1
	cvttsd2si	%xmm1, %esi
	addb	$48, %sil
	movb	%sil, -80(%rbp,%rcx)
.LBB42_40:
	incq	%rdx
	.p2align	4, 0x90
.LBB42_41:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rsi
	testq	%rsi, %rsi
	jle	.LBB42_42
# %bb.51:                               #   in Loop: Header=BB42_41 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rsi, %rdx
	je	.LBB42_41
# %bb.52:
	movb	$46, -143(%rbp)
	testl	%esi, %esi
	jle	.LBB42_53
# %bb.54:
	movl	%esi, %edx
	cmpq	$32, %rdx
	jae	.LBB42_56
# %bb.55:
	movl	$2, %ecx
	xorl	%edx, %edx
	jmp	.LBB42_59
.LBB42_42:
	movl	$1, %ecx
	jmp	.LBB42_62
.LBB42_53:
	movl	$2, %ecx
	jmp	.LBB42_62
.LBB42_93:
	addl	$2, %eax
	movl	%eax, %r12d
	jmp	.LBB42_115
.LBB42_56:
	movl	%esi, %r8d
	movl	%esi, %edi
	andl	$31, %edi
	subq	%rdi, %rdx
	leaq	2(%rdx), %rcx
	subq	%rdi, %r8
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB42_57:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r9), %xmm2
	movapd	-64(%rbp,%r9), %xmm1
	movupd	%xmm2, -142(%rbp,%r9)
	movupd	%xmm1, -126(%rbp,%r9)
	addq	$32, %r9
	cmpq	%r9, %r8
	jne	.LBB42_57
# %bb.58:
	testq	%rdi, %rdi
	je	.LBB42_62
.LBB42_59:
	leaq	(%rdx,%rbp), %rdi
	addq	$-80, %rdi
	movl	%esi, %esi
	subq	%rdx, %rsi
	leaq	(%rcx,%rbp), %r8
	addq	$-144, %r8
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB42_60:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rdx), %r9d
	movb	%r9b, (%r8,%rdx)
	incq	%rdx
	cmpq	%rdx, %rsi
	jne	.LBB42_60
# %bb.61:
	addq	%rdx, %rcx
.LBB42_62:
	movl	%ecx, %esi
	movb	$101, -144(%rbp,%rsi)
	movl	%eax, %edx
	shrl	$31, %edx
	addb	%dl, %dl
	addb	$43, %dl
	movb	%dl, -143(%rbp,%rsi)
	addq	$2, %rsi
	movl	%eax, %edx
	negl	%edx
	cmovsl	%eax, %edx
	movl	%edx, %eax
	cmpl	$100, %edx
	jb	.LBB42_64
# %bb.63:
	imulq	$1374389535, %rax, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %ecx
	movb	%dil, -144(%rbp,%rsi)
	movl	%ecx, %esi
.LBB42_64:
	movl	$3435973837, %ecx               # imm = 0xCCCCCCCD
	imulq	%rax, %rcx
	shrq	$35, %rcx
	imulq	$429496730, %rcx, %rax          # imm = 0x1999999A
	shrq	$32, %rax
	addl	%eax, %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %edi
	subl	%eax, %edi
	orb	$48, %dil
	movslq	%esi, %rax
	movb	%dil, -144(%rbp,%rax)
	addl	%ecx, %ecx
	leal	(%rcx,%rcx,4), %ecx
	subl	%ecx, %edx
	orb	$48, %dl
	leal	2(%rax), %r12d
	movb	%dl, -143(%rbp,%rax)
.LBB42_115:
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
	jne	.LBB42_119
# %bb.116:
	testl	%ebx, %ebx
	jle	.LBB42_119
# %bb.117:
	leal	1(%rbx), %r13d
	.p2align	4, 0x90
.LBB42_118:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r13d
	cmpl	$1, %r13d
	ja	.LBB42_118
.LBB42_119:
	movapd	-160(%rbp), %xmm1               # 16-byte Reload
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm1, %xmm0
	ja	.LBB42_121
# %bb.120:
	testl	%r15d, %r15d
	je	.LBB42_122
.LBB42_121:
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm0
	seta	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB42_122:
	testl	%r12d, %r12d
	jle	.LBB42_125
# %bb.123:
	movl	%r12d, %r15d
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB42_124:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r12), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %r15
	jne	.LBB42_124
.LBB42_125:
	testl	%r14d, %r14d
	je	.LBB42_129
# %bb.126:
	testl	%ebx, %ebx
	jle	.LBB42_129
# %bb.127:
	incl	%ebx
	.p2align	4, 0x90
.LBB42_128:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB42_128
.LBB42_129:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB42_96:
	movl	%ecx, %esi
	movl	%ecx, %edx
	andl	$31, %edx
	subq	%rdx, %rax
	subq	%rdx, %rsi
	leaq	-144(%rbp), %rdi
	addq	%r12, %rdi
	addq	$16, %rdi
	addq	%rax, %r12
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB42_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rsi
	jne	.LBB42_97
# %bb.98:
	testq	%rdx, %rdx
	je	.LBB42_115
.LBB42_99:
	leaq	(%rax,%rbp), %rdx
	addq	$-80, %rdx
	movl	%ecx, %ecx
	subq	%rax, %rcx
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB42_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rax), %edi
	movb	%dil, (%rsi,%rax)
	incq	%rax
	cmpq	%rax, %rcx
	jne	.LBB42_100
# %bb.101:
	addq	%rax, %r12
	jmp	.LBB42_115
.LBB42_1:
	cmpl	$4, %ebx
	jl	.LBB42_4
# %bb.2:
	addl	$-2, %ebx
.LBB42_3:                               # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB42_3
.LBB42_4:
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$97, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	jmp	.LBB42_129
.Lfunc_end42:
	.size	fnum, .Lfunc_end42-fnum
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tan
.LCPI43_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	tan
	.p2align	4, 0x90
	.type	tan,@function
tan:                                    # @tan
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	movsd	%xmm0, -8(%rbp)                 # 8-byte Spill
	callq	sin
	movsd	%xmm0, -16(%rbp)                # 8-byte Spill
	movsd	-8(%rbp), %xmm0                 # 8-byte Reload
                                        # xmm0 = mem[0],zero
	addsd	.LCPI43_0(%rip), %xmm0
	callq	sin
	movsd	-16(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end43:
	.size	tan, .Lfunc_end43-tan
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fabs
.LCPI44_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.globl	fabs
	.p2align	4, 0x90
	.type	fabs,@function
fabs:                                   # @fabs
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI44_0(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm1
	maxsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end44:
	.size	fabs, .Lfunc_end44-fabs
                                        # -- End function
	.globl	sqrt                            # -- Begin function sqrt
	.p2align	4, 0x90
	.type	sqrt,@function
sqrt:                                   # @sqrt
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	#APP
	sqrtsd	%xmm0, %xmm0
	#NO_APP
	popq	%rbp
	retq
.Lfunc_end45:
	.size	sqrt, .Lfunc_end45-sqrt
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function floor
.LCPI46_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI46_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI46_2:
	.quad	0xbff0000000000000              # double -1
	.text
	.globl	floor
	.p2align	4, 0x90
	.type	floor,@function
floor:                                  # @floor
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI46_0(%rip), %xmm0
	jae	.LBB46_3
# %bb.1:
	movsd	.LCPI46_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB46_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI46_2(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB46_3:
	popq	%rbp
	retq
.Lfunc_end46:
	.size	floor, .Lfunc_end46-floor
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function ceil
.LCPI47_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI47_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI47_2:
	.quad	0xbff0000000000000              # double -1
.LCPI47_3:
	.quad	0x3ff0000000000000              # double 1
	.text
	.globl	ceil
	.p2align	4, 0x90
	.type	ceil,@function
ceil:                                   # @ceil
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI47_0(%rip), %xmm0
	movapd	%xmm0, %xmm2
	jae	.LBB47_3
# %bb.1:
	movsd	.LCPI47_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	movapd	%xmm0, %xmm2
	jae	.LBB47_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI47_2(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm1, %xmm2
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm3, %xmm2
.LBB47_3:
	movsd	.LCPI47_3(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm2, %xmm1
	cmpltsd	%xmm0, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm2, %xmm1
	orpd	%xmm3, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end47:
	.size	ceil, .Lfunc_end47-ceil
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function sin
.LCPI48_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI48_1:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI48_2:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI48_3:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI48_4:
	.quad	0xbff0000000000000              # double -1
.LCPI48_5:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI48_6:
	.quad	0xc063800000000000              # double -156
.LCPI48_7:
	.quad	0x3ff0000000000000              # double 1
.LCPI48_8:
	.quad	0xc05b800000000000              # double -110
.LCPI48_9:
	.quad	0xc052000000000000              # double -72
.LCPI48_10:
	.quad	0xc045000000000000              # double -42
.LCPI48_11:
	.quad	0xc034000000000000              # double -20
.LCPI48_12:
	.quad	0xc018000000000000              # double -6
.LCPI48_14:
	.quad	0xc060800000000000              # double -132
.LCPI48_15:
	.quad	0xc056800000000000              # double -90
.LCPI48_16:
	.quad	0xc04c000000000000              # double -56
.LCPI48_17:
	.quad	0xc03e000000000000              # double -30
.LCPI48_18:
	.quad	0xc028000000000000              # double -12
.LCPI48_19:
	.quad	0xbfe0000000000000              # double -0.5
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI48_13:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.globl	sin
	.p2align	4, 0x90
	.type	sin,@function
sin:                                    # @sin
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	%xmm0, %xmm1
	divsd	.LCPI48_0(%rip), %xmm0
	addsd	.LCPI48_1(%rip), %xmm0
	ucomisd	.LCPI48_2(%rip), %xmm0
	jae	.LBB48_3
# %bb.1:
	movsd	.LCPI48_3(%rip), %xmm2          # xmm2 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm2
	jae	.LBB48_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%rax, %xmm2
	movsd	.LCPI48_4(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	cmpltsd	%xmm2, %xmm0
	andpd	%xmm0, %xmm3
	andnpd	%xmm2, %xmm0
	orpd	%xmm3, %xmm0
.LBB48_3:
	cvttsd2si	%xmm0, %rax
	mulsd	.LCPI48_5(%rip), %xmm0
	addsd	%xmm0, %xmm1
	andl	$3, %eax
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	cmpl	$2, %eax
	je	.LBB48_8
# %bb.4:
	cmpl	$1, %eax
	je	.LBB48_7
# %bb.5:
	testl	%eax, %eax
	jne	.LBB48_9
# %bb.6:
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_6(%rip), %xmm3
	movsd	.LCPI48_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI48_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_9(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI48_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_11(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI48_12(%rip), %xmm0
	addsd	%xmm2, %xmm3
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB48_10
.LBB48_7:
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_14(%rip), %xmm2
	movsd	.LCPI48_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_16(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_18(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	mulsd	.LCPI48_19(%rip), %xmm0
	addsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB48_8:
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_6(%rip), %xmm3
	movsd	.LCPI48_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI48_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_9(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI48_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_11(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	divsd	.LCPI48_12(%rip), %xmm0
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	xorpd	.LCPI48_13(%rip), %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB48_10
.LBB48_9:
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_14(%rip), %xmm2
	movsd	.LCPI48_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_16(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI48_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI48_18(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	mulsd	.LCPI48_19(%rip), %xmm0
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	xorpd	.LCPI48_13(%rip), %xmm0
	movapd	%xmm0, %xmm1
.LBB48_10:
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end48:
	.size	sin, .Lfunc_end48-sin
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function cos
.LCPI49_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	cos
	.p2align	4, 0x90
	.type	cos,@function
cos:                                    # @cos
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	addsd	.LCPI49_0(%rip), %xmm0
	popq	%rbp
	jmp	sin                             # TAILCALL
.Lfunc_end49:
	.size	cos, .Lfunc_end49-cos
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function exp
.LCPI50_0:
	.quad	0x7ff0000000000000              # double +Inf
.LCPI50_1:
	.quad	0x4086280000000000              # double 709
.LCPI50_2:
	.quad	0xc087480000000000              # double -745
.LCPI50_3:
	.quad	0x3fe62e42fefa39ef              # double 0.69314718055994529
.LCPI50_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI50_5:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI50_6:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI50_7:
	.quad	0xbff0000000000000              # double -1
.LCPI50_8:
	.quad	0xbfe62e42fefa39ef              # double -0.69314718055994529
.LCPI50_9:
	.quad	0x3ff0000000000000              # double 1
.LCPI50_10:
	.quad	0x4008000000000000              # double 3
.LCPI50_11:
	.quad	0x3fd0000000000000              # double 0.25
.LCPI50_12:
	.quad	0x4014000000000000              # double 5
.LCPI50_13:
	.quad	0x4018000000000000              # double 6
.LCPI50_14:
	.quad	0x401c000000000000              # double 7
.LCPI50_15:
	.quad	0x3fc0000000000000              # double 0.125
.LCPI50_16:
	.quad	0x4022000000000000              # double 9
.LCPI50_17:
	.quad	0x4024000000000000              # double 10
.LCPI50_18:
	.quad	0x4026000000000000              # double 11
.LCPI50_19:
	.quad	0x4028000000000000              # double 12
.LCPI50_20:
	.quad	0x402a000000000000              # double 13
.LCPI50_21:
	.quad	0x402c000000000000              # double 14
.LCPI50_22:
	.quad	0x402e000000000000              # double 15
.LCPI50_23:
	.quad	0x3fb0000000000000              # double 0.0625
.LCPI50_24:
	.quad	0x4031000000000000              # double 17
.LCPI50_25:
	.quad	0x4032000000000000              # double 18
.LCPI50_26:
	.quad	0x4033000000000000              # double 19
.LCPI50_27:
	.quad	0xc085e00000000000              # double -700
	.text
	.globl	exp
	.p2align	4, 0x90
	.type	exp,@function
exp:                                    # @exp
# %bb.0:
	ucomisd	.LCPI50_1(%rip), %xmm0
	jbe	.LBB50_2
# %bb.1:
	movsd	.LCPI50_0(%rip), %xmm0          # xmm0 = [+Inf,0.0E+0]
	retq
.LBB50_2:
	movapd	%xmm0, %xmm4
	xorpd	%xmm0, %xmm0
	movsd	.LCPI50_2(%rip), %xmm1          # xmm1 = [-7.45E+2,0.0E+0]
	ucomisd	%xmm4, %xmm1
	ja	.LBB50_10
# %bb.3:
	movapd	%xmm4, %xmm0
	divsd	.LCPI50_3(%rip), %xmm0
	addsd	.LCPI50_4(%rip), %xmm0
	ucomisd	.LCPI50_5(%rip), %xmm0
	jae	.LBB50_6
# %bb.4:
	movsd	.LCPI50_6(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB50_6
# %bb.5:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI50_7(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB50_6:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movsd	.LCPI50_8(%rip), %xmm1          # xmm1 = [-6.9314718055994529E-1,0.0E+0]
	mulsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm4
	movsd	.LCPI50_9(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm4, %xmm1
	movsd	.LCPI50_4(%rip), %xmm2          # xmm2 = [5.0E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI50_11(%rip), %xmm2         # xmm2 = [2.5E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_12(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_13(%rip), %xmm2
	addsd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_14(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI50_15(%rip), %xmm2         # xmm2 = [1.25E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_16(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_17(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_18(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_19(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_20(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_21(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_22(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI50_23(%rip), %xmm2         # xmm2 = [6.25E-2,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_24(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_25(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	divsd	.LCPI50_26(%rip), %xmm4
	mulsd	%xmm2, %xmm4
	addsd	%xmm1, %xmm4
	cvttsd2si	%xmm0, %rbx
	cmpq	$-1023, %rbx                    # imm = 0xFC01
	jg	.LBB50_7
# %bb.8:
	movsd	.LCPI50_27(%rip), %xmm0         # xmm0 = [-7.0E+2,0.0E+0]
	movsd	%xmm4, -16(%rbp)                # 8-byte Spill
	callq	exp
	movsd	-16(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	mulsd	%xmm0, %xmm4
	addq	$2032, %rbx                     # imm = 0x7F0
	jmp	.LBB50_9
.LBB50_7:
	addq	$1023, %rbx                     # imm = 0x3FF
.LBB50_9:
	shlq	$52, %rbx
	movq	%rbx, %xmm0
	mulsd	%xmm4, %xmm0
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB50_10:
	retq
.Lfunc_end50:
	.size	exp, .Lfunc_end50-exp
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function log
.LCPI51_0:
	.quad	0x7ff8000000000000              # double NaN
	.quad	0xfff0000000000000              # double -Inf
.LCPI51_12:
	.quad	0x4031000000000000              # double 17
	.quad	0x4033000000000000              # double 19
.LCPI51_13:
	.quad	0x4035000000000000              # double 21
	.quad	0x4037000000000000              # double 23
.LCPI51_14:
	.quad	0x4039000000000000              # double 25
	.quad	0x403b000000000000              # double 27
.LCPI51_15:
	.quad	0x403d000000000000              # double 29
	.quad	0x403f000000000000              # double 31
.LCPI51_16:
	.quad	0x4040800000000000              # double 33
	.quad	0x4041800000000000              # double 35
.LCPI51_17:
	.quad	0x4042800000000000              # double 37
	.quad	0x4043800000000000              # double 39
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI51_1:
	.quad	0x3ff6a09e65dc27df              # double 1.4142135600000001
.LCPI51_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI51_3:
	.quad	0xbff0000000000000              # double -1
.LCPI51_4:
	.quad	0x3ff0000000000000              # double 1
.LCPI51_5:
	.quad	0x4008000000000000              # double 3
.LCPI51_6:
	.quad	0x4014000000000000              # double 5
.LCPI51_7:
	.quad	0x401c000000000000              # double 7
.LCPI51_8:
	.quad	0x4022000000000000              # double 9
.LCPI51_9:
	.quad	0x4026000000000000              # double 11
.LCPI51_10:
	.quad	0x402a000000000000              # double 13
.LCPI51_11:
	.quad	0x402e000000000000              # double 15
.LCPI51_18:
	.quad	0x3fe62e42fefa39ef              # double 0.69314718055994529
	.text
	.globl	log
	.p2align	4, 0x90
	.type	log,@function
log:                                    # @log
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorpd	%xmm1, %xmm1
	ucomisd	%xmm0, %xmm1
	jae	.LBB51_4
# %bb.1:
	movq	%xmm0, %rax
	movabsq	$4503599627370495, %rcx         # imm = 0xFFFFFFFFFFFFF
	andq	%rax, %rcx
	shrq	$52, %rax
	movabsq	$4607182418800017408, %rdx      # imm = 0x3FF0000000000000
	orq	%rcx, %rdx
	movq	%rdx, %xmm0
	xorl	%ecx, %ecx
	ucomisd	.LCPI51_1(%rip), %xmm0
	seta	%dl
	jbe	.LBB51_3
# %bb.2:
	mulsd	.LCPI51_2(%rip), %xmm0
.LBB51_3:
	movsd	.LCPI51_3(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm0, %xmm2
	addsd	.LCPI51_4(%rip), %xmm0
	divsd	%xmm0, %xmm2
	movapd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm1
	xorpd	%xmm0, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI51_5(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm3, %xmm0
	divsd	.LCPI51_6(%rip), %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm0, %xmm4
	divsd	.LCPI51_7(%rip), %xmm0
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	divsd	.LCPI51_8(%rip), %xmm4
	addsd	%xmm0, %xmm4
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI51_9(%rip), %xmm2
	addsd	%xmm4, %xmm2
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	divsd	.LCPI51_10(%rip), %xmm3
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	divsd	.LCPI51_11(%rip), %xmm4
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	divpd	.LCPI51_12(%rip), %xmm0
	addsd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	addsd	%xmm4, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	unpcklpd	%xmm3, %xmm2                    # xmm2 = xmm2[0],xmm3[0]
	divpd	.LCPI51_13(%rip), %xmm2
	addsd	%xmm2, %xmm0
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	mulsd	%xmm1, %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	unpcklpd	%xmm4, %xmm3                    # xmm3 = xmm3[0],xmm4[0]
	divpd	.LCPI51_14(%rip), %xmm3
	addsd	%xmm0, %xmm2
	addsd	%xmm3, %xmm2
	unpckhpd	%xmm3, %xmm3                    # xmm3 = xmm3[1,1]
	addsd	%xmm2, %xmm3
	mulsd	%xmm1, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	unpcklpd	%xmm2, %xmm4                    # xmm4 = xmm4[0],xmm2[0]
	divpd	.LCPI51_15(%rip), %xmm4
	addsd	%xmm4, %xmm3
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm3, %xmm4
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	unpcklpd	%xmm0, %xmm2                    # xmm2 = xmm2[0],xmm0[0]
	divpd	.LCPI51_16(%rip), %xmm2
	addsd	%xmm2, %xmm4
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	addsd	%xmm4, %xmm2
	mulsd	%xmm1, %xmm0
	mulsd	%xmm0, %xmm1
	unpcklpd	%xmm1, %xmm0                    # xmm0 = xmm0[0],xmm1[0]
	divpd	.LCPI51_17(%rip), %xmm0
	addsd	%xmm0, %xmm2
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	andl	$2047, %eax                     # imm = 0x7FF
	movb	%dl, %cl
	addl	%ecx, %eax
	addl	$-1023, %eax                    # imm = 0xFC01
	xorps	%xmm1, %xmm1
	cvtsi2sd	%eax, %xmm1
	mulsd	.LCPI51_18(%rip), %xmm1
	addsd	%xmm2, %xmm0
	addsd	%xmm0, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB51_4:
	cmpeqsd	%xmm1, %xmm0
	movq	%xmm0, %rax
	andl	$1, %eax
	movsd	.LCPI51_0(,%rax,8), %xmm0       # xmm0 = mem[0],zero
	popq	%rbp
	retq
.Lfunc_end51:
	.size	log, .Lfunc_end51-log
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function pow
.LCPI52_0:
	.quad	0x3ff0000000000000              # double 1
.LCPI52_1:
	.quad	0x7ff8000000000000              # double NaN
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI52_2:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.globl	pow
	.p2align	4, 0x90
	.type	pow,@function
pow:                                    # @pow
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movapd	%xmm0, %xmm2
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm0, %xmm1
	jne	.LBB52_2
	jp	.LBB52_2
# %bb.1:
	movsd	.LCPI52_0(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	jmp	.LBB52_8
.LBB52_2:
	ucomisd	%xmm0, %xmm2
	jne	.LBB52_3
	jp	.LBB52_3
.LBB52_8:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB52_3:
	ucomisd	%xmm2, %xmm0
	jbe	.LBB52_9
# %bb.4:
	cvttsd2si	%xmm1, %rbx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%rbx, %xmm0
	ucomisd	%xmm1, %xmm0
	jne	.LBB52_5
	jp	.LBB52_5
# %bb.6:
	xorpd	.LCPI52_2(%rip), %xmm2
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	callq	exp
	testb	$1, %bl
	je	.LBB52_8
# %bb.7:
	xorpd	.LCPI52_2(%rip), %xmm0
	jmp	.LBB52_8
.LBB52_9:
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	jmp	exp                             # TAILCALL
.LBB52_5:
	movsd	.LCPI52_1(%rip), %xmm0          # xmm0 = [NaN,0.0E+0]
	jmp	.LBB52_8
.Lfunc_end52:
	.size	pow, .Lfunc_end52-pow
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function atan
.LCPI53_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI53_1:
	.quad	0x3ff0000000000000              # double 1
.LCPI53_2:
	.quad	0x3fd126145e963f45              # double 0.26794919239999998
.LCPI53_3:
	.quad	0x4008000000000000              # double 3
.LCPI53_4:
	.quad	0x4014000000000000              # double 5
.LCPI53_5:
	.quad	0x401c000000000000              # double 7
.LCPI53_6:
	.quad	0xc022000000000000              # double -9
.LCPI53_7:
	.quad	0x4026000000000000              # double 11
.LCPI53_8:
	.quad	0xc01c000000000000              # double -7
.LCPI53_9:
	.quad	0xc014000000000000              # double -5
.LCPI53_10:
	.quad	0xc008000000000000              # double -3
.LCPI53_11:
	.quad	0x3ffbb67ae8584caa              # double 1.7320508075688772
.LCPI53_12:
	.quad	0xbff0000000000000              # double -1
.LCPI53_13:
	.quad	0x3fe0c152382d7365              # double 0.52359877559829882
.LCPI53_14:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	atan
	.p2align	4, 0x90
	.type	atan,@function
atan:                                   # @atan
# %bb.0:
	movapd	%xmm0, %xmm8
	movapd	.LCPI53_0(%rip), %xmm9          # xmm9 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm9
	maxsd	%xmm0, %xmm9
	ucomisd	.LCPI53_1(%rip), %xmm9
	movapd	%xmm9, %xmm1
	jbe	.LBB53_2
# %bb.1:
	movsd	.LCPI53_1(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	divsd	%xmm9, %xmm1
.LBB53_2:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$32, %rsp
	ucomisd	.LCPI53_2(%rip), %xmm1
	jbe	.LBB53_4
# %bb.3:
	movsd	.LCPI53_11(%rip), %xmm2         # xmm2 = [1.7320508075688772E+0,0.0E+0]
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	addsd	.LCPI53_12(%rip), %xmm0
	addsd	%xmm2, %xmm1
	divsd	%xmm1, %xmm0
	movapd	%xmm8, -32(%rbp)                # 16-byte Spill
	movapd	%xmm9, -16(%rbp)                # 16-byte Spill
	callq	atan
	movapd	-16(%rbp), %xmm9                # 16-byte Reload
	movapd	-32(%rbp), %xmm8                # 16-byte Reload
	addsd	.LCPI53_13(%rip), %xmm0
	jmp	.LBB53_5
.LBB53_4:
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	movsd	.LCPI53_3(%rip), %xmm2          # xmm2 = [3.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm2
	movsd	.LCPI53_4(%rip), %xmm3          # xmm3 = [5.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm3
	movsd	.LCPI53_5(%rip), %xmm4          # xmm4 = [7.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm4
	movsd	.LCPI53_6(%rip), %xmm5          # xmm5 = [-9.0E+0,0.0E+0]
	movapd	%xmm0, %xmm6
	mulsd	%xmm5, %xmm6
	divsd	.LCPI53_7(%rip), %xmm6
	movsd	.LCPI53_1(%rip), %xmm7          # xmm7 = [1.0E+0,0.0E+0]
	addsd	%xmm7, %xmm6
	divsd	%xmm5, %xmm4
	mulsd	%xmm6, %xmm4
	divsd	.LCPI53_8(%rip), %xmm3
	addsd	%xmm7, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI53_9(%rip), %xmm2
	addsd	%xmm7, %xmm3
	mulsd	%xmm3, %xmm2
	divsd	.LCPI53_10(%rip), %xmm0
	addsd	%xmm7, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm7, %xmm0
	mulsd	%xmm1, %xmm0
.LBB53_5:
	movsd	.LCPI53_14(%rip), %xmm1         # xmm1 = [1.5707963267948966E+0,0.0E+0]
	subsd	%xmm0, %xmm1
	movsd	.LCPI53_1(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	cmpnltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm3
	andpd	%xmm0, %xmm2
	orpd	%xmm3, %xmm2
	movapd	.LCPI53_0(%rip), %xmm0          # xmm0 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm2, %xmm0
	xorpd	%xmm1, %xmm1
	cmpnltsd	%xmm1, %xmm8
	andpd	%xmm8, %xmm2
	andnpd	%xmm0, %xmm8
	orpd	%xmm2, %xmm8
	movapd	%xmm8, %xmm0
	addq	$32, %rsp
	popq	%rbp
	retq
.Lfunc_end53:
	.size	atan, .Lfunc_end53-atan
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function atan2
.LCPI54_0:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI54_1:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI54_2:
	.quad	0x400921fb54442d18              # double 3.1415926535897931
.LCPI54_3:
	.quad	0xc00921fb54442d18              # double -3.1415926535897931
	.text
	.globl	atan2
	.p2align	4, 0x90
	.type	atan2,@function
atan2:                                  # @atan2
# %bb.0:
	movapd	%xmm0, %xmm3
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm0, %xmm1
	jbe	.LBB54_1
# %bb.7:
	divsd	%xmm1, %xmm3
	movapd	%xmm3, %xmm0
	jmp	atan                            # TAILCALL
.LBB54_1:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	ucomisd	%xmm1, %xmm0
	jbe	.LBB54_5
# %bb.2:
	movapd	%xmm3, %xmm0
	divsd	%xmm1, %xmm0
	movsd	%xmm3, -8(%rbp)                 # 8-byte Spill
	callq	atan
	xorpd	%xmm1, %xmm1
	movsd	-8(%rbp), %xmm2                 # 8-byte Reload
                                        # xmm2 = mem[0],zero
	ucomisd	%xmm1, %xmm2
	jae	.LBB54_3
# %bb.4:
	addsd	.LCPI54_3(%rip), %xmm0
	jmp	.LBB54_6
.LBB54_5:
	xorpd	%xmm1, %xmm1
	movapd	%xmm3, %xmm0
	cmpltsd	%xmm1, %xmm0
	movsd	.LCPI54_0(%rip), %xmm2          # xmm2 = [-1.5707963267948966E+0,0.0E+0]
	andpd	%xmm0, %xmm2
	cmpltsd	%xmm3, %xmm1
	movsd	.LCPI54_1(%rip), %xmm0          # xmm0 = [1.5707963267948966E+0,0.0E+0]
	andpd	%xmm1, %xmm0
	andnpd	%xmm2, %xmm1
	orpd	%xmm1, %xmm0
	jmp	.LBB54_6
.LBB54_3:
	addsd	.LCPI54_2(%rip), %xmm0
.LBB54_6:
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end54:
	.size	atan2, .Lfunc_end54-atan2
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function video_porneste
	.type	video_porneste,@function
video_porneste:                         # @video_porneste
# %bb.0:
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	je	.LBB55_1
# %bb.19:
	retq
.LBB55_1:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB55_2
# %bb.4:
	testb	$16, 1(%rax)
	je	.LBB55_2
# %bb.5:
	cmpb	$1, 109(%rax)
	jne	.LBB55_2
# %bb.6:
	cmpb	$32, 108(%rax)
	jne	.LBB55_2
# %bb.7:
	movq	88(%rax), %rcx
	testq	%rcx, %rcx
	je	.LBB55_2
# %bb.8:
	movl	100(%rax), %edx
	cmpl	$320, %edx                      # imm = 0x140
	jb	.LBB55_2
# %bb.9:
	movl	104(%rax), %esi
	cmpl	$200, %esi
	jb	.LBB55_2
# %bb.10:
	movl	96(%rax), %eax
	movq	%rcx, lfb(%rip)
	movl	%edx, lat(%rip)
	movl	%esi, ina(%rip)
	shrl	$2, %eax
	jmp	.LBB55_16
.LBB55_2:
	xorl	%edi, %edi
	movl	$2147483632, %esi               # imm = 0x7FFFFFF0
	movl	$-2147483648, %r8d              # imm = 0x80000000
.LBB55_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB55_12 Depth 2
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB55_12:                              #   Parent Loop BB55_3 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%rcx), %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
	cmpl	$286331444, %eax                # imm = 0x11111234
	je	.LBB55_13
# %bb.11:                               #   in Loop: Header=BB55_12 Depth=2
	addl	$2048, %ecx                     # imm = 0x800
	cmpl	$65536, %ecx                    # imm = 0x10000
	jne	.LBB55_12
# %bb.17:                               #   in Loop: Header=BB55_3 Depth=1
	incl	%edi
	addl	$-65536, %esi                   # imm = 0xFFFF0000
	addl	$65536, %r8d                    # imm = 0x10000
	xorl	%eax, %eax
	cmpl	$256, %edi                      # imm = 0x100
	jne	.LBB55_3
	jmp	.LBB55_18
.LBB55_13:
	subl	%esi, %ecx
	movl	%ecx, %eax
	movw	$3320, %dx                      # imm = 0xCF8
	#APP
	outl	%eax, %dx
	#NO_APP
	movw	$3324, %dx                      # imm = 0xCFC
	#APP
	inl	%dx, %eax
	#NO_APP
	movl	%eax, %ecx
	andl	$-16, %ecx
	je	.LBB55_14
# %bb.15:
	movw	$4, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	xorl	%eax, %eax
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$1, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	movzwl	lat(%rip), %eax
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$2, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	movzwl	ina(%rip), %eax
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$3, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$32, %ax
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$4, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$65, %ax
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movl	%ecx, %eax
	movq	%rax, lfb(%rip)
	movl	lat(%rip), %eax
.LBB55_16:
	movl	%eax, pas(%rip)
	movl	$1, %eax
.LBB55_18:
	popq	%rbp
	retq
.LBB55_14:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end55:
	.size	video_porneste, .Lfunc_end55-video_porneste
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tri3s
.LCPI56_0:
	.quad	0xbe112e0be826d695              # double -1.0000000000000001E-9
.LCPI56_1:
	.quad	0x3e112e0be826d695              # double 1.0000000000000001E-9
.LCPI56_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI56_4:
	.quad	0x3ff0000000000000              # double 1
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI56_3:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.p2align	4, 0x90
	.type	tri3s,@function
tri3s:                                  # @tri3s
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	movapd	%xmm3, %xmm9
	subsd	%xmm0, %xmm9
	movapd	%xmm7, %xmm8
	subsd	%xmm1, %xmm8
	mulsd	%xmm9, %xmm8
	movapd	%xmm4, %xmm9
	subsd	%xmm1, %xmm9
	movapd	%xmm6, %xmm10
	subsd	%xmm0, %xmm10
	mulsd	%xmm9, %xmm10
	subsd	%xmm10, %xmm8
	ucomisd	.LCPI56_0(%rip), %xmm8
	jbe	.LBB56_2
# %bb.1:
	movsd	.LCPI56_1(%rip), %xmm9          # xmm9 = [1.0000000000000001E-9,0.0E+0]
	ucomisd	%xmm8, %xmm9
	ja	.LBB56_13
.LBB56_2:
	movapd	%xmm1, %xmm9
	minsd	%xmm4, %xmm9
	minsd	%xmm7, %xmm9
	movapd	%xmm1, %xmm10
	maxsd	%xmm4, %xmm10
	maxsd	%xmm7, %xmm10
	cvttsd2si	%xmm9, %r9d
	cvttsd2si	%xmm10, %edx
	leal	1(%rdx), %esi
	xorl	%eax, %eax
	testl	%r9d, %r9d
	cmovlel	%eax, %r9d
	movl	GH(%rip), %ecx
	decl	%ecx
	cmpl	%edx, %ecx
	cmovgl	%esi, %ecx
	cmpl	%ecx, %r9d
	jle	.LBB56_3
.LBB56_13:
	popq	%rbx
	popq	%rbp
	retq
.LBB56_3:
	movsd	16(%rbp), %xmm9                 # xmm9 = mem[0],zero
	movapd	%xmm0, %xmm10
	maxsd	%xmm3, %xmm10
	maxsd	%xmm6, %xmm10
	movapd	%xmm0, %xmm11
	minsd	%xmm3, %xmm11
	movslq	GW(%rip), %rdx
	leal	-1(%rdx), %r8d
	cvttsd2si	%xmm10, %r10d
	leal	1(%r10), %esi
	cmpl	%r10d, %r8d
	cmovlel	%r8d, %esi
	minsd	%xmm6, %xmm11
	cvttsd2si	%xmm11, %r8d
	testl	%r8d, %r8d
	cmovgl	%r8d, %eax
	leal	1(%rsi), %r8d
	movl	%r9d, %r9d
	incl	%ecx
	unpcklpd	%xmm1, %xmm7                    # xmm7 = xmm7[0],xmm1[0]
	unpcklpd	%xmm6, %xmm3                    # xmm3 = xmm3[0],xmm6[0]
	unpcklpd	%xmm8, %xmm8                    # xmm8 = xmm8[0,0]
	movq	%rdx, %r10
	imulq	%r9, %r10
	shlq	$2, %r10
	movq	GZ(%rip), %r11
	addq	%r10, %r11
	shlq	$2, %rdx
	addq	GP(%rip), %r10
	movsd	.LCPI56_2(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI56_4(%rip), %xmm6          # xmm6 = [1.0E+0,0.0E+0]
	xorpd	%xmm11, %xmm11
	jmp	.LBB56_4
	.p2align	4, 0x90
.LBB56_12:                              #   in Loop: Header=BB56_4 Depth=1
	incq	%r9
	addq	%rdx, %r11
	addq	%rdx, %r10
	cmpq	%rcx, %r9
	je	.LBB56_13
.LBB56_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB56_6 Depth 2
	cmpl	%esi, %eax
	jg	.LBB56_12
# %bb.5:                                #   in Loop: Header=BB56_4 Depth=1
	xorps	%xmm10, %xmm10
	cvtsi2sd	%r9d, %xmm10
	addsd	%xmm1, %xmm10
	movapd	%xmm4, %xmm12
	subsd	%xmm10, %xmm12
	unpcklpd	%xmm10, %xmm10                  # xmm10 = xmm10[0,0]
	movapd	%xmm7, %xmm13
	subpd	%xmm10, %xmm13
	unpcklpd	%xmm13, %xmm12                  # xmm12 = xmm12[0],xmm13[0]
	xorpd	.LCPI56_3(%rip), %xmm12
	movq	%rax, %rbx
	jmp	.LBB56_6
	.p2align	4, 0x90
.LBB56_11:                              #   in Loop: Header=BB56_6 Depth=2
	incq	%rbx
	cmpq	%rbx, %r8
	je	.LBB56_12
.LBB56_6:                               #   Parent Loop BB56_4 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	xorps	%xmm10, %xmm10
	cvtsi2sd	%ebx, %xmm10
	addsd	%xmm1, %xmm10
	movapd	%xmm0, %xmm15
	subsd	%xmm10, %xmm15
	unpcklpd	%xmm10, %xmm10                  # xmm10 = xmm10[0,0]
	movapd	%xmm3, %xmm14
	subpd	%xmm10, %xmm14
	movapd	%xmm14, %xmm10
	shufpd	$1, %xmm15, %xmm10              # xmm10 = xmm10[1],xmm15[0]
	mulpd	%xmm12, %xmm10
	mulpd	%xmm13, %xmm14
	addpd	%xmm10, %xmm14
	divpd	%xmm8, %xmm14
	ucomisd	%xmm14, %xmm11
	ja	.LBB56_11
# %bb.7:                                #   in Loop: Header=BB56_6 Depth=2
	movapd	%xmm14, %xmm15
	unpckhpd	%xmm14, %xmm15                  # xmm15 = xmm15[1],xmm14[1]
	ucomisd	%xmm15, %xmm11
	ja	.LBB56_11
# %bb.8:                                #   in Loop: Header=BB56_6 Depth=2
	movapd	%xmm6, %xmm10
	subsd	%xmm14, %xmm10
	subsd	%xmm15, %xmm10
	ucomisd	%xmm10, %xmm11
	ja	.LBB56_11
# %bb.9:                                #   in Loop: Header=BB56_6 Depth=2
	mulsd	%xmm5, %xmm15
	mulsd	%xmm2, %xmm14
	addsd	%xmm15, %xmm14
	mulsd	%xmm9, %xmm10
	addsd	%xmm14, %xmm10
	cvtsd2ss	%xmm10, %xmm10
	ucomiss	(%r11,%rbx,4), %xmm10
	jbe	.LBB56_11
# %bb.10:                               #   in Loop: Header=BB56_6 Depth=2
	movss	%xmm10, (%r11,%rbx,4)
	movl	%edi, (%r10,%rbx,4)
	jmp	.LBB56_11
.Lfunc_end56:
	.size	tri3s, .Lfunc_end56-tri3s
                                        # -- End function
	.type	heap,@object                    # @heap
	.local	heap
	.comm	heap,8,8
	.type	.L.str,@object                  # @.str
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str:
	.asciz	"/metal/ecran"
	.size	.L.str, 13

	.type	lat,@object                     # @lat
	.data
	.p2align	2, 0x0
lat:
	.long	1280                            # 0x500
	.size	lat, 4

	.type	ina,@object                     # @ina
	.p2align	2, 0x0
ina:
	.long	720                             # 0x2d0
	.size	ina, 4

	.type	fbhdr,@object                   # @fbhdr
	.local	fbhdr
	.comm	fbhdr,32,16
	.type	inbuf,@object                   # @inbuf
	.local	inbuf
	.comm	inbuf,4096,16
	.type	lfb,@object                     # @lfb
	.local	lfb
	.comm	lfb,8,8
	.type	glpix,@object                   # @glpix
	.local	glpix
	.comm	glpix,8,8
	.type	glz,@object                     # @glz
	.local	glz
	.comm	glz,8,8
	.type	ps2_gata,@object                # @ps2_gata
	.local	ps2_gata
	.comm	ps2_gata,1,4
	.type	pas,@object                     # @pas
	.p2align	2, 0x0
pas:
	.long	1280                            # 0x500
	.size	pas, 4

	.type	stdin,@object                   # @stdin
	.bss
	.globl	stdin
	.p2align	3, 0x0
stdin:
	.quad	0
	.size	stdin, 8

	.type	stdout,@object                  # @stdout
	.globl	stdout
	.p2align	3, 0x0
stdout:
	.quad	0
	.size	stdout, 8

	.type	stderr,@object                  # @stderr
	.globl	stderr
	.p2align	3, 0x0
stderr:
	.quad	0
	.size	stderr, 8

	.type	.L.str.1,@object                # @.str.1
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.1:
	.asciz	"clock.txt"
	.size	.L.str.1, 10

	.type	fis,@object                     # @fis
	.local	fis
	.comm	fis,12288,16
	.type	ceasbuf,@object                 # @ceasbuf
	.local	ceasbuf
	.comm	ceasbuf,64,16
	.type	man,@object                     # @man
	.local	man
	.comm	man,768,16
	.type	.L.str.2,@object                # @.str.2
.L.str.2:
	.asciz	"metal10: controlerul USB e la %p (peste 4 GB), vazut si la %x\n"
	.size	.L.str.2, 63

	.type	skip_osc,@object                # @skip_osc
	.local	skip_osc
	.comm	skip_osc,1,4
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str.3,@object                # @.str.3
.L.str.3:
	.asciz	"(null)"
	.size	.L.str.3, 7

	.type	GW,@object                      # @GW
	.local	GW
	.comm	GW,4,4
	.type	GH,@object                      # @GH
	.local	GH
	.comm	GH,4,4
	.type	GP,@object                      # @GP
	.local	GP
	.comm	GP,8,8
	.type	GZ,@object                      # @GZ
	.local	GZ
	.comm	GZ,8,8
	.type	Cpos.0,@object                  # @Cpos.0
	.local	Cpos.0
	.comm	Cpos.0,8,8
	.type	Cpos.1,@object                  # @Cpos.1
	.local	Cpos.1
	.comm	Cpos.1,8,8
	.type	Cpos.2,@object                  # @Cpos.2
	.local	Cpos.2
	.comm	Cpos.2,8,8
	.type	Cf.0,@object                    # @Cf.0
	.local	Cf.0
	.comm	Cf.0,8,8
	.type	Cf.1,@object                    # @Cf.1
	.local	Cf.1
	.comm	Cf.1,8,8
	.type	Cf.2,@object                    # @Cf.2
	.local	Cf.2
	.comm	Cf.2,8,8
	.type	Cr.0,@object                    # @Cr.0
	.local	Cr.0
	.comm	Cr.0,8,8
	.type	Cr.1,@object                    # @Cr.1
	.local	Cr.1
	.comm	Cr.1,8,8
	.type	Cr.2,@object                    # @Cr.2
	.local	Cr.2
	.comm	Cr.2,8,8
	.type	Cu.0,@object                    # @Cu.0
	.local	Cu.0
	.comm	Cu.0,8,8
	.type	Cu.1,@object                    # @Cu.1
	.local	Cu.1
	.comm	Cu.1,8,8
	.type	Cu.2,@object                    # @Cu.2
	.local	Cu.2
	.comm	Cu.2,8,8
	.type	Cfoc,@object                    # @Cfoc
	.local	Cfoc
	.comm	Cfoc,8,8
	.type	Csus,@object                    # @Csus
	.local	Csus
	.comm	Csus,8,8
	.type	heap_cap,@object                # @heap_cap
	.local	heap_cap
	.comm	heap_cap,8,8
	.type	.L.str.4,@object                # @.str.4
.L.str.4:
	.asciz	"metal9: memorie de la %p, %d MB\n"
	.size	.L.str.4, 33

	.type	ecran_activ,@object             # @ecran_activ
	.local	ecran_activ
	.comm	ecran_activ,1,4
	.type	mx,@object                      # @mx
	.data
	.p2align	2, 0x0
mx:
	.long	640                             # 0x280
	.size	mx, 4

	.type	my,@object                      # @my
	.p2align	2, 0x0
my:
	.long	360                             # 0x168
	.size	my, 4

	.type	tsc_ms,@object                  # @tsc_ms
	.local	tsc_ms
	.comm	tsc_ms,8,8
	.type	tsc0,@object                    # @tsc0
	.local	tsc0
	.comm	tsc0,8,8
	.type	mn,@object                      # @mn
	.local	mn
	.comm	mn,4,4
	.type	mpkt,@object                    # @mpkt
	.local	mpkt
	.comm	mpkt,12,4
	.type	mjos,@object                    # @mjos
	.local	mjos
	.comm	mjos,4,4
	.type	kb_e0,@object                   # @kb_e0
	.local	kb_e0
	.comm	kb_e0,1,4
	.type	kb_shift,@object                # @kb_shift
	.local	kb_shift
	.comm	kb_shift,4,4
	.type	kb_mare,@object                 # @kb_mare
	.section	.rodata,"a",@progbits
	.p2align	4, 0x0
kb_mare:
	.asciz	"\000\033!@#$%^&*()_+\b\tQWERTYUIOP{}\n\000ASDFGHJKL:\"~\000|ZXCVBNM<>?\000*\000 "
	.size	kb_mare, 59

	.type	kb_mic,@object                  # @kb_mic
	.p2align	4, 0x0
kb_mic:
	.asciz	"\000\0331234567890-=\b\tqwertyuiop[]\n\000asdfghjkl;'`\000\\zxcvbnm,./\000*\000 "
	.size	kb_mic, 59

	.type	sageata.f,@object               # @sageata.f
	.p2align	4, 0x0
sageata.f:
	.quad	.L.str.5
	.quad	.L.str.6
	.quad	.L.str.7
	.quad	.L.str.8
	.quad	.L.str.9
	.quad	.L.str.10
	.quad	.L.str.11
	.quad	.L.str.12
	.quad	.L.str.13
	.quad	.L.str.14
	.quad	.L.str.15
	.quad	.L.str.16
	.quad	.L.str.17
	.quad	.L.str.18
	.quad	.L.str.19
	.quad	.L.str.20
	.quad	.L.str.21
	.quad	0
	.size	sageata.f, 144

	.type	.L.str.5,@object                # @.str.5
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.5:
	.asciz	"X"
	.size	.L.str.5, 2

	.type	.L.str.6,@object                # @.str.6
.L.str.6:
	.asciz	"XX"
	.size	.L.str.6, 3

	.type	.L.str.7,@object                # @.str.7
.L.str.7:
	.asciz	"XOX"
	.size	.L.str.7, 4

	.type	.L.str.8,@object                # @.str.8
.L.str.8:
	.asciz	"XOOX"
	.size	.L.str.8, 5

	.type	.L.str.9,@object                # @.str.9
.L.str.9:
	.asciz	"XOOOX"
	.size	.L.str.9, 6

	.type	.L.str.10,@object               # @.str.10
.L.str.10:
	.asciz	"XOOOOX"
	.size	.L.str.10, 7

	.type	.L.str.11,@object               # @.str.11
.L.str.11:
	.asciz	"XOOOOOX"
	.size	.L.str.11, 8

	.type	.L.str.12,@object               # @.str.12
.L.str.12:
	.asciz	"XOOOOOOX"
	.size	.L.str.12, 9

	.type	.L.str.13,@object               # @.str.13
.L.str.13:
	.asciz	"XOOOOOOOX"
	.size	.L.str.13, 10

	.type	.L.str.14,@object               # @.str.14
.L.str.14:
	.asciz	"XOOOOOOOOX"
	.size	.L.str.14, 11

	.type	.L.str.15,@object               # @.str.15
.L.str.15:
	.asciz	"XOOOOOXXXXX"
	.size	.L.str.15, 12

	.type	.L.str.16,@object               # @.str.16
.L.str.16:
	.asciz	"XOOXOOX"
	.size	.L.str.16, 8

	.type	.L.str.17,@object               # @.str.17
.L.str.17:
	.asciz	"XOX XOOX"
	.size	.L.str.17, 9

	.type	.L.str.18,@object               # @.str.18
.L.str.18:
	.asciz	"XX  XOOX"
	.size	.L.str.18, 9

	.type	.L.str.19,@object               # @.str.19
.L.str.19:
	.asciz	"X    XOOX"
	.size	.L.str.19, 10

	.type	.L.str.20,@object               # @.str.20
.L.str.20:
	.asciz	"     XOOX"
	.size	.L.str.20, 10

	.type	.L.str.21,@object               # @.str.21
.L.str.21:
	.asciz	"      XX"
	.size	.L.str.21, 9

	.type	fis_gata,@object                # @fis_gata
	.local	fis_gata
	.comm	fis_gata,1,4
	.type	.L.str.22,@object               # @.str.22
.L.str.22:
	.asciz	"modul"
	.size	.L.str.22, 6

	.type	ceas_text.t,@object             # @ceas_text.t
	.section	.rodata,"a",@progbits
	.p2align	4, 0x0
ceas_text.t:
	.long	0                               # 0x0
	.long	3                               # 0x3
	.long	2                               # 0x2
	.long	5                               # 0x5
	.long	0                               # 0x0
	.long	3                               # 0x3
	.long	5                               # 0x5
	.long	1                               # 0x1
	.long	4                               # 0x4
	.long	6                               # 0x6
	.long	2                               # 0x2
	.long	4                               # 0x4
	.size	ceas_text.t, 48

	.type	cinit,@object                   # @cinit
	.local	cinit
	.comm	cinit,4,4
	.type	cx,@object                      # @cx
	.local	cx
	.comm	cx,4,4
	.type	cy,@object                      # @cy
	.local	cy
	.comm	cy,4,4
	.type	font8,@object                   # @font8
	.p2align	4, 0x0
font8:
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.zero	8
	.asciz	"\030<<\030\030\000\030"
	.asciz	"66\000\000\000\000\000"
	.asciz	"66\1776\17766"
	.asciz	"\f>\003\0360\037\f"
	.asciz	"\000c3\030\ffc"
	.asciz	"\0346\034n;3n"
	.asciz	"\006\006\003\000\000\000\000"
	.asciz	"\030\f\006\006\006\f\030"
	.asciz	"\006\f\030\030\030\f\006"
	.asciz	"\000f<\377<f\000"
	.asciz	"\000\f\f?\f\f\000"
	.ascii	"\000\000\000\000\000\f\f\006"
	.asciz	"\000\000\000?\000\000\000"
	.asciz	"\000\000\000\000\000\f\f"
	.asciz	"`0\030\f\006\003\001"
	.asciz	">cs{og>"
	.asciz	"\f\016\f\f\f\f?"
	.asciz	"\03630\034\0063?"
	.asciz	"\03630\03403\036"
	.asciz	"8<63\1770x"
	.asciz	"?\003\037003\036"
	.asciz	"\034\006\003\03733\036"
	.asciz	"?30\030\f\f\f"
	.asciz	"\03633\03633\036"
	.asciz	"\03633>0\030\016"
	.asciz	"\000\f\f\000\000\f\f"
	.ascii	"\000\f\f\000\000\f\f\006"
	.asciz	"\030\f\006\003\006\f\030"
	.asciz	"\000\000?\000\000?\000"
	.asciz	"\006\f\0300\030\f\006"
	.asciz	"\03630\030\f\000\f"
	.asciz	">c{{{\003\036"
	.asciz	"\f\03633?33"
	.asciz	"?ff>ff?"
	.asciz	"<f\003\003\003f<"
	.asciz	"\0376fff6\037"
	.asciz	"\177F\026\036\026F\177"
	.asciz	"\177F\026\036\026\006\017"
	.asciz	"<f\003\003sf|"
	.asciz	"333?333"
	.asciz	"\036\f\f\f\f\f\036"
	.asciz	"x00033\036"
	.asciz	"gf6\0366fg"
	.asciz	"\017\006\006\006Ff\177"
	.asciz	"cw\177\177kcc"
	.asciz	"cgo{scc"
	.asciz	"\0346ccc6\034"
	.asciz	"?ff>\006\006\017"
	.asciz	"\036333;\0368"
	.asciz	"?ff>6fg"
	.asciz	"\0363\007\01683\036"
	.asciz	"?-\f\f\f\f\036"
	.asciz	"333333?"
	.asciz	"33333\036\f"
	.asciz	"ccck\177wc"
	.asciz	"cc6\034\0346c"
	.asciz	"333\036\f\f\036"
	.asciz	"\177c1\030Lf\177"
	.asciz	"\036\006\006\006\006\006\036"
	.asciz	"\003\006\f\0300`@"
	.asciz	"\036\030\030\030\030\030\036"
	.asciz	"\b\0346c\000\000\000"
	.ascii	"\000\000\000\000\000\000\000\377"
	.asciz	"\f\f\030\000\000\000\000"
	.asciz	"\000\000\0360>3n"
	.asciz	"\007\006\006>ff;"
	.asciz	"\000\000\0363\0033\036"
	.asciz	"800>33n"
	.asciz	"\000\000\0363?\003\036"
	.asciz	"\0346\006\017\006\006\017"
	.ascii	"\000\000n33>0\037"
	.asciz	"\007\0066nffg"
	.asciz	"\f\000\016\f\f\f\036"
	.ascii	"0\00000033\036"
	.asciz	"\007\006f6\0366g"
	.asciz	"\016\f\f\f\f\f\036"
	.asciz	"\000\0003\177\177kc"
	.asciz	"\000\000\0373333"
	.asciz	"\000\000\036333\036"
	.ascii	"\000\000;ff>\006\017"
	.ascii	"\000\000n33>0x"
	.asciz	"\000\000;nf\006\017"
	.asciz	"\000\000>\003\0360\037"
	.asciz	"\b\f>\f\f,\030"
	.asciz	"\000\0003333n"
	.asciz	"\000\000333\036\f"
	.asciz	"\000\000ck\177\1776"
	.asciz	"\000\000c6\0346c"
	.ascii	"\000\000333>0\037"
	.asciz	"\000\000?\031\f&?"
	.asciz	"8\f\f\007\f\f8"
	.asciz	"\030\030\030\000\030\030\030"
	.asciz	"\007\f\f8\f\f\007"
	.asciz	"n;\000\000\000\000\000"
	.zero	8
	.size	font8, 1024

	.type	.L.str.23,@object               # @.str.23
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.23:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.23, 17

	.type	.L.str.24,@object               # @.str.24
.L.str.24:
	.asciz	"0123456789abcdef"
	.size	.L.str.24, 17

	.ident	"Ubuntu clang version 18.1.3 (1ubuntu1)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym fbhdr
	.addrsig_sym inbuf
	.addrsig_sym ceasbuf
	.addrsig_sym man
	.addrsig_sym __bss_end
