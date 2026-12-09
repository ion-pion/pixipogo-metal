/* metal0.S - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   metal0v (metal16): cere placa video de la incarcator (Limine/GRUB) si mapeaza 64 GB.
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
        call metal_gata                    /* metal16: fisierele ramase, pe stick */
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
	.file	"rt16all.c"
                                        # Start of file scope inline assembly
irq_comun:
	pushq	%rax
	pushq	%rcx
	pushq	%rdx
	pushq	%rsi
	pushq	%rdi
	pushq	%r8
	pushq	%r9
	pushq	%r10
	pushq	%r11
	subq	$520, %rsp                      # imm = 0x208
	fxsave	(%rsp)
	movq	592(%rsp), %rdi
	callq	irq_c
	fxrstor	(%rsp)
	addq	$520, %rsp                      # imm = 0x208
	popq	%r11
	popq	%r10
	popq	%r9
	popq	%r8
	popq	%rdi
	popq	%rsi
	popq	%rdx
	popq	%rcx
	popq	%rax
	addq	$8, %rsp
	iretq
	.globl	irq_0
irq_0:
	pushq	$0
	jmp	irq_comun
	.globl	irq_1
irq_1:
	pushq	$1
	jmp	irq_comun
	.globl	irq_2
irq_2:
	pushq	$2
	jmp	irq_comun
	.globl	irq_3
irq_3:
	pushq	$3
	jmp	irq_comun
	.globl	irq_4
irq_4:
	pushq	$4
	jmp	irq_comun
	.globl	irq_5
irq_5:
	pushq	$5
	jmp	irq_comun
	.globl	irq_6
irq_6:
	pushq	$6
	jmp	irq_comun
	.globl	irq_7
irq_7:
	pushq	$7
	jmp	irq_comun
	.globl	irq_9
irq_9:
	pushq	$9
	jmp	irq_comun
	.globl	irq_16
irq_16:
	pushq	$16
	jmp	irq_comun
	.globl	irq_18
irq_18:
	pushq	$18
	jmp	irq_comun
	.globl	irq_19
irq_19:
	pushq	$19
	jmp	irq_comun
	.globl	irq_8
irq_8:
	addq	$8, %rsp
	pushq	$8
	jmp	irq_comun
	.globl	irq_10
irq_10:
	addq	$8, %rsp
	pushq	$10
	jmp	irq_comun
	.globl	irq_11
irq_11:
	addq	$8, %rsp
	pushq	$11
	jmp	irq_comun
	.globl	irq_12
irq_12:
	addq	$8, %rsp
	pushq	$12
	jmp	irq_comun
	.globl	irq_13
irq_13:
	addq	$8, %rsp
	pushq	$13
	jmp	irq_comun
	.globl	irq_14
irq_14:
	addq	$8, %rsp
	pushq	$14
	jmp	irq_comun
	.globl	irq_17
irq_17:
	addq	$8, %rsp
	pushq	$17
	jmp	irq_comun
	.globl	irq_32
irq_32:
	pushq	$32
	jmp	irq_comun
	.globl	irq_33
irq_33:
	pushq	$33
	jmp	irq_comun
	.globl	irq_34
irq_34:
	pushq	$34
	jmp	irq_comun
	.globl	irq_35
irq_35:
	pushq	$35
	jmp	irq_comun
	.globl	irq_36
irq_36:
	pushq	$36
	jmp	irq_comun
	.globl	irq_37
irq_37:
	pushq	$37
	jmp	irq_comun
	.globl	irq_38
irq_38:
	pushq	$38
	jmp	irq_comun
	.globl	irq_39
irq_39:
	pushq	$39
	jmp	irq_comun
	.globl	irq_40
irq_40:
	pushq	$40
	jmp	irq_comun
	.globl	irq_41
irq_41:
	pushq	$41
	jmp	irq_comun
	.globl	irq_42
irq_42:
	pushq	$42
	jmp	irq_comun
	.globl	irq_43
irq_43:
	pushq	$43
	jmp	irq_comun
	.globl	irq_44
irq_44:
	pushq	$44
	jmp	irq_comun
	.globl	irq_45
irq_45:
	pushq	$45
	jmp	irq_comun
	.globl	irq_46
irq_46:
	pushq	$46
	jmp	irq_comun
	.globl	irq_47
irq_47:
	pushq	$47
	jmp	irq_comun

                                        # End of file scope inline assembly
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
	movl	$.L.str.16, %edi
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
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function memcpy
.LCPI5_0:
	.long	0                               # 0x0
	.long	1                               # 0x1
	.long	2                               # 0x2
	.long	3                               # 0x3
.LCPI5_1:
	.long	1065353216                      # 0x3f800000
	.long	1065353216                      # 0x3f800000
	.long	1065353216                      # 0x3f800000
	.long	1065353216                      # 0x3f800000
.LCPI5_2:
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
.LCPI5_3:
	.long	4                               # 0x4
	.long	4                               # 0x4
	.long	4                               # 0x4
	.long	4                               # 0x4
	.text
	.globl	memcpy
	.p2align	4, 0x90
	.type	memcpy,@function
memcpy:                                 # @memcpy
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$232, %rsp
	movq	%rdi, %r12
	cmpq	$fbhdr+32, %rdi
	jne	.LBB5_112
# %bb.1:
	cmpq	$0, lfb(%rip)
	je	.LBB5_112
# %bb.2:
	movq	%rdx, %r14
	movq	%rsi, snd_inel(%rip)
	movq	%rsi, %rbx
	callq	sunet_pas
	callq	retea
	movq	%rbx, %r9
	cmpl	$3361863, (%rbx)                # imm = 0x334C47
	jne	.LBB5_82
# %bb.3:
	cmpq	$0, glpix(%rip)
	jne	.LBB5_5
# %bb.4:
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%rax, glpix(%rip)
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%rbx, %r9
	movq	%rax, glz(%rip)
.LBB5_5:
	#APP
	rdtsc
	#NO_APP
	movl	%edx, %r13d
	negl	%r13d
	movl	%eax, %eax
	movq	%rax, -144(%rbp)                # 8-byte Spill
	movq	glpix(%rip), %rsi
	movq	glz(%rip), %rdx
	movl	lat(%rip), %ecx
	movl	ina(%rip), %r8d
	movq	%r9, %rdi
	callq	gl_deseneaza
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movq	%rdx, -64(%rbp)                 # 8-byte Spill
	movl	%eax, %eax
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_18
# %bb.6:
	movslq	mx(%rip), %rcx
	movslq	my(%rip), %rdx
	movslq	lat(%rip), %rsi
	movslq	ina(%rip), %rdi
	movq	%rdx, %r8
	imulq	%rsi, %r8
	shlq	$2, %r8
	addq	glpix(%rip), %r8
	leaq	(,%rsi,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_7
	.p2align	4, 0x90
.LBB5_17:                               #   in Loop: Header=BB5_7 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_18
.LBB5_7:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_9 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r15d
	testb	%r15b, %r15b
	je	.LBB5_17
# %bb.8:                                #   in Loop: Header=BB5_7 Depth=1
	leaq	(%r10,%rdx), %rbx
	incq	%r11
	movq	%rcx, %r14
	jmp	.LBB5_9
.LBB5_12:                               #   in Loop: Header=BB5_9 Depth=2
	xorl	%r15d, %r15d
.LBB5_15:                               #   in Loop: Header=BB5_9 Depth=2
	movl	%r15d, (%r8,%r14,4)
.LBB5_16:                               #   in Loop: Header=BB5_9 Depth=2
	movzbl	(%r11), %r15d
	incq	%r11
	incq	%r14
	testb	%r15b, %r15b
	je	.LBB5_17
.LBB5_9:                                #   Parent Loop BB5_7 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rsi, %r14
	jge	.LBB5_16
# %bb.10:                               #   in Loop: Header=BB5_9 Depth=2
	cmpq	%rdi, %rbx
	jge	.LBB5_16
# %bb.11:                               #   in Loop: Header=BB5_9 Depth=2
	cmpb	$88, %r15b
	je	.LBB5_12
# %bb.13:                               #   in Loop: Header=BB5_9 Depth=2
	movzbl	%r15b, %r15d
	cmpl	$79, %r15d
	jne	.LBB5_16
# %bb.14:                               #   in Loop: Header=BB5_9 Depth=2
	movl	$16777215, %r15d                # imm = 0xFFFFFF
	jmp	.LBB5_15
.LBB5_112:
	movq	%r12, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB5_113
.LBB5_82:
	movl	lat(%rip), %eax
	cmpl	%eax, pas(%rip)
	jne	.LBB5_96
# %bb.83:
	movq	lfb(%rip), %rdi
	movq	%r14, %rcx
	movq	%r9, %rsi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_113
# %bb.84:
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
	jmp	.LBB5_85
	.p2align	4, 0x90
.LBB5_95:                               #   in Loop: Header=BB5_85 Depth=1
	incq	%r9
	addq	%r8, %rdi
	cmpq	$17, %r9
	je	.LBB5_113
.LBB5_85:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_87 Depth 2
	movq	sageata.f(,%r9,8), %r10
	movzbl	(%r10), %r14d
	testb	%r14b, %r14b
	je	.LBB5_95
# %bb.86:                               #   in Loop: Header=BB5_85 Depth=1
	leaq	(%r9,%rcx), %r11
	incq	%r10
	movq	%rax, %rbx
	jmp	.LBB5_87
.LBB5_90:                               #   in Loop: Header=BB5_87 Depth=2
	xorl	%r14d, %r14d
.LBB5_93:                               #   in Loop: Header=BB5_87 Depth=2
	movl	%r14d, (%rdi,%rbx,4)
.LBB5_94:                               #   in Loop: Header=BB5_87 Depth=2
	movzbl	(%r10), %r14d
	incq	%r10
	incq	%rbx
	testb	%r14b, %r14b
	je	.LBB5_95
.LBB5_87:                               #   Parent Loop BB5_85 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %rbx
	jge	.LBB5_94
# %bb.88:                               #   in Loop: Header=BB5_87 Depth=2
	cmpq	%rsi, %r11
	jge	.LBB5_94
# %bb.89:                               #   in Loop: Header=BB5_87 Depth=2
	cmpb	$88, %r14b
	je	.LBB5_90
# %bb.91:                               #   in Loop: Header=BB5_87 Depth=2
	movzbl	%r14b, %r14d
	cmpl	$79, %r14d
	jne	.LBB5_94
# %bb.92:                               #   in Loop: Header=BB5_87 Depth=2
	movl	$16777215, %r14d                # imm = 0xFFFFFF
	jmp	.LBB5_93
.LBB5_18:
	shlq	$32, %r13
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	orq	%rax, %rbx
	cmpl	$0, masura(%rip)
	je	.LBB5_20
# %bb.19:
	movq	tsc_ms(%rip), %r8
	testq	%r8, %r8
	je	.LBB5_20
# %bb.21:
	movl	$1702061412, -272(%rbp)         # imm = 0x65736564
	movw	$8302, -268(%rbp)               # imm = 0x206E
	movq	m_gl(%rip), %rax
	movq	%rax, %rcx
	orq	%r8, %rcx
	shrq	$32, %rcx
	movq	%r12, -136(%rbp)                # 8-byte Spill
	je	.LBB5_22
# %bb.23:
	xorl	%edx, %edx
	divq	%r8
	movq	%rax, %rcx
	jmp	.LBB5_24
.LBB5_20:
	movq	glpix(%rip), %rdi
	jmp	.LBB5_79
.LBB5_96:
	movq	glpix(%rip), %rdi
	testq	%rdi, %rdi
	jne	.LBB5_98
# %bb.97:
	cltq
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%rax, glpix(%rip)
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	callq	malloc
	movq	%rbx, %r9
	movq	%rax, glz(%rip)
	movq	glpix(%rip), %rdi
	movl	lat(%rip), %eax
.LBB5_98:
	cltq
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	shlq	$2, %rcx
	movq	%r9, %rsi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movq	glpix(%rip), %rdi
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_111
# %bb.99:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	movslq	lat(%rip), %rdx
	movslq	ina(%rip), %rsi
	movq	%rcx, %r8
	imulq	%rdx, %r8
	leaq	(%rdi,%r8,4), %r8
	leaq	(,%rdx,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_100
	.p2align	4, 0x90
.LBB5_110:                              #   in Loop: Header=BB5_100 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_111
.LBB5_100:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_102 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r15d
	testb	%r15b, %r15b
	je	.LBB5_110
# %bb.101:                              #   in Loop: Header=BB5_100 Depth=1
	leaq	(%r10,%rcx), %rbx
	incq	%r11
	movq	%rax, %r14
	jmp	.LBB5_102
.LBB5_105:                              #   in Loop: Header=BB5_102 Depth=2
	xorl	%r15d, %r15d
.LBB5_108:                              #   in Loop: Header=BB5_102 Depth=2
	movl	%r15d, (%r8,%r14,4)
.LBB5_109:                              #   in Loop: Header=BB5_102 Depth=2
	movzbl	(%r11), %r15d
	incq	%r11
	incq	%r14
	testb	%r15b, %r15b
	je	.LBB5_110
.LBB5_102:                              #   Parent Loop BB5_100 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %r14
	jge	.LBB5_109
# %bb.103:                              #   in Loop: Header=BB5_102 Depth=2
	cmpq	%rsi, %rbx
	jge	.LBB5_109
# %bb.104:                              #   in Loop: Header=BB5_102 Depth=2
	cmpb	$88, %r15b
	je	.LBB5_105
# %bb.106:                              #   in Loop: Header=BB5_102 Depth=2
	movzbl	%r15b, %r15d
	cmpl	$79, %r15d
	jne	.LBB5_109
# %bb.107:                              #   in Loop: Header=BB5_102 Depth=2
	movl	$16777215, %r15d                # imm = 0xFFFFFF
	jmp	.LBB5_108
.LBB5_111:
	callq	pe_ecran
	jmp	.LBB5_113
.LBB5_22:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%r8d
	movl	%eax, %ecx
.LBB5_24:
	movq	%r13, -128(%rbp)                # 8-byte Spill
	movl	$504, %esi                      # imm = 0x1F8
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %rdi     # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB5_25:                               # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%rdi
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r9d
	subl	%eax, %r9d
	orb	$48, %r9b
	movb	%r9b, -112(%rbp,%r12)
	incq	%r12
	addl	$16, %esi
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB5_25
# %bb.26:
	movq	%rbx, -64(%rbp)                 # 8-byte Spill
	movslq	%r12d, %r11
	leaq	6(%r12), %rbx
	movl	%ebx, %r13d
	addq	$-6, %r13
	cmpq	$16, %r13
	jae	.LBB5_28
# %bb.27:
	movl	$6, %r15d
	movl	$7, %eax
	movl	$18, %ecx
	movq	%rcx, -48(%rbp)                 # 8-byte Spill
	movl	$19, %r12d
	movl	$30, %r9d
	movl	$31, %r10d
	jmp	.LBB5_32
.LBB5_28:
	movq	%r13, %r14
	andq	$-16, %r14
	leal	31(%r14), %r10d
	leal	30(%r14), %r9d
	leal	19(%r14), %eax
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	leal	18(%r14), %eax
	movq	%rax, -48(%rbp)                 # 8-byte Spill
	leaq	7(%r14), %rax
	leaq	6(%r14), %r15
	subq	%r14, %r11
	movslq	%r12d, %rcx
	leaq	(%rcx,%rbp), %r12
	addq	$-128, %r12
	movl	%ebx, %ecx
	addq	$-6, %rcx
	andq	$-16, %rcx
	xorl	%edx, %edx
	pxor	%xmm0, %xmm0
	.p2align	4, 0x90
.LBB5_29:                               # =>This Inner Loop Header: Depth=1
	movdqu	(%r12), %xmm1
	movdqa	%xmm1, %xmm2
	punpcklbw	%xmm0, %xmm2            # xmm2 = xmm2[0],xmm0[0],xmm2[1],xmm0[1],xmm2[2],xmm0[2],xmm2[3],xmm0[3],xmm2[4],xmm0[4],xmm2[5],xmm0[5],xmm2[6],xmm0[6],xmm2[7],xmm0[7]
	pshufd	$78, %xmm2, %xmm2               # xmm2 = xmm2[2,3,0,1]
	pshuflw	$27, %xmm2, %xmm2               # xmm2 = xmm2[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm2, %xmm2               # xmm2 = xmm2[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm0, %xmm1            # xmm1 = xmm1[8],xmm0[8],xmm1[9],xmm0[9],xmm1[10],xmm0[10],xmm1[11],xmm0[11],xmm1[12],xmm0[12],xmm1[13],xmm0[13],xmm1[14],xmm0[14],xmm1[15],xmm0[15]
	pshufd	$78, %xmm1, %xmm1               # xmm1 = xmm1[2,3,0,1]
	pshuflw	$27, %xmm1, %xmm1               # xmm1 = xmm1[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm1, %xmm1               # xmm1 = xmm1[0,1,2,3,7,6,5,4]
	packuswb	%xmm2, %xmm1
	movdqu	%xmm1, -266(%rbp,%rdx)
	addq	$16, %rdx
	addq	$-16, %r12
	cmpq	%rdx, %rcx
	jne	.LBB5_29
# %bb.30:
	cmpq	%r14, %r13
	jne	.LBB5_31
# %bb.114:
	leal	30(%r14), %r11d
	leal	29(%r14), %r13d
	leal	18(%r14), %r12d
	leal	17(%r14), %r9d
	orq	$6, %r14
	jmp	.LBB5_35
.LBB5_31:
	movq	-56(%rbp), %r12                 # 8-byte Reload
.LBB5_32:
	leaq	(%r15,%rbp), %rdx
	addq	$-272, %rdx                     # imm = 0xFEF0
	movl	%ebx, %ebx
	subq	%r15, %rbx
	leaq	-112(%rbp), %rcx
	addq	%rcx, %r11
	decq	%r11
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB5_33:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%r11), %r14d
	movb	%r14b, (%rdx,%rcx)
	incq	%rcx
	decq	%r11
	cmpq	%rcx, %rbx
	jne	.LBB5_33
# %bb.34:
	leal	(%r10,%rcx), %r11d
	decl	%r11d
	leal	-1(%r9,%rcx), %r13d
	leal	-1(%r12,%rcx), %r12d
	movq	-48(%rbp), %rdx                 # 8-byte Reload
	leal	(%rdx,%rcx), %r9d
	decl	%r9d
	leaq	(%rax,%rcx), %r14
	decq	%r14
	addq	%rcx, %rax
.LBB5_35:
	movb	$32, -272(%rbp,%r14)
	movb	$109, -272(%rbp,%rax)
	movabsq	$7953764188136942707, %rax      # imm = 0x6E61726365202C73
	movq	%rax, -270(%rbp,%r14)
	movb	$32, -262(%rbp,%r14)
	movq	m_cop(%rip), %rax
	movq	%rax, %rcx
	orq	%r8, %rcx
	shrq	$32, %rcx
	je	.LBB5_36
# %bb.37:
	xorl	%edx, %edx
	divq	%r8
	movq	%rax, %rcx
	jmp	.LBB5_38
.LBB5_36:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%r8d
	movl	%eax, %ecx
.LBB5_38:
	xorl	%ebx, %ebx
	.p2align	4, 0x90
.LBB5_39:                               # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%rdi
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r10d
	subl	%eax, %r10d
	orb	$48, %r10b
	movb	%r10b, -112(%rbp,%rbx)
	incq	%rbx
	addl	$16, %esi
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB5_39
# %bb.40:
	movslq	%ebx, %rcx
	movl	%r9d, %r9d
	cmpl	$16, %ecx
	jae	.LBB5_45
# %bb.41:
	movl	%r11d, %r15d
	movl	%r13d, %r11d
	movl	%r12d, %eax
	movq	%r9, %r14
	jmp	.LBB5_42
.LBB5_45:
	movl	%ecx, %r15d
	movl	%r15d, %edx
	andl	$-16, %edx
	movq	%r11, -80(%rbp)                 # 8-byte Spill
	leal	(%r11,%rdx), %eax
	movq	%rax, -48(%rbp)                 # 8-byte Spill
	movq	%r13, -72(%rbp)                 # 8-byte Spill
	leal	(%r13,%rdx), %r11d
	movq	%r12, -56(%rbp)                 # 8-byte Spill
	leal	(%r12,%rdx), %eax
	leaq	(%rdx,%r9), %r14
	subq	%rdx, %rcx
	leaq	(%r9,%rbp), %r13
	addq	$-272, %r13                     # imm = 0xFEF0
	movslq	%ebx, %r12
	leaq	(%r12,%rbp), %r10
	addq	$-128, %r10
	andl	$-16, %r12d
	negq	%r12
	xorl	%r9d, %r9d
	pxor	%xmm0, %xmm0
	.p2align	4, 0x90
.LBB5_46:                               # =>This Inner Loop Header: Depth=1
	movdqu	(%r10,%r9), %xmm1
	movdqa	%xmm1, %xmm2
	punpcklbw	%xmm0, %xmm2            # xmm2 = xmm2[0],xmm0[0],xmm2[1],xmm0[1],xmm2[2],xmm0[2],xmm2[3],xmm0[3],xmm2[4],xmm0[4],xmm2[5],xmm0[5],xmm2[6],xmm0[6],xmm2[7],xmm0[7]
	pshufd	$78, %xmm2, %xmm2               # xmm2 = xmm2[2,3,0,1]
	pshuflw	$27, %xmm2, %xmm2               # xmm2 = xmm2[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm2, %xmm2               # xmm2 = xmm2[0,1,2,3,7,6,5,4]
	punpckhbw	%xmm0, %xmm1            # xmm1 = xmm1[8],xmm0[8],xmm1[9],xmm0[9],xmm1[10],xmm0[10],xmm1[11],xmm0[11],xmm1[12],xmm0[12],xmm1[13],xmm0[13],xmm1[14],xmm0[14],xmm1[15],xmm0[15]
	pshufd	$78, %xmm1, %xmm1               # xmm1 = xmm1[2,3,0,1]
	pshuflw	$27, %xmm1, %xmm1               # xmm1 = xmm1[3,2,1,0,4,5,6,7]
	pshufhw	$27, %xmm1, %xmm1               # xmm1 = xmm1[0,1,2,3,7,6,5,4]
	packuswb	%xmm2, %xmm1
	movdqu	%xmm1, (%r13)
	addq	$16, %r13
	addq	$-16, %r9
	cmpq	%r9, %r12
	jne	.LBB5_46
# %bb.47:
	cmpq	%r15, %rdx
	movq	-48(%rbp), %r15                 # 8-byte Reload
	movq	-56(%rbp), %r12                 # 8-byte Reload
	jne	.LBB5_42
# %bb.48:
	movq	-80(%rbp), %rax                 # 8-byte Reload
	leal	(%rax,%rdx), %r15d
	decl	%r15d
	movq	-72(%rbp), %rax                 # 8-byte Reload
	leal	(%rax,%rdx), %r11d
	decl	%r11d
	leal	(%r12,%rdx), %ecx
	decl	%ecx
	jmp	.LBB5_49
.LBB5_42:
	leaq	(%r14,%rbp), %rdx
	addq	$-272, %rdx                     # imm = 0xFEF0
	movl	$1, %r10d
	subl	%r12d, %r10d
	addq	%r14, %r10
	subq	%rbx, %r10
	leaq	-112(%rbp), %r9
	addq	%rcx, %r9
	decq	%r9
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB5_43:                               # =>This Inner Loop Header: Depth=1
	movzbl	(%r9), %ebx
	movb	%bl, (%rdx)
	decl	%ecx
	incq	%rdx
	decq	%r9
	cmpl	%ecx, %r10d
	jne	.LBB5_43
# %bb.44:
	notl	%ecx
	addl	%ecx, %r15d
	addl	%ecx, %r11d
	addl	%eax, %ecx
.LBB5_49:
	movslq	%ecx, %rax
	movabsq	$7233171466369592608, %rcx      # imm = 0x646163202C736D20
	movq	%rcx, -272(%rbp,%rax)
	movw	$30066, -264(%rbp,%rax)         # imm = 0x7572
	movb	$32, -262(%rbp,%rax)
	movq	m_cadru(%rip), %rax
	movq	%rax, %rcx
	orq	%r8, %rcx
	shrq	$32, %rcx
	je	.LBB5_50
# %bb.51:
	xorl	%edx, %edx
	divq	%r8
	movq	%rax, %rcx
	jmp	.LBB5_52
.LBB5_50:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%r8d
	movl	%eax, %ecx
.LBB5_52:
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB5_53:                               # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%rdi
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r9d
	subl	%eax, %r9d
	orb	$48, %r9b
	movb	%r9b, -112(%rbp,%r8)
	incq	%r8
	addl	$16, %esi
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB5_53
# %bb.54:
	movslq	%r8d, %rax
	movslq	%r11d, %r9
	cmpq	$32, %r8
	jae	.LBB5_58
# %bb.55:
	movl	%r15d, %ecx
	movq	%r9, %rdi
	jmp	.LBB5_56
.LBB5_58:
	movq	%r8, %rdx
	andq	$-32, %rdx
	leal	(%r15,%rdx), %ecx
	leaq	(%rdx,%r9), %rdi
	subq	%rdx, %rax
	leaq	-272(%rbp), %r10
	addq	%r9, %r10
	addq	$16, %r10
	movslq	%r8d, %r9
	leaq	(%r9,%rbp), %r11
	addq	$-128, %r11
	movq	%rdx, %rbx
	negq	%rbx
	xorl	%r14d, %r14d
	pxor	%xmm0, %xmm0
	.p2align	4, 0x90
.LBB5_59:                               # =>This Inner Loop Header: Depth=1
	movdqu	-16(%r11,%r14), %xmm1
	movdqu	(%r11,%r14), %xmm2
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
	movdqu	%xmm2, -16(%r10)
	movdqu	%xmm1, (%r10)
	addq	$32, %r10
	addq	$-32, %r14
	cmpq	%r14, %rbx
	jne	.LBB5_59
# %bb.60:
	cmpq	%rdx, %r8
	jne	.LBB5_56
# %bb.61:
	leal	(%rdx,%r15), %eax
	decl	%eax
	jmp	.LBB5_62
.LBB5_56:
	leaq	(%rdi,%rbp), %rdx
	addq	$-272, %rdx                     # imm = 0xFEF0
	leaq	-1(%rax), %rdi
	addl	%ecx, %eax
	decl	%eax
	movq	%rdi, %rcx
	.p2align	4, 0x90
.LBB5_57:                               # =>This Inner Loop Header: Depth=1
	movzbl	-112(%rbp,%rdi), %r8d
	movb	%r8b, (%rdx)
	incq	%rdx
	decq	%rcx
	testl	%edi, %edi
	movq	%rcx, %rdi
	jne	.LBB5_57
.LBB5_62:
	movslq	%eax, %rcx
	movw	$27936, -272(%rbp,%rcx)         # imm = 0x6D20
	leal	3(%rcx), %eax
	movb	$115, -270(%rbp,%rcx)
	cltq
	movb	$0, -272(%rbp,%rax)
	movq	glpix(%rip), %rax
	movq	%rax, -120(%rbp)                # 8-byte Spill
	movzbl	-272(%rbp), %edi
	testb	%dil, %dil
	je	.LBB5_78
# %bb.63:
	addq	$2, %rcx
	notl	%ecx
	movl	ina(%rip), %edx
	addl	$-26, %edx
	movslq	lat(%rip), %rax
	shll	$4, %ecx
	addl	%eax, %ecx
	addl	$-8, %ecx
	movslq	%edx, %rdx
	movslq	%ecx, %rcx
	movl	%eax, %r8d
	subl	%esi, %r8d
	movslq	%r8d, %r8
	leaq	1(%r8), %r11
	notq	%r8
	imulq	%rax, %rdx
	leaq	(,%rcx,4), %rsi
	leaq	(%rsi,%rdx,4), %rbx
	addq	-120(%rbp), %rbx                # 8-byte Folded Reload
	leaq	(,%rax,4), %r9
	leaq	1(%rcx), %r10
	leaq	-272(%rbp), %rdx
	xorl	%r13d, %r13d
	movdqa	.LCPI5_0(%rip), %xmm0           # xmm0 = [0,1,2,3]
	movdqa	.LCPI5_1(%rip), %xmm1           # xmm1 = [1065353216,1065353216,1065353216,1065353216]
	pxor	%xmm2, %xmm2
	movdqa	.LCPI5_2(%rip), %xmm3           # xmm3 = [255,255,255,0,255,255,255,0,255,255,255,0,255,255,255,0]
	movdqa	.LCPI5_3(%rip), %xmm4           # xmm4 = [4,4,4,4]
	movq	%r8, -160(%rbp)                 # 8-byte Spill
	movq	%r11, -152(%rbp)                # 8-byte Spill
	xorl	%esi, %esi
	jmp	.LBB5_64
	.p2align	4, 0x90
.LBB5_77:                               #   in Loop: Header=BB5_64 Depth=1
	addq	$16, %rcx
	movq	-80(%rbp), %rdx                 # 8-byte Reload
	movzbl	1(%rdx), %edi
	incq	%rdx
	movq	-168(%rbp), %rsi                # 8-byte Reload
	incq	%rsi
	movq	-56(%rbp), %rbx                 # 8-byte Reload
	addq	$64, %rbx
	movq	-176(%rbp), %r11                # 8-byte Reload
	addq	$16, %r11
	movq	-72(%rbp), %r8                  # 8-byte Reload
	addq	$-16, %r8
	addq	$16, %r10
	testb	%dil, %dil
	je	.LBB5_78
.LBB5_64:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_65 Depth 2
                                        #       Child Loop BB5_72 Depth 3
                                        #       Child Loop BB5_74 Depth 3
	movq	%rdx, -80(%rbp)                 # 8-byte Spill
	cmpq	%rax, %r11
	movq	%rax, %r12
	movq	%r11, -176(%rbp)                # 8-byte Spill
	cmovgq	%r11, %r12
	movq	%r8, -72(%rbp)                  # 8-byte Spill
	addq	%r8, %r12
	cmpq	$15, %r12
	movl	$15, %edx
	cmovaeq	%rdx, %r12
	incl	%r12d
	andl	$28, %r12d
	movq	%rsi, -168(%rbp)                # 8-byte Spill
	movq	%rsi, %rdx
	shlq	$4, %rdx
	movq	-152(%rbp), %rsi                # 8-byte Reload
	addq	%rdx, %rsi
	cmpq	%rax, %rsi
	cmovleq	%rax, %rsi
	movq	-160(%rbp), %r15                # 8-byte Reload
	subq	%rdx, %r15
	addq	%rsi, %r15
	cmpq	$15, %r15
	movl	$15, %esi
	cmovbq	%r15, %rsi
	incq	%rsi
	andb	$127, %dil
	movzbl	%dil, %edx
	movq	%rdx, -48(%rbp)                 # 8-byte Spill
	movl	%esi, %r8d
	andl	$28, %r8d
	movq	%rbx, -56(%rbp)                 # 8-byte Spill
	movq	%rbx, %r11
	xorl	%edx, %edx
	jmp	.LBB5_65
	.p2align	4, 0x90
.LBB5_76:                               #   in Loop: Header=BB5_65 Depth=2
	incq	%rdx
	addq	%r9, %r11
	cmpq	$18, %rdx
	je	.LBB5_77
.LBB5_65:                               #   Parent Loop BB5_64 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB5_72 Depth 3
                                        #       Child Loop BB5_74 Depth 3
	xorl	%ebx, %ebx
	testl	%edx, %edx
	je	.LBB5_68
# %bb.66:                               #   in Loop: Header=BB5_65 Depth=2
	cmpl	$17, %edx
	je	.LBB5_68
# %bb.67:                               #   in Loop: Header=BB5_65 Depth=2
	leal	-1(%rdx), %ebx
	shrl	%ebx
	movq	-48(%rbp), %rdi                 # 8-byte Reload
	movzbl	font8(%rbx,%rdi,8), %ebx
.LBB5_68:                               #   in Loop: Header=BB5_65 Depth=2
	cmpq	%rax, %rcx
	jge	.LBB5_76
# %bb.69:                               #   in Loop: Header=BB5_65 Depth=2
	movzbl	%bl, %ebx
	cmpq	$3, %r15
	jae	.LBB5_71
# %bb.70:                               #   in Loop: Header=BB5_65 Depth=2
	xorl	%r14d, %r14d
	jmp	.LBB5_74
	.p2align	4, 0x90
.LBB5_71:                               #   in Loop: Header=BB5_65 Depth=2
	movd	%ebx, %xmm5
	pshufd	$0, %xmm5, %xmm5                # xmm5 = xmm5[0,0,0,0]
	xorl	%r14d, %r14d
	movdqa	%xmm0, %xmm6
	.p2align	4, 0x90
.LBB5_72:                               #   Parent Loop BB5_64 Depth=1
                                        #     Parent Loop BB5_65 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movdqa	%xmm6, %xmm7
	psrld	$1, %xmm7
	pslld	$23, %xmm7
	paddd	%xmm1, %xmm7
	cvttps2dq	%xmm7, %xmm7
	pand	%xmm5, %xmm7
	pcmpgtd	%xmm2, %xmm7
	pand	%xmm3, %xmm7
	movdqu	%xmm7, (%r11,%r14,4)
	addq	$4, %r14
	paddd	%xmm4, %xmm6
	cmpq	%r14, %r12
	jne	.LBB5_72
# %bb.73:                               #   in Loop: Header=BB5_65 Depth=2
	movq	%r8, %r14
	cmpq	%r8, %rsi
	je	.LBB5_76
	.p2align	4, 0x90
.LBB5_74:                               #   Parent Loop BB5_64 Depth=1
                                        #     Parent Loop BB5_65 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	%r14d, %edi
	shrl	%edi
	btl	%edi, %ebx
	movl	$16777215, %edi                 # imm = 0xFFFFFF
	cmovael	%r13d, %edi
	movl	%edi, (%r11,%r14,4)
	cmpq	$14, %r14
	ja	.LBB5_76
# %bb.75:                               #   in Loop: Header=BB5_74 Depth=3
	leaq	(%r10,%r14), %rdi
	incq	%r14
	cmpq	%rax, %rdi
	jl	.LBB5_74
	jmp	.LBB5_76
.LBB5_78:
	movq	-136(%rbp), %r12                # 8-byte Reload
	movq	-128(%rbp), %r13                # 8-byte Reload
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	movq	-120(%rbp), %rdi                # 8-byte Reload
.LBB5_79:
	callq	pe_ecran
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	subq	-144(%rbp), %r13                # 8-byte Folded Reload
	addq	%rbx, %r13
	movq	%r13, m_gl(%rip)
	movq	%rax, %rcx
	subq	%rbx, %rcx
	movq	%rcx, m_cop(%rip)
	movq	m_ult(%rip), %rcx
	testq	%rcx, %rcx
	je	.LBB5_81
# %bb.80:
	movq	%rax, %rdx
	subq	%rcx, %rdx
	movq	%rdx, m_cadru(%rip)
.LBB5_81:
	movq	%rax, m_ult(%rip)
.LBB5_113:
	movq	%r12, %rax
	addq	$232, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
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
	.globl	irq_c                           # -- Begin function irq_c
	.p2align	4, 0x90
	.type	irq_c,@function
irq_c:                                  # @irq_c
# %bb.0:
	movq	%rdi, %rsi
	cmpq	$31, %rdi
	ja	.LBB10_3
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$.L.str, %edi
                                        # kill: def $esi killed $esi killed $rsi
	xorl	%eax, %eax
	callq	printf
	popq	%rbp
	.p2align	4, 0x90
.LBB10_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB10_2
.LBB10_3:
	incl	nirq(%rip)
	cmpq	$44, %rsi
	je	.LBB10_5
# %bb.4:
	cmpq	$33, %rsi
	jne	.LBB10_21
.LBB10_5:
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB10_21
# %bb.6:
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	jne	.LBB10_7
# %bb.8:
	movzbl	rkw(%rip), %ecx
	leal	1(%rcx), %edx
	movb	%dl, rkw(%rip)
	movb	%al, rk(%rcx)
	jmp	.LBB10_9
.LBB10_7:
	movzbl	rmw(%rip), %ecx
	movb	%al, rm(%rcx)
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	movq	%rax, rmt(,%rcx,8)
	incb	rmw(%rip)
.LBB10_9:
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB10_21
# %bb.10:
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	jne	.LBB10_11
# %bb.12:
	movzbl	rkw(%rip), %ecx
	leal	1(%rcx), %edx
	movb	%dl, rkw(%rip)
	movb	%al, rk(%rcx)
	jmp	.LBB10_13
.LBB10_11:
	movzbl	rmw(%rip), %ecx
	movb	%al, rm(%rcx)
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	movq	%rax, rmt(,%rcx,8)
	incb	rmw(%rip)
.LBB10_13:
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB10_21
# %bb.14:
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	jne	.LBB10_15
# %bb.16:
	movzbl	rkw(%rip), %ecx
	leal	1(%rcx), %edx
	movb	%dl, rkw(%rip)
	movb	%al, rk(%rcx)
	jmp	.LBB10_17
.LBB10_15:
	movzbl	rmw(%rip), %ecx
	movb	%al, rm(%rcx)
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	movq	%rax, rmt(,%rcx,8)
	incb	rmw(%rip)
.LBB10_17:
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB10_21
# %bb.18:
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	jne	.LBB10_19
# %bb.20:
	movzbl	rkw(%rip), %ecx
	leal	1(%rcx), %edx
	movb	%dl, rkw(%rip)
	movb	%al, rk(%rcx)
	jmp	.LBB10_21
.LBB10_19:
	movzbl	rmw(%rip), %ecx
	movb	%al, rm(%rcx)
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	movq	%rax, rmt(,%rcx,8)
	incb	rmw(%rip)
.LBB10_21:
	cmpq	$40, %rsi
	jb	.LBB10_23
# %bb.22:
	movb	$32, %al
	#APP
	outb	%al, $160
	#NO_APP
.LBB10_23:
	movb	$32, %al
	#APP
	outb	%al, $32
	#NO_APP
	retq
.Lfunc_end10:
	.size	irq_c, .Lfunc_end10-irq_c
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
	je	.LBB11_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB11_2:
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
.Lfunc_end11:
	.size	printf, .Lfunc_end11-printf
                                        # -- End function
	.globl	getenv                          # -- Begin function getenv
	.p2align	4, 0x90
	.type	getenv,@function
getenv:                                 # @getenv
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpb	$69, (%rdi)
	jne	.LBB12_4
# %bb.1:
	cmpb	$85, 1(%rdi)
	jne	.LBB12_4
# %bb.2:
	xorl	%eax, %eax
	cmpb	$69, 5(%rdi)
	movl	$.L.str.1, %ecx
	cmoveq	%rcx, %rax
	popq	%rbp
	retq
.LBB12_4:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end12:
	.size	getenv, .Lfunc_end12-getenv
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function open
.LCPI13_0:
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	0                               # 0x0
.LCPI13_1:
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	0                               # 0x0
	.short	65535                           # 0xffff
.LCPI13_2:
	.quad	156130651668480                 # 0x8e0000080000
	.quad	156130651668480                 # 0x8e0000080000
	.text
	.globl	open
	.p2align	4, 0x90
	.type	open,@function
open:                                   # @open
# %bb.0:
	movq	$-1, %rcx
	.p2align	4, 0x90
.LBB13_1:                               # =>This Inner Loop Header: Depth=1
	cmpb	$0, 1(%rdi,%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB13_1
# %bb.2:
	cmpq	$4, %rcx
	jb	.LBB13_94
# %bb.3:
	cmpb	$46, -3(%rdi,%rcx)
	jne	.LBB13_94
# %bb.4:
	movzbl	-2(%rdi,%rcx), %eax
	cmpl	$105, %eax
	je	.LBB13_93
# %bb.5:
	cmpl	$102, %eax
	jne	.LBB13_94
# %bb.6:
	cmpb	$98, -1(%rdi,%rcx)
	jne	.LBB13_94
# %bb.7:
	movl	$3, %eax
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB13_95
# %bb.8:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB13_9
# %bb.10:
	movb	$1, ecran_activ(%rip)
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	je	.LBB13_16
# %bb.11:
	movslq	pas(%rip), %rax
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	leaq	(%rdi,%rcx,4), %rsi
	movabsq	$68719476736, %rax              # imm = 0x1000000000
	cmpq	%rax, %rsi
	ja	.LBB13_16
# %bb.12:
	movl	$631, %ecx                      # imm = 0x277
	#APP
	rdmsr
	#NO_APP
	andl	$-65281, %eax                   # imm = 0xFFFF00FF
	orl	$256, %eax                      # imm = 0x100
	#APP
	wrmsr
	#NO_APP
	movq	%rdi, %rax
	andq	$-2097152, %rax                 # imm = 0xFFE00000
	cmpq	%rsi, %rax
	jae	.LBB13_15
# %bb.13:
	shrq	$21, %rdi
	leaq	pd0(,%rdi,8), %rcx
.LBB13_14:                              # =>This Inner Loop Header: Depth=1
	movq	(%rcx), %rdx
	andq	$-25, %rdx
	orq	$8, %rdx
	movq	%rdx, (%rcx)
	#APP
	invlpg	(%rax)
	#NO_APP
	addq	$2097152, %rax                  # imm = 0x200000
	addq	$8, %rcx
	cmpq	%rsi, %rax
	jb	.LBB13_14
.LBB13_15:
	#APP
	wbinvd
	#NO_APP
.LBB13_16:
	cmpb	$0, ps2_gata(%rip)
	jne	.LBB13_81
# %bb.17:
	movb	$1, ps2_gata(%rip)
	#APP
	cli
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_18:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_20
# %bb.19:                               #   in Loop: Header=BB13_18 Depth=1
	testb	%dl, %dl
	je	.LBB13_18
.LBB13_20:
	movb	$-83, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_21:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_23
# %bb.22:                               #   in Loop: Header=BB13_21 Depth=1
	testb	%dl, %dl
	je	.LBB13_21
.LBB13_23:
	movb	$-89, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$64, %ecx
.LBB13_24:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB13_25
# %bb.96:                               #   in Loop: Header=BB13_24 Depth=1
	#APP
	inb	$96, %al
	#NO_APP
	decl	%ecx
	jne	.LBB13_24
.LBB13_25:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_26:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_28
# %bb.27:                               #   in Loop: Header=BB13_26 Depth=1
	testb	%dl, %dl
	je	.LBB13_26
.LBB13_28:
	movb	$32, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$200000, %ecx                   # imm = 0x30D40
.LBB13_29:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_32
# %bb.30:                               #   in Loop: Header=BB13_29 Depth=1
	decl	%ecx
	jne	.LBB13_29
# %bb.31:
	movl	$-1, ps2_cfg0(%rip)
	movl	$71, %ecx
	jmp	.LBB13_33
.LBB13_93:
	movl	$4, %eax
	cmpb	$110, -1(%rdi,%rcx)
	je	.LBB13_95
.LBB13_94:
	movl	$-1, %eax
.LBB13_95:
	retq
.LBB13_9:
	movl	$-1, %eax
	jmp	.LBB13_92
.LBB13_32:
	#APP
	inb	$96, %al
	#NO_APP
	movzbl	%al, %ecx
	movl	%ecx, ps2_cfg0(%rip)
	andl	$-116, %ecx
	orl	$67, %ecx
.LBB13_33:
	movl	$99999, %edx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_34:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %edx
	setb	%sil
	testb	$2, %al
	je	.LBB13_36
# %bb.35:                               #   in Loop: Header=BB13_34 Depth=1
	testb	%sil, %sil
	je	.LBB13_34
.LBB13_36:
	movb	$96, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %edx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_37:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %edx
	setb	%sil
	testb	$2, %al
	je	.LBB13_39
# %bb.38:                               #   in Loop: Header=BB13_37 Depth=1
	testb	%sil, %sil
	je	.LBB13_37
.LBB13_39:
	movl	%ecx, %eax
	#APP
	outb	%al, $96
	#NO_APP
	movl	%ecx, ps2_cfg1(%rip)
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_40:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_42
# %bb.41:                               #   in Loop: Header=BB13_40 Depth=1
	testb	%dl, %dl
	je	.LBB13_40
.LBB13_42:
	movb	$-82, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_43:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_45
# %bb.44:                               #   in Loop: Header=BB13_43 Depth=1
	testb	%dl, %dl
	je	.LBB13_43
.LBB13_45:
	movb	$-88, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_46:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_48
# %bb.47:                               #   in Loop: Header=BB13_46 Depth=1
	testb	%dl, %dl
	je	.LBB13_46
.LBB13_48:
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$200000, %ecx                   # imm = 0x30D40
.LBB13_50:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_51
# %bb.49:                               #   in Loop: Header=BB13_50 Depth=1
	decl	%ecx
	jne	.LBB13_50
	jmp	.LBB13_52
.LBB13_51:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_52:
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
.LBB13_53:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_55
# %bb.54:                               #   in Loop: Header=BB13_53 Depth=1
	testb	%dl, %dl
	je	.LBB13_53
.LBB13_55:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_56:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_58
# %bb.57:                               #   in Loop: Header=BB13_56 Depth=1
	testb	%dl, %dl
	je	.LBB13_56
.LBB13_58:
	movb	$-10, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB13_60:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_61
# %bb.59:                               #   in Loop: Header=BB13_60 Depth=1
	decl	%ecx
	jne	.LBB13_60
	jmp	.LBB13_62
.LBB13_61:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_62:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_63:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_65
# %bb.64:                               #   in Loop: Header=BB13_63 Depth=1
	testb	%dl, %dl
	je	.LBB13_63
.LBB13_65:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_66:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_68
# %bb.67:                               #   in Loop: Header=BB13_66 Depth=1
	testb	%dl, %dl
	je	.LBB13_66
.LBB13_68:
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB13_70:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_71
# %bb.69:                               #   in Loop: Header=BB13_70 Depth=1
	decl	%ecx
	jne	.LBB13_70
	jmp	.LBB13_72
.LBB13_71:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_72:
	movl	$64, %ecx
.LBB13_73:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB13_74
# %bb.97:                               #   in Loop: Header=BB13_73 Depth=1
	#APP
	inb	$96, %al
	#NO_APP
	decl	%ecx
	jne	.LBB13_73
.LBB13_74:
	movl	mx(%rip), %eax
	movl	%eax, inbuf+4(%rip)
	movl	my(%rip), %eax
	movl	%eax, inbuf+8(%rip)
	movl	ps2_cfg0(%rip), %esi
	movl	ps2_cfg1(%rip), %edx
	movl	$.L.str.17, %edi
	xorl	%eax, %eax
	callq	printf
	movq	$-160, %rax
	movabsq	$156130651668480, %rcx          # imm = 0x8E0000080000
	jmp	.LBB13_75
	.p2align	4, 0x90
.LBB13_77:                              #   in Loop: Header=BB13_75 Depth=1
	addq	$8, %rax
	je	.LBB13_78
.LBB13_75:                              # =>This Inner Loop Header: Depth=1
	cmpq	$-40, %rax
	je	.LBB13_77
# %bb.76:                               #   in Loop: Header=BB13_75 Depth=1
	movq	.L__const.intreruperi.e+160(%rax), %rdx
	movzwl	%dx, %esi
	movl	%edx, %edi
	andl	$-65536, %edi                   # imm = 0xFFFF0000
	shlq	$32, %rdi
	orq	%rsi, %rdi
	orq	%rcx, %rdi
	movq	%rdi, idt+320(%rax,%rax)
	shrq	$32, %rdx
	movq	%rdx, idt+328(%rax,%rax)
	jmp	.LBB13_77
.LBB13_78:
	movdqa	.L__const.intreruperi.p(%rip), %xmm3
	movdqa	.LCPI13_0(%rip), %xmm0          # xmm0 = [65535,0,0,0,65535,0,0,0]
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	movdqa	.LCPI13_1(%rip), %xmm1          # xmm1 = [0,0,0,65535,0,0,0,65535]
	pand	%xmm1, %xmm5
	movdqa	.LCPI13_2(%rip), %xmm2          # xmm2 = [156130651668480,156130651668480]
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+528(%rip)
	movdqa	%xmm5, idt+512(%rip)
	movdqa	.L__const.intreruperi.p+16(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+560(%rip)
	movdqa	%xmm5, idt+544(%rip)
	movdqa	.L__const.intreruperi.p+32(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+592(%rip)
	movdqa	%xmm5, idt+576(%rip)
	movdqa	.L__const.intreruperi.p+48(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+624(%rip)
	movdqa	%xmm5, idt+608(%rip)
	movdqa	.L__const.intreruperi.p+64(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+656(%rip)
	movdqa	%xmm5, idt+640(%rip)
	movdqa	.L__const.intreruperi.p+80(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+688(%rip)
	movdqa	%xmm5, idt+672(%rip)
	movdqa	.L__const.intreruperi.p+96(%rip), %xmm3
	movdqa	%xmm3, %xmm4
	pand	%xmm0, %xmm4
	movdqa	%xmm3, %xmm5
	psllq	$32, %xmm5
	pand	%xmm1, %xmm5
	por	%xmm2, %xmm4
	por	%xmm5, %xmm4
	psrlq	$32, %xmm3
	movdqa	%xmm4, %xmm5
	punpcklqdq	%xmm3, %xmm5            # xmm5 = xmm5[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm4            # xmm4 = xmm4[1],xmm3[1]
	movdqa	%xmm4, idt+720(%rip)
	movdqa	%xmm5, idt+704(%rip)
	movdqa	.L__const.intreruperi.p+112(%rip), %xmm3
	pand	%xmm3, %xmm0
	movdqa	%xmm3, %xmm4
	psllq	$32, %xmm4
	pand	%xmm1, %xmm4
	por	%xmm2, %xmm0
	por	%xmm4, %xmm0
	psrlq	$32, %xmm3
	movdqa	%xmm0, %xmm1
	punpcklqdq	%xmm3, %xmm1            # xmm1 = xmm1[0],xmm3[0]
	punpckhqdq	%xmm3, %xmm0            # xmm0 = xmm0[1],xmm3[1]
	movdqa	%xmm0, idt+752(%rip)
	movdqa	%xmm1, idt+736(%rip)
	movzwl	.L__const.intreruperi.r+8(%rip), %eax
	movw	%ax, -8(%rbp)
	movq	.L__const.intreruperi.r(%rip), %rax
	movq	%rax, -16(%rbp)
	#APP
	lidtq	-16(%rbp)
	#NO_APP
	movb	$17, %al
	#APP
	outb	%al, $32
	#NO_APP
	#APP
	outb	%al, $160
	#NO_APP
	movb	$32, %al
	#APP
	outb	%al, $33
	#NO_APP
	movb	$40, %al
	#APP
	outb	%al, $161
	#NO_APP
	movb	$4, %al
	#APP
	outb	%al, $33
	#NO_APP
	movb	$2, %al
	#APP
	outb	%al, $161
	#NO_APP
	movb	$1, %al
	#APP
	outb	%al, $33
	#NO_APP
	#APP
	outb	%al, $161
	#NO_APP
	movb	$-7, %al
	#APP
	outb	%al, $33
	#NO_APP
	movb	$-17, %al
	#APP
	outb	%al, $161
	#NO_APP
	movl	$27, %ecx
	#APP
	rdmsr
	#NO_APP
                                        # kill: def $eax killed $eax def $rax
	testl	$2048, %eax                     # imm = 0x800
	je	.LBB13_80
# %bb.79:
	andl	$-4096, %eax                    # imm = 0xF000
	orl	$256, 240(%rax)                 # imm = 0x100
	movl	$1792, 848(%rax)                # imm = 0x700
	movl	$0, 128(%rax)
.LBB13_80:
	#APP
	sti
	#NO_APP
.LBB13_81:
	cmpq	$0, tsc_ms(%rip)
	movl	$3, %eax
	jne	.LBB13_85
# %bb.82:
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
.LBB13_83:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB13_83
# %bb.84:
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
.LBB13_85:
	cmpb	$0, snd_ok(%rip)
	jne	.LBB13_91
# %bb.86:
	movl	$Sunet1.Porneste, %ecx
	testq	%rcx, %rcx
	je	.LBB13_91
# %bb.87:
	movl	$Sunet1.buf, %ecx
	testq	%rcx, %rcx
	je	.LBB13_91
# %bb.88:
	movl	$.L.str.18, %edi
	movl	$1, %esi
	callq	arg
	movl	%eax, %ecx
	movl	$3, %eax
	testl	%ecx, %ecx
	je	.LBB13_91
# %bb.89:
	callq	Sunet1.Porneste
	movl	%eax, %ecx
	movl	$3, %eax
	testb	%cl, %cl
	je	.LBB13_91
# %bb.90:
	movb	$1, snd_ok(%rip)
	movl	$1398099506, inbuf+80(%rip)     # imm = 0x53554E32
	movl	$48000, inbuf+92(%rip)          # imm = 0xBB80
.LBB13_91:
	movl	lat(%rip), %ecx
	movl	%ecx, fbhdr+4(%rip)
	movl	ina(%rip), %ecx
	movl	%ecx, fbhdr+8(%rip)
	movabsq	$4294967296, %rcx               # imm = 0x100000000
	movq	%rcx, fbhdr+12(%rip)
	movl	$0, fbhdr+20(%rip)
.LBB13_92:
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end13:
	.size	open, .Lfunc_end13-open
                                        # -- End function
	.globl	lseek                           # -- Begin function lseek
	.p2align	4, 0x90
	.type	lseek,@function
lseek:                                  # @lseek
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpl	$4, %edi
	je	.LBB14_1
# %bb.2:
	cmpl	$3, %edi
	jne	.LBB14_4
# %bb.3:
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	leaq	32(,%rcx,4), %rax
	popq	%rbp
	retq
.LBB14_1:
	movl	$4096, %eax                     # imm = 0x1000
	popq	%rbp
	retq
.LBB14_4:
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end14:
	.size	lseek, .Lfunc_end14-lseek
                                        # -- End function
	.globl	mmap                            # -- Begin function mmap
	.p2align	4, 0x90
	.type	mmap,@function
mmap:                                   # @mmap
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpl	$3, %r8d
	je	.LBB15_1
# %bb.2:
	cmpl	$4, %r8d
	jne	.LBB15_4
# %bb.3:
	movl	$inbuf, %eax
	popq	%rbp
	retq
.LBB15_1:
	movl	$fbhdr, %eax
	popq	%rbp
	retq
.LBB15_4:
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end15:
	.size	mmap, .Lfunc_end15-mmap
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
.Lfunc_end16:
	.size	munmap, .Lfunc_end16-munmap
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
.Lfunc_end17:
	.size	close, .Lfunc_end17-close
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
	jne	.LBB18_4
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
.LBB18_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB18_2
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
.LBB18_4:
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
	je	.LBB18_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	jmp	.LBB18_7
.LBB18_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
.LBB18_7:
	movl	%edi, %r14d
	addq	%rax, %r14
	movl	$1000, %r15d                    # imm = 0x3E8
	jmp	.LBB18_8
	.p2align	4, 0x90
.LBB18_13:                              #   in Loop: Header=BB18_8 Depth=1
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
	cmpq	%r14, %rax
	jae	.LBB18_16
.LBB18_8:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB18_10 Depth 2
	callq	intrare
	callq	sunet_pas
	callq	retea
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB18_12
# %bb.9:                                #   in Loop: Header=BB18_8 Depth=1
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
.LBB18_10:                              #   Parent Loop BB18_8 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB18_10
# %bb.11:                               #   in Loop: Header=BB18_8 Depth=1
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
.LBB18_12:                              #   in Loop: Header=BB18_8 Depth=1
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
	je	.LBB18_13
# %bb.14:                               #   in Loop: Header=BB18_8 Depth=1
	xorl	%edx, %edx
	divq	%rcx
	cmpq	%r14, %rax
	jb	.LBB18_8
.LBB18_16:
	xorl	%edi, %edi
	callq	fat_scrie_tot
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end18:
	.size	usleep, .Lfunc_end18-usleep
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function intrare
	.type	intrare,@function
intrare:                                # @intrare
# %bb.0:
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB19_9
# %bb.1:
	#APP
	cli
	#NO_APP
	movl	$8, %esi
	jmp	.LBB19_3
	.p2align	4, 0x90
.LBB19_2:                               #   in Loop: Header=BB19_3 Depth=1
	movzbl	rkw(%rip), %ecx
	leal	1(%rcx), %edx
	movb	%dl, rkw(%rip)
	movb	%al, rk(%rcx)
	decl	%esi
	je	.LBB19_6
.LBB19_3:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB19_6
# %bb.4:                                #   in Loop: Header=BB19_3 Depth=1
	movl	%eax, %ecx
	#APP
	inb	$96, %al
	#NO_APP
	testb	$32, %cl
	je	.LBB19_2
# %bb.5:                                #   in Loop: Header=BB19_3 Depth=1
	movzbl	rmw(%rip), %ecx
	movb	%al, rm(%rcx)
	#APP
	rdtsc
	#NO_APP
                                        # kill: def $edx killed $edx def $rdx
	shlq	$32, %rdx
	movl	%eax, %eax
	orq	%rdx, %rax
	movzbl	rmw(%rip), %ecx
	movq	%rax, rmt(,%rcx,8)
	incb	rmw(%rip)
	decl	%esi
	jne	.LBB19_3
.LBB19_6:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$40, %rsp
	#APP
	sti
	#NO_APP
	movzbl	rkr(%rip), %eax
	cmpb	rkw(%rip), %al
	jne	.LBB19_10
.LBB19_7:
	movl	mn(%rip), %ecx
	movq	mt_ultim(%rip), %rdi
	movl	mx(%rip), %edx
	movl	my(%rip), %esi
	movl	mjos(%rip), %r12d
	movl	inbuf+12(%rip), %eax
	movzbl	rmr(%rip), %r8d
	cmpb	rmw(%rip), %r8b
	jne	.LBB19_49
.LBB19_8:
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB19_9:
	retq
.LBB19_10:
	movl	$kb_mic, %ebx
	jmp	.LBB19_13
	.p2align	4, 0x90
.LBB19_11:                              #   in Loop: Header=BB19_13 Depth=1
	movb	$1, kb_e0(%rip)
.LBB19_12:                              #   in Loop: Header=BB19_13 Depth=1
	incb	rkr(%rip)
	movzbl	rkr(%rip), %eax
	cmpb	rkw(%rip), %al
	je	.LBB19_7
.LBB19_13:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB19_27 Depth 2
	movzbl	rkr(%rip), %eax
	movzbl	rk(%rax), %ecx
	cmpl	$224, %ecx
	je	.LBB19_11
# %bb.14:                               #   in Loop: Header=BB19_13 Depth=1
	movl	%ecx, %eax
	andl	$127, %eax
	movzbl	kb_e0(%rip), %edx
	movb	$0, kb_e0(%rip)
	testb	%dl, %dl
	je	.LBB19_17
# %bb.15:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$56, %eax
	je	.LBB19_21
# %bb.16:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$29, %eax
	je	.LBB19_20
	jmp	.LBB19_22
	.p2align	4, 0x90
.LBB19_17:                              #   in Loop: Header=BB19_13 Depth=1
	leal	-29(%rax), %esi
	cmpl	$27, %esi
	ja	.LBB19_22
# %bb.18:                               #   in Loop: Header=BB19_13 Depth=1
	jmpq	*.LJTI19_0(,%rsi,8)
.LBB19_19:                              #   in Loop: Header=BB19_13 Depth=1
	shrl	$7, %ecx
	xorl	$1, %ecx
	movl	%ecx, kb_shift(%rip)
	jmp	.LBB19_12
.LBB19_20:                              #   in Loop: Header=BB19_13 Depth=1
	shrl	$7, %ecx
	xorl	$1, %ecx
	movl	%ecx, kb_ctrl(%rip)
	jmp	.LBB19_12
.LBB19_21:                              #   in Loop: Header=BB19_13 Depth=1
	shrl	$7, %ecx
	xorl	$1, %ecx
	movl	%ecx, kb_alt(%rip)
	jmp	.LBB19_12
.LBB19_22:                              #   in Loop: Header=BB19_13 Depth=1
	testb	%cl, %cl
	js	.LBB19_12
# %bb.23:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$83, %eax
	jne	.LBB19_30
# %bb.24:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$0, kb_ctrl(%rip)
	je	.LBB19_30
# %bb.25:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$0, kb_alt(%rip)
	je	.LBB19_30
# %bb.26:                               #   in Loop: Header=BB19_13 Depth=1
	movl	$1, %edi
	callq	fat_scrie_tot
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB19_27:                              #   Parent Loop BB19_13 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB19_29
# %bb.28:                               #   in Loop: Header=BB19_27 Depth=2
	testb	%dl, %dl
	je	.LBB19_27
.LBB19_29:                              #   in Loop: Header=BB19_13 Depth=1
	movb	$-2, %al
	#APP
	outb	%al, $100
	#NO_APP
	movw	$0, -56(%rbp)
	movq	$0, -64(%rbp)
	#APP
	lidtq	-64(%rbp)
	int3
	#NO_APP
	jmp	.LBB19_12
.LBB19_30:                              #   in Loop: Header=BB19_13 Depth=1
	testb	%dl, %dl
	je	.LBB19_34
# %bb.31:                               #   in Loop: Header=BB19_13 Depth=1
	leal	-72(%rax), %ecx
	cmpl	$8, %ecx
	ja	.LBB19_38
# %bb.32:                               #   in Loop: Header=BB19_13 Depth=1
	jmpq	*.LJTI19_1(,%rcx,8)
.LBB19_33:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1019, inbuf+60(%rip)           # imm = 0x3FB
	jmp	.LBB19_48
.LBB19_34:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$28, %eax
	je	.LBB19_39
# %bb.35:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$14, %eax
	je	.LBB19_44
# %bb.36:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$1, %eax
	jne	.LBB19_40
# %bb.37:                               #   in Loop: Header=BB19_13 Depth=1
	movl	$1111, inbuf+60(%rip)           # imm = 0x457
	jmp	.LBB19_48
.LBB19_38:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$28, %eax
	jne	.LBB19_43
.LBB19_39:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1066, inbuf+60(%rip)           # imm = 0x42A
	jmp	.LBB19_48
.LBB19_40:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$57, %eax
	ja	.LBB19_12
# %bb.41:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$0, kb_shift(%rip)
	movl	$kb_mare, %ecx
	cmoveq	%rbx, %rcx
	movzbl	(%rcx,%rax), %eax
	leal	-32(%rax), %ecx
	cmpb	$94, %cl
	ja	.LBB19_12
# %bb.42:                               #   in Loop: Header=BB19_13 Depth=1
	movl	%eax, inbuf+60(%rip)
	jmp	.LBB19_48
.LBB19_43:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$83, %eax
	jne	.LBB19_12
.LBB19_44:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1067, inbuf+60(%rip)           # imm = 0x42B
	jmp	.LBB19_48
.LBB19_45:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1022, inbuf+60(%rip)           # imm = 0x3FE
	jmp	.LBB19_48
.LBB19_46:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1020, inbuf+60(%rip)           # imm = 0x3FC
	jmp	.LBB19_48
.LBB19_47:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1021, inbuf+60(%rip)           # imm = 0x3FD
.LBB19_48:                              #   in Loop: Header=BB19_13 Depth=1
	incl	inbuf+64(%rip)
	jmp	.LBB19_12
.LBB19_49:
	movq	tsc_ms(%rip), %r8
	movq	%r8, %r9
	shlq	$5, %r9
	subq	%r8, %r9
	subq	%r8, %r9
	movl	mouse_k(%rip), %r10d
	movl	%r10d, -52(%rbp)                # 4-byte Spill
	movl	lat(%rip), %r10d
	movq	%r10, -72(%rbp)                 # 8-byte Spill
	decl	%r10d
	movl	%r10d, -48(%rbp)                # 4-byte Spill
	movl	ina(%rip), %r14d
	leal	-1(%r14), %r10d
	movl	%r10d, -44(%rbp)                # 4-byte Spill
	jmp	.LBB19_53
	.p2align	4, 0x90
.LBB19_51:                              #   in Loop: Header=BB19_53 Depth=1
	movl	%r12d, %r13d
.LBB19_52:                              #   in Loop: Header=BB19_53 Depth=1
	incb	rmr(%rip)
	movzbl	rmr(%rip), %r11d
	movl	%r10d, %ecx
	movl	%r13d, %r12d
	cmpb	rmw(%rip), %r11b
	je	.LBB19_8
.LBB19_53:                              # =>This Inner Loop Header: Depth=1
	movq	%rdi, %r10
	movzbl	rmr(%rip), %edi
	movzbl	rm(%rdi), %r13d
	movzbl	rmr(%rip), %edi
	movq	rmt(,%rdi,8), %rdi
	testl	%ecx, %ecx
	jle	.LBB19_57
# %bb.54:                               #   in Loop: Header=BB19_53 Depth=1
	testq	%r8, %r8
	je	.LBB19_57
# %bb.55:                               #   in Loop: Header=BB19_53 Depth=1
	movq	%rdi, %rbx
	subq	%r10, %rbx
	cmpq	%r9, %rbx
	jbe	.LBB19_60
# %bb.56:                               #   in Loop: Header=BB19_53 Depth=1
	movl	$0, mn(%rip)
	movq	%rdi, mt_ultim(%rip)
	jmp	.LBB19_58
	.p2align	4, 0x90
.LBB19_57:                              #   in Loop: Header=BB19_53 Depth=1
	movq	%rdi, mt_ultim(%rip)
	testl	%ecx, %ecx
	jne	.LBB19_61
.LBB19_58:                              #   in Loop: Header=BB19_53 Depth=1
	movl	%r13d, %ecx
	andb	$-56, %cl
	xorl	%r10d, %r10d
	cmpb	$8, %cl
	jne	.LBB19_51
# %bb.50:                               #   in Loop: Header=BB19_53 Depth=1
	movl	$1, mn(%rip)
	movl	%r13d, mpkt(%rip)
	movl	$1, %r10d
	jmp	.LBB19_51
	.p2align	4, 0x90
.LBB19_60:                              #   in Loop: Header=BB19_53 Depth=1
	movq	%rdi, mt_ultim(%rip)
.LBB19_61:                              #   in Loop: Header=BB19_53 Depth=1
	leal	1(%rcx), %r10d
	movl	%r10d, mn(%rip)
	movslq	%ecx, %rcx
	movl	%r13d, mpkt(,%rcx,4)
	cmpl	$3, %r10d
	jne	.LBB19_51
# %bb.62:                               #   in Loop: Header=BB19_53 Depth=1
	movl	mpkt+4(%rip), %r10d
	movl	mpkt(%rip), %r13d
	movl	%r13d, %ecx
	andl	$16, %ecx
	shll	$4, %ecx
	subl	%ecx, %r10d
	movl	mpkt+8(%rip), %r15d
	movl	%r13d, %ecx
	andl	$32, %ecx
	shll	$3, %ecx
	subl	%ecx, %r15d
	movl	%r10d, %ecx
	negl	%ecx
	cmovsl	%r10d, %ecx
	movl	%r15d, %ebx
	negl	%ebx
	cmovsl	%r15d, %ebx
	cmpl	$7, %ecx
	setae	%r11b
	cmpl	$7, %ebx
	setae	%cl
	orb	%r11b, %cl
	movl	-52(%rbp), %r11d                # 4-byte Reload
	shll	%cl, %r11d
	movl	$0, mn(%rip)
	imull	%r11d, %r10d
	imull	%r15d, %r11d
	subl	%r11d, %esi
	addl	%r10d, %edx
	movl	%edx, mx(%rip)
	movl	%esi, my(%rip)
	js	.LBB19_68
# %bb.63:                               #   in Loop: Header=BB19_53 Depth=1
	testl	%esi, %esi
	js	.LBB19_69
.LBB19_64:                              #   in Loop: Header=BB19_53 Depth=1
	cmpl	-72(%rbp), %edx                 # 4-byte Folded Reload
	jge	.LBB19_70
.LBB19_65:                              #   in Loop: Header=BB19_53 Depth=1
	cmpl	%r14d, %esi
	jge	.LBB19_71
.LBB19_66:                              #   in Loop: Header=BB19_53 Depth=1
	andl	$1, %r13d
	jne	.LBB19_72
	jmp	.LBB19_74
.LBB19_68:                              #   in Loop: Header=BB19_53 Depth=1
	movl	$0, mx(%rip)
	xorl	%edx, %edx
	testl	%esi, %esi
	jns	.LBB19_64
.LBB19_69:                              #   in Loop: Header=BB19_53 Depth=1
	movl	$0, my(%rip)
	xorl	%esi, %esi
	cmpl	-72(%rbp), %edx                 # 4-byte Folded Reload
	jl	.LBB19_65
.LBB19_70:                              #   in Loop: Header=BB19_53 Depth=1
	movl	-48(%rbp), %edx                 # 4-byte Reload
	movl	%edx, mx(%rip)
	cmpl	%r14d, %esi
	jl	.LBB19_66
.LBB19_71:                              #   in Loop: Header=BB19_53 Depth=1
	movl	-44(%rbp), %esi                 # 4-byte Reload
	movl	%esi, my(%rip)
	andl	$1, %r13d
	je	.LBB19_74
.LBB19_72:                              #   in Loop: Header=BB19_53 Depth=1
	testl	%r12d, %r12d
	jne	.LBB19_74
# %bb.73:                               #   in Loop: Header=BB19_53 Depth=1
	incl	%eax
	movl	%eax, inbuf+12(%rip)
.LBB19_74:                              #   in Loop: Header=BB19_53 Depth=1
	movl	%r13d, mjos(%rip)
	movl	%r13d, inbuf(%rip)
	movl	%edx, inbuf+4(%rip)
	movl	%esi, inbuf+8(%rip)
	xorl	%r10d, %r10d
	jmp	.LBB19_52
.Lfunc_end19:
	.size	intrare, .Lfunc_end19-intrare
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI19_0:
	.quad	.LBB19_20
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_19
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_22
	.quad	.LBB19_19
	.quad	.LBB19_22
	.quad	.LBB19_21
.LJTI19_1:
	.quad	.LBB19_33
	.quad	.LBB19_43
	.quad	.LBB19_43
	.quad	.LBB19_47
	.quad	.LBB19_43
	.quad	.LBB19_45
	.quad	.LBB19_43
	.quad	.LBB19_43
	.quad	.LBB19_46
                                        # -- End function
	.text
	.p2align	4, 0x90                         # -- Begin function sunet_pas
	.type	sunet_pas,@function
sunet_pas:                              # @sunet_pas
# %bb.0:
	cmpb	$1, snd_ok(%rip)
	jne	.LBB20_33
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%rbx
	pushq	%rax
	movl	Sunet1.cadre(%rip), %r14d
	movl	Sunet1.buf(%rip), %ebx
	callq	Sunet1.Pozitie
	movl	%eax, %edi
	shrl	$2, %edi
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r14d
	movl	%edx, %ecx
	movl	snd_tur(%rip), %edx
	cmpl	snd_ult(%rip), %ecx
	jae	.LBB20_3
# %bb.2:
	addl	%r14d, %edx
	movl	%edx, snd_tur(%rip)
.LBB20_3:
	movl	%ecx, snd_ult(%rip)
	addl	%edx, %ecx
	movl	snd_sters(%rip), %r8d
	movl	%ecx, %r9d
	subl	%r8d, %r9d
	movl	%ecx, %esi
	subl	%r14d, %esi
	cmpl	%r14d, %r9d
	cmovbel	%r8d, %esi
	movl	%ecx, %r10d
	subl	%esi, %r10d
	testl	%r10d, %r10d
	jle	.LBB20_12
# %bb.4:
	cmpl	%ecx, %esi
	je	.LBB20_10
# %bb.5:
	addl	%edi, %edx
	movl	$1, %edi
	subl	%eax, %edi
	imull	%r14d, %edi
	notl	%r8d
	addl	%edx, %r8d
	addl	%edi, %r8d
	cmpl	%r9d, %r14d
	cmoval	%r14d, %r9d
	movl	%esi, %edi
	testb	$1, %r10b
	je	.LBB20_7
# %bb.6:
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	movl	$0, (%rbx,%rdx,4)
	leal	1(%rsi), %edi
.LBB20_7:
	cmpl	%r9d, %r8d
	je	.LBB20_10
	.p2align	4, 0x90
.LBB20_8:                               # =>This Inner Loop Header: Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	movl	$0, (%rbx,%rdx,4)
	leal	1(%rdi), %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	movl	$0, (%rbx,%rdx,4)
	addl	$2, %edi
	cmpl	%edi, %ecx
	jne	.LBB20_8
	jmp	.LBB20_10
	.p2align	4, 0x90
.LBB20_9:                               #   in Loop: Header=BB20_10 Depth=1
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rbx,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
	addl	$16, %esi
.LBB20_10:                              # =>This Inner Loop Header: Depth=1
	cmpl	%ecx, %esi
	js	.LBB20_9
# %bb.11:
	leal	-1(%rcx), %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rbx,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
	#APP
	mfence
	#NO_APP
.LBB20_12:
	movl	%ecx, snd_sters(%rip)
	movq	snd_inel(%rip), %rdx
	testq	%rdx, %rdx
	je	.LBB20_13
# %bb.14:
	movslq	lat(%rip), %rax
	movslq	ina(%rip), %rsi
	imulq	%rax, %rsi
	cmpl	$1398099506, -8(%rdx,%rsi,4)    # imm = 0x53554E32
	movl	snd_luat(%rip), %r9d
	jne	.LBB20_32
# %bb.15:
	leaq	(%rdx,%rsi,4), %rdi
	movl	-4(%rdi), %r8d
	cmpl	%ecx, %r9d
	cmovsl	%ecx, %r9d
	movl	%r9d, %r10d
	subl	%r8d, %r10d
	js	.LBB20_17
# %bb.16:
	movl	%r9d, %esi
	jmp	.LBB20_26
.LBB20_13:
	movl	snd_luat(%rip), %r9d
	jmp	.LBB20_32
.LBB20_17:
	leal	(%r14,%rcx), %r11d
	movl	%r9d, %edx
	subl	%r11d, %edx
	addl	$1024, %edx                     # imm = 0x400
	movl	%r9d, %esi
	jns	.LBB20_26
# %bb.18:
	shlq	$2, %rax
	leaq	(%rax,%rax,4), %rax
	leal	-2(%rax), %r15d
	shlq	$2, %rax
	subq	%rax, %rdi
	movl	%r9d, %esi
	.p2align	4, 0x90
.LBB20_20:                              # =>This Inner Loop Header: Depth=1
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%r15d
                                        # kill: def $edx killed $edx def $rdx
	movl	(%rdi,%rdx,4), %r10d
	cmpl	$32767, %r10d                   # imm = 0x7FFF
	jl	.LBB20_22
# %bb.21:                               #   in Loop: Header=BB20_20 Depth=1
	movl	$32767, %r10d                   # imm = 0x7FFF
.LBB20_22:                              #   in Loop: Header=BB20_20 Depth=1
	cmpl	$-32766, %r10d                  # imm = 0x8002
	jge	.LBB20_24
# %bb.23:                               #   in Loop: Header=BB20_20 Depth=1
	movl	$-32767, %r10d                  # imm = 0x8001
.LBB20_24:                              #   in Loop: Header=BB20_20 Depth=1
	movzwl	%r10w, %eax
	shll	$16, %r10d
	orl	%eax, %r10d
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	movl	%r10d, (%rbx,%rdx,4)
	incl	%esi
	movl	%esi, %r10d
	subl	%r8d, %r10d
	jns	.LBB20_25
# %bb.19:                               #   in Loop: Header=BB20_20 Depth=1
	movl	%esi, %eax
	subl	%r11d, %eax
	addl	$1024, %eax                     # imm = 0x400
	js	.LBB20_20
	jmp	.LBB20_26
.LBB20_25:
	movl	%r8d, %esi
	xorl	%r10d, %r10d
.LBB20_26:
	cmpl	%esi, %r9d
	jns	.LBB20_29
# %bb.27:
	movl	%r9d, %edi
	.p2align	4, 0x90
.LBB20_28:                              # =>This Inner Loop Header: Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rbx,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
	addl	$16, %edi
	cmpl	%esi, %edi
	js	.LBB20_28
.LBB20_29:
	movl	%esi, %eax
	subl	%r9d, %eax
	testl	%eax, %eax
	jle	.LBB20_31
# %bb.30:
	leal	-1(%rsi), %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rbx,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
.LBB20_31:
	#APP
	mfence
	#NO_APP
	testl	%r10d, %r10d
	cmovgl	%r8d, %esi
	movl	%esi, snd_luat(%rip)
	movl	%esi, %r9d
.LBB20_32:
	movl	%r9d, inbuf+84(%rip)
	movl	%ecx, inbuf+88(%rip)
	addq	$8, %rsp
	popq	%rbx
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB20_33:
	retq
.Lfunc_end20:
	.size	sunet_pas, .Lfunc_end20-sunet_pas
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function retea
	.type	retea,@function
retea:                                  # @retea
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$Retea4.Pas, %eax
	movl	$Retea3.Pas, %edi
	xorl	%ecx, %ecx
	testq	%rdi, %rdi
	sete	%cl
	xorl	%edx, %edx
	testq	%rax, %rax
	cmovneq	%rax, %rdi
	sete	%dl
	cmovnel	%edx, %ecx
	testb	%cl, %cl
	jne	.LBB21_9
# %bb.1:
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB21_5
# %bb.2:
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
.LBB21_3:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB21_3
# %bb.4:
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
	movabsq	$-3689348814741910323, %rdx     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rcx, %rax
	mulq	%rdx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	movl	$1000, %eax                     # imm = 0x3E8
	cmovaeq	%rdx, %rax
	movq	%rax, tsc_ms(%rip)
	movq	%r8, tsc0(%rip)
.LBB21_5:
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
	je	.LBB21_6
# %bb.7:
	xorl	%edx, %edx
	divq	%rcx
	jmp	.LBB21_8
.LBB21_6:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
.LBB21_8:
	movq	%rax, %rcx
	subq	retea_ult(%rip), %rcx
	cmpq	$2000, %rcx                     # imm = 0x7D0
	jae	.LBB21_10
.LBB21_9:
	popq	%rbp
	retq
.LBB21_10:
	movq	%rax, retea_ult(%rip)
	popq	%rbp
	jmpq	*%rdi                           # TAILCALL
.Lfunc_end21:
	.size	retea, .Lfunc_end21-retea
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fat_scrie_tot
	.type	fat_scrie_tot,@function
fat_scrie_tot:                          # @fat_scrie_tot
# %bb.0:
	cmpl	$1, fat_stare(%rip)
	jne	.LBB22_27
# %bb.1:
	testb	$1, in_fat(%rip)
	jne	.LBB22_27
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$152, %rsp
	movl	%edi, %ebx
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB22_6
# %bb.3:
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
.LBB22_4:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB22_4
# %bb.5:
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
.LBB22_6:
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
	je	.LBB22_7
# %bb.8:
	xorl	%edx, %edx
	divq	%rcx
	jmp	.LBB22_9
.LBB22_7:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
.LBB22_9:
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	movl	$fis, %r13d
	xorl	%r14d, %r14d
	movl	%ebx, -44(%rbp)                 # 4-byte Spill
	jmp	.LBB22_10
.LBB22_23:                              #   in Loop: Header=BB22_10 Depth=1
	movl	%r12d, %edi
	callq	Fat3.Inchide
	movl	-44(%rbp), %ebx                 # 4-byte Reload
	movq	-64(%rbp), %r15                 # 8-byte Reload
.LBB22_24:                              #   in Loop: Header=BB22_10 Depth=1
	leaq	fis+92(%r15), %rax
	movl	$0, (%rax)
	movb	$0, in_fat(%rip)
.LBB22_25:                              #   in Loop: Header=BB22_10 Depth=1
	incq	%r14
	addq	$104, %r13
	cmpq	$128, %r14
	je	.LBB22_26
.LBB22_10:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB22_17 Depth 2
                                        #     Child Loop BB22_22 Depth 2
	imulq	$104, %r14, %r15
	cmpl	$0, fis+88(%r15)
	je	.LBB22_25
# %bb.11:                               #   in Loop: Header=BB22_10 Depth=1
	cmpl	$0, fis+92(%r15)
	je	.LBB22_25
# %bb.12:                               #   in Loop: Header=BB22_10 Depth=1
	testl	%ebx, %ebx
	jne	.LBB22_14
# %bb.13:                               #   in Loop: Header=BB22_10 Depth=1
	movq	-56(%rbp), %rax                 # 8-byte Reload
	subq	fis+96(%r15), %rax
	cmpq	$3000001, %rax                  # imm = 0x2DC6C1
	jb	.LBB22_25
.LBB22_14:                              #   in Loop: Header=BB22_10 Depth=1
	leaq	fis(%r15), %rax
	movb	$1, in_fat(%rip)
	movabsq	$5712621858589264208, %rcx      # imm = 0x4F474F5049584950
	movq	%rcx, -192(%rbp)
	movb	$47, -184(%rbp)
	movzbl	(%rax), %eax
	testb	%al, %al
	je	.LBB22_15
# %bb.16:                               #   in Loop: Header=BB22_10 Depth=1
	movl	$9, %ecx
	.p2align	4, 0x90
.LBB22_17:                              #   Parent Loop BB22_10 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leaq	1(%rcx), %rsi
	movb	%al, -192(%rbp,%rcx)
	cmpq	$118, %rcx
	ja	.LBB22_19
# %bb.18:                               #   in Loop: Header=BB22_17 Depth=2
	movzbl	-8(%r13,%rcx), %eax
	movq	%rsi, %rcx
	testb	%al, %al
	jne	.LBB22_17
	jmp	.LBB22_19
.LBB22_15:                              #   in Loop: Header=BB22_10 Depth=1
	movl	$9, %esi
.LBB22_19:                              #   in Loop: Header=BB22_10 Depth=1
	movl	%esi, %eax
	movb	$0, -192(%rbp,%rax)
	incl	%esi
	leaq	-192(%rbp), %rdi
                                        # kill: def $esi killed $esi killed $rsi
	callq	Fat3.Creeaza
	testl	%eax, %eax
	js	.LBB22_24
# %bb.20:                               #   in Loop: Header=BB22_10 Depth=1
	movl	%eax, %r12d
	movq	%r15, -64(%rbp)                 # 8-byte Spill
	cmpq	$0, fis+72(%r15)
	je	.LBB22_23
# %bb.21:                               #   in Loop: Header=BB22_10 Depth=1
	movq	-64(%rbp), %rax                 # 8-byte Reload
	leaq	fis+72(%rax), %rbx
	xorl	%r15d, %r15d
	.p2align	4, 0x90
.LBB22_22:                              #   Parent Loop BB22_10 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	-8(%rbx), %rax
	movzbl	(%rax,%r15), %esi
	movl	%r12d, %edi
	callq	Fat3.Scrie
	incq	%r15
	cmpq	(%rbx), %r15
	jb	.LBB22_22
	jmp	.LBB22_23
.LBB22_26:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB22_27:
	retq
.Lfunc_end22:
	.size	fat_scrie_tot, .Lfunc_end22-fat_scrie_tot
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function gl_deseneaza
.LCPI23_0:
	.quad	0x408f400000000000              # double 1000
	.quad	0x408f400000000000              # double 1000
.LCPI23_3:
	.zero	8
	.quad	0x408f400000000000              # double 1000
.LCPI23_6:
	.quad	0xbfef5c28f5c28f5c              # double -0.97999999999999998
	.quad	0x3ff0000000000000              # double 1
.LCPI23_18:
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
.LCPI23_20:
	.quad	0x4008000000000000              # double 3
	.zero	8
.LCPI23_21:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI23_23:
	.quad	0x406fe00000000000              # double 255
	.quad	0x406fe00000000000              # double 255
.LCPI23_25:
	.quad	0x3ff0000000000000              # double 1
	.quad	0x3ff0000000000000              # double 1
.LCPI23_26:
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
.LCPI23_27:
	.long	2155905153                      # 0x80808081
	.long	2155905153                      # 0x80808081
	.long	2155905153                      # 0x80808081
	.long	2155905153                      # 0x80808081
.LCPI23_28:
	.short	0                               # 0x0
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	65535                           # 0xffff
	.short	0                               # 0x0
	.short	65535                           # 0xffff
.LCPI23_29:
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.byte	255                             # 0xff
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI23_1:
	.quad	0x3d719799812dea11              # double 9.9999999999999998E-13
.LCPI23_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI23_4:
	.quad	0x400921fb54442d11              # double 3.14159265358979
.LCPI23_5:
	.quad	0x3fef5c28f5c28f5c              # double 0.97999999999999998
.LCPI23_7:
	.quad	0xbff0000000000000              # double -1
.LCPI23_8:
	.quad	0x8000000000000000              # double -0
.LCPI23_9:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI23_10:
	.quad	0x4076800000000000              # double 360
.LCPI23_11:
	.quad	0x3fe0c152382d7361              # double 0.52359877559829837
.LCPI23_12:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI23_13:
	.quad	0x408f400000000000              # double 1000
.LCPI23_14:
	.quad	0x3fd6666666666666              # double 0.34999999999999998
.LCPI23_15:
	.quad	0x3feee147ae147ae2              # double 0.96500000000000008
.LCPI23_16:
	.quad	0x3fe999999999999a              # double 0.80000000000000004
.LCPI23_17:
	.quad	0x3fdccccccccccccd              # double 0.45000000000000001
.LCPI23_19:
	.quad	0x4008000000000000              # double 3
.LCPI23_22:
	.quad	0x406fe00000000000              # double 255
.LCPI23_24:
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
	subq	$872, %rsp                      # imm = 0x368
	movl	%r8d, %r14d
	movl	%ecx, %r15d
	movq	%rdx, %r12
	movq	%rsi, %r13
	movq	%rdi, %rbx
	movl	%ecx, GW(%rip)
	movl	%r8d, GH(%rip)
	movq	%rsi, GP(%rip)
	movq	%rdx, GZ(%rip)
	movl	8(%rdi), %eax
	movq	%rax, -160(%rbp)                # 8-byte Spill
	movl	12(%rdi), %eax
	movq	%rax, -424(%rbp)                # 8-byte Spill
	movl	16(%rdi), %edi
	callq	gl_rgb
	movl	%r14d, %ecx
	imull	%r15d, %ecx
	testl	%ecx, %ecx
	movl	%eax, -68(%rbp)                 # 4-byte Spill
	jle	.LBB23_7
# %bb.1:
	movl	%ecx, %esi
	cmpl	$8, %ecx
	jae	.LBB23_3
# %bb.2:
	xorl	%ecx, %ecx
	jmp	.LBB23_6
.LBB23_3:
	movl	%esi, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movd	%eax, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	xorl	%edx, %edx
	xorps	%xmm1, %xmm1
	.p2align	4, 0x90
.LBB23_4:                               # =>This Inner Loop Header: Depth=1
	movdqu	%xmm0, (%r13,%rdx,4)
	movdqu	%xmm0, 16(%r13,%rdx,4)
	movups	%xmm1, (%r12,%rdx,4)
	movups	%xmm1, 16(%r12,%rdx,4)
	addq	$8, %rdx
	cmpq	%rdx, %rcx
	jne	.LBB23_4
# %bb.5:
	cmpq	%rsi, %rcx
	movl	-68(%rbp), %eax                 # 4-byte Reload
	je	.LBB23_7
	.p2align	4, 0x90
.LBB23_6:                               # =>This Inner Loop Header: Depth=1
	movl	%eax, (%r13,%rcx,4)
	movl	$0, (%r12,%rcx,4)
	incq	%rcx
	cmpq	%rcx, %rsi
	jne	.LBB23_6
.LBB23_7:
	cvtsi2sdl	20(%rbx), %xmm2
	movss	24(%rbx), %xmm0                 # xmm0 = mem[0],zero,zero,zero
	movss	36(%rbx), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm0, %xmm1                    # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	cvtdq2pd	%xmm1, %xmm8
	movapd	.LCPI23_0(%rip), %xmm6          # xmm6 = [1.0E+3,1.0E+3]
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
	cmpltsd	.LCPI23_1(%rip), %xmm4
	movapd	%xmm4, %xmm5
	andnpd	%xmm3, %xmm5
	movsd	.LCPI23_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	andpd	%xmm3, %xmm4
	orpd	%xmm5, %xmm4
	divsd	%xmm4, %xmm8
	divsd	%xmm4, %xmm1
	movsd	%xmm8, Cf.0(%rip)
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	movapd	.LCPI23_3(%rip), %xmm2          # xmm2 = [u,1.0E+3]
	movsd	%xmm4, %xmm2                    # xmm2 = xmm4[0],xmm2[1]
	divpd	%xmm2, %xmm0
	ucomisd	.LCPI23_5(%rip), %xmm0
	movsd	%xmm1, Cf.2(%rip)
	movlpd	%xmm0, Cf.1(%rip)
	seta	%cl
	movapd	%xmm0, %xmm2
	cmpltpd	.LCPI23_6(%rip), %xmm2
	movmskpd	%xmm2, %eax
	orb	%al, %cl
	xorpd	%xmm6, %xmm6
	xorpd	%xmm3, %xmm3
	testb	$1, %cl
	jne	.LBB23_9
# %bb.8:
	movsd	.LCPI23_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
.LBB23_9:
	jne	.LBB23_11
# %bb.10:
	xorpd	%xmm4, %xmm4
	jmp	.LBB23_12
.LBB23_11:
	movsd	.LCPI23_7(%rip), %xmm4          # xmm4 = [-1.0E+0,0.0E+0]
.LBB23_12:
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
	movsd	.LCPI23_8(%rip), %xmm4          # xmm4 = [-0.0E+0,0.0E+0]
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
	cmpltsd	.LCPI23_1(%rip), %xmm6
	movapd	%xmm6, %xmm7
	andnpd	%xmm5, %xmm7
	movsd	.LCPI23_2(%rip), %xmm5          # xmm5 = [1.0E+0,0.0E+0]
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
	mulsd	.LCPI23_9(%rip), %xmm1
	movsd	%xmm1, -144(%rbp)               # 8-byte Spill
	testb	$2, %al
	jne	.LBB23_14
# %bb.13:
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	mulsd	.LCPI23_4(%rip), %xmm0
	divsd	.LCPI23_10(%rip), %xmm0
	jmp	.LBB23_15
.LBB23_14:
	movsd	.LCPI23_11(%rip), %xmm0         # xmm0 = [5.2359877559829837E-1,0.0E+0]
.LBB23_15:
	movapd	%xmm0, -128(%rbp)               # 16-byte Spill
	callq	sin
	movsd	%xmm0, -64(%rbp)                # 8-byte Spill
	movapd	-128(%rbp), %xmm0               # 16-byte Reload
	addsd	.LCPI23_12(%rip), %xmm0
	callq	sin
	movsd	-64(%rbp), %xmm2                # 8-byte Reload
                                        # xmm2 = mem[0],zero
	divsd	%xmm0, %xmm2
	movsd	-144(%rbp), %xmm1               # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm2, %xmm1
	xorl	%eax, %eax
	cmpl	%r14d, %r15d
	setg	%al
	shll	$6, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm1, Cfoc(%rip)
	movsd	%xmm0, Csus(%rip)
	movsd	.LCPI23_14(%rip), %xmm0         # xmm0 = [3.4999999999999998E-1,0.0E+0]
	movsd	.LCPI23_15(%rip), %xmm1         # xmm1 = [9.6500000000000008E-1,0.0E+0]
	#APP
	sqrtsd	%xmm1, %xmm2
	#NO_APP
	movsd	.LCPI23_1(%rip), %xmm1          # xmm1 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm2, %xmm1
	movsd	.LCPI23_16(%rip), %xmm1         # xmm1 = [8.0000000000000004E-1,0.0E+0]
	ja	.LBB23_17
# %bb.16:
	movapd	%xmm0, %xmm3
	divsd	%xmm2, %xmm3
	movapd	%xmm3, -352(%rbp)               # 16-byte Spill
	movapd	%xmm2, %xmm4
	divsd	%xmm2, %xmm1
	movsd	%xmm1, -152(%rbp)               # 8-byte Spill
	jmp	.LBB23_18
.LBB23_17:
	movsd	%xmm1, -152(%rbp)               # 8-byte Spill
	movapd	%xmm2, %xmm4
	movapd	%xmm0, -352(%rbp)               # 16-byte Spill
.LBB23_18:
	xorpd	%xmm3, %xmm3
	cmpl	$0, -160(%rbp)                  # 4-byte Folded Reload
	jle	.LBB23_48
# %bb.19:
	xorps	%xmm1, %xmm1
	cvtsi2sdl	56(%rbx), %xmm1
	movsd	.LCPI23_13(%rip), %xmm8         # xmm8 = [1.0E+3,0.0E+0]
	divsd	%xmm8, %xmm1
	movapd	%xmm1, %xmm2
	cmpnlesd	%xmm3, %xmm2
	andpd	%xmm2, %xmm1
	andnpd	%xmm0, %xmm2
	orpd	%xmm1, %xmm2
	movsd	.LCPI23_17(%rip), %xmm0         # xmm0 = [4.5000000000000001E-1,0.0E+0]
	xorps	%xmm3, %xmm3
	cvtsi2sdl	48(%rbx), %xmm3
	xorps	%xmm5, %xmm5
	cvtsi2sdl	64(%rbx), %xmm5
	xorps	%xmm6, %xmm6
	cvtsi2sdl	68(%rbx), %xmm6
	cvtsi2sdl	72(%rbx), %xmm7
	cvtsi2sdl	76(%rbx), %xmm9
	movapd	%xmm0, %xmm1
	divsd	%xmm4, %xmm1
	divsd	%xmm8, %xmm3
	movapd	%xmm3, -448(%rbp)               # 16-byte Spill
	movsd	.LCPI23_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	minsd	%xmm2, %xmm3
	movapd	%xmm3, -464(%rbp)               # 16-byte Spill
	divsd	%xmm8, %xmm5
	movsd	%xmm5, -296(%rbp)               # 8-byte Spill
	divsd	%xmm8, %xmm6
	movsd	%xmm6, -288(%rbp)               # 8-byte Spill
	divsd	%xmm8, %xmm7
	movsd	%xmm7, -280(%rbp)               # 8-byte Spill
	divsd	%xmm8, %xmm9
	movsd	%xmm9, -232(%rbp)               # 8-byte Spill
	cmpltsd	.LCPI23_1(%rip), %xmm4
	movapd	%xmm4, %xmm2
	andnpd	%xmm1, %xmm2
	andpd	%xmm0, %xmm4
	orpd	%xmm2, %xmm4
	movapd	%xmm4, -592(%rbp)               # 16-byte Spill
	movl	84(%rbx), %edi
	callq	gl_rgb
	xorps	%xmm0, %xmm0
	cvtsi2sdl	80(%rbx), %xmm0
	movsd	.LCPI23_13(%rip), %xmm1         # xmm1 = [1.0E+3,0.0E+0]
	divsd	%xmm1, %xmm0
	xorps	%xmm2, %xmm2
	cvtsi2sdl	52(%rbx), %xmm2
	divsd	%xmm1, %xmm2
	movsd	.LCPI23_2(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	subsd	-464(%rbp), %xmm1               # 16-byte Folded Reload
	movsd	%xmm1, -312(%rbp)               # 8-byte Spill
	mulsd	-232(%rbp), %xmm0               # 8-byte Folded Reload
	movsd	%xmm0, -272(%rbp)               # 8-byte Spill
	movl	%eax, %ecx
	shrl	$16, %ecx
	movzbl	%cl, %ecx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%ecx, %xmm0
	movsd	%xmm0, -264(%rbp)               # 8-byte Spill
	movd	%eax, %xmm0
	shrl	$8, %eax
	movd	%eax, %xmm1
	punpckldq	%xmm0, %xmm1            # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	pand	.LCPI23_18(%rip), %xmm1
	cvtdq2pd	%xmm1, %xmm0
	movapd	%xmm0, -480(%rbp)               # 16-byte Spill
	xorpd	%xmm11, %xmm11
	xorpd	%xmm0, %xmm0
	cmpltpd	%xmm2, %xmm0
	movapd	-448(%rbp), %xmm4               # 16-byte Reload
	movapd	%xmm4, %xmm1
	cmpltpd	%xmm2, %xmm1
	movl	-68(%rbp), %ecx                 # 4-byte Reload
	movl	%ecx, %eax
	shrl	$16, %eax
	movzbl	%al, %eax
	xorps	%xmm3, %xmm3
	cvtsi2sd	%eax, %xmm3
	movsd	%xmm3, -616(%rbp)               # 8-byte Spill
	andpd	%xmm0, %xmm1
	movzbl	%ch, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm0, -608(%rbp)               # 8-byte Spill
	movss	%xmm1, -304(%rbp)               # 4-byte Spill
	movzbl	%cl, %eax
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm0, -600(%rbp)               # 8-byte Spill
	movapd	%xmm4, %xmm0
	subsd	%xmm4, %xmm2
	movapd	%xmm2, -496(%rbp)               # 16-byte Spill
	xorl	%r13d, %r13d
	movl	$255, %r15d
	jmp	.LBB23_22
	.p2align	4, 0x90
.LBB23_20:                              #   in Loop: Header=BB23_22 Depth=1
	xorpd	%xmm11, %xmm11
.LBB23_21:                              #   in Loop: Header=BB23_22 Depth=1
	incq	%r13
	cmpq	-160(%rbp), %r13                # 8-byte Folded Reload
	je	.LBB23_48
.LBB23_22:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB23_37 Depth 2
                                        #     Child Loop BB23_42 Depth 2
                                        #     Child Loop BB23_45 Depth 2
	leaq	(,%r13,4), %rax
	addq	%r13, %rax
	cvtdq2pd	256(%rbx,%rax,8), %xmm13
	cvtdq2pd	264(%rbx,%rax,8), %xmm8
	cvtdq2pd	272(%rbx,%rax,8), %xmm9
	movapd	.LCPI23_0(%rip), %xmm0          # xmm0 = [1.0E+3,1.0E+3]
	divpd	%xmm0, %xmm13
	cvtdq2pd	280(%rbx,%rax,8), %xmm12
	divpd	%xmm0, %xmm8
	divpd	%xmm0, %xmm9
	xorps	%xmm1, %xmm1
	cvtsi2sdl	288(%rbx,%rax,8), %xmm1
	divpd	%xmm0, %xmm12
	divsd	.LCPI23_13(%rip), %xmm1
	movapd	%xmm1, %xmm5
	movsd	%xmm1, -64(%rbp)                # 8-byte Spill
	movapd	%xmm8, %xmm15
	unpckhpd	%xmm8, %xmm15                   # xmm15 = xmm15[1],xmm8[1]
	movapd	%xmm15, %xmm2
	subsd	%xmm13, %xmm2
	movapd	%xmm13, %xmm7
	unpckhpd	%xmm13, %xmm7                   # xmm7 = xmm7[1],xmm13[1]
	movapd	%xmm9, %xmm3
	subsd	%xmm7, %xmm3
	movapd	%xmm9, %xmm14
	unpckhpd	%xmm9, %xmm14                   # xmm14 = xmm14[1],xmm9[1]
	movapd	%xmm14, %xmm0
	subsd	%xmm8, %xmm0
	movapd	%xmm12, %xmm4
	subsd	%xmm13, %xmm4
	movapd	%xmm12, %xmm10
	unpckhpd	%xmm12, %xmm10                  # xmm10 = xmm10[1],xmm12[1]
	movapd	%xmm10, %xmm1
	subsd	%xmm7, %xmm1
	subsd	%xmm8, %xmm5
	movapd	%xmm1, %xmm6
	mulsd	%xmm0, %xmm6
	mulsd	%xmm4, %xmm0
	mulsd	%xmm3, %xmm4
	mulsd	%xmm5, %xmm3
	subsd	%xmm6, %xmm3
	movapd	%xmm1, %xmm6
	mulsd	%xmm2, %xmm5
	subsd	%xmm5, %xmm0
	mulsd	%xmm2, %xmm6
	subsd	%xmm4, %xmm6
	movapd	%xmm9, -96(%rbp)                # 16-byte Spill
	addsd	%xmm9, %xmm7
	addsd	%xmm10, %xmm7
	unpcklpd	%xmm0, %xmm7                    # xmm7 = xmm7[0],xmm0[0]
	mulsd	%xmm0, %xmm0
	movapd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm1
	addsd	%xmm0, %xmm1
	movapd	%xmm6, %xmm0
	mulsd	%xmm6, %xmm0
	addsd	%xmm1, %xmm0
	#APP
	sqrtsd	%xmm0, %xmm0
	#NO_APP
	movapd	%xmm0, %xmm1
	cmpltsd	.LCPI23_1(%rip), %xmm1
	movapd	%xmm1, %xmm2
	andnpd	%xmm0, %xmm2
	movsd	.LCPI23_2(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	andpd	%xmm0, %xmm1
	orpd	%xmm2, %xmm1
	divsd	%xmm1, %xmm3
	divsd	%xmm1, %xmm6
	addsd	%xmm13, %xmm15
	addsd	%xmm12, %xmm15
	movsd	.LCPI23_19(%rip), %xmm2         # xmm2 = [3.0E+0,0.0E+0]
	divsd	%xmm2, %xmm15
	movapd	.LCPI23_20(%rip), %xmm0         # xmm0 = [3.0E+0,u]
	unpcklpd	%xmm1, %xmm0                    # xmm0 = xmm0[0],xmm1[0]
	divpd	%xmm0, %xmm7
	movapd	%xmm8, -192(%rbp)               # 16-byte Spill
	addsd	%xmm8, %xmm14
	addsd	-64(%rbp), %xmm14               # 8-byte Folded Reload
	divsd	%xmm2, %xmm14
	movsd	Cpos.0(%rip), %xmm2             # xmm2 = mem[0],zero
	movsd	Cpos.1(%rip), %xmm5             # xmm5 = mem[0],zero
	movsd	Cpos.2(%rip), %xmm4             # xmm4 = mem[0],zero
	movapd	%xmm2, %xmm0
	movapd	%xmm15, -224(%rbp)              # 16-byte Spill
	subsd	%xmm15, %xmm0
	movapd	%xmm5, %xmm1
	subsd	%xmm7, %xmm1
	movapd	%xmm7, -256(%rbp)               # 16-byte Spill
	unpckhpd	%xmm7, %xmm7                    # xmm7 = xmm7[1,1]
	mulsd	%xmm7, %xmm1
	movapd	%xmm3, -400(%rbp)               # 16-byte Spill
	mulsd	%xmm3, %xmm0
	addsd	%xmm1, %xmm0
	movapd	%xmm4, %xmm1
	movapd	%xmm14, -176(%rbp)              # 16-byte Spill
	subsd	%xmm14, %xmm1
	mulsd	%xmm6, %xmm1
	addsd	%xmm0, %xmm1
	ucomisd	%xmm1, %xmm11
	movapd	%xmm2, -416(%rbp)               # 16-byte Spill
	movapd	%xmm5, -208(%rbp)               # 16-byte Spill
	movapd	%xmm4, -144(%rbp)               # 16-byte Spill
	movapd	%xmm13, -128(%rbp)              # 16-byte Spill
	movapd	%xmm12, -112(%rbp)              # 16-byte Spill
	movapd	%xmm1, -384(%rbp)               # 16-byte Spill
	ja	.LBB23_24
# %bb.23:                               #   in Loop: Header=BB23_22 Depth=1
	movsd	-152(%rbp), %xmm0               # 8-byte Reload
                                        # xmm0 = mem[0],zero
	movapd	%xmm6, -336(%rbp)               # 16-byte Spill
	jmp	.LBB23_25
	.p2align	4, 0x90
.LBB23_24:                              #   in Loop: Header=BB23_22 Depth=1
	movapd	.LCPI23_21(%rip), %xmm0         # xmm0 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm7
	xorpd	%xmm0, %xmm6
	movapd	%xmm6, -336(%rbp)               # 16-byte Spill
	movsd	-152(%rbp), %xmm0               # 8-byte Reload
                                        # xmm0 = mem[0],zero
.LBB23_25:                              #   in Loop: Header=BB23_22 Depth=1
	mulsd	%xmm0, %xmm7
	movapd	%xmm7, -368(%rbp)               # 16-byte Spill
	movl	292(%rbx,%rax,8), %edi
	callq	gl_rgb
	movl	%eax, %ecx
	movapd	-400(%rbp), %xmm1               # 16-byte Reload
	movapd	%xmm1, %xmm0
	xorpd	.LCPI23_21(%rip), %xmm0
	xorpd	%xmm11, %xmm11
	movapd	-384(%rbp), %xmm2               # 16-byte Reload
	cmpltsd	%xmm11, %xmm2
	andpd	%xmm2, %xmm0
	andnpd	%xmm1, %xmm2
	movd	%eax, %xmm1
	shrl	$16, %eax
	shrl	$8, %ecx
	movsd	-232(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	ucomisd	%xmm11, %xmm5
	orpd	%xmm0, %xmm2
	mulsd	-352(%rbp), %xmm2               # 16-byte Folded Reload
	addsd	-368(%rbp), %xmm2               # 16-byte Folded Reload
	movapd	-336(%rbp), %xmm3               # 16-byte Reload
	mulsd	-592(%rbp), %xmm3               # 16-byte Folded Reload
	addsd	%xmm2, %xmm3
	xorpd	%xmm0, %xmm0
	maxsd	%xmm3, %xmm0
	mulsd	-312(%rbp), %xmm0               # 8-byte Folded Reload
	addsd	-464(%rbp), %xmm0               # 16-byte Folded Reload
	movzbl	%al, %eax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%eax, %xmm2
	movapd	%xmm0, %xmm3
	mulsd	%xmm2, %xmm3
	cvttsd2si	%xmm3, %eax
	movd	%ecx, %xmm3
	punpckldq	%xmm1, %xmm3            # xmm3 = xmm3[0],xmm1[0],xmm3[1],xmm1[1]
	pand	.LCPI23_18(%rip), %xmm3
	cvtdq2pd	%xmm3, %xmm1
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	mulpd	%xmm1, %xmm0
	cvttpd2dq	%xmm0, %xmm0
	jbe	.LBB23_27
# %bb.26:                               #   in Loop: Header=BB23_22 Depth=1
	movsd	-296(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	subsd	-224(%rbp), %xmm3               # 16-byte Folded Reload
	movsd	-288(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	subsd	-256(%rbp), %xmm4               # 16-byte Folded Reload
	mulsd	%xmm4, %xmm4
	mulsd	%xmm3, %xmm3
	addsd	%xmm4, %xmm3
	movsd	-280(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	movapd	-176(%rbp), %xmm12              # 16-byte Reload
	subsd	%xmm12, %xmm4
	mulsd	%xmm4, %xmm4
	addsd	%xmm3, %xmm4
	#APP
	sqrtsd	%xmm4, %xmm3
	#NO_APP
	addsd	%xmm5, %xmm3
	movsd	-272(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	divsd	%xmm3, %xmm4
	movapd	%xmm4, %xmm3
	mulsd	-264(%rbp), %xmm3               # 8-byte Folded Reload
	mulsd	%xmm2, %xmm3
	divsd	.LCPI23_22(%rip), %xmm3
	cvttsd2si	%xmm3, %ecx
	unpcklpd	%xmm4, %xmm4                    # xmm4 = xmm4[0,0]
	mulpd	-480(%rbp), %xmm4               # 16-byte Folded Reload
	mulpd	%xmm1, %xmm4
	divpd	.LCPI23_23(%rip), %xmm4
	cvttpd2dq	%xmm4, %xmm1
	paddd	%xmm1, %xmm0
	addl	%ecx, %eax
	movsd	.LCPI23_2(%rip), %xmm4          # xmm4 = [1.0E+0,0.0E+0]
	movapd	-416(%rbp), %xmm14              # 16-byte Reload
	movapd	-208(%rbp), %xmm15              # 16-byte Reload
	movaps	-192(%rbp), %xmm7               # 16-byte Reload
	movaps	-96(%rbp), %xmm8                # 16-byte Reload
	movsd	-64(%rbp), %xmm10               # 8-byte Reload
                                        # xmm10 = mem[0],zero
	jmp	.LBB23_28
	.p2align	4, 0x90
.LBB23_27:                              #   in Loop: Header=BB23_22 Depth=1
	movsd	.LCPI23_2(%rip), %xmm4          # xmm4 = [1.0E+0,0.0E+0]
	movapd	-416(%rbp), %xmm14              # 16-byte Reload
	movapd	-208(%rbp), %xmm15              # 16-byte Reload
	movaps	-192(%rbp), %xmm7               # 16-byte Reload
	movaps	-96(%rbp), %xmm8                # 16-byte Reload
	movsd	-64(%rbp), %xmm10               # 8-byte Reload
                                        # xmm10 = mem[0],zero
	movapd	-176(%rbp), %xmm12              # 16-byte Reload
.LBB23_28:                              #   in Loop: Header=BB23_22 Depth=1
	cmpl	$255, %eax
	cmovgel	%r15d, %eax
	movd	%xmm0, %edx
	cmpl	$255, %edx
	cmovgel	%r15d, %edx
	pshufd	$85, %xmm0, %xmm0               # xmm0 = xmm0[1,1,1,1]
	movd	%xmm0, %ecx
	cmpl	$255, %ecx
	cmovgel	%r15d, %ecx
	shll	$16, %eax
	shll	$8, %edx
	orl	%eax, %edx
	orl	%ecx, %edx
	movsd	Cf.0(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	Cf.1(%rip), %xmm2               # xmm2 = mem[0],zero
	movsd	Cf.2(%rip), %xmm1               # xmm1 = mem[0],zero
	testb	$1, -304(%rbp)                  # 1-byte Folded Reload
	movsd	.LCPI23_24(%rip), %xmm13        # xmm13 = [-5.0000000000000003E-2,0.0E+0]
	movaps	-128(%rbp), %xmm6               # 16-byte Reload
	movaps	-112(%rbp), %xmm9               # 16-byte Reload
	je	.LBB23_33
# %bb.29:                               #   in Loop: Header=BB23_22 Depth=1
	movapd	-224(%rbp), %xmm3               # 16-byte Reload
	subsd	%xmm14, %xmm3
	movapd	-256(%rbp), %xmm5               # 16-byte Reload
	subsd	%xmm15, %xmm5
	subsd	-144(%rbp), %xmm12              # 16-byte Folded Reload
	mulsd	%xmm2, %xmm5
	mulsd	%xmm0, %xmm3
	addsd	%xmm5, %xmm3
	mulsd	%xmm1, %xmm12
	addsd	%xmm3, %xmm12
	subsd	-448(%rbp), %xmm12              # 16-byte Folded Reload
	divsd	-496(%rbp), %xmm12              # 16-byte Folded Reload
	ucomisd	%xmm12, %xmm11
	jae	.LBB23_33
# %bb.30:                               #   in Loop: Header=BB23_22 Depth=1
	ucomisd	%xmm4, %xmm12
	movl	-68(%rbp), %r14d                # 4-byte Reload
	jae	.LBB23_34
# %bb.31:                               #   in Loop: Header=BB23_22 Depth=1
	movl	%edx, %eax
	shrl	$16, %eax
	movzbl	%al, %eax
	xorps	%xmm3, %xmm3
	cvtsi2sd	%eax, %xmm3
	subsd	%xmm12, %xmm4
	movapd	%xmm12, %xmm5
	mulsd	-616(%rbp), %xmm5               # 8-byte Folded Reload
	mulsd	%xmm4, %xmm3
	addsd	%xmm5, %xmm3
	cvttsd2si	%xmm3, %eax
	movzbl	%dh, %edx
	xorps	%xmm3, %xmm3
	cvtsi2sd	%edx, %xmm3
	movapd	%xmm12, %xmm5
	mulsd	-608(%rbp), %xmm5               # 8-byte Folded Reload
	mulsd	%xmm4, %xmm3
	addsd	%xmm5, %xmm3
	cvttsd2si	%xmm3, %r14d
	movzbl	%cl, %ecx
	xorps	%xmm3, %xmm3
	cvtsi2sd	%ecx, %xmm3
	mulsd	-600(%rbp), %xmm12              # 8-byte Folded Reload
	mulsd	%xmm4, %xmm3
	addsd	%xmm12, %xmm3
	cvttsd2si	%xmm3, %ecx
	shll	$16, %eax
	shll	$8, %r14d
	orl	%ecx, %r14d
	orl	%eax, %r14d
	jmp	.LBB23_34
	.p2align	4, 0x90
.LBB23_33:                              #   in Loop: Header=BB23_22 Depth=1
	movl	%edx, %r14d
.LBB23_34:                              #   in Loop: Header=BB23_22 Depth=1
	movaps	%xmm6, -800(%rbp)
	movaps	%xmm7, -784(%rbp)
	movaps	%xmm8, -768(%rbp)
	movaps	%xmm9, -752(%rbp)
	movsd	%xmm10, -736(%rbp)
	xorl	%r12d, %r12d
	movl	$1, %eax
	leaq	-784(%rbp), %rcx
	jmp	.LBB23_37
	.p2align	4, 0x90
.LBB23_35:                              #   in Loop: Header=BB23_37 Depth=2
	movapd	%xmm7, %xmm9
	subsd	%xmm8, %xmm9
	divsd	%xmm9, %xmm7
	movslq	%r12d, %rdx
	incl	%r12d
	leaq	(%rdx,%rdx,2), %rdx
	subpd	%xmm4, %xmm6
	subsd	%xmm3, %xmm5
	mulsd	%xmm7, %xmm5
	addsd	%xmm3, %xmm5
	unpcklpd	%xmm7, %xmm7                    # xmm7 = xmm7[0,0]
	mulpd	%xmm6, %xmm7
	addpd	%xmm4, %xmm7
	movupd	%xmm7, -896(%rbp,%rdx,8)
	movsd	%xmm5, -880(%rbp,%rdx,8)
.LBB23_36:                              #   in Loop: Header=BB23_37 Depth=2
	incq	%rax
	addq	$24, %rcx
	cmpq	$4, %rax
	je	.LBB23_40
.LBB23_37:                              #   Parent Loop BB23_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	(%rcx), %xmm3                   # xmm3 = mem[0],zero
	cmpq	$3, %rax
	movl	$0, %edx
	cmovneq	%rax, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	movupd	-16(%rcx), %xmm4
	movupd	-800(%rbp,%rdx,8), %xmm6
	movsd	-784(%rbp,%rdx,8), %xmm5        # xmm5 = mem[0],zero
	movapd	%xmm4, %xmm8
	subsd	%xmm14, %xmm8
	movapd	%xmm4, %xmm9
	unpckhpd	%xmm4, %xmm9                    # xmm9 = xmm9[1],xmm4[1]
	subsd	%xmm15, %xmm9
	movapd	%xmm3, %xmm7
	movapd	-144(%rbp), %xmm12              # 16-byte Reload
	subsd	%xmm12, %xmm7
	mulsd	%xmm2, %xmm9
	mulsd	%xmm0, %xmm8
	addsd	%xmm9, %xmm8
	mulsd	%xmm1, %xmm7
	addsd	%xmm8, %xmm7
	addsd	%xmm13, %xmm7
	movapd	%xmm6, %xmm9
	subsd	%xmm14, %xmm9
	movapd	%xmm6, %xmm10
	unpckhpd	%xmm6, %xmm10                   # xmm10 = xmm10[1],xmm6[1]
	subsd	%xmm15, %xmm10
	movapd	%xmm5, %xmm8
	subsd	%xmm12, %xmm8
	mulsd	%xmm2, %xmm10
	mulsd	%xmm0, %xmm9
	addsd	%xmm10, %xmm9
	mulsd	%xmm1, %xmm8
	addsd	%xmm9, %xmm8
	addsd	%xmm13, %xmm8
	ucomisd	%xmm11, %xmm7
	jae	.LBB23_39
# %bb.38:                               #   in Loop: Header=BB23_37 Depth=2
	ucomisd	%xmm11, %xmm8
	jae	.LBB23_35
	jmp	.LBB23_36
	.p2align	4, 0x90
.LBB23_39:                              #   in Loop: Header=BB23_37 Depth=2
	movslq	%r12d, %rdx
	incl	%r12d
	leaq	(%rdx,%rdx,2), %rdx
	movupd	%xmm4, -896(%rbp,%rdx,8)
	movsd	%xmm3, -880(%rbp,%rdx,8)
	ucomisd	%xmm11, %xmm8
	jae	.LBB23_36
	jmp	.LBB23_35
	.p2align	4, 0x90
.LBB23_40:                              #   in Loop: Header=BB23_22 Depth=1
	cmpl	$3, %r12d
	jl	.LBB23_21
# %bb.41:                               #   in Loop: Header=BB23_22 Depth=1
	movsd	Cr.0(%rip), %xmm4               # xmm4 = mem[0],zero
	movsd	Cr.1(%rip), %xmm5               # xmm5 = mem[0],zero
	movsd	Cr.2(%rip), %xmm6               # xmm6 = mem[0],zero
	movsd	Cu.0(%rip), %xmm7               # xmm7 = mem[0],zero
	movsd	Cu.1(%rip), %xmm8               # xmm8 = mem[0],zero
	movsd	Cu.2(%rip), %xmm9               # xmm9 = mem[0],zero
	xorps	%xmm12, %xmm12
	cvtsi2sdl	GW(%rip), %xmm12
	cvtsi2sdl	GH(%rip), %xmm13
	movsd	.LCPI23_9(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	mulsd	%xmm3, %xmm12
	mulsd	%xmm3, %xmm13
	subsd	Csus(%rip), %xmm13
	movl	%r12d, %eax
	movl	%eax, %ecx
	andl	$2147483646, %ecx               # imm = 0x7FFFFFFE
	unpcklpd	%xmm14, %xmm14                  # xmm14 = xmm14[0,0]
	movapd	%xmm14, -64(%rbp)               # 16-byte Spill
	unpcklpd	%xmm15, %xmm15                  # xmm15 = xmm15[0,0]
	movapd	%xmm15, -128(%rbp)              # 16-byte Spill
	movaps	-144(%rbp), %xmm3               # 16-byte Reload
	movlhps	%xmm3, %xmm3                    # xmm3 = xmm3[0,0]
	movaps	%xmm3, -192(%rbp)               # 16-byte Spill
	movaps	%xmm5, -384(%rbp)               # 16-byte Spill
	movlhps	%xmm5, %xmm5                    # xmm5 = xmm5[0,0]
	movaps	%xmm5, -96(%rbp)                # 16-byte Spill
	movaps	%xmm4, -400(%rbp)               # 16-byte Spill
	movlhps	%xmm4, %xmm4                    # xmm4 = xmm4[0,0]
	movaps	%xmm4, -112(%rbp)               # 16-byte Spill
	movaps	%xmm6, -336(%rbp)               # 16-byte Spill
	movlhps	%xmm6, %xmm6                    # xmm6 = xmm6[0,0]
	movaps	%xmm6, -176(%rbp)               # 16-byte Spill
	movaps	%xmm8, -576(%rbp)               # 16-byte Spill
	movlhps	%xmm8, %xmm8                    # xmm8 = xmm8[0,0]
	movaps	%xmm8, -224(%rbp)               # 16-byte Spill
	movaps	%xmm7, -368(%rbp)               # 16-byte Spill
	movlhps	%xmm7, %xmm7                    # xmm7 = xmm7[0,0]
	movaps	%xmm7, -256(%rbp)               # 16-byte Spill
	movapd	%xmm9, -560(%rbp)               # 16-byte Spill
	movapd	%xmm9, %xmm4
	unpcklpd	%xmm9, %xmm4                    # xmm4 = xmm4[0],xmm9[0]
	movapd	%xmm2, %xmm7
	unpcklpd	%xmm2, %xmm7                    # xmm7 = xmm7[0],xmm2[0]
	movapd	%xmm0, %xmm9
	unpcklpd	%xmm0, %xmm9                    # xmm9 = xmm9[0],xmm0[0]
	movapd	%xmm1, %xmm10
	unpcklpd	%xmm1, %xmm10                   # xmm10 = xmm10[0],xmm1[0]
	movsd	Cfoc(%rip), %xmm11              # xmm11 = mem[0],zero
	movapd	%xmm11, -512(%rbp)              # 16-byte Spill
	unpcklpd	%xmm11, %xmm11                  # xmm11 = xmm11[0,0]
	movapd	%xmm12, -544(%rbp)              # 16-byte Spill
	unpcklpd	%xmm12, %xmm12                  # xmm12 = xmm12[0,0]
	movapd	%xmm13, -528(%rbp)              # 16-byte Spill
	unpcklpd	%xmm13, %xmm13                  # xmm13 = xmm13[0,0]
	movl	%r12d, %edx
	shrl	%edx
	andl	$1073741823, %edx               # imm = 0x3FFFFFFF
	shlq	$4, %rdx
	xorl	%esi, %esi
	leaq	-856(%rbp), %rdi
	.p2align	4, 0x90
.LBB23_42:                              #   Parent Loop BB23_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	-40(%rdi), %xmm6                # xmm6 = mem[0],zero
	movhpd	-16(%rdi), %xmm6                # xmm6 = xmm6[0],mem[0]
	movsd	-32(%rdi), %xmm3                # xmm3 = mem[0],zero
	movsd	-24(%rdi), %xmm14               # xmm14 = mem[0],zero
	movhpd	-8(%rdi), %xmm3                 # xmm3 = xmm3[0],mem[0]
	subpd	-64(%rbp), %xmm6                # 16-byte Folded Reload
	subpd	-128(%rbp), %xmm3               # 16-byte Folded Reload
	movhpd	(%rdi), %xmm14                  # xmm14 = xmm14[0],mem[0]
	subpd	-192(%rbp), %xmm14              # 16-byte Folded Reload
	movapd	-96(%rbp), %xmm5                # 16-byte Reload
	mulpd	%xmm3, %xmm5
	movapd	%xmm6, %xmm15
	mulpd	-112(%rbp), %xmm15              # 16-byte Folded Reload
	addpd	%xmm5, %xmm15
	movapd	%xmm14, %xmm5
	mulpd	-176(%rbp), %xmm5               # 16-byte Folded Reload
	addpd	%xmm15, %xmm5
	movapd	-224(%rbp), %xmm15              # 16-byte Reload
	mulpd	%xmm3, %xmm15
	movapd	%xmm6, %xmm8
	mulpd	-256(%rbp), %xmm8               # 16-byte Folded Reload
	addpd	%xmm15, %xmm8
	movapd	%xmm14, %xmm15
	mulpd	%xmm4, %xmm15
	addpd	%xmm8, %xmm15
	mulpd	%xmm7, %xmm3
	mulpd	%xmm9, %xmm6
	addpd	%xmm3, %xmm6
	mulpd	%xmm10, %xmm14
	addpd	%xmm6, %xmm14
	divpd	%xmm14, %xmm5
	mulpd	%xmm11, %xmm5
	addpd	%xmm12, %xmm5
	movapd	%xmm5, -720(%rbp,%rsi)
	divpd	%xmm14, %xmm15
	movapd	%xmm13, %xmm3
	mulpd	%xmm11, %xmm15
	subpd	%xmm15, %xmm3
	movapd	.LCPI23_25(%rip), %xmm5         # xmm5 = [1.0E+0,1.0E+0]
	divpd	%xmm14, %xmm5
	movapd	%xmm3, -688(%rbp,%rsi)
	movapd	%xmm5, -656(%rbp,%rsi)
	addq	$48, %rdi
	addq	$16, %rsi
	cmpq	%rsi, %rdx
	jne	.LBB23_42
# %bb.43:                               #   in Loop: Header=BB23_22 Depth=1
	cmpq	%rax, %rcx
	movsd	.LCPI23_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	movapd	-416(%rbp), %xmm5               # 16-byte Reload
	movapd	-208(%rbp), %xmm7               # 16-byte Reload
	movapd	-400(%rbp), %xmm8               # 16-byte Reload
	movapd	-384(%rbp), %xmm9               # 16-byte Reload
	movapd	-336(%rbp), %xmm10              # 16-byte Reload
	movapd	-368(%rbp), %xmm11              # 16-byte Reload
	movapd	-576(%rbp), %xmm12              # 16-byte Reload
	movapd	-560(%rbp), %xmm13              # 16-byte Reload
	movapd	-544(%rbp), %xmm14              # 16-byte Reload
	movapd	-528(%rbp), %xmm15              # 16-byte Reload
	movapd	-512(%rbp), %xmm4               # 16-byte Reload
	je	.LBB23_46
# %bb.44:                               #   in Loop: Header=BB23_22 Depth=1
	unpcklpd	%xmm2, %xmm9                    # xmm9 = xmm9[0],xmm2[0]
	unpcklpd	%xmm0, %xmm8                    # xmm8 = xmm8[0],xmm0[0]
	unpcklpd	%xmm1, %xmm10                   # xmm10 = xmm10[0],xmm1[0]
	movl	%eax, %edx
	shrl	%edx
	andl	$1073741823, %edx               # imm = 0x3FFFFFFF
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$4, %rdx
	leaq	-880(%rbp), %rsi
	addq	%rsi, %rdx
	.p2align	4, 0x90
.LBB23_45:                              #   Parent Loop BB23_22 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	-16(%rdx), %xmm0                # xmm0 = mem[0],zero
	movsd	-8(%rdx), %xmm2                 # xmm2 = mem[0],zero
	subsd	%xmm5, %xmm0
	subsd	%xmm7, %xmm2
	movapd	%xmm12, %xmm1
	mulsd	%xmm2, %xmm1
	movapd	%xmm5, %xmm6
	movapd	%xmm3, %xmm5
	movapd	%xmm0, %xmm3
	mulsd	%xmm11, %xmm3
	addsd	%xmm1, %xmm3
	movsd	(%rdx), %xmm1                   # xmm1 = mem[0],zero
	subsd	-144(%rbp), %xmm1               # 16-byte Folded Reload
	unpcklpd	%xmm2, %xmm2                    # xmm2 = xmm2[0,0]
	mulpd	%xmm9, %xmm2
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	mulpd	%xmm8, %xmm0
	addpd	%xmm2, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm13, %xmm2
	addsd	%xmm3, %xmm2
	movapd	%xmm5, %xmm3
	movapd	%xmm6, %xmm5
	unpcklpd	%xmm1, %xmm1                    # xmm1 = xmm1[0,0]
	mulpd	%xmm10, %xmm1
	addpd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	unpckhpd	%xmm1, %xmm0                    # xmm0 = xmm0[1],xmm1[1]
	divsd	%xmm0, %xmm1
	mulsd	%xmm4, %xmm1
	addsd	%xmm14, %xmm1
	movsd	%xmm1, -720(%rbp,%rcx,8)
	divsd	%xmm0, %xmm2
	movapd	%xmm15, %xmm1
	mulsd	%xmm4, %xmm2
	subsd	%xmm2, %xmm1
	movapd	%xmm3, %xmm2
	divsd	%xmm0, %xmm2
	movsd	%xmm1, -688(%rbp,%rcx,8)
	movsd	%xmm2, -656(%rbp,%rcx,8)
	incq	%rcx
	addq	$24, %rdx
	cmpq	%rcx, %rax
	jne	.LBB23_45
.LBB23_46:                              #   in Loop: Header=BB23_22 Depth=1
	movsd	-720(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	-712(%rbp), %xmm3               # xmm3 = mem[0],zero
	movsd	-688(%rbp), %xmm1               # xmm1 = mem[0],zero
	movsd	-680(%rbp), %xmm4               # xmm4 = mem[0],zero
	movsd	-656(%rbp), %xmm2               # xmm2 = mem[0],zero
	movsd	-648(%rbp), %xmm5               # xmm5 = mem[0],zero
	movsd	-704(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-672(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-640(%rbp), %xmm8               # xmm8 = mem[0],zero
	movsd	%xmm8, -112(%rbp)               # 8-byte Spill
	movsd	%xmm8, (%rsp)
	movsd	%xmm0, -144(%rbp)               # 8-byte Spill
	movsd	%xmm1, -64(%rbp)                # 8-byte Spill
	movsd	%xmm2, -128(%rbp)               # 8-byte Spill
	movsd	%xmm6, -192(%rbp)               # 8-byte Spill
	movsd	%xmm7, -96(%rbp)                # 8-byte Spill
	movl	%r14d, %edi
	callq	tri3s
	cmpl	$4, %r12d
	jne	.LBB23_20
# %bb.47:                               #   in Loop: Header=BB23_22 Depth=1
	movsd	-696(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-664(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-632(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	%xmm0, (%rsp)
	movsd	-144(%rbp), %xmm0               # 8-byte Reload
                                        # xmm0 = mem[0],zero
	movsd	-64(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	movsd	-128(%rbp), %xmm2               # 8-byte Reload
                                        # xmm2 = mem[0],zero
	movsd	-192(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	movsd	-96(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	movsd	-112(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	movl	%r14d, %edi
	callq	tri3s
	jmp	.LBB23_20
.LBB23_48:
	cmpl	$0, -424(%rbp)                  # 4-byte Folded Reload
	jle	.LBB23_115
# %bb.49:
	movslq	-160(%rbp), %rax                # 4-byte Folded Reload
	leaq	(%rax,%rax,4), %rax
	leaq	(%rbx,%rax,8), %rax
	addq	$256, %rax                      # imm = 0x100
	movq	%rax, -296(%rbp)                # 8-byte Spill
	movslq	GW(%rip), %rcx
	leal	-1(%rcx), %eax
	movl	%eax, -280(%rbp)                # 4-byte Spill
	movl	GH(%rip), %eax
	movq	%rax, -272(%rbp)                # 8-byte Spill
	decl	%eax
	movl	%eax, -496(%rbp)                # 4-byte Spill
	movq	GP(%rip), %rdx
	movq	%rcx, %rax
	movq	%rcx, -288(%rbp)                # 8-byte Spill
	shlq	$2, %rcx
	movq	%rcx, -256(%rbp)                # 8-byte Spill
	movq	%rdx, -264(%rbp)                # 8-byte Spill
	leaq	16(%rdx), %rax
	movq	%rax, -480(%rbp)                # 8-byte Spill
	movl	$2155905153, %r15d              # imm = 0x80808081
	xorl	%ecx, %ecx
	jmp	.LBB23_51
	.p2align	4, 0x90
.LBB23_50:                              #   in Loop: Header=BB23_51 Depth=1
	movq	-448(%rbp), %rcx                # 8-byte Reload
	incq	%rcx
	cmpq	-424(%rbp), %rcx                # 8-byte Folded Reload
	je	.LBB23_115
.LBB23_51:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB23_59 Depth 2
                                        #       Child Loop BB23_111 Depth 3
                                        #       Child Loop BB23_114 Depth 3
                                        #       Child Loop BB23_106 Depth 3
                                        #       Child Loop BB23_109 Depth 3
	leaq	(%rcx,%rcx,8), %rax
	leaq	(%rax,%rax,2), %rax
	movq	%rcx, -448(%rbp)                # 8-byte Spill
	addq	%rcx, %rax
	movq	-296(%rbp), %rcx                # 8-byte Reload
	movslq	(%rcx,%rax), %rbx
	movslq	4(%rcx,%rax), %r14
	movl	8(%rcx,%rax), %edx
	movl	%edx, -128(%rbp)                # 4-byte Spill
	movl	12(%rcx,%rax), %r12d
	movl	16(%rcx,%rax), %edx
	movl	%edx, -64(%rbp)                 # 4-byte Spill
	movl	20(%rcx,%rax), %r13d
	movl	24(%rcx,%rax), %edi
	movl	%edi, -192(%rbp)                # 4-byte Spill
	callq	gl_rgb
	movl	-128(%rbp), %r11d               # 4-byte Reload
	movdqa	.LCPI23_29(%rip), %xmm12        # xmm12 = [0,255,255,255,0,255,255,255,0,255,255,255,0,255,255,255]
	movdqa	.LCPI23_28(%rip), %xmm11        # xmm11 = [0,65535,0,65535,0,65535,0,65535]
	movdqa	.LCPI23_27(%rip), %xmm10        # xmm10 = [2155905153,2155905153,2155905153,2155905153]
	movdqa	.LCPI23_26(%rip), %xmm9         # xmm9 = [255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0]
	movl	%eax, -144(%rbp)                # 4-byte Spill
	movl	%r11d, %eax
	subl	%ebx, %eax
	cltq
	movl	%r13d, %ecx
	subl	%r14d, %ecx
	movslq	%ecx, %rcx
	imulq	%rax, %rcx
	movl	%r12d, %eax
	movq	%r14, %r8
	subl	%r14d, %eax
	movq	%rbx, %r14
	movl	-64(%rbp), %ebx                 # 4-byte Reload
	cltq
	movl	%ebx, %edx
	subl	%r14d, %edx
	movslq	%edx, %rdx
	imulq	%rax, %rdx
	cmpq	%rdx, %rcx
	je	.LBB23_50
# %bb.52:                               #   in Loop: Header=BB23_51 Depth=1
	cmpl	%r11d, %r14d
	movl	%r11d, %edi
	cmovll	%r14d, %edi
	movl	%r11d, %r9d
	cmovgl	%r14d, %r9d
	cmpl	%ebx, %edi
	cmovgel	%ebx, %edi
	cmpl	%ebx, %r9d
	cmovlel	%ebx, %r9d
	movq	%r8, %rsi
	cmpl	%r12d, %esi
	movl	%r12d, %eax
	cmovll	%esi, %eax
	movl	%r12d, %r10d
	cmovgl	%esi, %r10d
	cmpl	%r13d, %eax
	cmovgel	%r13d, %eax
	cmpl	%r13d, %r10d
	cmovlel	%r13d, %r10d
	testl	%edi, %edi
	movl	$0, %esi
	cmovlel	%esi, %edi
	movl	%edi, -176(%rbp)                # 4-byte Spill
	testl	%eax, %eax
	cmovlel	%esi, %eax
	cmpl	-288(%rbp), %r9d                # 4-byte Folded Reload
	cmovgel	-280(%rbp), %r9d                # 4-byte Folded Reload
	movl	%r9d, -112(%rbp)                # 4-byte Spill
	cmpl	-272(%rbp), %r10d               # 4-byte Folded Reload
	cmovgel	-496(%rbp), %r10d               # 4-byte Folded Reload
	movq	%r10, -224(%rbp)                # 8-byte Spill
	cmpq	%rdx, %rcx
	jge	.LBB23_54
# %bb.53:                               #   in Loop: Header=BB23_51 Depth=1
	movl	%r12d, %ecx
	movl	%r11d, %edi
	jmp	.LBB23_55
	.p2align	4, 0x90
.LBB23_54:                              #   in Loop: Header=BB23_51 Depth=1
	movl	%r13d, %ecx
	movl	%ebx, %edi
	movl	%r12d, %r13d
	movl	%r11d, %ebx
.LBB23_55:                              #   in Loop: Header=BB23_51 Depth=1
	movl	-192(%rbp), %r9d                # 4-byte Reload
	movl	%r9d, %r11d
	shrl	$24, %r11d
	cmpl	$255, %r11d
	sete	%dl
	cmpl	$16777216, %r9d                 # imm = 0x1000000
	setb	-352(%rbp)                      # 1-byte Folded Spill
	cmpl	-224(%rbp), %eax                # 4-byte Folded Reload
	jg	.LBB23_50
# %bb.56:                               #   in Loop: Header=BB23_51 Depth=1
	orb	%dl, -352(%rbp)                 # 1-byte Folded Spill
	movl	%r11d, %esi
	movl	$-1, %edx
	cmovnel	%edx, %esi
	movslq	%r13d, %r13
	addq	%r13, %r13
	movq	%r8, %r9
	addq	%r8, %r9
	movslq	%ebx, %rdx
	movq	%rdx, -64(%rbp)                 # 8-byte Spill
	leaq	(%rdx,%rdx), %r8
	leaq	(%r14,%r14), %r10
	movq	%r8, %rbx
	subq	%r10, %rbx
	movq	%rbx, -384(%rbp)                # 8-byte Spill
	movslq	%edi, %rdi
	leaq	(%rdi,%rdi), %rbx
	subq	%rbx, %r10
	movq	%r10, -400(%rbp)                # 8-byte Spill
	subq	%r8, %rbx
	movq	%rbx, -336(%rbp)                # 8-byte Spill
	movl	-144(%rbp), %ebx                # 4-byte Reload
	movl	%ebx, %r8d
	shrl	$16, %r8d
	movzbl	%r8b, %r10d
	movl	%ecx, %edx
	movzbl	%bh, %ecx
	movq	%r14, %r12
	movzbl	%bl, %r14d
	imull	%esi, %r10d
	imull	%esi, %ecx
	imull	%esi, %r14d
	movq	%r13, %rsi
	subq	%r9, %rsi
	leaq	(%rsi,%rsi), %r8
	movq	%r8, -560(%rbp)                 # 8-byte Spill
	negq	%r8
	movq	%r8, -592(%rbp)                 # 8-byte Spill
	leaq	-1(,%r12,2), %r8
	movq	%rsi, -368(%rbp)                # 8-byte Spill
	imulq	%rsi, %r8
	movq	%r8, -160(%rbp)                 # 8-byte Spill
	movslq	%edx, %rsi
	addq	%rsi, %rsi
	movq	%rsi, %r8
	subq	%r13, %r8
	leaq	(%r8,%r8), %r12
	movq	%r12, -544(%rbp)                # 8-byte Spill
	negq	%r12
	movq	%r12, -312(%rbp)                # 8-byte Spill
	movq	-64(%rbp), %rdx                 # 8-byte Reload
	leaq	-1(,%rdx,2), %rdx
	movq	%r8, -464(%rbp)                 # 8-byte Spill
	imulq	%r8, %rdx
	movq	%rdx, %r8
	movq	%r9, -416(%rbp)                 # 8-byte Spill
	movq	%rsi, -96(%rbp)                 # 8-byte Spill
	subq	%rsi, %r9
	leaq	(%r9,%r9), %rdx
	movq	%rdx, -528(%rbp)                # 8-byte Spill
	negq	%rdx
	movq	%rdx, -304(%rbp)                # 8-byte Spill
	leaq	-1(,%rdi,2), %rdx
	movq	%r9, -232(%rbp)                 # 8-byte Spill
	imulq	%r9, %rdx
	movq	%rdx, -152(%rbp)                # 8-byte Spill
	xorl	$255, %r11d
	movl	%eax, %r12d
	movq	-224(%rbp), %rax                # 8-byte Reload
	incl	%eax
	movq	%rax, -224(%rbp)                # 8-byte Spill
	movd	%r11d, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	movl	%r10d, -64(%rbp)                # 4-byte Spill
	movd	%r10d, %xmm1
	pshufd	$0, %xmm1, %xmm1                # xmm1 = xmm1[0,0,0,0]
	movl	%ecx, -128(%rbp)                # 4-byte Spill
	movd	%ecx, %xmm2
	pshufd	$0, %xmm2, %xmm2                # xmm2 = xmm2[0,0,0,0]
	movl	%r14d, -192(%rbp)               # 4-byte Spill
	movd	%r14d, %xmm3
	pshufd	$0, %xmm3, %xmm3                # xmm3 = xmm3[0,0,0,0]
	movd	%ebx, %xmm4
	pshufd	$0, %xmm4, %xmm4                # xmm4 = xmm4[0,0,0,0]
	movq	-256(%rbp), %r10                # 8-byte Reload
	imulq	%r12, %r10
	movq	-264(%rbp), %rax                # 8-byte Reload
	leaq	(%rax,%r10), %r9
	addq	-480(%rbp), %r10                # 8-byte Folded Reload
	movslq	-112(%rbp), %rax                # 4-byte Folded Reload
	movq	%rax, -512(%rbp)                # 8-byte Spill
	movl	-176(%rbp), %eax                # 4-byte Reload
	movq	%rax, -576(%rbp)                # 8-byte Spill
	movq	%r13, -208(%rbp)                # 8-byte Spill
	jmp	.LBB23_59
	.p2align	4, 0x90
.LBB23_57:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdi, %rdi
	jle	.LBB23_99
	.p2align	4, 0x90
.LBB23_58:                              #   in Loop: Header=BB23_59 Depth=2
	incq	%r12
	movq	-256(%rbp), %rax                # 8-byte Reload
	addq	%rax, %r9
	addq	%rax, %r10
	cmpq	-224(%rbp), %r12                # 8-byte Folded Reload
	je	.LBB23_50
.LBB23_59:                              #   Parent Loop BB23_51 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB23_111 Depth 3
                                        #       Child Loop BB23_114 Depth 3
                                        #       Child Loop BB23_106 Depth 3
                                        #       Child Loop BB23_109 Depth 3
	leaq	1(,%r12,2), %rsi
	movq	%rsi, %rdi
	movq	-416(%rbp), %rbx                # 8-byte Reload
	subq	%rbx, %rdi
	imulq	-384(%rbp), %rdi                # 8-byte Folded Reload
	addq	-160(%rbp), %rdi                # 8-byte Folded Reload
	movq	%rdi, %rcx
	negq	%rcx
	cmpq	$0, -368(%rbp)                  # 8-byte Folded Reload
	js	.LBB23_62
# %bb.60:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	%rbx, %r13
	jne	.LBB23_64
# %bb.61:                               #   in Loop: Header=BB23_59 Depth=2
	testq	%rcx, %rcx
	movl	-176(%rbp), %ecx                # 4-byte Reload
	movl	$1, %eax
	cmovgl	%eax, %ecx
	movl	-112(%rbp), %eax                # 4-byte Reload
	movl	%eax, %r14d
	movl	$0, %eax
	cmovgl	%eax, %r14d
	jmp	.LBB23_72
	.p2align	4, 0x90
.LBB23_62:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	movq	-592(%rbp), %r14                # 8-byte Reload
	orq	%r14, %rax
	shrq	$32, %rax
	je	.LBB23_66
# %bb.63:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	cqto
	idivq	%r14
	jmp	.LBB23_67
	.p2align	4, 0x90
.LBB23_64:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	movq	-560(%rbp), %rcx                # 8-byte Reload
	orq	%rcx, %rax
	shrq	$32, %rax
	je	.LBB23_69
# %bb.65:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	cqto
	idivq	%rcx
	jmp	.LBB23_70
.LBB23_66:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r14d
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_67:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdx, %rdx
	setne	%dl
	testq	%rcx, %rcx
	setg	%cl
	andb	%dl, %cl
	movzbl	%cl, %edx
	subq	%rax, %rdx
	movl	-176(%rbp), %ecx                # 4-byte Reload
	movl	-112(%rbp), %eax                # 4-byte Reload
	movl	%eax, %r14d
	cmpq	-576(%rbp), %rdx                # 8-byte Folded Reload
	jle	.LBB23_72
# %bb.68:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$2000000000, %rdx               # imm = 0x77359400
	movl	$2000000000, %eax               # imm = 0x77359400
	cmovgeq	%rax, %rdx
	movl	%edx, %ecx
	movl	-112(%rbp), %eax                # 4-byte Reload
	movl	%eax, %r14d
	jmp	.LBB23_72
.LBB23_69:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_70:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdx, %rdx
	setne	%cl
	testq	%rdi, %rdi
	sets	%dl
	andb	%cl, %dl
	movzbl	%dl, %ecx
	subq	%rcx, %rax
	movl	-176(%rbp), %ecx                # 4-byte Reload
	movl	-112(%rbp), %edx                # 4-byte Reload
	movl	%edx, %r14d
	cmpq	-512(%rbp), %rax                # 8-byte Folded Reload
	jge	.LBB23_72
# %bb.71:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$-1999999999, %rax              # imm = 0x88CA6C01
	movq	$-2000000000, %rcx              # imm = 0x88CA6C00
	cmovlq	%rcx, %rax
	movl	-176(%rbp), %ecx                # 4-byte Reload
	movl	%eax, %r14d
	.p2align	4, 0x90
.LBB23_72:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rdi
	subq	%r13, %rdi
	imulq	-336(%rbp), %rdi                # 8-byte Folded Reload
	addq	%r8, %rdi
	movq	%r13, %rax
	movq	%rdi, %r13
	negq	%r13
	cmpq	$0, -464(%rbp)                  # 8-byte Folded Reload
	js	.LBB23_75
# %bb.73:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	%rax, -96(%rbp)                 # 8-byte Folded Reload
	jne	.LBB23_77
# %bb.74:                               #   in Loop: Header=BB23_59 Depth=2
	testq	%r13, %r13
	movl	$1, %eax
	cmovgl	%eax, %ecx
	movl	$0, %eax
	cmovgl	%eax, %r14d
	movq	-208(%rbp), %r13                # 8-byte Reload
	jmp	.LBB23_86
	.p2align	4, 0x90
.LBB23_75:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%r8, %r15
	movq	%rdi, %rax
	movq	-312(%rbp), %r8                 # 8-byte Reload
	orq	%r8, %rax
	shrq	$32, %rax
	je	.LBB23_79
# %bb.76:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	cqto
	idivq	%r8
	jmp	.LBB23_80
	.p2align	4, 0x90
.LBB23_77:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	movq	-544(%rbp), %r13                # 8-byte Reload
	orq	%r13, %rax
	shrq	$32, %rax
	je	.LBB23_83
# %bb.78:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rdi, %rax
	cqto
	idivq	%r13
	jmp	.LBB23_84
.LBB23_79:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r8d
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_80:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdx, %rdx
	setne	%dl
	testq	%r13, %r13
	setg	%dil
	andb	%dl, %dil
	movzbl	%dil, %edx
	subq	%rax, %rdx
	movslq	%ecx, %rax
	cmpq	%rax, %rdx
	movq	%r15, %r8
	jle	.LBB23_82
# %bb.81:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$2000000000, %rdx               # imm = 0x77359400
	movl	$2000000000, %eax               # imm = 0x77359400
	cmovgeq	%rax, %rdx
	movl	%edx, %ecx
.LBB23_82:                              #   in Loop: Header=BB23_59 Depth=2
	movq	-208(%rbp), %r13                # 8-byte Reload
	movq	-96(%rbp), %rax                 # 8-byte Reload
	movl	$2155905153, %r15d              # imm = 0x80808081
	jmp	.LBB23_87
.LBB23_83:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%r13d
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_84:                              #   in Loop: Header=BB23_59 Depth=2
	movq	-208(%rbp), %r13                # 8-byte Reload
	testq	%rdx, %rdx
	setne	%dl
	testq	%rdi, %rdi
	sets	%dil
	andb	%dl, %dil
	movzbl	%dil, %edx
	subq	%rdx, %rax
	movslq	%r14d, %rdx
	cmpq	%rdx, %rax
	jge	.LBB23_86
# %bb.85:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$-1999999999, %rax              # imm = 0x88CA6C01
	movq	$-2000000000, %rdx              # imm = 0x88CA6C00
	cmovlq	%rdx, %rax
	movl	%eax, %r14d
.LBB23_86:                              #   in Loop: Header=BB23_59 Depth=2
	movq	-96(%rbp), %rax                 # 8-byte Reload
.LBB23_87:                              #   in Loop: Header=BB23_59 Depth=2
	subq	%rax, %rsi
	imulq	-400(%rbp), %rsi                # 8-byte Folded Reload
	addq	-152(%rbp), %rsi                # 8-byte Folded Reload
	movq	%rsi, %rdi
	negq	%rdi
	cmpq	$0, -232(%rbp)                  # 8-byte Folded Reload
	js	.LBB23_91
# %bb.88:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	%rax, %rbx
	je	.LBB23_57
# %bb.89:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rax
	movq	-528(%rbp), %rdi                # 8-byte Reload
	orq	%rdi, %rax
	shrq	$32, %rax
	je	.LBB23_96
# %bb.90:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rax
	cqto
	idivq	%rdi
	jmp	.LBB23_97
	.p2align	4, 0x90
.LBB23_91:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rax
	movq	-304(%rbp), %rbx                # 8-byte Reload
	orq	%rbx, %rax
	shrq	$32, %rax
	je	.LBB23_93
# %bb.92:                               #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rax
	cqto
	idivq	%rbx
	jmp	.LBB23_94
.LBB23_93:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%ebx
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_94:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdx, %rdx
	setne	%dl
	testq	%rdi, %rdi
	setg	%sil
	andb	%dl, %sil
	movzbl	%sil, %edx
	subq	%rax, %rdx
	movslq	%ecx, %rax
	cmpq	%rax, %rdx
	jle	.LBB23_99
# %bb.95:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$2000000000, %rdx               # imm = 0x77359400
	movl	$2000000000, %eax               # imm = 0x77359400
	cmovgeq	%rax, %rdx
	movl	%edx, %ecx
	jmp	.LBB23_99
.LBB23_96:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%edi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
.LBB23_97:                              #   in Loop: Header=BB23_59 Depth=2
	testq	%rdx, %rdx
	setne	%dl
	testq	%rsi, %rsi
	sets	%sil
	andb	%dl, %sil
	movzbl	%sil, %edx
	subq	%rdx, %rax
	movslq	%r14d, %rdx
	cmpq	%rdx, %rax
	jge	.LBB23_99
# %bb.98:                               #   in Loop: Header=BB23_59 Depth=2
	cmpq	$-1999999999, %rax              # imm = 0x88CA6C01
	movq	$-2000000000, %rdx              # imm = 0x88CA6C00
	cmovlq	%rdx, %rax
	movl	%eax, %r14d
	.p2align	4, 0x90
.LBB23_99:                              #   in Loop: Header=BB23_59 Depth=2
	movl	%r14d, %edx
	subl	%ecx, %edx
	jl	.LBB23_58
# %bb.100:                              #   in Loop: Header=BB23_59 Depth=2
	movslq	%ecx, %rsi
	leaq	1(%rdx), %rax
	cmpb	$0, -352(%rbp)                  # 1-byte Folded Reload
	je	.LBB23_103
# %bb.101:                              #   in Loop: Header=BB23_59 Depth=2
	cmpl	$7, %edx
	jae	.LBB23_105
# %bb.102:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rcx
	jmp	.LBB23_108
	.p2align	4, 0x90
.LBB23_103:                             #   in Loop: Header=BB23_59 Depth=2
	cmpl	$3, %edx
	jae	.LBB23_110
# %bb.104:                              #   in Loop: Header=BB23_59 Depth=2
	movq	%rsi, %rcx
	jmp	.LBB23_113
.LBB23_105:                             #   in Loop: Header=BB23_59 Depth=2
	movq	%rax, %rdx
	movabsq	$8589934584, %rcx               # imm = 0x1FFFFFFF8
	andq	%rcx, %rdx
	leaq	(%rdx,%rsi), %rcx
	leaq	(%r10,%rsi,4), %rdi
	leaq	(%r9,%rsi,4), %rsi
	xorl	%ebx, %ebx
	.p2align	4, 0x90
.LBB23_106:                             #   Parent Loop BB23_51 Depth=1
                                        #     Parent Loop BB23_59 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movdqu	%xmm4, (%rsi,%rbx,4)
	movdqu	%xmm4, (%rdi,%rbx,4)
	addq	$8, %rbx
	cmpq	%rbx, %rdx
	jne	.LBB23_106
# %bb.107:                              #   in Loop: Header=BB23_59 Depth=2
	cmpq	%rdx, %rax
	je	.LBB23_58
.LBB23_108:                             #   in Loop: Header=BB23_59 Depth=2
	subl	%ecx, %r14d
	incl	%r14d
	leaq	(%r9,%rcx,4), %rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB23_109:                             #   Parent Loop BB23_51 Depth=1
                                        #     Parent Loop BB23_59 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	-144(%rbp), %edx                # 4-byte Reload
	movl	%edx, (%rax,%rcx,4)
	incq	%rcx
	cmpl	%ecx, %r14d
	jne	.LBB23_109
	jmp	.LBB23_58
.LBB23_110:                             #   in Loop: Header=BB23_59 Depth=2
	movabsq	$8589934584, %rcx               # imm = 0x1FFFFFFF8
	leaq	4(%rcx), %rdx
	andq	%rax, %rdx
	leaq	(%rdx,%rsi), %rcx
	leaq	(%r9,%rsi,4), %rsi
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB23_111:                             #   Parent Loop BB23_51 Depth=1
                                        #     Parent Loop BB23_59 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movdqu	(%rsi,%rdi,4), %xmm5
	movdqa	%xmm5, %xmm6
	psrld	$16, %xmm6
	pand	%xmm9, %xmm6
	pmaddwd	%xmm0, %xmm6
	paddd	%xmm1, %xmm6
	pshufd	$245, %xmm6, %xmm7              # xmm7 = xmm6[1,1,3,3]
	pmuludq	%xmm10, %xmm6
	pshufd	$237, %xmm6, %xmm6              # xmm6 = xmm6[1,3,2,3]
	pmuludq	%xmm10, %xmm7
	pshufd	$237, %xmm7, %xmm7              # xmm7 = xmm7[1,3,2,3]
	punpckldq	%xmm7, %xmm6            # xmm6 = xmm6[0],xmm7[0],xmm6[1],xmm7[1]
	pslld	$9, %xmm6
	pand	%xmm11, %xmm6
	movdqa	%xmm5, %xmm7
	psrld	$8, %xmm7
	pand	%xmm9, %xmm7
	pmaddwd	%xmm0, %xmm7
	paddd	%xmm2, %xmm7
	pshufd	$245, %xmm7, %xmm8              # xmm8 = xmm7[1,1,3,3]
	pmuludq	%xmm10, %xmm7
	pshufd	$237, %xmm7, %xmm7              # xmm7 = xmm7[1,3,2,3]
	pmuludq	%xmm10, %xmm8
	pshufd	$237, %xmm8, %xmm8              # xmm8 = xmm8[1,3,2,3]
	punpckldq	%xmm8, %xmm7            # xmm7 = xmm7[0],xmm8[0],xmm7[1],xmm8[1]
	paddd	%xmm7, %xmm7
	pand	%xmm12, %xmm7
	pand	%xmm9, %xmm5
	pmaddwd	%xmm0, %xmm5
	paddd	%xmm3, %xmm5
	pshufd	$245, %xmm5, %xmm8              # xmm8 = xmm5[1,1,3,3]
	pmuludq	%xmm10, %xmm5
	pshufd	$237, %xmm5, %xmm5              # xmm5 = xmm5[1,3,2,3]
	pmuludq	%xmm10, %xmm8
	pshufd	$237, %xmm8, %xmm8              # xmm8 = xmm8[1,3,2,3]
	punpckldq	%xmm8, %xmm5            # xmm5 = xmm5[0],xmm8[0],xmm5[1],xmm8[1]
	psrld	$7, %xmm5
	por	%xmm7, %xmm5
	por	%xmm6, %xmm5
	movdqu	%xmm5, (%rsi,%rdi,4)
	addq	$4, %rdi
	cmpq	%rdi, %rdx
	jne	.LBB23_111
# %bb.112:                              #   in Loop: Header=BB23_59 Depth=2
	cmpq	%rdx, %rax
	je	.LBB23_58
.LBB23_113:                             #   in Loop: Header=BB23_59 Depth=2
	subl	%ecx, %r14d
	incl	%r14d
	leaq	(%r9,%rcx,4), %rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB23_114:                             #   Parent Loop BB23_51 Depth=1
                                        #     Parent Loop BB23_59 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	(%rax,%rcx,4), %ebx
	movzbl	%bh, %edx
	movzbl	%bl, %esi
	shrl	$16, %ebx
	movzbl	%bl, %edi
	imull	%r11d, %edi
	addl	-64(%rbp), %edi                 # 4-byte Folded Reload
	imulq	%r15, %rdi
	shrq	$32, %rdi
	andl	$-128, %edi
	shll	$9, %edi
	imull	%r11d, %edx
	addl	-128(%rbp), %edx                # 4-byte Folded Reload
	imulq	%r15, %rdx
	shrq	$32, %rdx
	andl	$-128, %edx
	addl	%edx, %edx
	imull	%r11d, %esi
	addl	-192(%rbp), %esi                # 4-byte Folded Reload
	imulq	%r15, %rsi
	shrq	$39, %rsi
	orl	%edx, %esi
	orl	%edi, %esi
	movl	%esi, (%rax,%rcx,4)
	incq	%rcx
	cmpl	%ecx, %r14d
	jne	.LBB23_114
	jmp	.LBB23_58
.LBB23_115:
	addq	$872, %rsp                      # imm = 0x368
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end23:
	.size	gl_deseneaza, .Lfunc_end23-gl_deseneaza
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function pe_ecran
.LCPI24_0:
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
.LCPI24_1:
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
.LCPI24_2:
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	0                               # 0x0
	.byte	255                             # 0xff
	.byte	0                               # 0x0
	.text
	.p2align	4, 0x90
	.type	pe_ecran,@function
pe_ecran:                               # @pe_ecran
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$64, %rsp
	movq	%rdi, -56(%rbp)                 # 8-byte Spill
	cmpl	$0, rosu_jos(%rip)
	je	.LBB24_14
# %bb.1:
	movl	ina(%rip), %eax
	movq	%rax, -64(%rbp)                 # 8-byte Spill
	testl	%eax, %eax
	jle	.LBB24_18
# %bb.2:
	movq	lfb(%rip), %r8
	movslq	pas(%rip), %r9
	testq	%r9, %r9
	sets	%al
	movl	lat(%rip), %edi
	movslq	%edi, %r13
	movq	-64(%rbp), %rcx                 # 8-byte Reload
	leaq	-1(%rcx), %rdx
	movq	%rdx, %rsi
	imulq	%r9, %rsi
	addq	%rdi, %rsi
	leaq	(%r8,%rsi,4), %rsi
	imulq	%r13, %rdx
	addq	%rdi, %rdx
	movq	-56(%rbp), %rcx                 # 8-byte Reload
	leaq	(%rcx,%rdx,4), %rdx
	cmpq	%rdx, %r8
	setb	%dl
	cmpq	%rcx, %rsi
	seta	%sil
	andb	%dl, %sil
	orb	%al, %sil
	movb	%sil, -41(%rbp)                 # 1-byte Spill
	movl	%r13d, %eax
	andl	$2147483640, %eax               # imm = 0x7FFFFFF8
	movq	%rax, -96(%rbp)                 # 8-byte Spill
	leaq	-1(%rdi), %rax
	movq	%rax, -104(%rbp)                # 8-byte Spill
	leaq	16(%rcx), %rbx
	leaq	(,%r13,4), %r14
	leaq	16(%r8), %r15
	movq	%r9, -80(%rbp)                  # 8-byte Spill
	leaq	(,%r9,4), %r12
	movq	%r13, -72(%rbp)                 # 8-byte Spill
                                        # kill: def $r13d killed $r13d killed $r13 def $r13
	shrl	$3, %r13d
	andl	$268435455, %r13d               # imm = 0xFFFFFFF
	shlq	$5, %r13
	movq	%r8, -88(%rbp)                  # 8-byte Spill
	leaq	4(%r8), %rsi
	movdqa	.LCPI24_0(%rip), %xmm0          # xmm0 = [0,255,0,0,0,255,0,0,0,255,0,0,0,255,0,0]
	movdqa	.LCPI24_1(%rip), %xmm1          # xmm1 = [255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0]
	movdqa	.LCPI24_2(%rip), %xmm2          # xmm2 = [0,0,255,0,0,0,255,0,0,0,255,0,0,0,255,0]
	xorl	%edx, %edx
	movq	%rcx, %rax
	jmp	.LBB24_3
	.p2align	4, 0x90
.LBB24_12:                              #   in Loop: Header=BB24_3 Depth=1
	incq	%rdx
	addq	%r14, %rbx
	addq	%r12, %r15
	addq	%r12, %rsi
	addq	%r14, %rax
	cmpq	-64(%rbp), %rdx                 # 8-byte Folded Reload
	je	.LBB24_18
.LBB24_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB24_7 Depth 2
                                        #     Child Loop BB24_13 Depth 2
	testl	%edi, %edi
	jle	.LBB24_12
# %bb.4:                                #   in Loop: Header=BB24_3 Depth=1
	cmpl	$8, %edi
	setb	%r10b
	orb	-41(%rbp), %r10b                # 1-byte Folded Reload
	je	.LBB24_6
# %bb.5:                                #   in Loop: Header=BB24_3 Depth=1
	xorl	%r10d, %r10d
	jmp	.LBB24_9
	.p2align	4, 0x90
.LBB24_6:                               #   in Loop: Header=BB24_3 Depth=1
	xorl	%r10d, %r10d
	.p2align	4, 0x90
.LBB24_7:                               #   Parent Loop BB24_3 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	-16(%rbx,%r10), %xmm3
	movdqu	(%rbx,%r10), %xmm4
	movdqa	%xmm3, %xmm5
	pand	%xmm0, %xmm5
	movdqa	%xmm4, %xmm6
	pand	%xmm0, %xmm6
	movdqa	%xmm3, %xmm7
	psrld	$16, %xmm7
	movdqa	%xmm4, %xmm8
	psrld	$16, %xmm8
	pand	%xmm1, %xmm7
	por	%xmm5, %xmm7
	pand	%xmm1, %xmm8
	por	%xmm6, %xmm8
	pslld	$16, %xmm3
	pslld	$16, %xmm4
	pand	%xmm2, %xmm3
	por	%xmm7, %xmm3
	pand	%xmm2, %xmm4
	por	%xmm8, %xmm4
	movdqu	%xmm3, -16(%r15,%r10)
	movdqu	%xmm4, (%r15,%r10)
	addq	$32, %r10
	cmpq	%r10, %r13
	jne	.LBB24_7
# %bb.8:                                #   in Loop: Header=BB24_3 Depth=1
	movq	-96(%rbp), %rcx                 # 8-byte Reload
	movq	%rcx, %r10
	cmpq	%rdi, %rcx
	je	.LBB24_12
.LBB24_9:                               #   in Loop: Header=BB24_3 Depth=1
	movq	%r10, %r11
	testb	$1, %dil
	je	.LBB24_11
# %bb.10:                               #   in Loop: Header=BB24_3 Depth=1
	movq	%rdx, %r11
	imulq	-80(%rbp), %r11                 # 8-byte Folded Reload
	movq	%rdx, %r8
	imulq	-72(%rbp), %r8                  # 8-byte Folded Reload
	movq	-88(%rbp), %rcx                 # 8-byte Reload
	leaq	(%rcx,%r11,4), %r11
	movq	-56(%rbp), %rcx                 # 8-byte Reload
	leaq	(%rcx,%r8,4), %r8
	movl	(%r8,%r10,4), %r8d
	movl	%r8d, %r9d
	movzbl	%r8b, %ecx
	andl	$65280, %r8d                    # imm = 0xFF00
	shrl	$16, %r9d
	movzbl	%r9b, %r9d
	orl	%r8d, %r9d
	shll	$16, %ecx
	orl	%r9d, %ecx
	movl	%ecx, (%r11,%r10,4)
	movq	%r10, %r11
	orq	$1, %r11
.LBB24_11:                              #   in Loop: Header=BB24_3 Depth=1
	cmpq	-104(%rbp), %r10                # 8-byte Folded Reload
	je	.LBB24_12
	.p2align	4, 0x90
.LBB24_13:                              #   Parent Loop BB24_3 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	(%rax,%r11,4), %ecx
	movl	%ecx, %r8d
	movzbl	%cl, %r9d
	andl	$65280, %ecx                    # imm = 0xFF00
	shrl	$16, %r8d
	movzbl	%r8b, %r8d
	orl	%ecx, %r8d
	shll	$16, %r9d
	orl	%r8d, %r9d
	movl	%r9d, -4(%rsi,%r11,4)
	movl	4(%rax,%r11,4), %ecx
	movl	%ecx, %r8d
	movzbl	%cl, %r9d
	andl	$65280, %ecx                    # imm = 0xFF00
	shrl	$16, %r8d
	movzbl	%r8b, %r8d
	orl	%ecx, %r8d
	shll	$16, %r9d
	orl	%r8d, %r9d
	movl	%r9d, (%rsi,%r11,4)
	addq	$2, %r11
	cmpq	%r11, %rdi
	jne	.LBB24_13
	jmp	.LBB24_12
.LBB24_14:
	movslq	pas(%rip), %rcx
	cmpl	lat(%rip), %ecx
	jne	.LBB24_15
# %bb.19:
	movq	lfb(%rip), %rdi
	movslq	ina(%rip), %rax
	imulq	%rax, %rcx
	shlq	$2, %rcx
	movq	-56(%rbp), %rsi                 # 8-byte Reload
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB24_18
.LBB24_15:
	cmpl	$0, ina(%rip)
	jle	.LBB24_18
# %bb.16:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB24_17:                              # =>This Inner Loop Header: Depth=1
	movslq	pas(%rip), %rdi
	imulq	%rax, %rdi
	shlq	$2, %rdi
	addq	lfb(%rip), %rdi
	movslq	lat(%rip), %rcx
	movq	%rax, %rdx
	imulq	%rcx, %rdx
	movq	-56(%rbp), %rsi                 # 8-byte Reload
	leaq	(%rsi,%rdx,4), %rsi
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	incq	%rax
	movslq	ina(%rip), %rcx
	cmpq	%rcx, %rax
	jl	.LBB24_17
.LBB24_18:
	addq	$64, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end24:
	.size	pe_ecran, .Lfunc_end24-pe_ecran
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
	jbe	.LBB25_1
# %bb.3:
	testq	%rdx, %rdx
	je	.LBB25_2
# %bb.4:
	leaq	(%rsi,%rdx), %r8
	leaq	(%rbx,%rdx), %rdi
	cmpq	$4, %rdx
	jb	.LBB25_5
# %bb.6:
	subq	%rbx, %rsi
	cmpq	$16, %rsi
	jb	.LBB25_5
# %bb.7:
	cmpq	$16, %rdx
	jae	.LBB25_19
# %bb.8:
	xorl	%r9d, %r9d
	jmp	.LBB25_9
.LBB25_1:
	movq	%rbx, %rdi
	callq	memcpy
.LBB25_2:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB25_19:
	movq	%rdx, %r9
	andq	$-16, %r9
	movq	%r9, %rax
	negq	%rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB25_20:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r8,%rcx), %xmm0
	movups	%xmm0, -16(%rdi,%rcx)
	addq	$-16, %rcx
	cmpq	%rcx, %rax
	jne	.LBB25_20
# %bb.21:
	cmpq	%rdx, %r9
	je	.LBB25_2
# %bb.22:
	testb	$12, %dl
	je	.LBB25_23
.LBB25_9:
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
.LBB25_10:                              # =>This Inner Loop Header: Depth=1
	movl	-4(%r8,%r9), %r14d
	movl	%r14d, -4(%rdi,%r9)
	addq	$-4, %r9
	cmpq	%r9, %r11
	jne	.LBB25_10
# %bb.11:
	cmpq	%rdx, %r10
	je	.LBB25_2
	jmp	.LBB25_12
.LBB25_23:
	andl	$15, %edx
	subq	%r9, %rdi
	subq	%r9, %r8
.LBB25_5:
	movq	%r8, %rax
	movq	%rdi, %rcx
	movq	%rdx, %rsi
.LBB25_12:
	leaq	-1(%rsi), %rdx
	movq	%rsi, %rdi
	andq	$7, %rdi
	je	.LBB25_16
# %bb.13:
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB25_14:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %r9d
	decq	%rax
	movb	%r9b, -1(%rcx)
	decq	%rcx
	incq	%r8
	cmpq	%r8, %rdi
	jne	.LBB25_14
# %bb.15:
	subq	%r8, %rsi
.LBB25_16:
	cmpq	$7, %rdx
	jb	.LBB25_2
# %bb.17:
	negq	%rsi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB25_18:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB25_18
	jmp	.LBB25_2
.Lfunc_end25:
	.size	memmove, .Lfunc_end25-memmove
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
	subq	$184, %rsp
	movq	%rsi, %r14
	movq	%rdi, %rbx
	callq	fis_porneste
	cmpl	$0, fat_stare(%rip)
	jne	.LBB26_6
# %bb.1:
	testb	$1, in_fat(%rip)
	jne	.LBB26_6
# %bb.2:
	movl	$-1, fat_stare(%rip)
	movl	$Fat3.Monteaza, %eax
	testq	%rax, %rax
	je	.LBB26_6
# %bb.3:
	movq	%rbx, %r15
	movb	$1, in_fat(%rip)
	movl	$.L.str.39, %ebx
	callq	Fat3.Monteaza
	testb	%al, %al
	je	.LBB26_5
# %bb.4:
	movl	$1, fat_stare(%rip)
	movl	$.L.str.37, %edi
	movl	$9, %esi
	callq	Fat3.FaDosar
	movl	$.L.str.38, %ebx
.LBB26_5:
	movq	%rbx, %rdi
	xorl	%eax, %eax
	callq	printf
	movb	$0, in_fat(%rip)
	movq	%r15, %rbx
.LBB26_6:
	cmpb	$114, (%r14)
	jne	.LBB26_81
# %bb.7:
	leaq	1(%rbx), %rcx
	movq	%rbx, %rax
	jmp	.LBB26_8
	.p2align	4, 0x90
.LBB26_14:                              #   in Loop: Header=BB26_8 Depth=1
	movq	%rcx, %rax
.LBB26_15:                              #   in Loop: Header=BB26_8 Depth=1
	incq	%rcx
.LBB26_8:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB26_14
# %bb.9:                                #   in Loop: Header=BB26_8 Depth=1
	testl	%edx, %edx
	jne	.LBB26_15
# %bb.10:
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB26_11:                              # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.6(%rcx), %esi
	testb	$-33, %sil
	je	.LBB26_17
# %bb.12:                               #   in Loop: Header=BB26_11 Depth=1
	movzbl	(%rax,%rcx), %edx
	cmpb	%dl, %sil
	jne	.LBB26_16
# %bb.13:                               #   in Loop: Header=BB26_11 Depth=1
	incq	%rcx
	jmp	.LBB26_11
.LBB26_17:
	movzbl	(%rax,%rcx), %edx
.LBB26_18:
	testb	%dl, %dl
	jne	.LBB26_81
# %bb.19:
	movq	%rbx, -64(%rbp)                 # 8-byte Spill
	movq	%r14, -56(%rbp)                 # 8-byte Spill
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB26_20:                              # =>This Inner Loop Header: Depth=1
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
	jns	.LBB26_22
# %bb.21:                               #   in Loop: Header=BB26_20 Depth=1
	testb	%dl, %dl
	je	.LBB26_20
.LBB26_22:
	xorl	%eax, %eax
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %edx
	movb	$2, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r13d
	movb	$4, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %ebx
	movb	$7, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r12d
	movb	$8, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r15d
	movb	$9, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r14d
	movb	$11, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	testb	$4, %al
	jne	.LBB26_23
# %bb.24:
	movl	%edx, %ecx
	andl	$15, %ecx
	shrl	$4, %edx
	leal	(%rdx,%rdx,4), %edx
	leal	(%rcx,%rdx,2), %ecx
	movq	%rcx, -48(%rbp)                 # 8-byte Spill
	movl	%r13d, %ecx
	andl	$15, %ecx
	shrl	$4, %r13d
	leal	(%r13,%r13,4), %edx
	leal	(%rcx,%rdx,2), %r13d
	movl	%ebx, %ecx
	andl	$15, %ecx
	movl	%ebx, %edx
	shrl	$4, %edx
	andl	$7, %edx
	leal	(%rdx,%rdx,4), %edx
	leal	(%rcx,%rdx,2), %ecx
	andl	$-128, %ebx
	orl	%ecx, %ebx
	movl	%r12d, %ecx
	andl	$15, %ecx
	shrl	$4, %r12d
	leal	(%r12,%r12,4), %edx
	leal	(%rcx,%rdx,2), %r12d
	movl	%r15d, %ecx
	andl	$15, %ecx
	shrl	$4, %r15d
	leal	(%r15,%r15,4), %edx
	leal	(%rcx,%rdx,2), %r15d
	movl	%r14d, %ecx
	andl	$15, %ecx
	shrl	$4, %r14d
	leal	(%r14,%r14,4), %edx
	leal	(%rcx,%rdx,2), %r14d
	testb	$2, %al
	je	.LBB26_26
	jmp	.LBB26_28
.LBB26_16:
	testb	%sil, %sil
	jne	.LBB26_81
	jmp	.LBB26_18
.LBB26_23:
	movq	%rdx, -48(%rbp)                 # 8-byte Spill
	testb	$2, %al
	jne	.LBB26_28
.LBB26_26:
	movl	%ebx, %eax
	andl	$-128, %eax
	je	.LBB26_28
# %bb.27:
	andb	$127, %bl
	addb	$12, %bl
	movzbl	%bl, %eax
	imull	$171, %eax, %ecx
	shrl	$9, %ecx
	andl	$-8, %ecx
	leal	(%rcx,%rcx,2), %ecx
	subb	%cl, %al
	movzbl	%al, %ebx
	jmp	.LBB26_29
.LBB26_28:
	andl	$127, %ebx
.LBB26_29:
	addl	$2000, %r14d                    # imm = 0x7D0
	callq	fus
	testl	%eax, %eax
	je	.LBB26_42
# %bb.30:
	imull	$60, %ebx, %ecx
	addl	%r13d, %ecx
	addl	%eax, %ecx
	js	.LBB26_31
# %bb.34:
	cmpl	$1440, %ecx                     # imm = 0x5A0
	jae	.LBB26_35
.LBB26_41:
	movzwl	%cx, %eax
	imull	$34953, %eax, %ebx              # imm = 0x8889
	shrl	$21, %ebx
	imull	$60, %ebx, %eax
	subl	%eax, %ecx
	movzwl	%cx, %r13d
.LBB26_42:
	xorl	%eax, %eax
	cmpl	$3, %r15d
	setl	%al
	movl	%r14d, %edx
	subl	%eax, %edx
	negl	%eax
	leal	(%r14,%rax), %ecx
	addl	$3, %ecx
	testl	%edx, %edx
	cmovnsl	%edx, %ecx
	sarl	$2, %ecx
	movslq	%edx, %rax
	imulq	$-1374389535, %rax, %rdx        # imm = 0xAE147AE1
	movq	%rdx, %rsi
	shrq	$63, %rsi
	shrq	$32, %rdx
	sarl	$5, %edx
	addl	%esi, %edx
	imulq	$1374389535, %rax, %rsi         # imm = 0x51EB851F
	movq	%rsi, %rdi
	shrq	$63, %rdi
	shrq	$32, %rsi
	sarl	$7, %esi
	addl	%edi, %esi
	leal	-1(%r15), %edi
	movslq	%edi, %rdi
	imulq	$715827883, %rdi, %rdi          # imm = 0x2AAAAAAB
	movq	%rdi, %r8
	shrq	$63, %r8
	shrq	$33, %rdi
	addl	%r8d, %edi
	shll	$2, %edi
	leal	(%rdi,%rdi,2), %edi
	negl	%edi
	addl	%r15d, %edi
	decl	%edi
	movslq	%edi, %rdi
	addl	%r12d, %eax
	addl	%ecx, %eax
	addl	%edx, %eax
	addl	%esi, %eax
	addl	ceas_text.t(,%rdi,4), %eax
	cltq
	imulq	$-1840700269, %rax, %rcx        # imm = 0x92492493
	shrq	$32, %rcx
	addl	%eax, %ecx
	movl	%ecx, %edx
	shrl	$31, %edx
	sarl	$2, %ecx
	addl	%edx, %ecx
	leal	(,%rcx,8), %edx
	subl	%edx, %ecx
	leal	(%rax,%rcx), %edx
	addl	$6, %edx
	addl	%ecx, %eax
	decl	%eax
	cmpl	$7, %edx
	cmovbl	%edx, %eax
	movl	%r14d, -224(%rbp)
	movl	%r15d, -220(%rbp)
	movl	%r12d, -216(%rbp)
	movl	%ebx, -212(%rbp)
	movl	%r13d, -208(%rbp)
	movq	-48(%rbp), %rcx                 # 8-byte Reload
	movl	%ecx, -204(%rbp)
	movl	%eax, -200(%rbp)
	leaq	-100(%rbp), %rax
	xorl	%edx, %edx
	leaq	-85(%rbp), %rsi
	movl	$10, %edi
	pxor	%xmm0, %xmm0
	xorl	%ecx, %ecx
	jmp	.LBB26_43
	.p2align	4, 0x90
.LBB26_52:                              #   in Loop: Header=BB26_43 Depth=1
	leaq	(%r15,%r14), %rcx
	decq	%rcx
.LBB26_53:                              #   in Loop: Header=BB26_43 Depth=1
	addq	%r9, %r10
	cmpq	$6, %rdx
	movl	$32, %r8d
	cmovel	%edi, %r8d
	addl	$2, %ecx
	movslq	%r10d, %r9
	movb	%r8b, ceasbuf(%r9)
	incq	%rdx
	cmpq	$7, %rdx
	je	.LBB26_54
.LBB26_43:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB26_44 Depth 2
                                        #     Child Loop BB26_50 Depth 2
                                        #     Child Loop BB26_48 Depth 2
	movl	-224(%rbp,%rdx,4), %r10d
	movl	$1, %ebx
	movl	$1, %r14d
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB26_44:                              #   Parent Loop BB26_43 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r9, %r8
	movl	%ebx, %r12d
	movq	%r14, %r11
	movslq	%r10d, %r15
	imulq	$1717986919, %r15, %r10         # imm = 0x66666667
	movq	%r10, %r9
	shrq	$63, %r9
	sarq	$34, %r10
	addl	%r9d, %r10d
	leal	(%r10,%r10), %r9d
	leal	(%r9,%r9,4), %r9d
	movl	%r15d, %ebx
	subl	%r9d, %ebx
	addb	$48, %bl
	leaq	1(%r8), %r9
	movb	%bl, -84(%rbp,%r8)
	addl	$9, %r15d
	leal	1(%r12), %ebx
	incq	%r14
	cmpl	$18, %r15d
	ja	.LBB26_44
# %bb.45:                               #   in Loop: Header=BB26_43 Depth=1
	movslq	%r9d, %rbx
	movslq	%ecx, %r14
	movl	%r14d, %r10d
	cmpq	$32, %r9
	jae	.LBB26_49
# %bb.46:                               #   in Loop: Header=BB26_43 Depth=1
	movq	%r14, %rcx
	jmp	.LBB26_47
	.p2align	4, 0x90
.LBB26_49:                              #   in Loop: Header=BB26_43 Depth=1
	movq	%r9, %r15
	andq	$-32, %r15
	leaq	(%r15,%r14), %rcx
	subq	%r15, %rbx
	movslq	%r12d, %r12
	addq	%rax, %r12
	andq	$-32, %r11
	xorl	%r13d, %r13d
	.p2align	4, 0x90
.LBB26_50:                              #   Parent Loop BB26_43 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	-16(%r12), %xmm1
	movdqu	(%r12), %xmm2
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
	movdqu	%xmm2, ceasbuf(%r14,%r13)
	movdqu	%xmm1, ceasbuf+16(%r14,%r13)
	addq	$32, %r13
	addq	$-32, %r12
	cmpq	%r13, %r11
	jne	.LBB26_50
# %bb.51:                               #   in Loop: Header=BB26_43 Depth=1
	cmpq	%r15, %r9
	je	.LBB26_52
.LBB26_47:                              #   in Loop: Header=BB26_43 Depth=1
	addq	%rsi, %rbx
	decq	%rcx
	addq	%r10, %r8
	.p2align	4, 0x90
.LBB26_48:                              #   Parent Loop BB26_43 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rbx), %r11d
	movb	%r11b, ceasbuf+1(%rcx)
	incq	%rcx
	decq	%rbx
	cmpl	%ecx, %r8d
	jne	.LBB26_48
	jmp	.LBB26_53
	.p2align	4, 0x90
.LBB26_39:                              #   in Loop: Header=BB26_35 Depth=1
	xorl	%eax, %eax
	cmpl	$12, %r15d
	leal	1(%r15), %edx
	setge	%al
	movl	$1, %r12d
	cmovgel	%r12d, %edx
	addl	%eax, %r14d
	movl	%edx, %r15d
.LBB26_40:                              #   in Loop: Header=BB26_35 Depth=1
	addl	$-1440, %ecx                    # imm = 0xFA60
	cmpl	$1439, %ecx                     # imm = 0x59F
	jbe	.LBB26_41
.LBB26_35:                              # =>This Inner Loop Header: Depth=1
	movslq	%r15d, %rax
	movl	%eax, %edx
	xorl	$2, %edx
	movl	%r14d, %esi
	andl	$3, %esi
	xorl	%edi, %edi
	orl	%edx, %esi
	sete	%dil
	addl	ceas_text.zl-4(,%rax,4), %edi
	cmpl	%edi, %r12d
	jge	.LBB26_39
# %bb.36:                               #   in Loop: Header=BB26_35 Depth=1
	incl	%r12d
	jmp	.LBB26_40
.LBB26_54:
	movl	$.L.str.6, %eax
	movl	$.L.str.6+1, %edx
	movq	-56(%rbp), %r14                 # 8-byte Reload
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	jmp	.LBB26_55
	.p2align	4, 0x90
.LBB26_63:                              #   in Loop: Header=BB26_55 Depth=1
	movq	%rdx, %rax
.LBB26_64:                              #   in Loop: Header=BB26_55 Depth=1
	incq	%rdx
.LBB26_55:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rdx), %esi
	cmpl	$47, %esi
	je	.LBB26_63
# %bb.56:                               #   in Loop: Header=BB26_55 Depth=1
	testl	%esi, %esi
	jne	.LBB26_64
# %bb.57:
	movl	$fis, %esi
	xorl	%edx, %edx
	jmp	.LBB26_58
	.p2align	4, 0x90
.LBB26_65:                              #   in Loop: Header=BB26_58 Depth=1
	testb	%r9b, %r9b
	je	.LBB26_67
	.p2align	4, 0x90
.LBB26_68:                              #   in Loop: Header=BB26_58 Depth=1
	incq	%rdx
	addq	$104, %rsi
	cmpq	$128, %rdx
	je	.LBB26_70
.LBB26_58:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB26_60 Depth 2
	imulq	$104, %rdx, %rdi
	cmpl	$0, fis+88(%rdi)
	je	.LBB26_68
# %bb.59:                               #   in Loop: Header=BB26_58 Depth=1
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB26_60:                              #   Parent Loop BB26_58 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rsi,%rdi), %r9d
	testb	$-33, %r9b
	je	.LBB26_66
# %bb.61:                               #   in Loop: Header=BB26_60 Depth=2
	movzbl	(%rax,%rdi), %r8d
	cmpb	%r8b, %r9b
	jne	.LBB26_65
# %bb.62:                               #   in Loop: Header=BB26_60 Depth=2
	incq	%rdi
	jmp	.LBB26_60
	.p2align	4, 0x90
.LBB26_66:                              #   in Loop: Header=BB26_58 Depth=1
	movzbl	(%rax,%rdi), %r8d
.LBB26_67:                              #   in Loop: Header=BB26_58 Depth=1
	testb	%r8b, %r8b
	jne	.LBB26_68
# %bb.69:
	testl	%edx, %edx
	js	.LBB26_70
# %bb.200:
	andl	$2147483647, %edx               # imm = 0x7FFFFFFF
	jmp	.LBB26_80
.LBB26_70:
	movl	$fis+88, %esi
	xorl	%eax, %eax
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB26_71:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rsi)
	je	.LBB26_79
# %bb.72:                               #   in Loop: Header=BB26_71 Depth=1
	cmpl	$0, 104(%rsi)
	je	.LBB26_76
# %bb.73:                               #   in Loop: Header=BB26_71 Depth=1
	cmpl	$0, 208(%rsi)
	je	.LBB26_77
# %bb.74:                               #   in Loop: Header=BB26_71 Depth=1
	cmpl	$0, 312(%rsi)
	je	.LBB26_78
# %bb.75:                               #   in Loop: Header=BB26_71 Depth=1
	addq	$4, %rdx
	addq	$416, %rsi                      # imm = 0x1A0
	cmpq	$128, %rdx
	jne	.LBB26_71
	jmp	.LBB26_199
.LBB26_31:
	movl	$12, %eax
	jmp	.LBB26_32
	.p2align	4, 0x90
.LBB26_37:                              #   in Loop: Header=BB26_32 Depth=1
	leal	-1(%r15), %edx
	xorl	%esi, %esi
	cmpl	$2, %r15d
	setl	%sil
	cmovll	%eax, %edx
	subl	%esi, %r14d
	leal	-1(%rdx), %esi
	movl	%edx, %r15d
                                        # kill: def $edx killed $edx killed $rdx
	xorl	$2, %edx
	movl	%r14d, %edi
	andl	$3, %edi
	xorl	%r12d, %r12d
	orl	%edx, %edi
	sete	%r12b
	addl	ceas_text.zl(,%rsi,4), %r12d
.LBB26_38:                              #   in Loop: Header=BB26_32 Depth=1
	addl	$1440, %ecx                     # imm = 0x5A0
	movl	%ecx, %edx
	addl	$-1440, %edx                    # imm = 0xFA60
	jae	.LBB26_41
.LBB26_32:                              # =>This Inner Loop Header: Depth=1
	cmpl	$1, %r12d
	jle	.LBB26_37
# %bb.33:                               #   in Loop: Header=BB26_32 Depth=1
	decl	%r12d
	jmp	.LBB26_38
.LBB26_76:
	incq	%rdx
	jmp	.LBB26_79
.LBB26_77:
	addq	$2, %rdx
	jmp	.LBB26_79
.LBB26_78:
	addq	$3, %rdx
.LBB26_79:
	movl	%edx, %edx
	imulq	$104, %rdx, %rax
	movabsq	$8679613420614413411, %rsi      # imm = 0x78742E6B636F6C63
	movq	%rsi, fis(%rax)
	movw	$116, fis+8(%rax)
	movl	$1, fis+88(%rax)
.LBB26_80:
	imulq	$104, %rdx, %rax
	movq	$ceasbuf, fis+64(%rax)
	movslq	%ecx, %rcx
	movq	%rcx, fis+72(%rax)
	movq	$0, fis+80(%rax)
.LBB26_81:
	leaq	1(%rbx), %rcx
	movq	%rbx, %rax
	jmp	.LBB26_82
	.p2align	4, 0x90
.LBB26_90:                              #   in Loop: Header=BB26_82 Depth=1
	movq	%rcx, %rax
.LBB26_91:                              #   in Loop: Header=BB26_82 Depth=1
	incq	%rcx
.LBB26_82:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB26_90
# %bb.83:                               #   in Loop: Header=BB26_82 Depth=1
	testl	%edx, %edx
	jne	.LBB26_91
# %bb.84:
	movl	$fis, %ecx
	xorl	%r15d, %r15d
	jmp	.LBB26_85
	.p2align	4, 0x90
.LBB26_92:                              #   in Loop: Header=BB26_85 Depth=1
	testb	%dil, %dil
	je	.LBB26_94
	.p2align	4, 0x90
.LBB26_95:                              #   in Loop: Header=BB26_85 Depth=1
	incq	%r15
	addq	$104, %rcx
	cmpq	$128, %r15
	je	.LBB26_96
.LBB26_85:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB26_87 Depth 2
	imulq	$104, %r15, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB26_95
# %bb.86:                               #   in Loop: Header=BB26_85 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB26_87:                              #   Parent Loop BB26_85 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %edi
	testb	$-33, %dil
	je	.LBB26_93
# %bb.88:                               #   in Loop: Header=BB26_87 Depth=2
	movzbl	(%rax,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB26_92
# %bb.89:                               #   in Loop: Header=BB26_87 Depth=2
	incq	%rdx
	jmp	.LBB26_87
	.p2align	4, 0x90
.LBB26_93:                              #   in Loop: Header=BB26_85 Depth=1
	movzbl	(%rax,%rdx), %esi
.LBB26_94:                              #   in Loop: Header=BB26_85 Depth=1
	testb	%sil, %sil
	jne	.LBB26_95
# %bb.97:
	testl	%r15d, %r15d
	jns	.LBB26_153
	jmp	.LBB26_98
.LBB26_96:
	movl	$-1, %r15d
.LBB26_98:
	movzbl	(%r14), %eax
	cmpb	$119, %al
	je	.LBB26_154
# %bb.99:
	testb	$1, in_fat(%rip)
	jne	.LBB26_154
# %bb.100:
	leaq	1(%rbx), %rax
	movq	%rbx, %r15
	jmp	.LBB26_101
	.p2align	4, 0x90
.LBB26_107:                             #   in Loop: Header=BB26_101 Depth=1
	movq	%rax, %r15
.LBB26_108:                             #   in Loop: Header=BB26_101 Depth=1
	incq	%rax
.LBB26_101:                             # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB26_107
# %bb.102:                              #   in Loop: Header=BB26_101 Depth=1
	testl	%ecx, %ecx
	jne	.LBB26_108
# %bb.103:
	cmpl	$1, fat_stare(%rip)
	jne	.LBB26_137
# %bb.104:
	movq	%r15, %rdi
	callq	persista
	testl	%eax, %eax
	je	.LBB26_137
# %bb.105:
	movabsq	$5712621858589264208, %rax      # imm = 0x4F474F5049584950
	movq	%rax, -224(%rbp)
	movb	$47, -216(%rbp)
	movzbl	(%r15), %eax
	testb	%al, %al
	je	.LBB26_106
# %bb.109:
	movl	$9, %ecx
	.p2align	4, 0x90
.LBB26_110:                             # =>This Inner Loop Header: Depth=1
	leaq	1(%rcx), %rsi
	movb	%al, -224(%rbp,%rcx)
	cmpq	$118, %rcx
	ja	.LBB26_112
# %bb.111:                              #   in Loop: Header=BB26_110 Depth=1
	movzbl	-8(%r15,%rcx), %eax
	movq	%rsi, %rcx
	testb	%al, %al
	jne	.LBB26_110
	jmp	.LBB26_112
.LBB26_106:
	movl	$9, %esi
.LBB26_112:
	movl	%esi, %eax
	movb	$0, -224(%rbp,%rax)
	incl	%esi
	movb	$1, in_fat(%rip)
	leaq	-224(%rbp), %rdi
                                        # kill: def $esi killed $esi killed $rsi
	callq	Fat3.Deschide
	testl	%eax, %eax
	movq	%rbx, -64(%rbp)                 # 8-byte Spill
	js	.LBB26_113
# %bb.114:
	movq	%r14, -56(%rbp)                 # 8-byte Spill
	movl	$4096, %r13d                    # imm = 0x1000
	movl	%eax, %ebx
	movl	$4096, %edi                     # imm = 0x1000
	callq	malloc
	movq	%rax, %r12
	movl	%ebx, -48(%rbp)                 # 4-byte Spill
	movl	%ebx, %edi
	callq	Fat3.Citeste
	testl	%eax, %eax
	js	.LBB26_115
# %bb.116:
	movl	%eax, %r14d
	xorl	%ebx, %ebx
	jmp	.LBB26_117
	.p2align	4, 0x90
.LBB26_119:                             #   in Loop: Header=BB26_117 Depth=1
	movl	-48(%rbp), %edi                 # 4-byte Reload
	movb	%r14b, (%r12,%rbx)
	incq	%rbx
	callq	Fat3.Citeste
	movl	%eax, %r14d
	testl	%eax, %eax
	js	.LBB26_120
.LBB26_117:                             # =>This Inner Loop Header: Depth=1
	cmpq	%r13, %rbx
	jne	.LBB26_119
# %bb.118:                              #   in Loop: Header=BB26_117 Depth=1
	movq	%r12, -72(%rbp)                 # 8-byte Spill
	leaq	(,%r13,2), %r12
	movq	%r12, %rdi
	callq	malloc
	movq	-72(%rbp), %rsi                 # 8-byte Reload
	movq	%rax, %rdi
	movq	%r13, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movq	%r12, %r13
	movq	%rax, %r12
	jmp	.LBB26_119
.LBB26_113:
	movb	$0, in_fat(%rip)
	jmp	.LBB26_136
.LBB26_115:
	xorl	%ebx, %ebx
.LBB26_120:
	movl	-48(%rbp), %edi                 # 4-byte Reload
	callq	Fat3.Inchide
	movb	$0, in_fat(%rip)
	movl	$fis+88, %ecx
	xorl	%eax, %eax
	movq	-56(%rbp), %r14                 # 8-byte Reload
	.p2align	4, 0x90
.LBB26_121:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rcx)
	je	.LBB26_129
# %bb.122:                              #   in Loop: Header=BB26_121 Depth=1
	cmpl	$0, 104(%rcx)
	je	.LBB26_126
# %bb.123:                              #   in Loop: Header=BB26_121 Depth=1
	cmpl	$0, 208(%rcx)
	je	.LBB26_127
# %bb.124:                              #   in Loop: Header=BB26_121 Depth=1
	cmpl	$0, 312(%rcx)
	je	.LBB26_128
# %bb.125:                              #   in Loop: Header=BB26_121 Depth=1
	addq	$4, %rax
	addq	$416, %rcx                      # imm = 0x1A0
	cmpq	$128, %rax
	jne	.LBB26_121
	jmp	.LBB26_136
.LBB26_126:
	incq	%rax
	jmp	.LBB26_129
.LBB26_127:
	addq	$2, %rax
	jmp	.LBB26_129
.LBB26_128:
	addq	$3, %rax
.LBB26_129:
	movl	%eax, %eax
	cmpq	$128, %rax
	je	.LBB26_136
# %bb.130:
	movzbl	(%r15), %esi
	testb	%sil, %sil
	je	.LBB26_131
# %bb.132:
	imulq	$104, %rax, %rcx
	leaq	fis(%rcx), %rdx
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB26_133:                             # =>This Inner Loop Header: Depth=1
	movb	%sil, (%rdx,%rdi)
	leaq	1(%rdi), %rcx
	cmpq	$61, %rdi
	ja	.LBB26_135
# %bb.134:                              #   in Loop: Header=BB26_133 Depth=1
	movzbl	1(%r15,%rdi), %esi
	movq	%rcx, %rdi
	testb	%sil, %sil
	jne	.LBB26_133
	jmp	.LBB26_135
.LBB26_131:
	xorl	%ecx, %ecx
.LBB26_135:
	imulq	$104, %rax, %rax
	movb	$0, fis(%rax,%rcx)
	movq	$1, fis+88(%rax)
	movq	%r12, fis+64(%rax)
	movq	%rbx, fis+72(%rax)
	movq	%r13, fis+80(%rax)
.LBB26_136:
	movq	-64(%rbp), %rbx                 # 8-byte Reload
.LBB26_137:
	leaq	1(%rbx), %rcx
	movq	%rbx, %rax
	jmp	.LBB26_138
	.p2align	4, 0x90
.LBB26_146:                             #   in Loop: Header=BB26_138 Depth=1
	movq	%rcx, %rax
.LBB26_147:                             #   in Loop: Header=BB26_138 Depth=1
	incq	%rcx
.LBB26_138:                             # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB26_146
# %bb.139:                              #   in Loop: Header=BB26_138 Depth=1
	testl	%edx, %edx
	jne	.LBB26_147
# %bb.140:
	movl	$fis, %ecx
	xorl	%r15d, %r15d
	jmp	.LBB26_141
	.p2align	4, 0x90
.LBB26_148:                             #   in Loop: Header=BB26_141 Depth=1
	testb	%dil, %dil
	je	.LBB26_150
	.p2align	4, 0x90
.LBB26_151:                             #   in Loop: Header=BB26_141 Depth=1
	incq	%r15
	addq	$104, %rcx
	cmpq	$128, %r15
	je	.LBB26_152
.LBB26_141:                             # =>This Loop Header: Depth=1
                                        #     Child Loop BB26_143 Depth 2
	imulq	$104, %r15, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB26_151
# %bb.142:                              #   in Loop: Header=BB26_141 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB26_143:                             #   Parent Loop BB26_141 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %edi
	testb	$-33, %dil
	je	.LBB26_149
# %bb.144:                              #   in Loop: Header=BB26_143 Depth=2
	movzbl	(%rax,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB26_148
# %bb.145:                              #   in Loop: Header=BB26_143 Depth=2
	incq	%rdx
	jmp	.LBB26_143
	.p2align	4, 0x90
.LBB26_149:                             #   in Loop: Header=BB26_141 Depth=1
	movzbl	(%rax,%rdx), %esi
.LBB26_150:                             #   in Loop: Header=BB26_141 Depth=1
	testb	%sil, %sil
	jne	.LBB26_151
	jmp	.LBB26_153
.LBB26_152:
	movl	$-1, %r15d
.LBB26_153:
	movzbl	(%r14), %eax
.LBB26_154:
	cmpb	$119, %al
	je	.LBB26_156
# %bb.155:
	movzbl	%al, %ecx
	cmpl	$97, %ecx
	jne	.LBB26_184
.LBB26_156:
	testl	%r15d, %r15d
	jns	.LBB26_177
# %bb.157:
	movl	$fis+88, %ecx
	xorl	%eax, %eax
	xorl	%r15d, %r15d
	.p2align	4, 0x90
.LBB26_158:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rcx)
	je	.LBB26_166
# %bb.159:                              #   in Loop: Header=BB26_158 Depth=1
	cmpl	$0, 104(%rcx)
	je	.LBB26_163
# %bb.160:                              #   in Loop: Header=BB26_158 Depth=1
	cmpl	$0, 208(%rcx)
	je	.LBB26_164
# %bb.161:                              #   in Loop: Header=BB26_158 Depth=1
	cmpl	$0, 312(%rcx)
	je	.LBB26_165
# %bb.162:                              #   in Loop: Header=BB26_158 Depth=1
	addq	$4, %r15
	addq	$416, %rcx                      # imm = 0x1A0
	cmpq	$128, %r15
	jne	.LBB26_158
	jmp	.LBB26_199
.LBB26_184:
	testl	%r15d, %r15d
	jns	.LBB26_183
# %bb.185:
	xorl	%eax, %eax
	jmp	.LBB26_199
.LBB26_163:
	incq	%r15
	jmp	.LBB26_166
.LBB26_164:
	addq	$2, %r15
	jmp	.LBB26_166
.LBB26_165:
	addq	$3, %r15
.LBB26_166:
	leaq	1(%rbx), %rax
	jmp	.LBB26_167
	.p2align	4, 0x90
.LBB26_171:                             #   in Loop: Header=BB26_167 Depth=1
	movq	%rax, %rbx
.LBB26_172:                             #   in Loop: Header=BB26_167 Depth=1
	incq	%rax
.LBB26_167:                             # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB26_171
# %bb.168:                              #   in Loop: Header=BB26_167 Depth=1
	testl	%ecx, %ecx
	jne	.LBB26_172
# %bb.169:
	movzbl	(%rbx), %ecx
	movl	%r15d, %eax
	testb	%cl, %cl
	je	.LBB26_170
# %bb.173:
	imulq	$104, %rax, %rdx
	leaq	fis(%rdx), %rdx
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB26_174:                             # =>This Inner Loop Header: Depth=1
	movb	%cl, (%rdx,%rdi)
	leaq	1(%rdi), %rsi
	cmpq	$61, %rdi
	ja	.LBB26_176
# %bb.175:                              #   in Loop: Header=BB26_174 Depth=1
	movzbl	1(%rbx,%rdi), %ecx
	movq	%rsi, %rdi
	testb	%cl, %cl
	jne	.LBB26_174
	jmp	.LBB26_176
.LBB26_170:
	xorl	%esi, %esi
.LBB26_176:
	imulq	$104, %rax, %rax
	movb	$0, fis(%rax,%rsi)
	movl	$1, fis+88(%rax)
	pxor	%xmm0, %xmm0
	movdqu	%xmm0, fis+64(%rax)
	movq	$0, fis+80(%rax)
	movzbl	(%r14), %eax
.LBB26_177:
	movl	%r15d, %ecx
	cmpb	$119, %al
	jne	.LBB26_179
# %bb.178:
	imulq	$104, %rcx, %rax
	movq	$0, fis+72(%rax)
.LBB26_179:
	imulq	$104, %rcx, %r12
	cmpq	$0, fis+80(%r12)
	jne	.LBB26_183
# %bb.180:
	movq	%r14, -56(%rbp)                 # 8-byte Spill
	leaq	fis+80(%r12), %r13
	movl	$4096, %ebx                     # imm = 0x1000
	addq	fis+72(%r12), %rbx
	movq	%rbx, %rdi
	callq	malloc
	movq	%rax, %r14
	movq	fis+72(%r12), %rdx
	testq	%rdx, %rdx
	je	.LBB26_182
# %bb.181:
	movq	fis+64(%r12), %rsi
	movq	%r14, %rdi
	callq	memcpy
.LBB26_182:
	movq	%r14, fis+64(%r12)
	movq	%rbx, (%r13)
	movq	-56(%rbp), %r14                 # 8-byte Reload
.LBB26_183:
	movl	$3, %ecx
	xorl	%eax, %eax
	xorl	%esi, %esi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB26_190:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, man(%rsi)
	je	.LBB26_191
# %bb.186:                              #   in Loop: Header=BB26_190 Depth=1
	cmpl	$0, man+24(%rsi)
	je	.LBB26_192
# %bb.187:                              #   in Loop: Header=BB26_190 Depth=1
	cmpl	$0, man+48(%rsi)
	je	.LBB26_193
# %bb.188:                              #   in Loop: Header=BB26_190 Depth=1
	cmpl	$0, man+72(%rsi)
	je	.LBB26_194
# %bb.189:                              #   in Loop: Header=BB26_190 Depth=1
	addq	$4, %rdx
	addq	$4, %rcx
	addq	$96, %rsi
	cmpq	$768, %rsi                      # imm = 0x300
	jne	.LBB26_190
	jmp	.LBB26_199
.LBB26_191:
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-3, %rcx
	jmp	.LBB26_195
.LBB26_192:
	orq	$1, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-2, %rcx
	jmp	.LBB26_195
.LBB26_193:
	orq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	decq	%rcx
	jmp	.LBB26_195
.LBB26_194:
	leaq	man+72(%rsi), %rax
.LBB26_195:
	leal	1(%r15), %edx
	movl	%edx, (%rax)
	cmpb	$97, (%r14)
	jne	.LBB26_196
# %bb.197:
	movslq	%r15d, %rdx
	imulq	$104, %rdx, %rdx
	movq	fis+72(%rdx), %rdx
	jmp	.LBB26_198
.LBB26_196:
	xorl	%edx, %edx
.LBB26_198:
	shlq	$3, %rcx
	movq	%rdx, man+8(%rcx,%rcx,2)
	xorl	%edx, %edx
	cmpb	$114, (%r14)
	setne	%dl
	movl	%edx, man+16(%rcx,%rcx,2)
.LBB26_199:
	addq	$184, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end26:
	.size	fopen, .Lfunc_end26-fopen
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fis_porneste
	.type	fis_porneste,@function
fis_porneste:                           # @fis_porneste
# %bb.0:
	cmpb	$0, fis_gata(%rip)
	jne	.LBB27_14
# %bb.1:
	movb	$1, fis_gata(%rip)
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB27_14
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$8, (%rax)
	je	.LBB27_13
# %bb.3:
	movl	20(%rax), %edx
	testl	%edx, %edx
	je	.LBB27_13
# %bb.4:
	movl	24(%rax), %eax
	cmpl	$128, %edx
	movl	$128, %ecx
	cmovbl	%edx, %ecx
	movl	$fis, %edx
	xorl	%esi, %esi
	jmp	.LBB27_5
	.p2align	4, 0x90
.LBB27_12:                              #   in Loop: Header=BB27_5 Depth=1
	leaq	(,%rsi,4), %rdi
	imulq	$104, %rsi, %r9
	movb	$0, fis(%r9,%r8)
	movl	(%rax,%rdi,4), %r8d
	movq	%r8, fis+64(%r9)
	movl	4(%rax,%rdi,4), %edi
	subl	%r8d, %edi
	movq	%rdi, fis+72(%r9)
	movq	$0, fis+80(%r9)
	movl	$1, fis+88(%r9)
	incq	%rsi
	addq	$104, %rdx
	cmpq	%rcx, %rsi
	je	.LBB27_13
.LBB27_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB27_16 Depth 2
                                        #     Child Loop BB27_9 Depth 2
	movq	%rsi, %rdi
	shlq	$4, %rdi
	movl	8(%rax,%rdi), %edi
	testq	%rdi, %rdi
	je	.LBB27_6
# %bb.15:                               #   in Loop: Header=BB27_5 Depth=1
	movq	%rdi, %r8
	jmp	.LBB27_16
	.p2align	4, 0x90
.LBB27_18:                              #   in Loop: Header=BB27_16 Depth=2
	movq	%r8, %rdi
.LBB27_16:                              #   Parent Loop BB27_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	incq	%r8
	movzbl	-1(%r8), %r9d
	cmpl	$47, %r9d
	je	.LBB27_18
# %bb.17:                               #   in Loop: Header=BB27_16 Depth=2
	testl	%r9d, %r9d
	jne	.LBB27_16
	jmp	.LBB27_7
	.p2align	4, 0x90
.LBB27_6:                               #   in Loop: Header=BB27_5 Depth=1
	movl	$.L.str.36, %edi
.LBB27_7:                               #   in Loop: Header=BB27_5 Depth=1
	movzbl	(%rdi), %r9d
	xorl	%r8d, %r8d
	testb	%r9b, %r9b
	je	.LBB27_12
	.p2align	4, 0x90
.LBB27_9:                               #   Parent Loop BB27_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	$62, %r8
	ja	.LBB27_12
# %bb.10:                               #   in Loop: Header=BB27_9 Depth=2
	cmpb	$32, %r9b
	je	.LBB27_12
# %bb.11:                               #   in Loop: Header=BB27_9 Depth=2
	movb	%r9b, (%rdx,%r8)
	movzbl	1(%rdi,%r8), %r9d
	incq	%r8
	testb	%r9b, %r9b
	jne	.LBB27_9
	jmp	.LBB27_12
.LBB27_13:
	popq	%rbp
.LBB27_14:
	retq
.Lfunc_end27:
	.size	fis_porneste, .Lfunc_end27-fis_porneste
                                        # -- End function
	.globl	fclose                          # -- Begin function fclose
	.p2align	4, 0x90
	.type	fclose,@function
fclose:                                 # @fclose
# %bb.0:
	testq	%rdi, %rdi
	je	.LBB28_14
# %bb.1:
	movslq	(%rdi), %rax
	testq	%rax, %rax
	je	.LBB28_14
# %bb.2:
	cmpl	$0, 16(%rdi)
	je	.LBB28_13
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	decq	%rax
	imulq	$104, %rax, %rbx
	leaq	fis(%rbx), %rax
	movq	%rdi, %r14
	movq	%rax, %rdi
	callq	persista
	movq	%r14, %rdi
	testl	%eax, %eax
	je	.LBB28_12
# %bb.4:
	movl	$1, fis+92(%rbx)
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB28_8
# %bb.5:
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
.LBB28_6:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB28_6
# %bb.7:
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
	movabsq	$-3689348814741910323, %rdx     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rcx, %rax
	mulq	%rdx
	shrq	$3, %rdx
	cmpq	$1001, %rdx                     # imm = 0x3E9
	movl	$1000, %eax                     # imm = 0x3E8
	cmovaeq	%rdx, %rax
	movq	%rax, tsc_ms(%rip)
	movq	%r8, tsc0(%rip)
.LBB28_8:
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
	je	.LBB28_9
# %bb.10:
	xorl	%edx, %edx
	divq	%rcx
	jmp	.LBB28_11
.LBB28_9:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
                                        # kill: def $eax killed $eax def $rax
.LBB28_11:
	movslq	(%rdi), %rcx
	imulq	$104, %rcx, %rcx
	movq	%rax, fis-8(%rcx)
.LBB28_12:
	popq	%rbx
	popq	%r14
	popq	%rbp
.LBB28_13:
	movl	$0, (%rdi)
.LBB28_14:
	xorl	%eax, %eax
	retq
.Lfunc_end28:
	.size	fclose, .Lfunc_end28-fclose
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function persista
	.type	persista,@function
persista:                               # @persista
# %bb.0:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB29_1:                               # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.6(%rax), %edx
	testb	$-33, %dl
	je	.LBB29_4
# %bb.2:                                #   in Loop: Header=BB29_1 Depth=1
	movzbl	(%rdi,%rax), %ecx
	cmpb	%cl, %dl
	jne	.LBB29_6
# %bb.3:                                #   in Loop: Header=BB29_1 Depth=1
	incq	%rax
	jmp	.LBB29_1
.LBB29_4:
	movzbl	(%rdi,%rax), %ecx
.LBB29_5:
	testb	%cl, %cl
	jne	.LBB29_7
	jmp	.LBB29_27
.LBB29_6:
	testb	%dl, %dl
	je	.LBB29_5
.LBB29_7:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB29_8:                               # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.40(%rax), %edx
	testb	$-33, %dl
	je	.LBB29_11
# %bb.9:                                #   in Loop: Header=BB29_8 Depth=1
	movzbl	(%rdi,%rax), %ecx
	cmpb	%cl, %dl
	jne	.LBB29_13
# %bb.10:                               #   in Loop: Header=BB29_8 Depth=1
	incq	%rax
	jmp	.LBB29_8
.LBB29_11:
	movzbl	(%rdi,%rax), %ecx
.LBB29_12:
	testb	%cl, %cl
	jne	.LBB29_14
	jmp	.LBB29_27
.LBB29_13:
	testb	%dl, %dl
	je	.LBB29_12
.LBB29_14:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB29_15:                              # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.41(%rax), %edx
	testb	$-33, %dl
	je	.LBB29_18
# %bb.16:                               #   in Loop: Header=BB29_15 Depth=1
	movzbl	(%rdi,%rax), %ecx
	cmpb	%cl, %dl
	jne	.LBB29_20
# %bb.17:                               #   in Loop: Header=BB29_15 Depth=1
	incq	%rax
	jmp	.LBB29_15
.LBB29_18:
	movzbl	(%rdi,%rax), %ecx
.LBB29_19:
	testb	%cl, %cl
	jne	.LBB29_21
	jmp	.LBB29_27
.LBB29_20:
	testb	%dl, %dl
	je	.LBB29_19
.LBB29_21:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB29_22:                              # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.42(%rax), %edx
	testb	$-33, %dl
	je	.LBB29_25
# %bb.23:                               #   in Loop: Header=BB29_22 Depth=1
	movzbl	(%rdi,%rax), %ecx
	cmpb	%cl, %dl
	jne	.LBB29_28
# %bb.24:                               #   in Loop: Header=BB29_22 Depth=1
	incq	%rax
	jmp	.LBB29_22
.LBB29_25:
	movzbl	(%rdi,%rax), %ecx
.LBB29_26:
	testb	%cl, %cl
	jne	.LBB29_29
.LBB29_27:
	xorl	%eax, %eax
	retq
.LBB29_28:
	testb	%dl, %dl
	je	.LBB29_26
.LBB29_29:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movl	$.L.str.43, %esi
	movq	%rdi, %rbx
	callq	se_termina
	movl	%eax, %ecx
	xorl	%eax, %eax
	testl	%ecx, %ecx
	jne	.LBB29_45
# %bb.30:
	movl	$.L.str.44, %esi
	movq	%rbx, %rdi
	callq	se_termina
	testl	%eax, %eax
	je	.LBB29_32
# %bb.31:
	xorl	%eax, %eax
	jmp	.LBB29_45
.LBB29_32:
	movzbl	(%rbx), %eax
	cmpl	$119, %eax
	je	.LBB29_42
# %bb.33:
	cmpl	$110, %eax
	je	.LBB29_39
# %bb.34:
	cmpl	$99, %eax
	movl	$0, %eax
	jne	.LBB29_44
# %bb.35:
	cmpb	$108, 1(%rbx)
	jne	.LBB29_44
# %bb.36:
	cmpb	$105, 2(%rbx)
	jne	.LBB29_44
# %bb.37:
	cmpb	$112, 3(%rbx)
	jne	.LBB29_44
# %bb.38:
	cmpb	$45, 4(%rbx)
	jne	.LBB29_44
	jmp	.LBB29_45
.LBB29_39:
	cmpb	$101, 1(%rbx)
	movl	$0, %eax
	jne	.LBB29_44
# %bb.40:
	cmpb	$116, 2(%rbx)
	je	.LBB29_45
.LBB29_44:
	movl	$1, %eax
.LBB29_45:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB29_42:
	cmpb	$101, 1(%rbx)
	movl	$1, %eax
	jne	.LBB29_45
# %bb.43:
	xorl	%eax, %eax
	cmpb	$98, 2(%rbx)
	setne	%al
	jmp	.LBB29_45
.Lfunc_end29:
	.size	persista, .Lfunc_end29-persista
                                        # -- End function
	.globl	fgetc                           # -- Begin function fgetc
	.p2align	4, 0x90
	.type	fgetc,@function
fgetc:                                  # @fgetc
# %bb.0:
	movl	$-1, %eax
	testq	%rdi, %rdi
	je	.LBB30_4
# %bb.1:
	movslq	(%rdi), %rdx
	testq	%rdx, %rdx
	je	.LBB30_4
# %bb.2:
	decq	%rdx
	movq	8(%rdi), %rcx
	imulq	$104, %rdx, %rdx
	cmpq	fis+72(%rdx), %rcx
	jae	.LBB30_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	fis+64(%rdx), %rax
	leaq	1(%rcx), %rdx
	movq	%rdx, 8(%rdi)
	movzbl	(%rax,%rcx), %eax
	popq	%rbp
.LBB30_4:
	retq
.Lfunc_end30:
	.size	fgetc, .Lfunc_end30-fgetc
                                        # -- End function
	.globl	fputc                           # -- Begin function fputc
	.p2align	4, 0x90
	.type	fputc,@function
fputc:                                  # @fputc
# %bb.0:
	movl	$-1, %eax
	testq	%rsi, %rsi
	je	.LBB31_9
# %bb.1:
	movslq	(%rsi), %rcx
	testq	%rcx, %rcx
	je	.LBB31_9
# %bb.2:
	cmpl	$0, 16(%rsi)
	je	.LBB31_9
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	pushq	%rax
	decq	%rcx
	movq	8(%rsi), %rax
	imulq	$104, %rcx, %r15
	movq	fis+80(%r15), %rcx
	cmpq	%rcx, %rax
	jae	.LBB31_5
# %bb.4:
	movq	fis+64(%r15), %rbx
	jmp	.LBB31_6
.LBB31_5:
	leaq	fis+80(%r15), %rax
	movq	%rax, -48(%rbp)                 # 8-byte Spill
	leaq	4096(,%rcx,2), %r14
	movl	%edi, %r12d
	movq	%r14, %rdi
	movq	%rsi, %r13
	callq	malloc
	movq	%rax, %rbx
	movq	fis+64(%r15), %rsi
	movq	fis+72(%r15), %rdx
	movq	%rax, %rdi
	callq	memcpy
	movq	%r13, %rsi
	movl	%r12d, %edi
	movq	%rbx, fis+64(%r15)
	movq	-48(%rbp), %rax                 # 8-byte Reload
	movq	%r14, (%rax)
	movq	8(%r13), %rax
.LBB31_6:
	leaq	1(%rax), %rcx
	movq	%rcx, 8(%rsi)
	movb	%dil, (%rbx,%rax)
	movq	8(%rsi), %rax
	cmpq	fis+72(%r15), %rax
	jbe	.LBB31_8
# %bb.7:
	leaq	fis+72(%r15), %rcx
	movq	%rax, (%rcx)
.LBB31_8:
	movl	%edi, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB31_9:
	retq
.Lfunc_end31:
	.size	fputc, .Lfunc_end31-fputc
                                        # -- End function
	.globl	remove                          # -- Begin function remove
	.p2align	4, 0x90
	.type	remove,@function
remove:                                 # @remove
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	subq	$128, %rsp
	movq	%rdi, %rbx
	callq	fis_porneste
	leaq	1(%rbx), %rcx
	movq	%rbx, %rax
	jmp	.LBB32_1
	.p2align	4, 0x90
.LBB32_9:                               #   in Loop: Header=BB32_1 Depth=1
	movq	%rcx, %rax
.LBB32_10:                              #   in Loop: Header=BB32_1 Depth=1
	incq	%rcx
.LBB32_1:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB32_9
# %bb.2:                                #   in Loop: Header=BB32_1 Depth=1
	testl	%edx, %edx
	jne	.LBB32_10
# %bb.3:
	movl	$fis, %ecx
	xorl	%r14d, %r14d
	jmp	.LBB32_4
	.p2align	4, 0x90
.LBB32_11:                              #   in Loop: Header=BB32_4 Depth=1
	testb	%dil, %dil
	je	.LBB32_13
	.p2align	4, 0x90
.LBB32_14:                              #   in Loop: Header=BB32_4 Depth=1
	incq	%r14
	addq	$104, %rcx
	cmpq	$128, %r14
	je	.LBB32_15
.LBB32_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB32_6 Depth 2
	imulq	$104, %r14, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB32_14
# %bb.5:                                #   in Loop: Header=BB32_4 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB32_6:                               #   Parent Loop BB32_4 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %edi
	testb	$-33, %dil
	je	.LBB32_12
# %bb.7:                                #   in Loop: Header=BB32_6 Depth=2
	movzbl	(%rax,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB32_11
# %bb.8:                                #   in Loop: Header=BB32_6 Depth=2
	incq	%rdx
	jmp	.LBB32_6
	.p2align	4, 0x90
.LBB32_12:                              #   in Loop: Header=BB32_4 Depth=1
	movzbl	(%rax,%rdx), %esi
.LBB32_13:                              #   in Loop: Header=BB32_4 Depth=1
	testb	%sil, %sil
	jne	.LBB32_14
	jmp	.LBB32_16
.LBB32_15:
	movl	$-1, %r14d
.LBB32_16:
	leaq	1(%rbx), %rax
	jmp	.LBB32_17
	.p2align	4, 0x90
.LBB32_24:                              #   in Loop: Header=BB32_17 Depth=1
	movq	%rax, %rbx
.LBB32_25:                              #   in Loop: Header=BB32_17 Depth=1
	incq	%rax
.LBB32_17:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB32_24
# %bb.18:                               #   in Loop: Header=BB32_17 Depth=1
	testl	%ecx, %ecx
	jne	.LBB32_25
# %bb.19:
	cmpl	$1, fat_stare(%rip)
	jne	.LBB32_30
# %bb.20:
	testb	$1, in_fat(%rip)
	jne	.LBB32_30
# %bb.21:
	movq	%rbx, %rdi
	callq	persista
	testl	%eax, %eax
	je	.LBB32_30
# %bb.22:
	movabsq	$5712621858589264208, %rax      # imm = 0x4F474F5049584950
	movq	%rax, -144(%rbp)
	movb	$47, -136(%rbp)
	movzbl	(%rbx), %eax
	testb	%al, %al
	je	.LBB32_23
# %bb.26:
	movl	$9, %ecx
	.p2align	4, 0x90
.LBB32_27:                              # =>This Inner Loop Header: Depth=1
	leaq	1(%rcx), %rsi
	movb	%al, -144(%rbp,%rcx)
	cmpq	$118, %rcx
	ja	.LBB32_29
# %bb.28:                               #   in Loop: Header=BB32_27 Depth=1
	movzbl	-8(%rbx,%rcx), %eax
	movq	%rsi, %rcx
	testb	%al, %al
	jne	.LBB32_27
	jmp	.LBB32_29
.LBB32_23:
	movl	$9, %esi
.LBB32_29:
	movl	%esi, %eax
	movb	$0, -144(%rbp,%rax)
	incl	%esi
	movb	$1, in_fat(%rip)
	leaq	-144(%rbp), %rdi
                                        # kill: def $esi killed $esi killed $rsi
	callq	Fat3.Sterge
	movb	$0, in_fat(%rip)
.LBB32_30:
	testl	%r14d, %r14d
	js	.LBB32_31
# %bb.32:
	movl	%r14d, %eax
	imulq	$104, %rax, %rax
	movq	$0, fis+88(%rax)
	xorl	%eax, %eax
	jmp	.LBB32_33
.LBB32_31:
	movl	$-1, %eax
.LBB32_33:
	addq	$128, %rsp
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end32:
	.size	remove, .Lfunc_end32-remove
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
	jne	.LBB33_4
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
.LBB33_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB33_2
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
.LBB33_4:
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
	je	.LBB33_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	movq	%rax, %rcx
	jmp	.LBB33_7
.LBB33_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
	movl	%eax, %ecx
.LBB33_7:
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
.Lfunc_end33:
	.size	clock_gettime, .Lfunc_end33-clock_gettime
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
.Lfunc_end34:
	.size	socket, .Lfunc_end34-socket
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
.Lfunc_end35:
	.size	setsockopt, .Lfunc_end35-setsockopt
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
.Lfunc_end36:
	.size	bind, .Lfunc_end36-bind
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
.Lfunc_end37:
	.size	listen, .Lfunc_end37-listen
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
.Lfunc_end38:
	.size	accept4, .Lfunc_end38-accept4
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
.Lfunc_end39:
	.size	recv, .Lfunc_end39-recv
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
.Lfunc_end40:
	.size	send, .Lfunc_end40-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4, 0x90
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4, 0x90
.LBB41_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB41_1
.Lfunc_end41:
	.size	abort, .Lfunc_end41-abort
                                        # -- End function
	.globl	metal_gata                      # -- Begin function metal_gata
	.p2align	4, 0x90
	.type	metal_gata,@function
metal_gata:                             # @metal_gata
# %bb.0:
	cmpb	$1, snd_ok(%rip)
	jne	.LBB42_10
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	Sunet1.buf(%rip), %edi
	movl	Sunet1.cadre(%rip), %r8d
	testl	%r8d, %r8d
	jle	.LBB42_4
# %bb.2:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB42_3:                               # =>This Inner Loop Header: Depth=1
	movl	$0, (%rdi,%rax,4)
	incq	%rax
	movslq	Sunet1.cadre(%rip), %r8
	cmpq	%r8, %rax
	jl	.LBB42_3
.LBB42_4:
	movl	%r8d, %ecx
	decl	%ecx
	js	.LBB42_9
# %bb.5:
	movl	%r8d, %r9d
	negl	%r9d
	xorl	%esi, %esi
	.p2align	4, 0x90
.LBB42_6:                               # =>This Inner Loop Header: Depth=1
	movl	%esi, %eax
	xorl	%edx, %edx
	divl	%r8d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rdi,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
	addl	$16, %esi
	movl	%r9d, %eax
	addl	%esi, %eax
	js	.LBB42_6
# %bb.7:
	testl	%r8d, %r8d
	jle	.LBB42_9
# %bb.8:
	movl	%ecx, %eax
	xorl	%edx, %edx
	divl	%r8d
                                        # kill: def $edx killed $edx def $rdx
	leaq	(%rdi,%rdx,4), %rax
	#APP
	clflush	(%rax)
	#NO_APP
.LBB42_9:
	#APP
	mfence
	#NO_APP
	popq	%rbp
.LBB42_10:
	movl	$1, %edi
	jmp	fat_scrie_tot                   # TAILCALL
.Lfunc_end42:
	.size	metal_gata, .Lfunc_end42-metal_gata
                                        # -- End function
	.globl	metal_porneste                  # -- Begin function metal_porneste
	.p2align	4, 0x90
	.type	metal_porneste,@function
metal_porneste:                         # @metal_porneste
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$24, %rsp
	movl	$Tls1.sare, %eax
	testq	%rax, %rax
	je	.LBB43_7
# %bb.1:
	xorl	%esi, %esi
	movl	$1, %eax
	xorl	%ecx, %ecx
	#APP
	cpuid
	#NO_APP
	jmp	.LBB43_2
	.p2align	4, 0x90
.LBB43_6:                               #   in Loop: Header=BB43_2 Depth=1
	#APP
	rdtsc
	#NO_APP
	shll	$16, %edx
	movl	%eax, %r8d
	shrl	$7, %r8d
	imull	$-1640531535, %r8d, %r8d        # imm = 0x9E3779B1
	xorl	%edx, %r8d
	xorl	Tls1.sare(,%rsi,4), %edi
	xorl	%eax, %r8d
	xorl	%edi, %r8d
	movl	%r8d, Tls1.sare(,%rsi,4)
	incq	%rsi
	cmpq	$16, %rsi
	je	.LBB43_7
.LBB43_2:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB43_4 Depth 2
	movl	$0, %edi
	testl	$1073741824, %ecx               # imm = 0x40000000
	je	.LBB43_6
# %bb.3:                                #   in Loop: Header=BB43_2 Depth=1
	movb	$0, -41(%rbp)
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB43_4:                               #   Parent Loop BB43_2 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	rdrandl	%edi
	setb	-41(%rbp)
	#NO_APP
	cmpl	$8, %eax
	ja	.LBB43_6
# %bb.5:                                #   in Loop: Header=BB43_4 Depth=2
	incl	%eax
	cmpb	$0, -41(%rbp)
	je	.LBB43_4
	jmp	.LBB43_6
.LBB43_7:
	movl	$Inventar1.mb, %eax
	testq	%rax, %rax
	je	.LBB43_9
# %bb.8:
	movl	mb_info(%rip), %eax
	movl	%eax, Inventar1.mb(%rip)
.LBB43_9:
	movl	$0, -48(%rbp)                   # 4-byte Folded Spill
	movl	$.L.str.7, %edi
	xorl	%esi, %esi
	callq	arg
	movl	%eax, masura(%rip)
	movl	$1, %ebx
	movl	$.L.str.8, %edi
	movl	$1, %esi
	callq	arg
	cmpl	$2, %eax
	cmovgel	%eax, %ebx
	movl	%ebx, mouse_k(%rip)
	movl	$.L.str.9, %edi
	movl	$100, %esi
	callq	arg
	movl	%eax, gl_sat(%rip)
	movl	$.L.str.10, %edi
	movl	$100, %esi
	callq	arg
	movl	%eax, gl_con(%rip)
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB43_11
# %bb.10:
	movl	lat(%rip), %eax
	movl	%eax, -52(%rbp)                 # 4-byte Spill
	movl	ina(%rip), %r14d
	movl	vpoz.0(%rip), %r15d
	movl	vpoz.1(%rip), %r12d
	movl	vpoz.2(%rip), %r13d
	cmpl	$0, rosu_jos(%rip)
	movl	$.L.str.13, %eax
	movl	$.L.str.12, %ebx
	cmoveq	%rax, %rbx
	callq	fus
	movl	%eax, %r10d
	movl	$.L.str.11, %edi
	movl	-52(%rbp), %esi                 # 4-byte Reload
	movl	%r14d, %edx
	movl	%r15d, %ecx
	movl	%r12d, %r8d
	movl	%r13d, %r9d
	xorl	%eax, %eax
	pushq	%r10
	pushq	%rbx
	callq	printf
	addq	$16, %rsp
.LBB43_11:
	movl	$-2147483648, %esi              # imm = 0x80000000
.LBB43_12:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB43_13 Depth 2
                                        #       Child Loop BB43_14 Depth 3
	xorl	%edi, %edi
	movl	%esi, %r8d
	jmp	.LBB43_13
	.p2align	4, 0x90
.LBB43_20:                              #   in Loop: Header=BB43_13 Depth=2
	incl	%edi
	addl	$2048, %r8d                     # imm = 0x800
	cmpl	$32, %edi
	je	.LBB43_21
.LBB43_13:                              #   Parent Loop BB43_12 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB43_14 Depth 3
	movl	$8, %r9d
	movl	%r8d, %ecx
	jmp	.LBB43_14
	.p2align	4, 0x90
.LBB43_19:                              #   in Loop: Header=BB43_14 Depth=3
	addl	$256, %ecx                      # imm = 0x100
	decl	%r9d
	je	.LBB43_20
.LBB43_14:                              #   Parent Loop BB43_12 Depth=1
                                        #     Parent Loop BB43_13 Depth=2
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
	je	.LBB43_19
# %bb.15:                               #   in Loop: Header=BB43_14 Depth=3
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
	jne	.LBB43_19
	jmp	.LBB43_16
.LBB43_21:                              #   in Loop: Header=BB43_12 Depth=1
	movl	-48(%rbp), %eax                 # 4-byte Reload
	incl	%eax
	addl	$65536, %esi                    # imm = 0x10000
	movl	%eax, -48(%rbp)                 # 4-byte Spill
	cmpl	$8, %eax
	jne	.LBB43_12
	jmp	.LBB43_22
.LBB43_16:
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
	jne	.LBB43_22
# %bb.17:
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
	je	.LBB43_22
# %bb.18:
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
	movl	$.L.str.14, %edi
	movl	%r8d, %edx
	xorl	%eax, %eax
	callq	printf
.LBB43_22:
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end43:
	.size	metal_porneste, .Lfunc_end43-metal_porneste
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function arg
	.type	arg,@function
arg:                                    # @arg
# %bb.0:
	movl	%esi, %eax
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	je	.LBB44_26
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$4, (%rcx)
	je	.LBB44_25
# %bb.2:
	movl	16(%rcx), %edx
	movq	$-1, %rcx
	.p2align	4, 0x90
.LBB44_3:                               # =>This Inner Loop Header: Depth=1
	cmpb	$0, 1(%rdi,%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB44_3
# %bb.4:
	cmpb	$0, (%rdx)
	je	.LBB44_25
# %bb.5:
	movq	%rdx, %rsi
	jmp	.LBB44_6
	.p2align	4, 0x90
.LBB44_24:                              #   in Loop: Header=BB44_6 Depth=1
	cmpb	$0, 1(%rsi)
	leaq	1(%rsi), %rsi
	je	.LBB44_25
.LBB44_6:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB44_8 Depth 2
	movl	$0, %r8d
	testl	%ecx, %ecx
	je	.LBB44_11
# %bb.7:                                #   in Loop: Header=BB44_6 Depth=1
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB44_8:                               #   Parent Loop BB44_6 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rsi,%r8), %r9d
	cmpb	(%rdi,%r8), %r9b
	jne	.LBB44_11
# %bb.9:                                #   in Loop: Header=BB44_8 Depth=2
	incq	%r8
	cmpq	%r8, %rcx
	jne	.LBB44_8
# %bb.10:                               #   in Loop: Header=BB44_6 Depth=1
	movl	%ecx, %r8d
.LBB44_11:                              #   in Loop: Header=BB44_6 Depth=1
	cmpl	%ecx, %r8d
	jne	.LBB44_24
# %bb.12:                               #   in Loop: Header=BB44_6 Depth=1
	cmpb	$61, (%rsi,%rcx)
	jne	.LBB44_24
# %bb.13:                               #   in Loop: Header=BB44_6 Depth=1
	cmpq	%rdx, %rsi
	je	.LBB44_14
# %bb.15:                               #   in Loop: Header=BB44_6 Depth=1
	cmpb	$32, -1(%rsi)
	jne	.LBB44_24
	jmp	.LBB44_16
.LBB44_14:
	movq	%rdx, %rsi
.LBB44_16:
	incl	%ecx
	leaq	(%rsi,%rcx), %rdx
	movzbl	(%rsi,%rcx), %eax
	movl	$1, %ecx
	cmpl	$43, %eax
	je	.LBB44_19
# %bb.17:
	cmpl	$45, %eax
	jne	.LBB44_20
# %bb.18:
	incq	%rdx
	movl	$-1, %ecx
	jmp	.LBB44_20
.LBB44_19:
	incq	%rdx
.LBB44_20:
	movzbl	(%rdx), %esi
	leal	-48(%rsi), %edi
	xorl	%eax, %eax
	cmpb	$9, %dil
	ja	.LBB44_23
# %bb.21:
	incq	%rdx
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB44_22:                              # =>This Inner Loop Header: Depth=1
	leal	(%rax,%rax,4), %eax
	addb	$-48, %sil
	movzbl	%sil, %esi
	leal	(%rsi,%rax,2), %eax
	movzbl	(%rdx), %esi
	leal	-48(%rsi), %edi
	incq	%rdx
	cmpb	$10, %dil
	jb	.LBB44_22
.LBB44_23:
	imull	%ecx, %eax
.LBB44_25:
	popq	%rbp
.LBB44_26:
                                        # kill: def $eax killed $eax killed $rax
	retq
.Lfunc_end44:
	.size	arg, .Lfunc_end44-arg
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function video_porneste
	.type	video_porneste,@function
video_porneste:                         # @video_porneste
# %bb.0:
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	je	.LBB45_1
# %bb.18:
	retq
.LBB45_1:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB45_2
# %bb.4:
	testb	$16, 1(%rax)
	je	.LBB45_2
# %bb.5:
	cmpb	$1, 109(%rax)
	jne	.LBB45_2
# %bb.6:
	cmpb	$32, 108(%rax)
	jne	.LBB45_2
# %bb.7:
	movq	88(%rax), %rcx
	testq	%rcx, %rcx
	je	.LBB45_2
# %bb.8:
	movl	100(%rax), %edx
	cmpl	$320, %edx                      # imm = 0x140
	jb	.LBB45_2
# %bb.9:
	movl	104(%rax), %esi
	cmpl	$200, %esi
	jb	.LBB45_2
# %bb.10:
	movl	96(%rax), %edi
	movq	%rcx, lfb(%rip)
	movl	%edx, lat(%rip)
	movl	%esi, ina(%rip)
	shrl	$2, %edi
	movl	%edi, pas(%rip)
	movzbl	110(%rax), %ecx
	movl	%ecx, vpoz.0(%rip)
	movzbl	112(%rax), %edx
	movl	%edx, vpoz.1(%rip)
	movzbl	114(%rax), %eax
	movl	%eax, vpoz.2(%rip)
	xorb	$16, %al
	xorl	%edx, %edx
	orb	%cl, %al
	sete	%dl
	movl	%edx, rosu_jos(%rip)
	movl	$1, %eax
	popq	%rbp
	retq
.LBB45_2:
	xorl	%edi, %edi
	movl	$2147483632, %esi               # imm = 0x7FFFFFF0
	movl	$-2147483648, %r8d              # imm = 0x80000000
.LBB45_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB45_12 Depth 2
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB45_12:                              #   Parent Loop BB45_3 Depth=1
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
	je	.LBB45_13
# %bb.11:                               #   in Loop: Header=BB45_12 Depth=2
	addl	$2048, %ecx                     # imm = 0x800
	cmpl	$65536, %ecx                    # imm = 0x10000
	jne	.LBB45_12
# %bb.16:                               #   in Loop: Header=BB45_3 Depth=1
	incl	%edi
	addl	$-65536, %esi                   # imm = 0xFFFF0000
	addl	$65536, %r8d                    # imm = 0x10000
	xorl	%eax, %eax
	cmpl	$256, %edi                      # imm = 0x100
	jne	.LBB45_3
	jmp	.LBB45_17
.LBB45_13:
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
	je	.LBB45_14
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
	movl	%eax, pas(%rip)
	movl	$1, %eax
.LBB45_17:
	popq	%rbp
	retq
.LBB45_14:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end45:
	.size	video_porneste, .Lfunc_end45-video_porneste
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fus
	.type	fus,@function
fus:                                    # @fus
# %bb.0:
	cmpb	$1, fus_gata(%rip)
	jne	.LBB46_2
# %bb.1:
	movl	fus_min(%rip), %eax
	jmp	.LBB46_14
.LBB46_2:
	movb	$1, fus_gata(%rip)
	movq	mb_info(%rip), %rcx
	xorl	%eax, %eax
	testq	%rcx, %rcx
	je	.LBB46_14
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$4, (%rcx)
	je	.LBB46_16
# %bb.4:
	movl	16(%rcx), %ecx
	addq	$4, %rcx
	jmp	.LBB46_7
	.p2align	4, 0x90
.LBB46_5:                               #   in Loop: Header=BB46_7 Depth=1
	testl	%eax, %eax
	je	.LBB46_15
.LBB46_6:                               #   in Loop: Header=BB46_7 Depth=1
	incq	%rcx
.LBB46_7:                               # =>This Inner Loop Header: Depth=1
	movzbl	-4(%rcx), %eax
	cmpl	$111, %eax
	jne	.LBB46_5
# %bb.8:                                #   in Loop: Header=BB46_7 Depth=1
	cmpb	$114, -3(%rcx)
	jne	.LBB46_6
# %bb.9:                                #   in Loop: Header=BB46_7 Depth=1
	cmpb	$97, -2(%rcx)
	jne	.LBB46_6
# %bb.10:                               #   in Loop: Header=BB46_7 Depth=1
	cmpb	$61, -1(%rcx)
	jne	.LBB46_6
# %bb.11:
	movzbl	(%rcx), %eax
	cmpl	$43, %eax
	je	.LBB46_17
# %bb.12:
	cmpl	$45, %eax
	jne	.LBB46_18
# %bb.13:
	incq	%rcx
	movl	$-1, %edx
	jmp	.LBB46_19
.LBB46_14:
                                        # kill: def $eax killed $eax killed $rax
	retq
.LBB46_15:
	movl	fus_min(%rip), %eax
.LBB46_16:
	popq	%rbp
                                        # kill: def $eax killed $eax killed $rax
	retq
.LBB46_17:
	incq	%rcx
.LBB46_18:
	movl	$1, %edx
.LBB46_19:
	movzbl	(%rcx), %edi
	leal	-48(%rdi), %esi
	xorl	%eax, %eax
	cmpb	$9, %sil
	ja	.LBB46_23
# %bb.20:
	xorl	%esi, %esi
	.p2align	4, 0x90
.LBB46_21:                              # =>This Inner Loop Header: Depth=1
	leal	(%rsi,%rsi,4), %esi
	addb	$-48, %dil
	movzbl	%dil, %edi
	leal	(%rdi,%rsi,2), %esi
	movzbl	1(%rcx), %edi
	incq	%rcx
	leal	-48(%rdi), %r8d
	cmpb	$10, %r8b
	jb	.LBB46_21
# %bb.22:
	imull	$60, %esi, %esi
	jmp	.LBB46_24
.LBB46_23:
	xorl	%esi, %esi
.LBB46_24:
	cmpb	$58, %dil
	jne	.LBB46_28
# %bb.25:
	movzbl	1(%rcx), %edi
	leal	-48(%rdi), %r8d
	cmpb	$9, %r8b
	ja	.LBB46_28
# %bb.26:
	addq	$2, %rcx
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB46_27:                              # =>This Inner Loop Header: Depth=1
	leal	(%rax,%rax,4), %eax
	addb	$-48, %dil
	movzbl	%dil, %edi
	leal	(%rdi,%rax,2), %eax
	movzbl	(%rcx), %edi
	leal	-48(%rdi), %r8d
	incq	%rcx
	cmpb	$10, %r8b
	jb	.LBB46_27
.LBB46_28:
	addl	%esi, %eax
	imull	%edx, %eax
	movl	%eax, fus_min(%rip)
	popq	%rbp
                                        # kill: def $eax killed $eax killed $rax
	retq
.Lfunc_end46:
	.size	fus, .Lfunc_end46-fus
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function putchar
.LCPI47_0:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
.LCPI47_1:
	.long	1                               # 0x1
	.long	2                               # 0x2
	.zero	4
	.zero	4
.LCPI47_2:
	.long	15789306                        # 0xf0ecfa
	.long	15789306                        # 0xf0ecfa
	.zero	4
	.zero	4
.LCPI47_3:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.zero	4
	.zero	4
.LCPI47_4:
	.long	4                               # 0x4
	.long	8                               # 0x8
	.zero	4
	.zero	4
.LCPI47_5:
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
	jne	.LBB47_2
# %bb.1:
	movb	$1, skip_osc(%rip)
.LBB47_45:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB47_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB47_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB47_45
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB47_45
.LBB47_5:
	cmpl	$10, %ebx
	jne	.LBB47_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB47_7:
	movl	%ebx, %edi
	callq	metal_putc
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB47_45
# %bb.8:
	movl	cinit(%rip), %eax
	testl	%eax, %eax
	jne	.LBB47_19
# %bb.9:
	movl	$1, cinit(%rip)
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB47_44
# %bb.10:
	movl	ina(%rip), %eax
	testl	%eax, %eax
	jle	.LBB47_18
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
	movdqa	.LCPI47_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB47_12
	.p2align	4, 0x90
.LBB47_17:                              #   in Loop: Header=BB47_12 Depth=1
	incq	%r10
	addq	%rsi, %r8
	addq	%rsi, %rdx
	cmpq	%rax, %r10
	je	.LBB47_18
.LBB47_12:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB47_15 Depth 2
                                        #     Child Loop BB47_14 Depth 2
	testl	%ecx, %ecx
	jle	.LBB47_17
# %bb.13:                               #   in Loop: Header=BB47_12 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB47_14
	.p2align	4, 0x90
.LBB47_15:                              #   Parent Loop BB47_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r8,%r11)
	movdqu	%xmm0, (%r8,%r11)
	addq	$32, %r11
	cmpq	%r11, %r9
	jne	.LBB47_15
# %bb.16:                               #   in Loop: Header=BB47_12 Depth=1
	movq	%rdi, %r11
	cmpq	%rcx, %rdi
	je	.LBB47_17
	.p2align	4, 0x90
.LBB47_14:                              #   Parent Loop BB47_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%rdx,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB47_14
	jmp	.LBB47_17
.LBB47_18:
	movl	cinit(%rip), %eax
.LBB47_19:
	cmpl	$1, %eax
	jne	.LBB47_45
# %bb.20:
	movl	lat(%rip), %eax
	leal	15(%rax), %edx
	testl	%eax, %eax
	cmovnsl	%eax, %edx
	movslq	ina(%rip), %rax
	cmpl	$10, %ebx
	je	.LBB47_23
# %bb.21:
	cmpl	$13, %ebx
	jne	.LBB47_24
# %bb.22:
	movl	$0, cx(%rip)
	jmp	.LBB47_45
.LBB47_23:
	movl	$0, cx(%rip)
	movl	cy(%rip), %ecx
.LBB47_29:
	incl	%ecx
	movl	%ecx, cy(%rip)
	jmp	.LBB47_30
.LBB47_24:
	leal	-32(%rbx), %esi
	movl	cy(%rip), %ecx
	cmpl	$94, %esi
	ja	.LBB47_30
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
	movdqa	.LCPI47_1(%rip), %xmm0          # xmm0 = [1,2,u,u]
	pxor	%xmm1, %xmm1
	movdqa	.LCPI47_2(%rip), %xmm2          # xmm2 = [15789306,15789306,u,u]
	movdqa	.LCPI47_3(%rip), %xmm3          # xmm3 = [1313828,1313828,u,u]
	movdqa	.LCPI47_4(%rip), %xmm4          # xmm4 = [4,8,u,u]
	movdqa	.LCPI47_5(%rip), %xmm5          # xmm5 = [16,32,u,u]
	movl	$1313828, %r11d                 # imm = 0x140C24
	.p2align	4, 0x90
.LBB47_26:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB47_26
# %bb.27:
	leal	1(%rdi), %esi
	movl	%esi, cx(%rip)
	cmpl	%edx, %esi
	jge	.LBB47_28
.LBB47_30:
	imulq	$954437177, %rax, %rdx          # imm = 0x38E38E39
	movq	%rdx, %rsi
	shrq	$63, %rsi
	sarq	$34, %rdx
	addl	%esi, %edx
	cmpl	%edx, %ecx
	jl	.LBB47_45
# %bb.31:
	leal	-2(,%rdx,2), %ecx
	leal	(%rcx,%rcx,8), %r8d
	cmpl	$36, %eax
	jl	.LBB47_35
# %bb.32:
	cmpl	$2, %r8d
	movl	$1, %eax
	cmovgel	%r8d, %eax
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB47_33:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB47_33
# %bb.34:
	movl	ina(%rip), %eax
.LBB47_35:
	decl	%edx
	cmpl	%eax, %r8d
	jge	.LBB47_43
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
	movdqa	.LCPI47_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB47_37
	.p2align	4, 0x90
.LBB47_42:                              #   in Loop: Header=BB47_37 Depth=1
	incq	%rdi
	addq	%rsi, %r9
	addq	%rsi, %r10
	cmpq	%rax, %rdi
	je	.LBB47_43
.LBB47_37:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB47_40 Depth 2
                                        #     Child Loop BB47_39 Depth 2
	testl	%ecx, %ecx
	jle	.LBB47_42
# %bb.38:                               #   in Loop: Header=BB47_37 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB47_39
	.p2align	4, 0x90
.LBB47_40:                              #   Parent Loop BB47_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r9,%r11,4)
	movdqu	%xmm0, (%r9,%r11,4)
	addq	$8, %r11
	cmpq	%r11, %r8
	jne	.LBB47_40
# %bb.41:                               #   in Loop: Header=BB47_37 Depth=1
	movq	%r8, %r11
	cmpq	%rcx, %r8
	je	.LBB47_42
	.p2align	4, 0x90
.LBB47_39:                              #   Parent Loop BB47_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%r10,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB47_39
	jmp	.LBB47_42
.LBB47_43:
	movl	%edx, cy(%rip)
	jmp	.LBB47_45
.LBB47_44:
	movl	$2, cinit(%rip)
	jmp	.LBB47_45
.LBB47_28:
	movl	$0, cx(%rip)
	jmp	.LBB47_29
.Lfunc_end47:
	.size	putchar, .Lfunc_end47-putchar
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
.Lfunc_end48:
	.size	fflush, .Lfunc_end48-fflush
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
	je	.LBB49_3
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	.p2align	4, 0x90
.LBB49_2:                               # =>This Inner Loop Header: Depth=1
	movsbl	%al, %edi
	callq	putchar
	movzbl	(%rbx), %eax
	incq	%rbx
	testb	%al, %al
	jne	.LBB49_2
.LBB49_3:
	movl	$10, %edi
	callq	putchar
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end49:
	.size	puts, .Lfunc_end49-puts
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
	jmp	.LBB50_5
.LBB50_44:                              #   in Loop: Header=BB50_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
.LBB50_95:                              #   in Loop: Header=BB50_5 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
.LBB50_109:                             #   in Loop: Header=BB50_5 Depth=1
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB50_4:                               #   in Loop: Header=BB50_5 Depth=1
	pushq	%r10
	callq	unum
	addq	$32, %rsp
	incq	%r14
	.p2align	4, 0x90
.LBB50_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB50_11 Depth 2
                                        #     Child Loop BB50_21 Depth 2
                                        #     Child Loop BB50_30 Depth 2
                                        #     Child Loop BB50_35 Depth 2
                                        #     Child Loop BB50_73 Depth 2
                                        #     Child Loop BB50_78 Depth 2
                                        #     Child Loop BB50_81 Depth 2
                                        #     Child Loop BB50_85 Depth 2
                                        #     Child Loop BB50_92 Depth 2
                                        #     Child Loop BB50_101 Depth 2
	movzbl	(%r14), %eax
	cmpl	$37, %eax
	je	.LBB50_10
# %bb.6:                                #   in Loop: Header=BB50_5 Depth=1
	testl	%eax, %eax
	je	.LBB50_110
# %bb.7:                                #   in Loop: Header=BB50_5 Depth=1
	movsbl	%al, %edi
.LBB50_8:                               #   in Loop: Header=BB50_5 Depth=1
	callq	putchar
	incl	outn(%rip)
.LBB50_9:                               #   in Loop: Header=BB50_5 Depth=1
	incq	%r14
	jmp	.LBB50_5
	.p2align	4, 0x90
.LBB50_10:                              #   in Loop: Header=BB50_5 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%eax, %eax
	xorl	%r10d, %r10d
	.p2align	4, 0x90
.LBB50_11:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %ecx
	leal	-32(%rcx), %edx
	cmpl	$16, %edx
	ja	.LBB50_19
# %bb.12:                               #   in Loop: Header=BB50_11 Depth=2
	jmpq	*.LJTI50_0(,%rdx,8)
.LBB50_13:                              #   in Loop: Header=BB50_11 Depth=2
	incq	%r14
	jmp	.LBB50_11
.LBB50_14:                              #   in Loop: Header=BB50_11 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB50_11
.LBB50_15:                              #   in Loop: Header=BB50_11 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB50_11
.LBB50_16:                              #   in Loop: Header=BB50_11 Depth=2
	decq	%r14
	movl	$1, %r10d
	addq	$2, %r14
	jmp	.LBB50_11
	.p2align	4, 0x90
.LBB50_17:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB50_22
# %bb.18:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB50_23
	.p2align	4, 0x90
.LBB50_19:                              #   in Loop: Header=BB50_5 Depth=1
	leal	-48(%rcx), %edx
	decq	%r14
	xorl	%r12d, %r12d
	cmpb	$9, %dl
	ja	.LBB50_24
# %bb.20:                               #   in Loop: Header=BB50_5 Depth=1
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB50_21:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r12,%r12,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r12d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB50_21
	jmp	.LBB50_24
.LBB50_22:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_23:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rcx), %ecx
	movl	%ecx, %r12d
	negl	%r12d
	cmovsl	%ecx, %r12d
	testl	%ecx, %ecx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %ecx
.LBB50_24:                              #   in Loop: Header=BB50_5 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %cl
	jne	.LBB50_33
# %bb.25:                               #   in Loop: Header=BB50_5 Depth=1
	movzbl	1(%r14), %ecx
	cmpb	$42, %cl
	jne	.LBB50_28
# %bb.26:                               #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB50_31
# %bb.27:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB50_32
.LBB50_28:                              #   in Loop: Header=BB50_5 Depth=1
	incq	%r14
	leal	-48(%rcx), %edx
	xorl	%r8d, %r8d
	cmpb	$9, %dl
	ja	.LBB50_33
# %bb.29:                               #   in Loop: Header=BB50_5 Depth=1
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB50_30:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r8d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB50_30
	jmp	.LBB50_33
.LBB50_31:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_32:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rcx), %r8d
	addq	$2, %r14
.LBB50_33:                              #   in Loop: Header=BB50_5 Depth=1
	xorl	%ecx, %ecx
	jmp	.LBB50_35
	.p2align	4, 0x90
.LBB50_34:                              #   in Loop: Header=BB50_35 Depth=2
	incq	%r14
.LBB50_35:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %edx
	cmpq	$122, %rdx
	ja	.LBB50_56
# %bb.36:                               #   in Loop: Header=BB50_35 Depth=2
	jmpq	*.LJTI50_1(,%rdx,8)
.LBB50_37:                              #   in Loop: Header=BB50_35 Depth=2
	addb	$-106, %dl
	rorb	%dl
	cmpb	$8, %dl
	ja	.LBB50_34
# %bb.38:                               #   in Loop: Header=BB50_35 Depth=2
	movzbl	%dl, %edx
	btl	%edx, %r15d
	jae	.LBB50_34
# %bb.39:                               #   in Loop: Header=BB50_35 Depth=2
	incl	%ecx
	jmp	.LBB50_34
.LBB50_40:                              #   in Loop: Header=BB50_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB50_50
# %bb.41:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB50_51
.LBB50_42:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB50_66
# %bb.43:                               #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %eax
	jbe	.LBB50_44
# %bb.70:                               #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB50_95
.LBB50_45:                              #   in Loop: Header=BB50_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB50_52
# %bb.46:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB50_53
.LBB50_47:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %edx
	testl	%ecx, %ecx
	je	.LBB50_68
# %bb.48:                               #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB50_49
# %bb.1:                                #   in Loop: Header=BB50_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rdx, %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB50_2
.LBB50_50:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_51:                              #   in Loop: Header=BB50_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB50_5
.LBB50_52:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_53:                              #   in Loop: Header=BB50_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB50_5
.LBB50_54:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB50_71
# %bb.55:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB50_72
.LBB50_56:                              #   in Loop: Header=BB50_5 Depth=1
	movl	$37, %edi
	callq	putchar
	incl	outn(%rip)
	movsbl	(%r14), %edi
	jmp	.LBB50_8
.LBB50_57:                              #   in Loop: Header=BB50_5 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB50_5
.LBB50_58:                              #   in Loop: Header=BB50_5 Depth=1
	movl	$37, %edi
	jmp	.LBB50_8
.LBB50_59:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB50_98
# %bb.60:                               #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB50_103
# %bb.61:                               #   in Loop: Header=BB50_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
	jmp	.LBB50_108
.LBB50_62:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB50_87
# %bb.63:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB50_88
.LBB50_64:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB50_89
# %bb.65:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB50_90
.LBB50_66:                              #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB50_93
# %bb.67:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB50_94
.LBB50_68:                              #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB50_96
# %bb.69:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB50_97
.LBB50_49:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_2:                               #   in Loop: Header=BB50_5 Depth=1
	movq	(%rcx), %r11
	jmp	.LBB50_3
.LBB50_71:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB50_72:                              #   in Loop: Header=BB50_5 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.15, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4, 0x90
.LBB50_73:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %r15
	incq	%r13
	cmpb	$0, (%rcx,%r15)
	je	.LBB50_75
# %bb.74:                               #   in Loop: Header=BB50_73 Depth=2
	cmpq	%rax, %r15
	jb	.LBB50_73
.LBB50_75:                              #   in Loop: Header=BB50_5 Depth=1
	movq	%rcx, -72(%rbp)                 # 8-byte Spill
	incl	%r12d
	movq	%r12, %rax
	subq	%r13, %rax
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	testl	%r9d, %r9d
	jne	.LBB50_79
# %bb.76:                               #   in Loop: Header=BB50_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB50_79
# %bb.77:                               #   in Loop: Header=BB50_5 Depth=1
	movl	%r12d, %ebx
	subl	%r15d, %ebx
	.p2align	4, 0x90
.LBB50_78:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB50_78
.LBB50_79:                              #   in Loop: Header=BB50_5 Depth=1
	cmpl	$1, %r13d
	movq	-72(%rbp), %r13                 # 8-byte Reload
	je	.LBB50_82
# %bb.80:                               #   in Loop: Header=BB50_5 Depth=1
	xorl	%ebx, %ebx
	.p2align	4, 0x90
.LBB50_81:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%r13,%rbx), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%rbx
	cmpq	%rbx, %r15
	jne	.LBB50_81
.LBB50_82:                              #   in Loop: Header=BB50_5 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	movl	$1, %r13d
	je	.LBB50_105
# %bb.83:                               #   in Loop: Header=BB50_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB50_104
# %bb.84:                               #   in Loop: Header=BB50_5 Depth=1
	subl	%r15d, %r12d
	.p2align	4, 0x90
.LBB50_85:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r12d
	cmpl	$1, %r12d
	ja	.LBB50_85
# %bb.86:                               #   in Loop: Header=BB50_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB50_5
.LBB50_87:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB50_88:                              #   in Loop: Header=BB50_5 Depth=1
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
	jmp	.LBB50_5
.LBB50_89:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB50_90:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rax), %edi
	testl	%r9d, %r9d
	je	.LBB50_100
# %bb.91:                               #   in Loop: Header=BB50_5 Depth=1
	callq	putchar
	incl	outn(%rip)
	cmpl	$2, %r12d
	jl	.LBB50_9
	.p2align	4, 0x90
.LBB50_92:                              #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB50_92
	jmp	.LBB50_9
.LBB50_93:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB50_94:                              #   in Loop: Header=BB50_5 Depth=1
	movl	(%rcx), %edi
	jmp	.LBB50_95
.LBB50_96:                              #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB50_97:                              #   in Loop: Header=BB50_5 Depth=1
	movslq	(%rcx), %r11
.LBB50_3:                               #   in Loop: Header=BB50_5 Depth=1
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
	jmp	.LBB50_4
.LBB50_98:                              #   in Loop: Header=BB50_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB50_106
# %bb.99:                               #   in Loop: Header=BB50_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB50_107
.LBB50_100:                             #   in Loop: Header=BB50_5 Depth=1
	movl	%edi, %r13d
	cmpl	$2, %r12d
	jl	.LBB50_102
	.p2align	4, 0x90
.LBB50_101:                             #   Parent Loop BB50_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB50_101
.LBB50_102:                             #   in Loop: Header=BB50_5 Depth=1
	movl	%r13d, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB50_5
.LBB50_103:                             #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB50_108
.LBB50_104:                             #   in Loop: Header=BB50_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB50_5
.LBB50_105:                             #   in Loop: Header=BB50_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB50_5
.LBB50_106:                             #   in Loop: Header=BB50_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB50_107:                             #   in Loop: Header=BB50_5 Depth=1
	movl	(%rcx), %edi
.LBB50_108:                             #   in Loop: Header=BB50_5 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	jmp	.LBB50_109
.LBB50_110:
	movl	outn(%rip), %eax
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end50:
	.size	vprintf, .Lfunc_end50-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI50_0:
	.quad	.LBB50_13
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_13
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_17
	.quad	.LBB50_15
	.quad	.LBB50_19
	.quad	.LBB50_14
	.quad	.LBB50_19
	.quad	.LBB50_19
	.quad	.LBB50_16
.LJTI50_1:
	.quad	.LBB50_57
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_58
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_40
	.quad	.LBB50_45
	.quad	.LBB50_40
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_37
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_42
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_64
	.quad	.LBB50_47
	.quad	.LBB50_40
	.quad	.LBB50_45
	.quad	.LBB50_40
	.quad	.LBB50_37
	.quad	.LBB50_47
	.quad	.LBB50_37
	.quad	.LBB50_56
	.quad	.LBB50_37
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_62
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_54
	.quad	.LBB50_37
	.quad	.LBB50_59
	.quad	.LBB50_56
	.quad	.LBB50_56
	.quad	.LBB50_42
	.quad	.LBB50_56
	.quad	.LBB50_37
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
	movl	$.L.str.50, %eax
	movl	$.L.str.49, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	jne	.LBB51_3
# %bb.1:
	testl	%r15d, %r15d
	je	.LBB51_3
# %bb.2:
	movb	$48, -96(%rbp)
	movl	$1, %r12d
	jmp	.LBB51_10
.LBB51_3:
	testq	%rdi, %rdi
	je	.LBB51_4
# %bb.5:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB51_6
	.p2align	4, 0x90
.LBB51_8:                               #   in Loop: Header=BB51_6 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB51_9:                               #   in Loop: Header=BB51_6 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -96(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB51_10
.LBB51_6:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB51_8
# %bb.7:                                #   in Loop: Header=BB51_6 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB51_9
.LBB51_4:
	xorl	%r12d, %r12d
.LBB51_10:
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
	jne	.LBB51_15
# %bb.11:
	cmpl	$0, 16(%rbp)
	setne	%al
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	sets	%cl
	testb	%al, %cl
	jne	.LBB51_15
# %bb.12:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	testl	%r14d, %r14d
	jle	.LBB51_15
# %bb.13:
	incl	%r14d
	.p2align	4, 0x90
.LBB51_14:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB51_14
.LBB51_15:
	movl	24(%rbp), %ecx
	orl	%ecx, -52(%rbp)                 # 4-byte Folded Spill
	je	.LBB51_17
# %bb.16:
	xorl	%eax, %eax
	testl	%ecx, %ecx
	setne	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB51_17:
	subl	%r13d, %ebx
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	jne	.LBB51_23
# %bb.18:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jns	.LBB51_23
# %bb.19:
	cmpl	$0, 16(%rbp)
	je	.LBB51_23
# %bb.20:
	testl	%ebx, %ebx
	jle	.LBB51_23
# %bb.21:
	leal	1(%rbx), %r14d
	.p2align	4, 0x90
.LBB51_22:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB51_22
.LBB51_23:
	subl	%r12d, %r15d
	jle	.LBB51_26
# %bb.24:
	incl	%r15d
	.p2align	4, 0x90
.LBB51_25:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r15d
	cmpl	$1, %r15d
	ja	.LBB51_25
.LBB51_26:
	testl	%r12d, %r12d
	je	.LBB51_29
# %bb.27:
	movslq	%r12d, %r14
	decq	%r14
	movq	%r14, %r15
	.p2align	4, 0x90
.LBB51_28:                              # =>This Inner Loop Header: Depth=1
	movsbl	-96(%rbp,%r14), %edi
	callq	putchar
	incl	outn(%rip)
	decq	%r15
	testl	%r14d, %r14d
	movq	%r15, %r14
	jne	.LBB51_28
.LBB51_29:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB51_33
# %bb.30:
	testl	%ebx, %ebx
	jle	.LBB51_33
# %bb.31:
	incl	%ebx
	.p2align	4, 0x90
.LBB51_32:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB51_32
.LBB51_33:
	addq	$56, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end51:
	.size	unum, .Lfunc_end51-unum
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI52_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI52_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI52_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI52_1:
	.quad	0x4024000000000000              # double 10
.LCPI52_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI52_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI52_4:
	.quad	0x43e0000000000000              # double 9.2233720368547758E+18
.LCPI52_7:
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
	jp	.LBB52_1
# %bb.5:
	movl	%ecx, %r15d
	movl	%edx, %r14d
	movapd	.LCPI52_0(%rip), %xmm6          # xmm6 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm6
	maxsd	%xmm0, %xmm6
	testl	%edi, %edi
	movl	$6, %esi
	cmovnsl	%edi, %esi
	testl	%r8d, %r8d
	je	.LBB52_6
# %bb.19:
	cmpl	$1, %esi
	adcl	$0, %esi
	xorpd	%xmm1, %xmm1
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm6
	jne	.LBB52_21
	jnp	.LBB52_20
.LBB52_21:
	ucomisd	.LCPI52_1(%rip), %xmm6
	movapd	%xmm6, %xmm1
	jb	.LBB52_24
# %bb.22:
	xorl	%eax, %eax
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm6, %xmm1
	.p2align	4, 0x90
.LBB52_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%eax
	ucomisd	%xmm2, %xmm1
	jae	.LBB52_23
.LBB52_24:
	movsd	.LCPI52_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB52_27
# %bb.25:
	movsd	.LCPI52_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_26:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%eax
	ucomisd	%xmm1, %xmm2
	ja	.LBB52_26
.LBB52_27:
	cmpl	$-4, %eax
	jge	.LBB52_28
	jmp	.LBB52_29
.LBB52_6:
	testl	%esi, %esi
	je	.LBB52_7
# %bb.8:
	movl	%esi, %eax
	andl	$7, %eax
	cmpl	$8, %esi
	jae	.LBB52_103
# %bb.9:
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB52_10
.LBB52_20:
	movapd	%xmm6, %xmm1
	cmpl	$-4, %eax
	jl	.LBB52_29
.LBB52_28:
	cmpl	%esi, %eax
	jge	.LBB52_29
# %bb.65:
	movl	%eax, %edi
	notl	%edi
	addl	%esi, %edi
	testl	%edi, %edi
	jle	.LBB52_66
# %bb.67:
	subl	%eax, %esi
	addl	$-2, %esi
	movl	%edi, %eax
	andl	$7, %eax
	cmpl	$7, %esi
	jae	.LBB52_78
# %bb.68:
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB52_69
.LBB52_29:
	leal	-1(%rsi), %ecx
	cmpl	$2, %esi
	jl	.LBB52_30
# %bb.31:
	leal	-2(%rsi), %edi
	movl	%ecx, %edx
	andl	$7, %edx
	cmpl	$7, %edi
	jae	.LBB52_47
# %bb.32:
	movsd	.LCPI52_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB52_33
.LBB52_30:
	movsd	.LCPI52_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB52_36
.LBB52_7:
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB52_13
.LBB52_103:
	movl	%esi, %ecx
	andl	$-8, %ecx
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_104:                             # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB52_104
.LBB52_10:
	testl	%eax, %eax
	je	.LBB52_13
# %bb.11:
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_12:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB52_12
.LBB52_13:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI52_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI52_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI52_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB52_14:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB52_14
# %bb.15:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB52_105
# %bb.16:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB52_17
.LBB52_105:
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
.LBB52_106:                             # =>This Inner Loop Header: Depth=1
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
	jne	.LBB52_106
# %bb.107:
	cmpq	%rcx, %r12
	jne	.LBB52_17
# %bb.108:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB52_109
.LBB52_17:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4, 0x90
.LBB52_18:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB52_18
.LBB52_109:
	testl	%esi, %esi
	je	.LBB52_115
# %bb.110:
	movb	$46, -144(%rbp,%r12)
	cmpl	$57, %ecx
	ja	.LBB52_111
# %bb.112:
	subsd	%xmm1, %xmm6
	movl	$1, %ecx
	movsd	.LCPI52_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_113:                             # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%esi, %ecx
	jge	.LBB52_115
# %bb.114:                              #   in Loop: Header=BB52_113 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB52_113
	jmp	.LBB52_115
.LBB52_111:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB52_115
.LBB52_66:
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB52_72
.LBB52_78:
	movl	%edi, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI52_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_79:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB52_79
.LBB52_69:
	testl	%eax, %eax
	je	.LBB52_72
# %bb.70:
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_71:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB52_71
.LBB52_72:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI52_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI52_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI52_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%esi, %esi
	movabsq	$-3689348814741910323, %r9      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB52_73:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB52_73
# %bb.74:
	movslq	%esi, %rcx
	cmpl	$32, %ecx
	jae	.LBB52_80
# %bb.75:
	movl	$2, %r12d
	xorl	%eax, %eax
	jmp	.LBB52_76
.LBB52_80:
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
.LBB52_81:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB52_81
# %bb.82:
	cmpq	%rax, %rsi
	jne	.LBB52_76
# %bb.83:
	movq	%rax, %r12
	orq	$1, %r12
	decq	%rax
	jmp	.LBB52_84
.LBB52_76:
	leaq	-192(%rbp), %rdx
	addq	%rdx, %rcx
	decq	%rcx
	subq	%rax, %r12
	decq	%rax
	addq	%r8, %r12
	.p2align	4, 0x90
.LBB52_77:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx), %edx
	movb	%dl, -143(%rbp,%rax)
	decq	%rcx
	incq	%rax
	cmpq	%rax, %r8
	jne	.LBB52_77
.LBB52_84:
	testl	%edi, %edi
	jle	.LBB52_85
# %bb.86:
	subsd	%xmm1, %xmm6
	xorl	%ecx, %ecx
	movsd	.LCPI52_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_87:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %r8d
	addb	$48, %r8b
	leaq	1(%rcx), %rdx
	movb	%r8b, -80(%rbp,%rcx)
	cmpl	%edx, %edi
	jbe	.LBB52_89
# %bb.88:                               #   in Loop: Header=BB52_87 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	cmpq	$29, %rcx
	movq	%rdx, %rcx
	jb	.LBB52_87
	jmp	.LBB52_89
.LBB52_85:
	xorl	%edx, %edx
.LBB52_89:
	incq	%rdx
	.p2align	4, 0x90
.LBB52_90:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rcx
	testq	%rcx, %rcx
	jle	.LBB52_102
# %bb.91:                               #   in Loop: Header=BB52_90 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rcx, %rdx
	je	.LBB52_90
# %bb.92:
	movb	$46, -144(%rbp,%rsi)
	testl	%ecx, %ecx
	jle	.LBB52_93
# %bb.94:
	movl	%ecx, %eax
	cmpq	$32, %rax
	jae	.LBB52_96
# %bb.95:
	xorl	%eax, %eax
	jmp	.LBB52_99
.LBB52_102:
	movl	%esi, %r12d
	jmp	.LBB52_115
.LBB52_47:
	movl	%ecx, %edi
	andl	$-8, %edi
	movsd	.LCPI52_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edi
	jne	.LBB52_48
.LBB52_33:
	testl	%edx, %edx
	je	.LBB52_36
# %bb.34:
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB52_35:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%edx
	jne	.LBB52_35
.LBB52_36:
	addsd	%xmm3, %xmm1
	movsd	.LCPI52_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %eax
	ucomisd	%xmm3, %xmm1
	jb	.LBB52_38
# %bb.37:
	divsd	%xmm3, %xmm1
.LBB52_38:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %edi
	movb	%dil, -144(%rbp)
	cmpl	$2, %esi
	jl	.LBB52_39
# %bb.43:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB52_49
# %bb.44:
	xorl	%ecx, %ecx
	jmp	.LBB52_45
.LBB52_39:
	xorl	%edx, %edx
	jmp	.LBB52_40
.LBB52_49:
	movl	%edx, %esi
	andl	$2147483646, %esi               # imm = 0x7FFFFFFE
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB52_50:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB52_50
.LBB52_45:
	testb	$1, %dl
	je	.LBB52_40
# %bb.46:
	mulsd	.LCPI52_1(%rip), %xmm1
	cvttsd2si	%xmm1, %esi
	addb	$48, %sil
	movb	%sil, -80(%rbp,%rcx)
.LBB52_40:
	incq	%rdx
	.p2align	4, 0x90
.LBB52_41:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rsi
	testq	%rsi, %rsi
	jle	.LBB52_42
# %bb.51:                               #   in Loop: Header=BB52_41 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rsi, %rdx
	je	.LBB52_41
# %bb.52:
	movb	$46, -143(%rbp)
	testl	%esi, %esi
	jle	.LBB52_53
# %bb.54:
	movl	%esi, %edx
	cmpq	$32, %rdx
	jae	.LBB52_56
# %bb.55:
	movl	$2, %ecx
	xorl	%edx, %edx
	jmp	.LBB52_59
.LBB52_42:
	movl	$1, %ecx
	jmp	.LBB52_62
.LBB52_53:
	movl	$2, %ecx
	jmp	.LBB52_62
.LBB52_93:
	addl	$2, %eax
	movl	%eax, %r12d
	jmp	.LBB52_115
.LBB52_56:
	movl	%esi, %r8d
	movl	%esi, %edi
	andl	$31, %edi
	subq	%rdi, %rdx
	leaq	2(%rdx), %rcx
	subq	%rdi, %r8
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB52_57:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r9), %xmm2
	movapd	-64(%rbp,%r9), %xmm1
	movupd	%xmm2, -142(%rbp,%r9)
	movupd	%xmm1, -126(%rbp,%r9)
	addq	$32, %r9
	cmpq	%r9, %r8
	jne	.LBB52_57
# %bb.58:
	testq	%rdi, %rdi
	je	.LBB52_62
.LBB52_59:
	leaq	(%rdx,%rbp), %rdi
	addq	$-80, %rdi
	movl	%esi, %esi
	subq	%rdx, %rsi
	leaq	(%rcx,%rbp), %r8
	addq	$-144, %r8
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB52_60:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rdx), %r9d
	movb	%r9b, (%r8,%rdx)
	incq	%rdx
	cmpq	%rdx, %rsi
	jne	.LBB52_60
# %bb.61:
	addq	%rdx, %rcx
.LBB52_62:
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
	jb	.LBB52_64
# %bb.63:
	imulq	$1374389535, %rax, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %ecx
	movb	%dil, -144(%rbp,%rsi)
	movl	%ecx, %esi
.LBB52_64:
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
.LBB52_115:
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
	jne	.LBB52_119
# %bb.116:
	testl	%ebx, %ebx
	jle	.LBB52_119
# %bb.117:
	leal	1(%rbx), %r13d
	.p2align	4, 0x90
.LBB52_118:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r13d
	cmpl	$1, %r13d
	ja	.LBB52_118
.LBB52_119:
	movapd	-160(%rbp), %xmm1               # 16-byte Reload
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm1, %xmm0
	ja	.LBB52_121
# %bb.120:
	testl	%r15d, %r15d
	je	.LBB52_122
.LBB52_121:
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm0
	seta	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB52_122:
	testl	%r12d, %r12d
	jle	.LBB52_125
# %bb.123:
	movl	%r12d, %r15d
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB52_124:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r12), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %r15
	jne	.LBB52_124
.LBB52_125:
	testl	%r14d, %r14d
	je	.LBB52_129
# %bb.126:
	testl	%ebx, %ebx
	jle	.LBB52_129
# %bb.127:
	incl	%ebx
	.p2align	4, 0x90
.LBB52_128:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB52_128
.LBB52_129:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB52_96:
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
.LBB52_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rsi
	jne	.LBB52_97
# %bb.98:
	testq	%rdx, %rdx
	je	.LBB52_115
.LBB52_99:
	leaq	(%rax,%rbp), %rdx
	addq	$-80, %rdx
	movl	%ecx, %ecx
	subq	%rax, %rcx
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB52_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rax), %edi
	movb	%dil, (%rsi,%rax)
	incq	%rax
	cmpq	%rax, %rcx
	jne	.LBB52_100
# %bb.101:
	addq	%rax, %r12
	jmp	.LBB52_115
.LBB52_1:
	cmpl	$4, %ebx
	jl	.LBB52_4
# %bb.2:
	addl	$-2, %ebx
.LBB52_3:                               # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB52_3
.LBB52_4:
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$97, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	jmp	.LBB52_129
.Lfunc_end52:
	.size	fnum, .Lfunc_end52-fnum
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function gl_rgb
	.type	gl_rgb,@function
gl_rgb:                                 # @gl_rgb
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	%edi, %ecx
	movzbl	%cl, %edx
	movzbl	%ch, %eax
	shrl	$16, %ecx
	movzbl	%cl, %esi
	movl	gl_sat(%rip), %edi
	movl	gl_con(%rip), %ecx
	cmpl	$100, %edi
	jne	.LBB53_2
# %bb.1:
	cmpl	$100, %ecx
	je	.LBB53_3
.LBB53_2:
	imull	$77, %edx, %r8d
	imull	$150, %eax, %r9d
	addl	%r8d, %r9d
	leal	(%rsi,%rsi,8), %r8d
	leal	(%r8,%r8,2), %r8d
	addl	%esi, %r8d
	addl	%esi, %r8d
	addl	%r9d, %r8d
	shrl	$8, %r8d
	subl	%r8d, %edx
	imull	%edi, %edx
	movslq	%edx, %rdx
	imulq	$1374389535, %rdx, %rdx         # imm = 0x51EB851F
	movq	%rdx, %r9
	shrq	$63, %r9
	sarq	$37, %rdx
	addl	%r9d, %edx
	addl	%r8d, %edx
	subl	%r8d, %eax
	imull	%edi, %eax
	cltq
	imulq	$1374389535, %rax, %rax         # imm = 0x51EB851F
	movq	%rax, %r9
	shrq	$63, %r9
	sarq	$37, %rax
	addl	%r9d, %eax
	addl	%r8d, %eax
	subl	%r8d, %esi
	imull	%edi, %esi
	movslq	%esi, %rsi
	imulq	$1374389535, %rsi, %rsi         # imm = 0x51EB851F
	movq	%rsi, %rdi
	shrq	$63, %rdi
	sarq	$37, %rsi
	addl	%edi, %esi
	addl	%r8d, %esi
	cmpl	$255, %edx
	movl	$255, %edi
	cmovgel	%edi, %edx
	xorl	%r8d, %r8d
	testl	%edx, %edx
	cmovlel	%r8d, %edx
	addl	$-128, %edx
	imull	%ecx, %edx
	movslq	%edx, %rdx
	imulq	$1374389535, %rdx, %rdx         # imm = 0x51EB851F
	movq	%rdx, %r9
	shrq	$63, %r9
	sarq	$37, %rdx
	addl	%r9d, %edx
	cmpl	$127, %edx
	movl	$127, %r9d
	cmovgel	%r9d, %edx
	cmpl	$-127, %edx
	movl	$-128, %r10d
	cmovll	%r10d, %edx
	subl	$-128, %edx
	cmpl	$255, %eax
	cmovgel	%edi, %eax
	testl	%eax, %eax
	cmovlel	%r8d, %eax
	addl	$-128, %eax
	imull	%ecx, %eax
	cltq
	imulq	$1374389535, %rax, %rax         # imm = 0x51EB851F
	movq	%rax, %r11
	shrq	$63, %r11
	sarq	$37, %rax
	addl	%r11d, %eax
	cmpl	$127, %eax
	cmovgel	%r9d, %eax
	cmpl	$-127, %eax
	cmovll	%r10d, %eax
	subl	$-128, %eax
	cmpl	$255, %esi
	cmovgel	%edi, %esi
	testl	%esi, %esi
	cmovlel	%r8d, %esi
	addl	$-128, %esi
	imull	%ecx, %esi
	movslq	%esi, %rcx
	imulq	$1374389535, %rcx, %rsi         # imm = 0x51EB851F
	movq	%rsi, %rcx
	shrq	$63, %rcx
	sarq	$37, %rsi
	addl	%ecx, %esi
	cmpl	$127, %esi
	cmovgel	%r9d, %esi
	cmpl	$-127, %esi
	cmovll	%r10d, %esi
	subl	$-128, %esi
.LBB53_3:
	shll	$16, %edx
	shll	$8, %eax
	orl	%esi, %eax
	orl	%edx, %eax
                                        # kill: def $eax killed $eax killed $rax
	popq	%rbp
	retq
.Lfunc_end53:
	.size	gl_rgb, .Lfunc_end53-gl_rgb
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tan
.LCPI54_0:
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
	addsd	.LCPI54_0(%rip), %xmm0
	callq	sin
	movsd	-16(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end54:
	.size	tan, .Lfunc_end54-tan
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fabs
.LCPI55_0:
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
	movapd	.LCPI55_0(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm1
	maxsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end55:
	.size	fabs, .Lfunc_end55-fabs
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
.Lfunc_end56:
	.size	sqrt, .Lfunc_end56-sqrt
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function floor
.LCPI57_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI57_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI57_2:
	.quad	0xbff0000000000000              # double -1
	.text
	.globl	floor
	.p2align	4, 0x90
	.type	floor,@function
floor:                                  # @floor
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI57_0(%rip), %xmm0
	jae	.LBB57_3
# %bb.1:
	movsd	.LCPI57_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB57_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI57_2(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB57_3:
	popq	%rbp
	retq
.Lfunc_end57:
	.size	floor, .Lfunc_end57-floor
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function ceil
.LCPI58_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI58_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI58_2:
	.quad	0xbff0000000000000              # double -1
.LCPI58_3:
	.quad	0x3ff0000000000000              # double 1
	.text
	.globl	ceil
	.p2align	4, 0x90
	.type	ceil,@function
ceil:                                   # @ceil
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI58_0(%rip), %xmm0
	movapd	%xmm0, %xmm2
	jae	.LBB58_3
# %bb.1:
	movsd	.LCPI58_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	movapd	%xmm0, %xmm2
	jae	.LBB58_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI58_2(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm1, %xmm2
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm3, %xmm2
.LBB58_3:
	movsd	.LCPI58_3(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm2, %xmm1
	cmpltsd	%xmm0, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm2, %xmm1
	orpd	%xmm3, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end58:
	.size	ceil, .Lfunc_end58-ceil
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function sin
.LCPI59_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI59_1:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI59_2:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI59_3:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI59_4:
	.quad	0xbff0000000000000              # double -1
.LCPI59_5:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI59_6:
	.quad	0xc063800000000000              # double -156
.LCPI59_7:
	.quad	0x3ff0000000000000              # double 1
.LCPI59_8:
	.quad	0xc05b800000000000              # double -110
.LCPI59_9:
	.quad	0xc052000000000000              # double -72
.LCPI59_10:
	.quad	0xc045000000000000              # double -42
.LCPI59_11:
	.quad	0xc034000000000000              # double -20
.LCPI59_12:
	.quad	0xc018000000000000              # double -6
.LCPI59_14:
	.quad	0xc060800000000000              # double -132
.LCPI59_15:
	.quad	0xc056800000000000              # double -90
.LCPI59_16:
	.quad	0xc04c000000000000              # double -56
.LCPI59_17:
	.quad	0xc03e000000000000              # double -30
.LCPI59_18:
	.quad	0xc028000000000000              # double -12
.LCPI59_19:
	.quad	0xbfe0000000000000              # double -0.5
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI59_13:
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
	divsd	.LCPI59_0(%rip), %xmm0
	addsd	.LCPI59_1(%rip), %xmm0
	ucomisd	.LCPI59_2(%rip), %xmm0
	jae	.LBB59_3
# %bb.1:
	movsd	.LCPI59_3(%rip), %xmm2          # xmm2 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm2
	jae	.LBB59_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%rax, %xmm2
	movsd	.LCPI59_4(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	cmpltsd	%xmm2, %xmm0
	andpd	%xmm0, %xmm3
	andnpd	%xmm2, %xmm0
	orpd	%xmm3, %xmm0
.LBB59_3:
	cvttsd2si	%xmm0, %rax
	mulsd	.LCPI59_5(%rip), %xmm0
	addsd	%xmm0, %xmm1
	andl	$3, %eax
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	cmpl	$2, %eax
	je	.LBB59_8
# %bb.4:
	cmpl	$1, %eax
	je	.LBB59_7
# %bb.5:
	testl	%eax, %eax
	jne	.LBB59_9
# %bb.6:
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_6(%rip), %xmm3
	movsd	.LCPI59_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI59_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_9(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI59_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_11(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI59_12(%rip), %xmm0
	addsd	%xmm2, %xmm3
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB59_10
.LBB59_7:
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_14(%rip), %xmm2
	movsd	.LCPI59_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_16(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_18(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	mulsd	.LCPI59_19(%rip), %xmm0
	addsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB59_8:
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_6(%rip), %xmm3
	movsd	.LCPI59_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI59_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_9(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI59_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_11(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	divsd	.LCPI59_12(%rip), %xmm0
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	xorpd	.LCPI59_13(%rip), %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB59_10
.LBB59_9:
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_14(%rip), %xmm2
	movsd	.LCPI59_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_16(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI59_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI59_18(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	mulsd	.LCPI59_19(%rip), %xmm0
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	xorpd	.LCPI59_13(%rip), %xmm0
	movapd	%xmm0, %xmm1
.LBB59_10:
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end59:
	.size	sin, .Lfunc_end59-sin
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function cos
.LCPI60_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	cos
	.p2align	4, 0x90
	.type	cos,@function
cos:                                    # @cos
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	addsd	.LCPI60_0(%rip), %xmm0
	popq	%rbp
	jmp	sin                             # TAILCALL
.Lfunc_end60:
	.size	cos, .Lfunc_end60-cos
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function exp
.LCPI61_0:
	.quad	0x7ff0000000000000              # double +Inf
.LCPI61_1:
	.quad	0x4086280000000000              # double 709
.LCPI61_2:
	.quad	0xc087480000000000              # double -745
.LCPI61_3:
	.quad	0x3fe62e42fefa39ef              # double 0.69314718055994529
.LCPI61_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI61_5:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI61_6:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI61_7:
	.quad	0xbff0000000000000              # double -1
.LCPI61_8:
	.quad	0xbfe62e42fefa39ef              # double -0.69314718055994529
.LCPI61_9:
	.quad	0x3ff0000000000000              # double 1
.LCPI61_10:
	.quad	0x4008000000000000              # double 3
.LCPI61_11:
	.quad	0x3fd0000000000000              # double 0.25
.LCPI61_12:
	.quad	0x4014000000000000              # double 5
.LCPI61_13:
	.quad	0x4018000000000000              # double 6
.LCPI61_14:
	.quad	0x401c000000000000              # double 7
.LCPI61_15:
	.quad	0x3fc0000000000000              # double 0.125
.LCPI61_16:
	.quad	0x4022000000000000              # double 9
.LCPI61_17:
	.quad	0x4024000000000000              # double 10
.LCPI61_18:
	.quad	0x4026000000000000              # double 11
.LCPI61_19:
	.quad	0x4028000000000000              # double 12
.LCPI61_20:
	.quad	0x402a000000000000              # double 13
.LCPI61_21:
	.quad	0x402c000000000000              # double 14
.LCPI61_22:
	.quad	0x402e000000000000              # double 15
.LCPI61_23:
	.quad	0x3fb0000000000000              # double 0.0625
.LCPI61_24:
	.quad	0x4031000000000000              # double 17
.LCPI61_25:
	.quad	0x4032000000000000              # double 18
.LCPI61_26:
	.quad	0x4033000000000000              # double 19
.LCPI61_27:
	.quad	0xc085e00000000000              # double -700
	.text
	.globl	exp
	.p2align	4, 0x90
	.type	exp,@function
exp:                                    # @exp
# %bb.0:
	ucomisd	.LCPI61_1(%rip), %xmm0
	jbe	.LBB61_2
# %bb.1:
	movsd	.LCPI61_0(%rip), %xmm0          # xmm0 = [+Inf,0.0E+0]
	retq
.LBB61_2:
	movapd	%xmm0, %xmm4
	xorpd	%xmm0, %xmm0
	movsd	.LCPI61_2(%rip), %xmm1          # xmm1 = [-7.45E+2,0.0E+0]
	ucomisd	%xmm4, %xmm1
	ja	.LBB61_10
# %bb.3:
	movapd	%xmm4, %xmm0
	divsd	.LCPI61_3(%rip), %xmm0
	addsd	.LCPI61_4(%rip), %xmm0
	ucomisd	.LCPI61_5(%rip), %xmm0
	jae	.LBB61_6
# %bb.4:
	movsd	.LCPI61_6(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB61_6
# %bb.5:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI61_7(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB61_6:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movsd	.LCPI61_8(%rip), %xmm1          # xmm1 = [-6.9314718055994529E-1,0.0E+0]
	mulsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm4
	movsd	.LCPI61_9(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm4, %xmm1
	movsd	.LCPI61_4(%rip), %xmm2          # xmm2 = [5.0E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI61_11(%rip), %xmm2         # xmm2 = [2.5E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_12(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm4, %xmm2
	divsd	.LCPI61_13(%rip), %xmm2
	addsd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_14(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI61_15(%rip), %xmm2         # xmm2 = [1.25E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_16(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI61_17(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_18(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI61_19(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_20(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI61_21(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_22(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI61_23(%rip), %xmm2         # xmm2 = [6.25E-2,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI61_24(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI61_25(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	divsd	.LCPI61_26(%rip), %xmm4
	mulsd	%xmm2, %xmm4
	addsd	%xmm1, %xmm4
	cvttsd2si	%xmm0, %rbx
	cmpq	$-1023, %rbx                    # imm = 0xFC01
	jg	.LBB61_7
# %bb.8:
	movsd	.LCPI61_27(%rip), %xmm0         # xmm0 = [-7.0E+2,0.0E+0]
	movsd	%xmm4, -16(%rbp)                # 8-byte Spill
	callq	exp
	movsd	-16(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	mulsd	%xmm0, %xmm4
	addq	$2032, %rbx                     # imm = 0x7F0
	jmp	.LBB61_9
.LBB61_7:
	addq	$1023, %rbx                     # imm = 0x3FF
.LBB61_9:
	shlq	$52, %rbx
	movq	%rbx, %xmm0
	mulsd	%xmm4, %xmm0
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB61_10:
	retq
.Lfunc_end61:
	.size	exp, .Lfunc_end61-exp
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function log
.LCPI62_0:
	.quad	0x7ff8000000000000              # double NaN
	.quad	0xfff0000000000000              # double -Inf
.LCPI62_12:
	.quad	0x4031000000000000              # double 17
	.quad	0x4033000000000000              # double 19
.LCPI62_13:
	.quad	0x4035000000000000              # double 21
	.quad	0x4037000000000000              # double 23
.LCPI62_14:
	.quad	0x4039000000000000              # double 25
	.quad	0x403b000000000000              # double 27
.LCPI62_15:
	.quad	0x403d000000000000              # double 29
	.quad	0x403f000000000000              # double 31
.LCPI62_16:
	.quad	0x4040800000000000              # double 33
	.quad	0x4041800000000000              # double 35
.LCPI62_17:
	.quad	0x4042800000000000              # double 37
	.quad	0x4043800000000000              # double 39
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI62_1:
	.quad	0x3ff6a09e65dc27df              # double 1.4142135600000001
.LCPI62_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI62_3:
	.quad	0xbff0000000000000              # double -1
.LCPI62_4:
	.quad	0x3ff0000000000000              # double 1
.LCPI62_5:
	.quad	0x4008000000000000              # double 3
.LCPI62_6:
	.quad	0x4014000000000000              # double 5
.LCPI62_7:
	.quad	0x401c000000000000              # double 7
.LCPI62_8:
	.quad	0x4022000000000000              # double 9
.LCPI62_9:
	.quad	0x4026000000000000              # double 11
.LCPI62_10:
	.quad	0x402a000000000000              # double 13
.LCPI62_11:
	.quad	0x402e000000000000              # double 15
.LCPI62_18:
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
	jae	.LBB62_4
# %bb.1:
	movq	%xmm0, %rax
	movabsq	$4503599627370495, %rcx         # imm = 0xFFFFFFFFFFFFF
	andq	%rax, %rcx
	shrq	$52, %rax
	movabsq	$4607182418800017408, %rdx      # imm = 0x3FF0000000000000
	orq	%rcx, %rdx
	movq	%rdx, %xmm0
	xorl	%ecx, %ecx
	ucomisd	.LCPI62_1(%rip), %xmm0
	seta	%dl
	jbe	.LBB62_3
# %bb.2:
	mulsd	.LCPI62_2(%rip), %xmm0
.LBB62_3:
	movsd	.LCPI62_3(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm0, %xmm2
	addsd	.LCPI62_4(%rip), %xmm0
	divsd	%xmm0, %xmm2
	movapd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm1
	xorpd	%xmm0, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI62_5(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm3, %xmm0
	divsd	.LCPI62_6(%rip), %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm0, %xmm4
	divsd	.LCPI62_7(%rip), %xmm0
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	divsd	.LCPI62_8(%rip), %xmm4
	addsd	%xmm0, %xmm4
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI62_9(%rip), %xmm2
	addsd	%xmm4, %xmm2
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	divsd	.LCPI62_10(%rip), %xmm3
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	divsd	.LCPI62_11(%rip), %xmm4
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	divpd	.LCPI62_12(%rip), %xmm0
	addsd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	addsd	%xmm4, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	unpcklpd	%xmm3, %xmm2                    # xmm2 = xmm2[0],xmm3[0]
	divpd	.LCPI62_13(%rip), %xmm2
	addsd	%xmm2, %xmm0
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	mulsd	%xmm1, %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	unpcklpd	%xmm4, %xmm3                    # xmm3 = xmm3[0],xmm4[0]
	divpd	.LCPI62_14(%rip), %xmm3
	addsd	%xmm0, %xmm2
	addsd	%xmm3, %xmm2
	unpckhpd	%xmm3, %xmm3                    # xmm3 = xmm3[1,1]
	addsd	%xmm2, %xmm3
	mulsd	%xmm1, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	unpcklpd	%xmm2, %xmm4                    # xmm4 = xmm4[0],xmm2[0]
	divpd	.LCPI62_15(%rip), %xmm4
	addsd	%xmm4, %xmm3
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm3, %xmm4
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	unpcklpd	%xmm0, %xmm2                    # xmm2 = xmm2[0],xmm0[0]
	divpd	.LCPI62_16(%rip), %xmm2
	addsd	%xmm2, %xmm4
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	addsd	%xmm4, %xmm2
	mulsd	%xmm1, %xmm0
	mulsd	%xmm0, %xmm1
	unpcklpd	%xmm1, %xmm0                    # xmm0 = xmm0[0],xmm1[0]
	divpd	.LCPI62_17(%rip), %xmm0
	addsd	%xmm0, %xmm2
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	andl	$2047, %eax                     # imm = 0x7FF
	movb	%dl, %cl
	addl	%ecx, %eax
	addl	$-1023, %eax                    # imm = 0xFC01
	xorps	%xmm1, %xmm1
	cvtsi2sd	%eax, %xmm1
	mulsd	.LCPI62_18(%rip), %xmm1
	addsd	%xmm2, %xmm0
	addsd	%xmm0, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB62_4:
	cmpeqsd	%xmm1, %xmm0
	movq	%xmm0, %rax
	andl	$1, %eax
	movsd	.LCPI62_0(,%rax,8), %xmm0       # xmm0 = mem[0],zero
	popq	%rbp
	retq
.Lfunc_end62:
	.size	log, .Lfunc_end62-log
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function pow
.LCPI63_0:
	.quad	0x3ff0000000000000              # double 1
.LCPI63_1:
	.quad	0x7ff8000000000000              # double NaN
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI63_2:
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
	jne	.LBB63_2
	jp	.LBB63_2
# %bb.1:
	movsd	.LCPI63_0(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	jmp	.LBB63_8
.LBB63_2:
	ucomisd	%xmm0, %xmm2
	jne	.LBB63_3
	jp	.LBB63_3
.LBB63_8:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB63_3:
	ucomisd	%xmm2, %xmm0
	jbe	.LBB63_9
# %bb.4:
	cvttsd2si	%xmm1, %rbx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%rbx, %xmm0
	ucomisd	%xmm1, %xmm0
	jne	.LBB63_5
	jp	.LBB63_5
# %bb.6:
	xorpd	.LCPI63_2(%rip), %xmm2
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	callq	exp
	testb	$1, %bl
	je	.LBB63_8
# %bb.7:
	xorpd	.LCPI63_2(%rip), %xmm0
	jmp	.LBB63_8
.LBB63_9:
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	jmp	exp                             # TAILCALL
.LBB63_5:
	movsd	.LCPI63_1(%rip), %xmm0          # xmm0 = [NaN,0.0E+0]
	jmp	.LBB63_8
.Lfunc_end63:
	.size	pow, .Lfunc_end63-pow
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function atan
.LCPI64_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI64_1:
	.quad	0x3ff0000000000000              # double 1
.LCPI64_2:
	.quad	0x3fd126145e963f45              # double 0.26794919239999998
.LCPI64_3:
	.quad	0x4008000000000000              # double 3
.LCPI64_4:
	.quad	0x4014000000000000              # double 5
.LCPI64_5:
	.quad	0x401c000000000000              # double 7
.LCPI64_6:
	.quad	0xc022000000000000              # double -9
.LCPI64_7:
	.quad	0x4026000000000000              # double 11
.LCPI64_8:
	.quad	0xc01c000000000000              # double -7
.LCPI64_9:
	.quad	0xc014000000000000              # double -5
.LCPI64_10:
	.quad	0xc008000000000000              # double -3
.LCPI64_11:
	.quad	0x3ffbb67ae8584caa              # double 1.7320508075688772
.LCPI64_12:
	.quad	0xbff0000000000000              # double -1
.LCPI64_13:
	.quad	0x3fe0c152382d7365              # double 0.52359877559829882
.LCPI64_14:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	atan
	.p2align	4, 0x90
	.type	atan,@function
atan:                                   # @atan
# %bb.0:
	movapd	%xmm0, %xmm8
	movapd	.LCPI64_0(%rip), %xmm9          # xmm9 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm9
	maxsd	%xmm0, %xmm9
	ucomisd	.LCPI64_1(%rip), %xmm9
	movapd	%xmm9, %xmm1
	jbe	.LBB64_2
# %bb.1:
	movsd	.LCPI64_1(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	divsd	%xmm9, %xmm1
.LBB64_2:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$32, %rsp
	ucomisd	.LCPI64_2(%rip), %xmm1
	jbe	.LBB64_4
# %bb.3:
	movsd	.LCPI64_11(%rip), %xmm2         # xmm2 = [1.7320508075688772E+0,0.0E+0]
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	addsd	.LCPI64_12(%rip), %xmm0
	addsd	%xmm2, %xmm1
	divsd	%xmm1, %xmm0
	movapd	%xmm8, -32(%rbp)                # 16-byte Spill
	movapd	%xmm9, -16(%rbp)                # 16-byte Spill
	callq	atan
	movapd	-16(%rbp), %xmm9                # 16-byte Reload
	movapd	-32(%rbp), %xmm8                # 16-byte Reload
	addsd	.LCPI64_13(%rip), %xmm0
	jmp	.LBB64_5
.LBB64_4:
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	movsd	.LCPI64_3(%rip), %xmm2          # xmm2 = [3.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm2
	movsd	.LCPI64_4(%rip), %xmm3          # xmm3 = [5.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm3
	movsd	.LCPI64_5(%rip), %xmm4          # xmm4 = [7.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm4
	movsd	.LCPI64_6(%rip), %xmm5          # xmm5 = [-9.0E+0,0.0E+0]
	movapd	%xmm0, %xmm6
	mulsd	%xmm5, %xmm6
	divsd	.LCPI64_7(%rip), %xmm6
	movsd	.LCPI64_1(%rip), %xmm7          # xmm7 = [1.0E+0,0.0E+0]
	addsd	%xmm7, %xmm6
	divsd	%xmm5, %xmm4
	mulsd	%xmm6, %xmm4
	divsd	.LCPI64_8(%rip), %xmm3
	addsd	%xmm7, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI64_9(%rip), %xmm2
	addsd	%xmm7, %xmm3
	mulsd	%xmm3, %xmm2
	divsd	.LCPI64_10(%rip), %xmm0
	addsd	%xmm7, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm7, %xmm0
	mulsd	%xmm1, %xmm0
.LBB64_5:
	movsd	.LCPI64_14(%rip), %xmm1         # xmm1 = [1.5707963267948966E+0,0.0E+0]
	subsd	%xmm0, %xmm1
	movsd	.LCPI64_1(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	cmpnltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm3
	andpd	%xmm0, %xmm2
	orpd	%xmm3, %xmm2
	movapd	.LCPI64_0(%rip), %xmm0          # xmm0 = [-0.0E+0,-0.0E+0]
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
.Lfunc_end64:
	.size	atan, .Lfunc_end64-atan
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function atan2
.LCPI65_0:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI65_1:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI65_2:
	.quad	0x400921fb54442d18              # double 3.1415926535897931
.LCPI65_3:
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
	jbe	.LBB65_1
# %bb.7:
	divsd	%xmm1, %xmm3
	movapd	%xmm3, %xmm0
	jmp	atan                            # TAILCALL
.LBB65_1:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	ucomisd	%xmm1, %xmm0
	jbe	.LBB65_5
# %bb.2:
	movapd	%xmm3, %xmm0
	divsd	%xmm1, %xmm0
	movsd	%xmm3, -8(%rbp)                 # 8-byte Spill
	callq	atan
	xorpd	%xmm1, %xmm1
	movsd	-8(%rbp), %xmm2                 # 8-byte Reload
                                        # xmm2 = mem[0],zero
	ucomisd	%xmm1, %xmm2
	jae	.LBB65_3
# %bb.4:
	addsd	.LCPI65_3(%rip), %xmm0
	jmp	.LBB65_6
.LBB65_5:
	xorpd	%xmm1, %xmm1
	movapd	%xmm3, %xmm0
	cmpltsd	%xmm1, %xmm0
	movsd	.LCPI65_0(%rip), %xmm2          # xmm2 = [-1.5707963267948966E+0,0.0E+0]
	andpd	%xmm0, %xmm2
	cmpltsd	%xmm3, %xmm1
	movsd	.LCPI65_1(%rip), %xmm0          # xmm0 = [1.5707963267948966E+0,0.0E+0]
	andpd	%xmm1, %xmm0
	andnpd	%xmm2, %xmm1
	orpd	%xmm1, %xmm0
	jmp	.LBB65_6
.LBB65_3:
	addsd	.LCPI65_2(%rip), %xmm0
.LBB65_6:
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end65:
	.size	atan2, .Lfunc_end65-atan2
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function se_termina
	.type	se_termina,@function
se_termina:                             # @se_termina
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%ecx, %ecx
	movabsq	$4294967296, %rax               # imm = 0x100000000
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB66_1:                               # =>This Inner Loop Header: Depth=1
	addq	%rax, %rcx
	cmpb	$0, (%rdi,%r9)
	leaq	1(%r9), %r9
	jne	.LBB66_1
# %bb.2:
	movq	$-1, %rdx
	movabsq	$-4294967296, %rax              # imm = 0xFFFFFFFF00000000
	movl	%r9d, %r8d
	.p2align	4, 0x90
.LBB66_3:                               # =>This Inner Loop Header: Depth=1
	addq	%rax, %rcx
	decl	%r8d
	cmpb	$0, 1(%rsi,%rdx)
	leaq	1(%rdx), %rdx
	jne	.LBB66_3
# %bb.4:
	decl	%r9d
	xorl	%eax, %eax
	cmpl	%r9d, %edx
	ja	.LBB66_12
# %bb.5:
	testl	%edx, %edx
	je	.LBB66_6
# %bb.7:
	sarq	$32, %rcx
	movzbl	(%rdi,%rcx), %ecx
	cmpb	(%rsi), %cl
	jne	.LBB66_12
# %bb.8:
	movslq	%r8d, %rax
	addq	%rax, %rdi
	movl	$1, %eax
	.p2align	4, 0x90
.LBB66_9:                               # =>This Inner Loop Header: Depth=1
	movq	%rax, %rcx
	cmpq	%rax, %rdx
	je	.LBB66_11
# %bb.10:                               #   in Loop: Header=BB66_9 Depth=1
	movzbl	(%rdi,%rcx), %r8d
	leaq	1(%rcx), %rax
	cmpb	(%rsi,%rcx), %r8b
	je	.LBB66_9
.LBB66_11:
	xorl	%eax, %eax
	cmpq	%rdx, %rcx
	setae	%al
.LBB66_12:
	popq	%rbp
	retq
.LBB66_6:
	movl	$1, %eax
	popq	%rbp
	retq
.Lfunc_end66:
	.size	se_termina, .Lfunc_end66-se_termina
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tri3s
.LCPI67_0:
	.quad	0xbe112e0be826d695              # double -1.0000000000000001E-9
.LCPI67_1:
	.quad	0x3e112e0be826d695              # double 1.0000000000000001E-9
.LCPI67_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI67_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI67_5:
	.quad	0xbfe0000000000000              # double -0.5
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI67_4:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.p2align	4, 0x90
	.type	tri3s,@function
tri3s:                                  # @tri3s
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$72, %rsp
	movapd	%xmm3, -80(%rbp)                # 16-byte Spill
	subsd	%xmm0, %xmm3
	movapd	%xmm7, %xmm11
	subsd	%xmm1, %xmm11
	mulsd	%xmm3, %xmm11
	movapd	%xmm4, -96(%rbp)                # 16-byte Spill
	movapd	%xmm4, %xmm3
	movsd	%xmm1, -64(%rbp)                # 8-byte Spill
	subsd	%xmm1, %xmm3
	movapd	%xmm6, %xmm1
	subsd	%xmm0, %xmm6
	mulsd	%xmm3, %xmm6
	subsd	%xmm6, %xmm11
	ucomisd	.LCPI67_0(%rip), %xmm11
	jbe	.LBB67_2
# %bb.1:
	movsd	.LCPI67_1(%rip), %xmm3          # xmm3 = [1.0000000000000001E-9,0.0E+0]
	ucomisd	%xmm11, %xmm3
	ja	.LBB67_32
.LBB67_2:
	movsd	-64(%rbp), %xmm6                # 8-byte Reload
                                        # xmm6 = mem[0],zero
	movapd	%xmm6, %xmm3
	movapd	-96(%rbp), %xmm4                # 16-byte Reload
	minsd	%xmm4, %xmm3
	minsd	%xmm7, %xmm3
	maxsd	%xmm4, %xmm6
	maxsd	%xmm7, %xmm6
	movapd	%xmm0, %xmm8
	movapd	-80(%rbp), %xmm4                # 16-byte Reload
	minsd	%xmm4, %xmm8
	movapd	%xmm1, %xmm10
	minsd	%xmm1, %xmm8
	movapd	%xmm0, %xmm9
	maxsd	%xmm4, %xmm9
	maxsd	%xmm1, %xmm9
	cvttsd2si	%xmm3, %r10d
	cvttsd2si	%xmm6, %esi
	cvttsd2si	%xmm8, %r8d
	cvttsd2si	%xmm9, %r9d
	leal	1(%rsi), %r11d
	leal	1(%r9), %eax
	xorl	%ecx, %ecx
	testl	%r10d, %r10d
	cmovlel	%ecx, %r10d
	movl	GH(%rip), %edx
	decl	%edx
	cmpl	%esi, %edx
	cmovgl	%r11d, %edx
	testl	%r8d, %r8d
	cmovgl	%r8d, %ecx
	movslq	GW(%rip), %rsi
	leal	-1(%rsi), %r8d
	cmpl	%r9d, %r8d
	cmovlel	%r8d, %eax
	cmpl	%edx, %r10d
	jle	.LBB67_3
.LBB67_32:
	addq	$72, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB67_3:
	movsd	.LCPI67_2(%rip), %xmm6          # xmm6 = [1.0E+0,0.0E+0]
	movapd	%xmm6, %xmm10
	divsd	%xmm11, %xmm10
	xorps	%xmm3, %xmm3
	cvtsi2sd	%ecx, %xmm3
	movsd	.LCPI67_3(%rip), %xmm12         # xmm12 = [5.0E-1,0.0E+0]
	addsd	%xmm12, %xmm3
	movsd	%xmm3, -56(%rbp)                # 8-byte Spill
	xorps	%xmm3, %xmm3
	cvtsi2sd	%eax, %xmm3
	addsd	%xmm12, %xmm3
	movsd	%xmm3, -48(%rbp)                # 8-byte Spill
	movslq	%eax, %r8
	movl	%ecx, %r9d
	movl	%r10d, %r10d
	incl	%edx
	unpcklpd	%xmm10, %xmm10                  # xmm10 = xmm10[0,0]
	movapd	-96(%rbp), %xmm3                # 16-byte Reload
	unpcklpd	%xmm7, %xmm3                    # xmm3 = xmm3[0],xmm7[0]
	movapd	%xmm3, -96(%rbp)                # 16-byte Spill
	movapd	-80(%rbp), %xmm3                # 16-byte Reload
	unpcklpd	%xmm1, %xmm3                    # xmm3 = xmm3[0],xmm1[0]
	movapd	%xmm3, -80(%rbp)                # 16-byte Spill
	unpcklpd	%xmm0, %xmm1                    # xmm1 = xmm1[0],xmm0[0]
	movapd	%xmm1, -112(%rbp)               # 16-byte Spill
	movq	%rsi, %r11
	imulq	%r10, %r11
	shlq	$2, %r11
	movq	GZ(%rip), %rbx
	addq	%r11, %rbx
	shlq	$2, %rsi
	addq	GP(%rip), %r11
	movapd	.LCPI67_4(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm7, %xmm7
	xorpd	%xmm15, %xmm15
	jmp	.LBB67_4
	.p2align	4, 0x90
.LBB67_31:                              #   in Loop: Header=BB67_4 Depth=1
	incq	%r10
	addq	%rsi, %rbx
	addq	%rsi, %r11
	cmpq	%rdx, %r10
	je	.LBB67_32
.LBB67_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB67_24 Depth 2
	xorps	%xmm0, %xmm0
	cvtsi2sd	%r10d, %xmm0
	addsd	%xmm12, %xmm0
	movsd	-64(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	subsd	%xmm0, %xmm4
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	movapd	-96(%rbp), %xmm14               # 16-byte Reload
	subpd	%xmm0, %xmm14
	movapd	%xmm14, %xmm11
	shufpd	$1, %xmm4, %xmm11               # xmm11 = xmm11[1],xmm4[0]
	movapd	-112(%rbp), %xmm0               # 16-byte Reload
	mulpd	%xmm14, %xmm0
	subpd	%xmm11, %xmm14
	mulpd	%xmm10, %xmm14
	mulpd	-80(%rbp), %xmm11               # 16-byte Folded Reload
	subpd	%xmm0, %xmm11
	mulpd	%xmm10, %xmm11
	movapd	%xmm14, %xmm0
	xorpd	%xmm1, %xmm0
	ucomisd	%xmm0, %xmm14
	jbe	.LBB67_6
# %bb.5:                                #   in Loop: Header=BB67_4 Depth=1
	movapd	%xmm11, %xmm3
	xorpd	%xmm1, %xmm3
	divsd	%xmm14, %xmm3
	maxsd	-56(%rbp), %xmm3                # 8-byte Folded Reload
	movsd	-48(%rbp), %xmm13               # 8-byte Reload
                                        # xmm13 = mem[0],zero
	jmp	.LBB67_10
	.p2align	4, 0x90
.LBB67_6:                               #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm14, %xmm7
	jbe	.LBB67_8
# %bb.7:                                #   in Loop: Header=BB67_4 Depth=1
	movapd	%xmm11, %xmm13
	xorpd	%xmm1, %xmm13
	divsd	%xmm14, %xmm13
	minsd	-48(%rbp), %xmm13               # 8-byte Folded Reload
	movsd	-56(%rbp), %xmm3                # 8-byte Reload
                                        # xmm3 = mem[0],zero
	jmp	.LBB67_10
	.p2align	4, 0x90
.LBB67_8:                               #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm11, %xmm7
	movsd	-48(%rbp), %xmm13               # 8-byte Reload
                                        # xmm13 = mem[0],zero
	movsd	-56(%rbp), %xmm3                # 8-byte Reload
                                        # xmm3 = mem[0],zero
	jbe	.LBB67_10
# %bb.9:                                #   in Loop: Header=BB67_4 Depth=1
	xorpd	%xmm13, %xmm13
	movapd	%xmm6, %xmm3
	.p2align	4, 0x90
.LBB67_10:                              #   in Loop: Header=BB67_4 Depth=1
	movapd	%xmm14, %xmm4
	unpckhpd	%xmm14, %xmm4                   # xmm4 = xmm4[1],xmm14[1]
	movapd	%xmm11, %xmm9
	unpckhpd	%xmm11, %xmm9                   # xmm9 = xmm9[1],xmm11[1]
	ucomisd	%xmm7, %xmm4
	jbe	.LBB67_12
# %bb.11:                               #   in Loop: Header=BB67_4 Depth=1
	movapd	%xmm9, %xmm8
	xorpd	%xmm1, %xmm8
	divsd	%xmm4, %xmm8
	maxsd	%xmm3, %xmm8
	movapd	%xmm8, %xmm3
	jmp	.LBB67_16
	.p2align	4, 0x90
.LBB67_12:                              #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm4, %xmm7
	jbe	.LBB67_14
# %bb.13:                               #   in Loop: Header=BB67_4 Depth=1
	movapd	%xmm9, %xmm8
	xorpd	%xmm1, %xmm8
	divsd	%xmm4, %xmm8
	minsd	%xmm13, %xmm8
	movapd	%xmm8, %xmm13
	jmp	.LBB67_16
	.p2align	4, 0x90
.LBB67_14:                              #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm9, %xmm7
	jbe	.LBB67_16
# %bb.15:                               #   in Loop: Header=BB67_4 Depth=1
	xorpd	%xmm13, %xmm13
	movapd	%xmm6, %xmm3
	.p2align	4, 0x90
.LBB67_16:                              #   in Loop: Header=BB67_4 Depth=1
	subsd	%xmm4, %xmm0
	movapd	%xmm6, %xmm4
	subsd	%xmm11, %xmm4
	subsd	%xmm9, %xmm4
	ucomisd	%xmm7, %xmm0
	jbe	.LBB67_18
# %bb.17:                               #   in Loop: Header=BB67_4 Depth=1
	xorpd	%xmm1, %xmm4
	divsd	%xmm0, %xmm4
	maxsd	%xmm3, %xmm4
	movapd	%xmm4, %xmm3
	jmp	.LBB67_21
	.p2align	4, 0x90
.LBB67_18:                              #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm0, %xmm7
	jbe	.LBB67_20
# %bb.19:                               #   in Loop: Header=BB67_4 Depth=1
	xorpd	%xmm1, %xmm4
	divsd	%xmm0, %xmm4
	minsd	%xmm13, %xmm4
	movapd	%xmm4, %xmm13
	jmp	.LBB67_21
	.p2align	4, 0x90
.LBB67_20:                              #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm4, %xmm7
	ja	.LBB67_31
	.p2align	4, 0x90
.LBB67_21:                              #   in Loop: Header=BB67_4 Depth=1
	ucomisd	%xmm13, %xmm3
	ja	.LBB67_31
# %bb.22:                               #   in Loop: Header=BB67_4 Depth=1
	movsd	.LCPI67_5(%rip), %xmm0          # xmm0 = [-5.0E-1,0.0E+0]
	addsd	%xmm0, %xmm13
	cvttsd2si	%xmm13, %r14d
	leal	1(%r14), %r15d
	cmpl	%r14d, %eax
	cmovlel	%eax, %r15d
	addsd	%xmm0, %xmm3
	cvttsd2si	%xmm3, %r14d
	cmpl	%r14d, %ecx
	cmovgl	%ecx, %r14d
	leal	-1(%r14), %r12d
	leal	1(%r15), %r13d
	cmpl	%r13d, %r12d
	jg	.LBB67_31
# %bb.23:                               #   in Loop: Header=BB67_4 Depth=1
	movl	%r14d, %r14d
	movslq	%r15d, %r15
	addq	$-2, %r14
	jmp	.LBB67_24
	.p2align	4, 0x90
.LBB67_30:                              #   in Loop: Header=BB67_24 Depth=2
	cmpq	%r15, %r14
	jg	.LBB67_31
.LBB67_24:                              #   Parent Loop BB67_4 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r14, %r12
	incq	%r14
	cmpq	%r9, %r14
	jl	.LBB67_30
# %bb.25:                               #   in Loop: Header=BB67_24 Depth=2
	cmpq	%r8, %r14
	jg	.LBB67_30
# %bb.26:                               #   in Loop: Header=BB67_24 Depth=2
	leal	1(%r12), %r13d
	xorps	%xmm0, %xmm0
	cvtsi2sd	%r13d, %xmm0
	addsd	%xmm12, %xmm0
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	mulpd	%xmm14, %xmm0
	addpd	%xmm11, %xmm0
	movapd	%xmm0, %xmm3
	cmpltpd	%xmm15, %xmm3
	movmskpd	%xmm3, %r13d
	testl	%r13d, %r13d
	jne	.LBB67_30
# %bb.27:                               #   in Loop: Header=BB67_24 Depth=2
	movapd	%xmm6, %xmm4
	subsd	%xmm0, %xmm4
	movapd	%xmm0, %xmm8
	unpckhpd	%xmm0, %xmm8                    # xmm8 = xmm8[1],xmm0[1]
	subsd	%xmm8, %xmm4
	ucomisd	%xmm4, %xmm7
	ja	.LBB67_30
# %bb.28:                               #   in Loop: Header=BB67_24 Depth=2
	mulsd	%xmm5, %xmm8
	mulsd	%xmm2, %xmm0
	addsd	%xmm8, %xmm0
	mulsd	16(%rbp), %xmm4
	addsd	%xmm0, %xmm4
	xorps	%xmm0, %xmm0
	cvtsd2ss	%xmm4, %xmm0
	ucomiss	4(%rbx,%r12,4), %xmm0
	jbe	.LBB67_30
# %bb.29:                               #   in Loop: Header=BB67_24 Depth=2
	movss	%xmm0, 4(%rbx,%r12,4)
	movl	%edi, 4(%r11,%r12,4)
	jmp	.LBB67_30
.Lfunc_end67:
	.size	tri3s, .Lfunc_end67-tri3s
                                        # -- End function
	.type	heap,@object                    # @heap
	.local	heap
	.comm	heap,8,8
	.type	.L.str,@object                  # @.str
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str:
	.asciz	"\nmetal11: exceptia %d - opresc\n"
	.size	.L.str, 32

	.type	nirq,@object                    # @nirq
	.local	nirq
	.comm	nirq,4,4
	.type	rm,@object                      # @rm
	.local	rm
	.comm	rm,256,16
	.type	rmw,@object                     # @rmw
	.local	rmw
	.comm	rmw,1,1
	.type	rmt,@object                     # @rmt
	.local	rmt
	.comm	rmt,2048,16
	.type	rk,@object                      # @rk
	.local	rk
	.comm	rk,256,16
	.type	rkw,@object                     # @rkw
	.local	rkw
	.comm	rkw,1,1
	.type	.L.str.1,@object                # @.str.1
.L.str.1:
	.asciz	"/metal/ecran"
	.size	.L.str.1, 13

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
	.type	snd_inel,@object                # @snd_inel
	.local	snd_inel
	.comm	snd_inel,8,8
	.type	glpix,@object                   # @glpix
	.local	glpix
	.comm	glpix,8,8
	.type	glz,@object                     # @glz
	.local	glz
	.comm	glz,8,8
	.type	ps2_gata,@object                # @ps2_gata
	.local	ps2_gata
	.comm	ps2_gata,1,4
	.type	masura,@object                  # @masura
	.local	masura
	.comm	masura,4,4
	.type	tsc_ms,@object                  # @tsc_ms
	.local	tsc_ms
	.comm	tsc_ms,8,8
	.type	m_gl,@object                    # @m_gl
	.local	m_gl
	.comm	m_gl,8,8
	.type	m_cop,@object                   # @m_cop
	.local	m_cop
	.comm	m_cop,8,8
	.type	m_cadru,@object                 # @m_cadru
	.local	m_cadru
	.comm	m_cadru,8,8
	.type	m_ult,@object                   # @m_ult
	.local	m_ult
	.comm	m_ult,8,8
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

	.type	fat_stare,@object               # @fat_stare
	.local	fat_stare
	.comm	fat_stare,4,4
	.type	in_fat,@object                  # @in_fat
	.local	in_fat
	.comm	in_fat,1,4
	.type	.L.str.6,@object                # @.str.6
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.6:
	.asciz	"clock.txt"
	.size	.L.str.6, 10

	.type	fis,@object                     # @fis
	.local	fis
	.comm	fis,13312,16
	.type	ceasbuf,@object                 # @ceasbuf
	.local	ceasbuf
	.comm	ceasbuf,64,16
	.type	man,@object                     # @man
	.local	man
	.comm	man,768,16
	.type	snd_ok,@object                  # @snd_ok
	.local	snd_ok
	.comm	snd_ok,1,4
	.type	.L.str.7,@object                # @.str.7
.L.str.7:
	.asciz	"masura"
	.size	.L.str.7, 7

	.type	.L.str.8,@object                # @.str.8
.L.str.8:
	.asciz	"mouse"
	.size	.L.str.8, 6

	.type	mouse_k,@object                 # @mouse_k
	.data
	.p2align	2, 0x0
mouse_k:
	.long	1                               # 0x1
	.size	mouse_k, 4

	.type	.L.str.9,@object                # @.str.9
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.9:
	.asciz	"sat"
	.size	.L.str.9, 4

	.type	gl_sat,@object                  # @gl_sat
	.data
	.globl	gl_sat
	.p2align	2, 0x0
gl_sat:
	.long	100                             # 0x64
	.size	gl_sat, 4

	.type	.L.str.10,@object               # @.str.10
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.10:
	.asciz	"con"
	.size	.L.str.10, 4

	.type	gl_con,@object                  # @gl_con
	.data
	.globl	gl_con
	.p2align	2, 0x0
gl_con:
	.long	100                             # 0x64
	.size	gl_con, 4

	.type	.L.str.11,@object               # @.str.11
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.11:
	.asciz	"metal16: ecran %d x %d, rosu la bitul %d, verde %d, albastru %d%s; fus orar %d min\n"
	.size	.L.str.11, 84

	.type	vpoz.0,@object                  # @vpoz.0
	.data
	.p2align	2, 0x0
vpoz.0:
	.long	16                              # 0x10
	.size	vpoz.0, 4

	.type	vpoz.1,@object                  # @vpoz.1
	.p2align	2, 0x0
vpoz.1:
	.long	8                               # 0x8
	.size	vpoz.1, 4

	.type	vpoz.2,@object                  # @vpoz.2
	.local	vpoz.2
	.comm	vpoz.2,4,4
	.type	rosu_jos,@object                # @rosu_jos
	.local	rosu_jos
	.comm	rosu_jos,4,4
	.type	.L.str.12,@object               # @.str.12
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.12:
	.asciz	" (schimb rosu cu albastru)"
	.size	.L.str.12, 27

	.type	.L.str.13,@object               # @.str.13
.L.str.13:
	.zero	1
	.size	.L.str.13, 1

	.type	.L.str.14,@object               # @.str.14
.L.str.14:
	.asciz	"metal10: controlerul USB e la %p (peste 4 GB), vazut si la %x\n"
	.size	.L.str.14, 63

	.type	skip_osc,@object                # @skip_osc
	.local	skip_osc
	.comm	skip_osc,1,4
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str.15,@object               # @.str.15
.L.str.15:
	.asciz	"(null)"
	.size	.L.str.15, 7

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
	.type	.L.str.16,@object               # @.str.16
.L.str.16:
	.asciz	"metal16: memorie de la %p, %d MB\n"
	.size	.L.str.16, 34

	.type	ecran_activ,@object             # @ecran_activ
	.local	ecran_activ
	.comm	ecran_activ,1,4
	.type	ps2_cfg0,@object                # @ps2_cfg0
	.local	ps2_cfg0
	.comm	ps2_cfg0,4,4
	.type	ps2_cfg1,@object                # @ps2_cfg1
	.local	ps2_cfg1
	.comm	ps2_cfg1,4,4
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

	.type	.L.str.17,@object               # @.str.17
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.17:
	.asciz	"metal12: 8042 config %x -> %x\n"
	.size	.L.str.17, 31

	.type	.L__const.intreruperi.e,@object # @__const.intreruperi.e
	.section	.rodata,"a",@progbits
	.p2align	4, 0x0
.L__const.intreruperi.e:
	.quad	irq_0
	.quad	irq_1
	.quad	irq_2
	.quad	irq_3
	.quad	irq_4
	.quad	irq_5
	.quad	irq_6
	.quad	irq_7
	.quad	irq_8
	.quad	irq_9
	.quad	irq_10
	.quad	irq_11
	.quad	irq_12
	.quad	irq_13
	.quad	irq_14
	.quad	0
	.quad	irq_16
	.quad	irq_17
	.quad	irq_18
	.quad	irq_19
	.size	.L__const.intreruperi.e, 160

	.type	.L__const.intreruperi.p,@object # @__const.intreruperi.p
	.p2align	4, 0x0
.L__const.intreruperi.p:
	.quad	irq_32
	.quad	irq_33
	.quad	irq_34
	.quad	irq_35
	.quad	irq_36
	.quad	irq_37
	.quad	irq_38
	.quad	irq_39
	.quad	irq_40
	.quad	irq_41
	.quad	irq_42
	.quad	irq_43
	.quad	irq_44
	.quad	irq_45
	.quad	irq_46
	.quad	irq_47
	.size	.L__const.intreruperi.p, 128

	.type	idt,@object                     # @idt
	.local	idt
	.comm	idt,4096,16
	.type	.L__const.intreruperi.r,@object # @__const.intreruperi.r
.L__const.intreruperi.r:
	.short	4095                            # 0xfff
	.quad	idt
	.size	.L__const.intreruperi.r, 10

	.type	tsc0,@object                    # @tsc0
	.local	tsc0
	.comm	tsc0,8,8
	.type	.L.str.18,@object               # @.str.18
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.18:
	.asciz	"sunet"
	.size	.L.str.18, 6

	.type	rkr,@object                     # @rkr
	.local	rkr
	.comm	rkr,1,1
	.type	rmr,@object                     # @rmr
	.local	rmr
	.comm	rmr,1,1
	.type	kb_e0,@object                   # @kb_e0
	.local	kb_e0
	.comm	kb_e0,1,4
	.type	kb_shift,@object                # @kb_shift
	.local	kb_shift
	.comm	kb_shift,4,4
	.type	kb_ctrl,@object                 # @kb_ctrl
	.local	kb_ctrl
	.comm	kb_ctrl,4,4
	.type	kb_alt,@object                  # @kb_alt
	.local	kb_alt
	.comm	kb_alt,4,4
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

	.type	mn,@object                      # @mn
	.local	mn
	.comm	mn,4,4
	.type	mt_ultim,@object                # @mt_ultim
	.local	mt_ultim
	.comm	mt_ultim,8,8
	.type	mpkt,@object                    # @mpkt
	.local	mpkt
	.comm	mpkt,12,4
	.type	mjos,@object                    # @mjos
	.local	mjos
	.comm	mjos,4,4
	.type	snd_ult,@object                 # @snd_ult
	.local	snd_ult
	.comm	snd_ult,4,4
	.type	snd_tur,@object                 # @snd_tur
	.local	snd_tur
	.comm	snd_tur,4,4
	.type	snd_sters,@object               # @snd_sters
	.local	snd_sters
	.comm	snd_sters,4,4
	.type	snd_luat,@object                # @snd_luat
	.local	snd_luat
	.comm	snd_luat,4,4
	.type	retea_ult,@object               # @retea_ult
	.local	retea_ult
	.comm	retea_ult,8,8
	.type	sageata.f,@object               # @sageata.f
	.p2align	4, 0x0
sageata.f:
	.quad	.L.str.19
	.quad	.L.str.20
	.quad	.L.str.21
	.quad	.L.str.22
	.quad	.L.str.23
	.quad	.L.str.24
	.quad	.L.str.25
	.quad	.L.str.26
	.quad	.L.str.27
	.quad	.L.str.28
	.quad	.L.str.29
	.quad	.L.str.30
	.quad	.L.str.31
	.quad	.L.str.32
	.quad	.L.str.33
	.quad	.L.str.34
	.quad	.L.str.35
	.quad	0
	.size	sageata.f, 144

	.type	.L.str.19,@object               # @.str.19
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.19:
	.asciz	"X"
	.size	.L.str.19, 2

	.type	.L.str.20,@object               # @.str.20
.L.str.20:
	.asciz	"XX"
	.size	.L.str.20, 3

	.type	.L.str.21,@object               # @.str.21
.L.str.21:
	.asciz	"XOX"
	.size	.L.str.21, 4

	.type	.L.str.22,@object               # @.str.22
.L.str.22:
	.asciz	"XOOX"
	.size	.L.str.22, 5

	.type	.L.str.23,@object               # @.str.23
.L.str.23:
	.asciz	"XOOOX"
	.size	.L.str.23, 6

	.type	.L.str.24,@object               # @.str.24
.L.str.24:
	.asciz	"XOOOOX"
	.size	.L.str.24, 7

	.type	.L.str.25,@object               # @.str.25
.L.str.25:
	.asciz	"XOOOOOX"
	.size	.L.str.25, 8

	.type	.L.str.26,@object               # @.str.26
.L.str.26:
	.asciz	"XOOOOOOX"
	.size	.L.str.26, 9

	.type	.L.str.27,@object               # @.str.27
.L.str.27:
	.asciz	"XOOOOOOOX"
	.size	.L.str.27, 10

	.type	.L.str.28,@object               # @.str.28
.L.str.28:
	.asciz	"XOOOOOOOOX"
	.size	.L.str.28, 11

	.type	.L.str.29,@object               # @.str.29
.L.str.29:
	.asciz	"XOOOOOXXXXX"
	.size	.L.str.29, 12

	.type	.L.str.30,@object               # @.str.30
.L.str.30:
	.asciz	"XOOXOOX"
	.size	.L.str.30, 8

	.type	.L.str.31,@object               # @.str.31
.L.str.31:
	.asciz	"XOX XOOX"
	.size	.L.str.31, 9

	.type	.L.str.32,@object               # @.str.32
.L.str.32:
	.asciz	"XX  XOOX"
	.size	.L.str.32, 9

	.type	.L.str.33,@object               # @.str.33
.L.str.33:
	.asciz	"X    XOOX"
	.size	.L.str.33, 10

	.type	.L.str.34,@object               # @.str.34
.L.str.34:
	.asciz	"     XOOX"
	.size	.L.str.34, 10

	.type	.L.str.35,@object               # @.str.35
.L.str.35:
	.asciz	"      XX"
	.size	.L.str.35, 9

	.type	font8,@object                   # @font8
	.section	.rodata,"a",@progbits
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

	.type	fis_gata,@object                # @fis_gata
	.local	fis_gata
	.comm	fis_gata,1,4
	.type	.L.str.36,@object               # @.str.36
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.36:
	.asciz	"modul"
	.size	.L.str.36, 6

	.type	.L.str.37,@object               # @.str.37
.L.str.37:
	.asciz	"PIXIPOGO"
	.size	.L.str.37, 9

	.type	.L.str.38,@object               # @.str.38
.L.str.38:
	.asciz	"metal12: stickul e montat, fisierele lui Pixipogo merg in PIXIPOGO/\n"
	.size	.L.str.38, 69

	.type	.L.str.39,@object               # @.str.39
.L.str.39:
	.asciz	"metal12: n-am gasit stickul FAT32; fisierele raman doar in memorie\n"
	.size	.L.str.39, 68

	.type	ceas_text.zl,@object            # @ceas_text.zl
	.section	.rodata,"a",@progbits
	.p2align	4, 0x0
ceas_text.zl:
	.long	31                              # 0x1f
	.long	28                              # 0x1c
	.long	31                              # 0x1f
	.long	30                              # 0x1e
	.long	31                              # 0x1f
	.long	30                              # 0x1e
	.long	31                              # 0x1f
	.long	31                              # 0x1f
	.long	30                              # 0x1e
	.long	31                              # 0x1f
	.long	30                              # 0x1e
	.long	31                              # 0x1f
	.size	ceas_text.zl, 48

	.type	ceas_text.t,@object             # @ceas_text.t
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

	.type	.L.str.40,@object               # @.str.40
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.40:
	.asciz	"stare.txt"
	.size	.L.str.40, 10

	.type	.L.str.41,@object               # @.str.41
.L.str.41:
	.asciz	"web.txt"
	.size	.L.str.41, 8

	.type	.L.str.42,@object               # @.str.42
.L.str.42:
	.asciz	"pdf.txt"
	.size	.L.str.42, 8

	.type	.L.str.43,@object               # @.str.43
.L.str.43:
	.asciz	".tmp"
	.size	.L.str.43, 5

	.type	.L.str.44,@object               # @.str.44
.L.str.44:
	.asciz	"-ok.txt"
	.size	.L.str.44, 8

	.type	fus_gata,@object                # @fus_gata
	.local	fus_gata
	.comm	fus_gata,1,4
	.type	fus_min,@object                 # @fus_min
	.local	fus_min
	.comm	fus_min,4,4
	.type	cinit,@object                   # @cinit
	.local	cinit
	.comm	cinit,4,4
	.type	cx,@object                      # @cx
	.local	cx
	.comm	cx,4,4
	.type	cy,@object                      # @cy
	.local	cy
	.comm	cy,4,4
	.type	.L.str.49,@object               # @.str.49
.L.str.49:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.49, 17

	.type	.L.str.50,@object               # @.str.50
.L.str.50:
	.asciz	"0123456789abcdef"
	.size	.L.str.50, 17

	.weak	Fat3.Sterge
	.weak	Sunet1.Porneste
	.weak	Sunet1.Pozitie
	.weak	Retea4.Pas
	.weak	Retea3.Pas
	.weak	Fat3.Creeaza
	.weak	Fat3.Scrie
	.weak	Fat3.Inchide
	.weak	Fat3.Monteaza
	.weak	Fat3.FaDosar
	.weak	Fat3.Deschide
	.weak	Fat3.Citeste
	.weak	Sunet1.buf
	.weak	Sunet1.cadre
	.weak	Inventar1.mb
	.weak	Tls1.sare
	.ident	"Ubuntu clang version 18.1.3 (1ubuntu1)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym Sunet1.Porneste
	.addrsig_sym Retea4.Pas
	.addrsig_sym Retea3.Pas
	.addrsig_sym Fat3.Monteaza
	.addrsig_sym nirq
	.addrsig_sym rm
	.addrsig_sym rmw
	.addrsig_sym rmt
	.addrsig_sym rk
	.addrsig_sym rkw
	.addrsig_sym fbhdr
	.addrsig_sym inbuf
	.addrsig_sym fis
	.addrsig_sym ceasbuf
	.addrsig_sym man
	.addrsig_sym Sunet1.buf
	.addrsig_sym Inventar1.mb
	.addrsig_sym __bss_end
	.addrsig_sym irq_0
	.addrsig_sym irq_1
	.addrsig_sym irq_2
	.addrsig_sym irq_3
	.addrsig_sym irq_4
	.addrsig_sym irq_5
	.addrsig_sym irq_6
	.addrsig_sym irq_7
	.addrsig_sym irq_8
	.addrsig_sym irq_9
	.addrsig_sym irq_10
	.addrsig_sym irq_11
	.addrsig_sym irq_12
	.addrsig_sym irq_13
	.addrsig_sym irq_14
	.addrsig_sym irq_16
	.addrsig_sym irq_17
	.addrsig_sym irq_18
	.addrsig_sym irq_19
	.addrsig_sym irq_32
	.addrsig_sym irq_33
	.addrsig_sym irq_34
	.addrsig_sym irq_35
	.addrsig_sym irq_36
	.addrsig_sym irq_37
	.addrsig_sym irq_38
	.addrsig_sym irq_39
	.addrsig_sym irq_40
	.addrsig_sym irq_41
	.addrsig_sym irq_42
	.addrsig_sym irq_43
	.addrsig_sym irq_44
	.addrsig_sym irq_45
	.addrsig_sym irq_46
	.addrsig_sym irq_47
	.addrsig_sym idt
	.addrsig_sym rkr
	.addrsig_sym rmr
	.addrsig_sym Tls1.sare
