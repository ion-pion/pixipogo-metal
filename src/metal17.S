/* metal0.S - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   metal0v (metal17): cere placa video de la incarcator (Limine/GRUB) si mapeaza 64 GB.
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
        call metal_gata                    /* metal17: fisierele ramase, pe stick */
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
	.file	"rt17all.c"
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
	movl	$Retea3.Pas, %edi
	movl	$Retea4.Pas, %eax
	testq	%rax, %rax
	cmovneq	%rax, %rdi
	movl	$Retea5.Pas, %eax
	testq	%rax, %rax
	cmovneq	%rax, %rdi
	testq	%rdi, %rdi
	je	.LBB21_9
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
	movl	$Cert1.radAdr, %eax
	testq	%rax, %rax
	je	.LBB43_3
# %bb.1:
	movl	$Cert1.radLen, %eax
	testq	%rax, %rax
	je	.LBB43_3
# %bb.2:
	movl	$radacini, %eax
	movl	%eax, Cert1.radAdr(%rip)
	movl	$129495, Cert1.radLen(%rip)     # imm = 0x1F9D7
.LBB43_3:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	subq	$24, %rsp
	movl	$Tls2.sare, %eax
	movl	$Tls1.sare, %esi
	xorl	%ecx, %ecx
	testq	%rsi, %rsi
	sete	%cl
	xorl	%edx, %edx
	testq	%rax, %rax
	cmovneq	%rax, %rsi
	sete	%dl
	cmovnel	%edx, %ecx
	testb	%cl, %cl
	je	.LBB43_4
.LBB43_10:
	movl	$Inventar1.mb, %eax
	testq	%rax, %rax
	je	.LBB43_12
# %bb.11:
	movl	mb_info(%rip), %eax
	movl	%eax, Inventar1.mb(%rip)
.LBB43_12:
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
	je	.LBB43_14
# %bb.13:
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
.LBB43_14:
	movl	$-2147483648, %esi              # imm = 0x80000000
.LBB43_15:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB43_16 Depth 2
                                        #       Child Loop BB43_17 Depth 3
	xorl	%edi, %edi
	movl	%esi, %r8d
	jmp	.LBB43_16
	.p2align	4, 0x90
.LBB43_23:                              #   in Loop: Header=BB43_16 Depth=2
	incl	%edi
	addl	$2048, %r8d                     # imm = 0x800
	cmpl	$32, %edi
	je	.LBB43_24
.LBB43_16:                              #   Parent Loop BB43_15 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB43_17 Depth 3
	movl	$8, %r9d
	movl	%r8d, %ecx
	jmp	.LBB43_17
	.p2align	4, 0x90
.LBB43_22:                              #   in Loop: Header=BB43_17 Depth=3
	addl	$256, %ecx                      # imm = 0x100
	decl	%r9d
	je	.LBB43_23
.LBB43_17:                              #   Parent Loop BB43_15 Depth=1
                                        #     Parent Loop BB43_16 Depth=2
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
	je	.LBB43_22
# %bb.18:                               #   in Loop: Header=BB43_17 Depth=3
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
	jne	.LBB43_22
	jmp	.LBB43_19
.LBB43_24:                              #   in Loop: Header=BB43_15 Depth=1
	movl	-48(%rbp), %eax                 # 4-byte Reload
	incl	%eax
	addl	$65536, %esi                    # imm = 0x10000
	movl	%eax, -48(%rbp)                 # 4-byte Spill
	cmpl	$8, %eax
	jne	.LBB43_15
	jmp	.LBB43_25
.LBB43_19:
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
	jne	.LBB43_25
# %bb.20:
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
	je	.LBB43_25
# %bb.21:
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
.LBB43_25:
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB43_4:
	xorl	%edi, %edi
	movl	$1, %eax
	xorl	%ecx, %ecx
	#APP
	cpuid
	#NO_APP
	jmp	.LBB43_5
	.p2align	4, 0x90
.LBB43_9:                               #   in Loop: Header=BB43_5 Depth=1
	#APP
	rdtsc
	#NO_APP
	shll	$16, %edx
	movl	%eax, %r9d
	shrl	$7, %r9d
	imull	$-1640531535, %r9d, %r9d        # imm = 0x9E3779B1
	xorl	%edx, %r9d
	xorl	(%rsi,%rdi,4), %r8d
	xorl	%eax, %r9d
	xorl	%r8d, %r9d
	movl	%r9d, (%rsi,%rdi,4)
	incq	%rdi
	cmpq	$16, %rdi
	je	.LBB43_10
.LBB43_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB43_7 Depth 2
	movl	$0, %r8d
	testl	$1073741824, %ecx               # imm = 0x40000000
	je	.LBB43_9
# %bb.6:                                #   in Loop: Header=BB43_5 Depth=1
	movb	$0, -41(%rbp)
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB43_7:                               #   Parent Loop BB43_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	rdrandl	%r8d
	setb	-41(%rbp)
	#NO_APP
	cmpl	$8, %eax
	ja	.LBB43_9
# %bb.8:                                #   in Loop: Header=BB43_7 Depth=2
	incl	%eax
	cmpb	$0, -41(%rbp)
	je	.LBB43_7
	jmp	.LBB43_9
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
	.asciz	"metal17: ecran %d x %d, rosu la bitul %d, verde %d, albastru %d%s; fus orar %d min\n"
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
	.asciz	"metal17: memorie de la %p, %d MB\n"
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

	.type	radacini,@object                # @radacini
	.section	.rodata,"a",@progbits
	.p2align	4, 0x0
radacini:
	.ascii	"0\202\007\3230\202\005\273\240\003\002\001\002\002\b^\303\267\246C\177\244\3400\r\006\t*\206H\206\367\r\001\001\005\005\0000B1\0220\020\006\003U\004\003\f\tACCVRAIZ11\0200\016\006\003U\004\013\f\007PKIACCV1\r0\013\006\003U\004\n\f\004ACCV1\0130\t\006\003U\004\006\023\002ES0\036\027\r110505093737Z\027\r301231093737Z0B1\0220\020\006\003U\004\003\f\tACCVRAIZ11\0200\016\006\003U\004\013\f\007PKIACCV1\r0\013\006\003U\004\n\f\004ACCV1\0130\t\006\003U\004\006\023\002ES0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\233\251\253\277aJ\227\257/\227f\232t_\320\331\226\375\317\342\344f\357\037\037G3\302D\243\337\232\336\037\265T\335\025|i5\021o\273\310\f\216j\030\036\330\217\331\026\274\020H6\\\360c\263\220Z\\$7\327\243\326\313\tq\271\361\001r\204\260}\333M\200\315\374\323o\311\370\332\266\016\202\322E\205\250\033h\250=\350\364Dl\275\241\302\313\003\276\214>\023\000\204\337JH\300\343\"\n\350\3517\247\030L\261\t\r#V\177\004M\331\027\204\030\245\310\332@\224s\353\316\016W<\003\201:\235\n\241WCi\254Wmy\220x\345\265\264;\330\274L\215(\241\247\243\247\272\002N%\321*\256\355\256\003\"\270k \0170(T\225\177\340\356\316\nf\235\321@-n\"\257\235\032\301\005\031\322o\300\362\237\370{\263\002B\373P\251\035-\223\017#\253\306\301\017\222\377\320\242\025\365S\tq\034\377E\023\204\346&^\370\340\210\034\n\374\026\266\250s\006\270\360c\204\002\240\306Z\354\347t\337p\256\243\203%\352\326\307\227\207\223\247\306\212\2123\227`7\020>\227>n)\025\326\241\017\321\210,\022\237o\252\244\306B\353A\242\343\225C\323\001\205m\216\273;\363#6\307\376;\340\241%\007H\253\311\211t\377\b\217\200\277\300\226e\363\356\354Kh\275\235\210\3031\263@\361\350\317\3668\273\234\344\321\177\324\345X\233|\372\324\363\016\233u\221\344\272R.\031~\321\365\315Z\031\374\272\006\366\373R\250K\231\004\335\370\371\264\213P\243Nb\211\360\207$\372\203B\301\207\372\325-)*Zqzdj\327'`c\r\333\316I\365\215\037\220\2112\027\370sC\270\322Z\223\206a\326\341u\n\352yfv\210Oq\353\004%\326\nZz\223\345\271K\027@\017\261\266\271\365\336O\334\340\263\254;\021p`\204JCn\231 \300)q\n\300e\002\003\001\000\001\243\202\002\3130\202\002\3070}\006\b+\006\001\005\005\007\001\001\004q0o0L\006\b+\006\001\005\005\0070\002\206@http://www.accv.es/fileadmin/Archivos/certificados/raizaccv1.crt0\037\006\b+\006\001\005\005\0070\001\206\023http://ocsp.accv.es0\035\006\003U\035\016\004\026\004\024\322\207\264\343\3377'\223U\366V\352\201\3456\314\214\036?\2750\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\322\207\264\343\3377'\223U\366V\352\201\3456\314\214\036?\2750\202\001s\006\003U\035 \004\202\001j0\202\001f0\202\001b\006\004U\035 \0000\202\001X0\202\001\"\006\b+\006\001\005\005\007\002\0020\202\001\024\036\202\001\020\000A\000u\000t\000o\000r\000i\000d\000a\000d\000 \000d\000e\000 \000C\000e\000r\000t\000i\000f\000i\000c\000a\000c\000i\000\363\000n\000 \000R\000a\000\355\000z\000 \000d\000e\000 \000l\000a\000 \000A\000C\000C\000V\000 \000(\000A\000g\000e\000n\000c\000i\000a\000 \000d\000e\000 \000T\000e\000c\000n\000o\000l\000o\000g\000\355\000a\000 \000y\000 \000C\000e\000r\000t\000i\000f\000i\000c\000a\000c\000i\000\363\000n\000 \000E\000l\000e\000c\000t\000r\000\363\000n\000i\000c\000a\000,\000 \000C\000I\000F\000 \000Q\0004\0006\0000\0001\0001\0005\0006\000E\000)\000.\000 \000C\000P\000S\000 \000e\000n\000 \000h\000t\000t\000p\000:\000/\000/\000w\000w\000w\000.\000a\000c\000c\000v\000.\000e\000s00\006\b+\006\001\005\005\007\002\001\026$http://www.accv.es/legislacion_c.htm0U\006\003U\035\037\004N0L0J\240H\240F\206Dhttp://www.accv.es/fileadmin/Archivos/certificados/raizaccv1_der.crl0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\027\006\003U\035\021\004\0200\016\201\faccv@accv.es0\r\006\t*\206H\206\367\r\001\001\005\005\000\003\202\002\001\000\2271\002\237\347\375CgHD\024\344)\207\355L(f\320\2175\332Ma\267J\227M\265\333\220\340\005.\016\306y\320\362\227i\017\275\004G\331\276\333\265)\332\233\331\256\251\231\325\323<0\223\365\215\241\250\374\006\215D\364\312\026\225|3\334b\213\2507\370'\330\t-\033\357\310\024' \251dD\377.\326u\252lM`@\031ICTc\332\342\314\272f\345ODz[\331j\201+@\325\177\371\001'X,\310\355H\221|?\246\000\317\304)s\0216\336\206\031>\235\356\031\212\033\325\260\355\216=\234*\300\r\330=f\343<\r\275\325\224\\\342\342\2475\033\004\000\366?Z\215\352C\275_\211\035\251\301\260\314\231\342M\000\n\332\311'[\347\023\220\\\344\3653\242Um\334\340\tM/\261&['u\000\t\304bw)\b_\236Y\254\266~\255\237T0\"\003\301\036qd\376\3718\n\226\030\335\002\024\254#\313\006\034\036\244}\215\r\336'A\350\255\332\025\267\260#\335+\250\323\332%\207\355\350UDM\210\3646~\204\232x\254\367\016VI\016\3263%\326\204PBl \022\035*\325\276\274\362p\201\244p`\276\005\265\233\236\004D\276a#\254\351\245$\214\021\200\224Z\242\242\271I\322\301\334\321\247\3551\021,\236\031\246\356\341U\341\300\352\317\r\204\344\027\267\242|\245\336U%\006\356\314\300\207\\@\332\314\225?U\3405\307\270\204\276\264]\315z\203\001r\356\207\346_\035\256\265\205\306&\337\346\301\232\351\036\002G\237*\250m\251[\317\354Ew\177\230'\2322]*\343\204\356\305\230f/\226 \035\335\330\303'\327\260\371\376\331}\315\320\237\217\013\024XQ\237/\213\3038-\336\350\217\326\215\207\244\365VC\026\231,\364\244V\2644\270a7\311\302X\200\033\240\227\241\374Y\215\351\021\366\321\017KU4F*\213\206;0\202\005\2030\202\003k\240\003\002\001\002\002\017]\223\2150g6\310\006\035\032\307T\204i\0070\r\006\t*\206H\206\367\r\001\001\013\005\0000;1\0130\t\006\003U\004\006\023\002ES1\0210\017\006\003U\004\n\f\bFNMT-RCM1\0310\027\006\003U\004\013\f\020AC RAIZ FNMT-RCM0\036\027\r081029155956Z\027\r300101000000Z0;1\0130\t\006\003U\004\006\023\002ES1\0210\017\006\003U\004\n\f\bFNMT-RCM1\0310\027\006\003U\004\013\f\020AC RAIZ FNMT-RCM0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\272q\200zL\206n\177\310\023m\300\306}\034\000\227\217,\f#\273\020\232@\251\032\267\207\210\370\233Vj\373\346{\216\213\222\216\247%]Y\021\3336.\267Q\027\037\251\b\037\004\027$X\2527J\030\337\3459\324W\375\327\301,\221\001\221\342\"\324\003\300X\374wG\354\217>tC\272\2544\215M8vg\216\260\310o03Xq\\\264\365kn\324\001P\270\023~lJ\243I\321 \031\356\274\300)\030e\247\336\376\357\335\n\220!\347\032g\222B\020\230_O0\274>\034E\264\020\327h@\024\300@\372\347w\027z\346\013\217e[<\331\232R\333\265\275\236F\317=\353\221\005\002\300\226\262vLM\020\226;\222\372\234\177\017\231\337\276#5E\036\002\\\376\265\250\233\231%\332^\363\"\3039\365\344*.\323\306\037\304l\252\305\034j\001\005J/\322\305\301\2504&]f\245\322\002!\371\030\267\006\365N\231o\250\253LQ\350\317P\030\305w\3109\t,I\2222\231\250\273\027\027y\260Z\305\346\243\304YeG5\203^\251\3505\013\231\273\344\315 \306\233J\0069\265h\374\"\272\356U\214+N\352\363\261\343\374\266\231\232\325B\372qM\b\317\207\036jq}\371\323\264\351\245q\201{\302NG\226\245\366v\205\243(\217\351\200n\201S\245m_\270H\371\302\3716\246.I\377\270\226\302\214\007\263\233\210X\374\353\033\034\336-p\342\227\2220\241\211\343\274U\250'\326K\355\220\255\213\372c%Y-\2505\335\312\2273\274\345\315\307\235\321\354\357^\016J\220\006&c\255\271\3315-\007\272ve,\254W\217}\364\007\224\327\201\002\226]\243\007I\325z\320W\371\033\347SFu\252\260yB\313hq\b\351`\2759i\316\364\257\303V@\307\255R\242\t\344o\206G\212\037\353(']\203 \257\004\311lV\232\213F\365\002\003\001\000\001\243\201\2030\201\2000\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\367}\305\375\304\350\232\033wd\247\365\035\240\314\277\207`\232m0>\006\003U\035 \00470503\006\004U\035 \0000+0)\006\b+\006\001\005\005\007\002\001\026\035http://www.cert.fnmt.es/dpcs/0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\007\220J\337\363#N\360\303\234Qe\233\234\"\242\212\f\205\363s)kM\376\001\342\251\fc\001\277\004g\245\235\230_\375\001\023\372\354\232b\351\206\376\266b\322nL\224\373\300uE|e\f\370\2627\317\254\017\317\215o\371\031\367\217\354\036\362p\236\360\312\270\357\267\377v7v[\366n\210\363\257b2\"\223\r:j\216\024f\f-StWe\036\325\262\335#\201;\245f#'g\t\217\341w\252C\315eQ\b\355QX\376\3469\371\313G\204\244\025\361v\273\244\356\244;\304_\357\2623\226\021\030\267\311e\276\030\341\243\244\334\372\030\371\323\274\023\2339z4\272\323A\373\3722\212*\267+\206\013i\2038\276\315\212.\013p\255\215&\222\356\036\365\001+\n\331\326\227\233n\340\250\031\034:!\213\f\036@\255\003\347\335f~\365\271 \r\003\350\226\371\202E\3249\340\240\000]\327\230\346}\236gs\303\232*\367\253\213\241:\024\3574\274R\016\211\230\232\004@\204\035~Ei\223W\316\353\316\370P|O\034n\004C\233\371\326;#\030\351\352\216\321MF\215\361;\344j\312\272\373#\267\233\372\231\001)ZXZ-\343\371\324m\016&\255\301n4\2742\370\f\005\372e\243\333;7\203\"\351\326\334r3\375]\362 \275v<#\332(\367\371\033\353Yd\325\334_r~ \374\315\211\265\220gMbz?N\255\035\3039\376z\364(\026\337A\366H\200\005\327\017Qy\254\020\253\324\354\003f\346j\260\2721\222B@j\276:\323r\341j7U\274\254\035\225\267ia\362C\221t\346\240\323\n$F\241\b\257\326\332E\031\226\324S\035[\204y\360\300\367G\357\213\217\305\006\256\235Lb\235\377F\004\370\323\311\266\020%@u\376\026\252\311J`\206/\272\3570w\344T\342\270\204\231X\200\252\023\213Q:OH\366\213\266\2630\202\002n0\202\001\363\240\003\002\001\002\002\020b\3662l\345\304\343h\\\033b\335\234.\235\2250\n\006\b*\206H\316=\004\003\0030x1\0130\t\006\003U\004\006\023\002ES1\0210\017\006\003U\004\n\f\bFNMT-RCM1\0160\f\006\003U\004\013\f\005Ceres1\0300\026\006\003U\004a\f\017VATES-Q2826004J1,0*\006\003U\004\003\f#AC RAIZ FNMT-RCM SERVIDORES SEGUROS0\036\027\r181220093733Z\027\r431220093733Z0x1\0130\t\006\003U\004\006\023\002ES1\0210\017\006\003U\004\n\f\bFNMT-RCM1\0160\f\006\003U\004\013\f\005Ceres1\0300\026\006\003U\004a\f\017VATES-Q2826004J1,0*\006\003U\004\003\f#AC RAIZ FNMT-RCM SERVIDORES SEGUROS0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\366\272WS\310\312\253\3376JR!\344\227\322\203g\236\360eQ\320^\207\307G\261Y\362WG\233\000\002\223D\027i\333B\307\261\262:\030\016\264]\214\263f]\2414\3716,I\333\363F\374\263DiD\023f\375\327\305\375\2576M\316\003M\007q\317\257j\005\322\242CZ\nRo\001\003N\216\213\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\001\271/\357\277\021\206`\362O\320An\253s\037\347\322nI0\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\256J\343+@\303t\021\362\225\255\026#\336N\f\032\346]\245$^kD{\3748\342O\313\234E\027\021L\024'&U9uJ\003\314\023\220\237\222\0021\000\372Jl`\210s\363\356\270\230b\251\316+\302\331\212\246p1\035\257\260\224L\353O\306\343\321\363b\247<\377\223.\007\\I\001gi\022\002r\277\3470\202\005\3570\202\003\327\240\003\002\001\002\002\b\r\323\343\274l\371k\2610\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2041\0220\020\006\003U\004\005\023\tG632875101\0130\t\006\003U\004\006\023\002ES1'0%\006\003U\004\n\023\036ANF Autoridad de Certificacion1\0240\022\006\003U\004\013\023\013ANF CA Raiz1\"0 \006\003U\004\003\023\031ANF Secure Server Root CA0\036\027\r190904100038Z\027\r390830100038Z0\201\2041\0220\020\006\003U\004\005\023\tG632875101\0130\t\006\003U\004\006\023\002ES1'0%\006\003U\004\n\023\036ANF Autoridad de Certificacion1\0240\022\006\003U\004\013\023\013ANF CA Raiz1\"0 \006\003U\004\003\023\031ANF Secure Server Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\333\353k+\346dT\225\202\220\243r\244\031\001\235\234\013\201_sI\272\247\254\363\004N{\226\013\354\021\340[\246\034\316\033\322\r\203\034+\270\236\035~E2`\017\007\351wX~\237j\310aN\266&\301L\215\377L\3574\262\037e\330\271x\365\255\251q\271\357OX\035\245\336t \227\241\355hL\336\222\027K\274\253\377e\232\236\373G\331Wr\363\t\241\256vD\023n\234-D9\274\371\307;\244X=A\275\264\302I\243\310\r\322\227/\007eR\000\247n\310\257h\354\364\024\226\266W\037V\3039\237+m\344\363>\3665d\332\f\034\241\204K/KK\342,$\235m\223@\353\265#\2162\312oE\323\250\211{\036\317\036\372[C\213\315\315\250\017j\312\f^\271\236G\217\360\331\266\n\013Xe\0273\271#\344w\031}\313J.\222{O/\020w\261\215/h\234b\314\340P\370\354\221\247TLW\t\325vc\305\350e\036\356mj\317\t\235\372|O\255`\b\375V\231\017\025,{\251\200\253\214a\217J\007vB\336=\364\335\262$3[\270\265\243D\311\254\177w<\035#\354\202\251\246\342\310\006L\002\376\254\\\231\231\013/\020\212\246\364\177\325\207t\rYIE\366\360q\\9)\326\277J#\213\365_\001c\322\207s(\265K\n\365\370\253\202,~s%2\035\013c\n\027\201\000\377\266v^\347\264\261@\312!\273\325\200Q\345HRg,\322a\211\007\r\017\316Bw\300Ds\234DP\240\333\020\n-\225\034\201\257\344\034\345\024\036\3616A\001\002/}s\247\336B\314L\351\211\rV\367\237\221\324\003\306l\311\217\333\330\034\340@\230]f\231\230\200n-\377\001\305\316\313F\037\254\002\306C\346\256\242\204<\305N\036=m\311\024L\343.A\273\3129\2776<*\031\252A\207N\245\316K2y\335\220I\177\002\003\001\000\001\243c0a0\037\006\003U\035#\004\0300\026\200\024\234_\320lc\243_\223\312\223\230\b\255\214\207\245,\\\30170\035\006\003U\035\016\004\026\004\024\234_\320lc\243_\223\312\223\230\b\255\214\207\245,\\\30170\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000N\036\271\212\306\240\230?n\303i\300j\\IR\254\313+]x8\301\325T\204\237\223\360\207\031=,f\211\353\rB\374\314\360u\205?\213\364\200]y\345\027g\2755\202\342\362<\216}[6\313Z\200\000)\362\316+,\361\217\252m\005\223lr\307V\353\337P#(\345E\020=\350g\243\257\016U\017\220\tb\357KY\242\366S\361\3005\344/\301$\275y/N \";\375\032 \260\244\016,p\355t?\270\023\225\006Q\310\350\207&\312\244[j\026!\222\335s`\236\020\030\336<\201\352\350\030\303|\211\362\213P>\275\021\342\025\003\2506}3\001lH\025\327\210\220\231\004\305\314\346\007\364\274\364\220\355\023\342\352\213\303\217\2433\017\301)L\023N\332\025Vqsr\202P\366\2323|\242\261\250\0324te\\\316\321\353\253S\340\032\200\330\352:I\344&0\233\345\034\212\250\251\0252\206\231\222\n\020#V\022\340\366\316L\342\273\276\333\215\222s\001f/b>\262r'E6\355MV\343\227\231\377:5>\245TJRYK`\333\356\376x\021\177J\334\024y`\266kd\003\333\025\203\341\242\276\366#\227P\360\t36\247q\226%\363\271B}\3338?,X\254\350B\341\016\330\323;L.\202\351\203.k1\331\335G\206Om\227\221.O\342(q5\026\321\362s\376%+\007G$c'\310\370\366\331k\374\0221V\b\300SB\257\234\3203~\374\006\3601D\003\024\361X\352\362j\r\251\021\262\203\276\305\032\277\007\352Y\334\243\2105\357\234v2<M\006\"\316\025\345\335\236\330\217\332\336\322\3049\345\027\201\3178G\353\177\210mY\033\337\237B\024\256~\317\250\260fe\3327\257\237\252=\352(\266\336\3251X\026\202[\352\273\031u\002s\032\312H\032!\223\220\n\216\223\204\247};#\030\222\211\240\215\2540\202\005\2730\202\003\243\240\003\002\001\002\002\bW\n\021\227B\304\343\3140\r\006\t*\206H\206\367\r\001\001\013\005\0000k1\0130\t\006\003U\004\006\023\002IT1\0160\f\006\003U\004\007\f\005Milan1#0!\006\003U\004\n\f\032Actalis S.p.A./033585209671'0%\006\003U\004\003\f\036Actalis Authentication Root CA0\036\027\r110922112202Z\027\r300922112202Z0k1\0130\t\006\003U\004\006\023\002IT1\0160\f\006\003U\004\007\f\005Milan1#0!\006\003U\004\n\f\032Actalis S.p.A./033585209671'0%\006\003U\004\003\f\036Actalis Authentication Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\247\306\304\245)\244,\357\345\030\305\260P\243oQ;\237\nZ\311\302H8\n\302\034\240\030\177\221\265\207\271@?\335\035h\037\b\203\325-\036\210\240\370\217V\217m\231\002\222\220\026\325_\bl\211\327\341\254\274 \302\261\340\203Q\212iM\000\226Zo/\300D~\243\016\344\221\315X\356\334\373\307\036EG\335'\271\b\001\237\246!\035\365A-/L\375(\255\340\212\255\"\264Ve\216\206T\217\223C)\3369Fx\2430#\272\315\360}\023W\300]\322\203kHL\304\253\237\200Z[:\275\311\247\"?\200'3[\016\267\212\f]\0077\b\313l\322zG\"D5\305\314\314.\216\335*\355\267}f\r_aQ\"U\033\343F\343\343=\3205b\232\333\257\024\310[\241\314\211\033\3410&\374\240\233\037\201\247G\037\004\353\2439\222\006\237\231\323\277\323\352OP\234\031\376\226\207\036<e\366\243\030$\203\206\020\347T>\250:v$O\201!\305\343\017\002\370\223\224G \273\376\324\016\323h\271\335\304z\204\202\343STy\335\333\234\322\362\007\233.\266\274>\355\205m\357%\021\362\227\032Ba\367J\227\350\213\261\020\007\372e\201\262\2429\317\367<\377\030\373\306\361Z\213Y\342\002\254{\222\320N\024OYE\366\f^(_\260\350?E\317\317\257\233o\373\204\323wZ\225o\254\224\204\236\356\274\300J\217J\223\370D!\3421EaPN\020\330\3435|L\031\264\336\005\277\243\006\237\310\265\315\344\037\327\027\006\rz\225tU\rh\032\374\020\033bd\235m\340\225\240\303\224\007W\r\024\346\275\005\373\270\237\346\337\213\342\306\347~\226\366S\305\2004P(X\360\022Pq\0270\272\346xc\274\364\262\255\233+\262\376\3419\214^\272\013 \224\336{\203\270\377\343V\215\267\021\351;\214\362\261\301]\235\244\013L+\331\262\030\365\265\237K\002\003\001\000\001\243c0a0\035\006\003U\035\016\004\026\004\024R\330\210:\310\237xf\355\211\363{8p\224\311\002\0026\3200\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024R\330\210:\310\237xf\355\211\363{8p\224\311\002\0026\3200\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\013{r\207\300`\246IL\210X\346\035\210\367\024dH\246\330X\n\016O\0235\3375\035\324\355\0061\310\201>j\325\335;\0322\356\220=\021\322.\364\216\303c.#f\260g\276o\266\300\0239`\252\2424%\223uR\336\247\235\255\016\207\211Rqj\026<\031\035\203\370\232)e\276\364?\232\331\360\363Z\207!q\200M\313\3408\233?\273\372\3400M\317\206\323e\020\031\030\321\227\002\261+rBh\254\240\275NZ\332\030\277k\230\201\320\375\232\276^\025H\315\021\025\271\300)\\\264\350\210\367>6\256\267b\375\036b\336px\020\034H[\332\274\2448\272g\355U>^W\337\324\003@L\201\244\322Oc\247\tB\t\024\374\000\251\302\200sO.\300@\331\021{H\352z\002\300\323\353(\001&Xt\301\300s\"m\223\225\3759}\273*\343\366\202\343,\227_N\037\221\224\372\376,\243\330v\032\270M\2628O\233\372\035H`y&\342\363\375\251\320\232\350p\217Iz\326\345\275\n\016\333-\363\215\277\353\343\244}\313\307\225q\350\332\243|\305\302\370t\222\004\033\206\254\244\"S@\266\254\376Lv\317\373\2242\3005\237v?n\345\220n\240\246&\242\270,\276\321+\205\375\247h\310\272\001+\261lt\035\270s\225\347\356\267\307%\360\000L\000\262~\266\013\213\034\363\300P\236%\271\340\b\3366f\3777\245\321\273Td,\311'\265K\222~e\377\323-\341\271N\274\177\244A!\220Aw\2469\037\352\236\343\237\320fo\005\354\252v~\277k\026\240\353\265\307\374\222T/+\021'%7xLQj\260\363\314X]\024\361jH\025\377\302\007\266\261\215\017\216\\PF\263=\277\001\230O\262YTG>4{xmV\223.s\352f(x\315\035\024\277\240\217/.\270.\216\362\024\212\314\351\265|\373l\235\f\245\341\2260\202\003A0\202\002)\240\003\002\001\002\002\023\006l\237\317\231\277\214\n9\342\360x\212C\346\2266[\3120\r\006\t*\206H\206\367\r\001\001\013\005\000091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 10\036\027\r150526000000Z\027\r380117000000Z091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 10\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\262x\200q\312x\325\343q\257G\200Pt}n\330\327\210v\364\231h\367X!`\371t\204\001/\254\002-\206\323\240CzN\262\244\3206\272\001\276\215\333H\310\007\0276L\364\356\210#\307>\3537\365\265\031\370Ih\260\336\327\271v8\035a\236\244\376\2026\245\345JV\344E\341\371\375\264\026\372t\332\234\23359/\372\260 P\006lz\320\200\262\246\371\257\354G\031\217P8\007\334\242\2079X\370\272\325\251\371Hg0\226\356\224x^o\211\243Q\3000\206f\241Ef\272T\353\243\303\221\371H\334\377\321\3500-}-tp5\327\210$\367\236\304Yn\273s\207\027\3622F(\270C\372\267\035\252\312\264\362\237$\016-K\367q\\^i\377\352\225\002\3138\212\256P8o\333\373-b\033\305\307\036T\341w\340g\310\017\234\207#\326?@ \177 \200\304\200L>;$&\216\004\256l\232\310\252\r\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\204\030\314\2054\354\274\f\224\224.\bY\234\307\262\020N\n\b0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\230\3627ZA\220\241\032\305vQ( 6#\016\256\346(\273\252\370\224\256H\2440\177\033\374$\215K\264\310\241\227\366\266\361zp\310S\223\314\b(\343\230%\317#\244\371\336!\323|\205\t\255N\232u:\302\013j\211xvDG\030el\215A\216;\177\232\313\364\265\247P\327\005,7\350\003K\255\351a\240\002n\365\362\360\305\262\355[\267\334\372\224\\w\236\023\245\177R\255\225\362\370\223;\336\213\\[\312ZR[`\257\024\367K\357\243\373\237@\225m1T\374B\323\307F\037#\255\331\017Hp\232\331uxq\321rC4unWY\302\002\\&`)\317#\031\026\216\210C\245\324\344\313\b\373#\021C\350C)rb\241\251]^\b\324\220\256\270\330\316\024\302\320U\362\206\366\304\223Cwfa\300\271\350A\327\227x`\003nJr\256\245\321}\272\020\236\206l\033\212\271Y3\370\353\304\220\276\361\2710\202\005A0\202\003)\240\003\002\001\002\002\023\006l\237\322\2265\206\237\n\017\345\206x\370[&\273\21270\r\006\t*\206H\206\367\r\001\001\f\005\000091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 20\036\027\r150526000000Z\027\r400526000000Z091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\255\226\237-\234JLJ\201yQ\231\354\212\313k`Q\023\274Mm\006\374\260\b\215\335\031\020j\307&\f5\330\300o \204\351\224\261\233\205\003\303[\333J\350\310\370\220v\331[O\343L\350\0066M\314\232\254=\f\220+\222\324\006\031`\2547Dy\205\201\202\255Z7\340\r\314\235\246LRv\352C\235\267\004\321P\366U\340\325\322\246I\205\3517\351\312~\256\\\225MH\232?\256 Zm\210\225\3314\270R\032C\220\260\277l\005\271\266x\267\352\320\344:<\022Sb\377J\362{\2765\005\251\0224\343\363dtb,=\000IZ(\3762D\273\207\335e'\002q;\332J\367\037\332\315\367!U\220O\017\354\256\202\341\237k\331E\323\273\360_\207\355<,9\206\332?\336\354rU\353y\243\255\333\335|\260\272\034\316\374\336O5v\317\017\370x\037j6QF'a[\351\236\317\360\242U}|%\212o/\264\305\317\204.+\375\rQ\020l\373_\033\274\033~\305\256;\230\0011\222\377\013W\364\232\262\271W\351\253\357\rv\321\360\356\364\316\206\247\340n\351\264i\241\337i\3663\306i.\227\023\236\245\207\260W\020\2017\311S\263\273\177\366\222\321\234\320\030\364\222n\332\203O\246c\231L\245\373^\357!dz _ld\205\025\3137\351b\f\013*\026\334\001.2\332>K\365\236:\366\027@\224\357\236\221\b\206\372\276c\250Z3\354\313tC\225\371liR6\307)o\374U\003\\\037\373\237\275G\353\347IG\225\013N\211\"\tI\340\365a\036\361\277.\212rn\200Y\377W:\371u2\243N_\354\355(b\331Ms\362\314\201\027`\355\315\353\334\333\247\312\305~\002\275\362T\bT\375\264-\t,\027TJ\230\321T\341Qg\b\322\355n~o?\322-\201Y)f\313\2209\225\021\036t'\376\335\353\257\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\260\f\360L0\364\005X\002H\3753\345R\257K\204\343fR0\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\252\250\200\217\016x\243\340\242\324\315\346\365\230z;\352\000\003\260\227\016\223\274Z\250\366,\214r\207\251\261\374\177s\375cqx\245\207Y\3170\341\r\020\262\023Zm\202\365j\346\200\237\240\005\013h\344Gk\307j\337\266\375w2r\345\030\372\t\364\240\223,]\322\214u\205ve\220\f\003y\2671#c\255x\203\t\206h\204\312\377\371\317&\232\222y\347\315K\305\347a\247\027\313\363\251\022\223\223k\247\350/S\222\304`X\260\314\002Q\030[\205\215bYc\266\255\264\336\232\373&\367\000'\300]U7t\231\311P\177\343Y.D\343,%\356\354L2w\264\237\032\351K] \305\332\375\034\207\026\306C\350\324\273&\232Ep^\251\0137S\342F{'\375\340F\362\211\267\314B\266\313(&n\331\245\311:\310A\023`\367P\214\025\256\262m\032\025\032Wx\346\222*\331e\220\202?l\002\257\256\022:'\2266\004\327\035\242\200c\251\233\361\345\272\264|\024\260N\311\261\037t_8\366Q\352\233\372,\242\021\324\251-'\032E\261\257\262Nq\r\300XF\326i\006\313S\313\263\376kA\315A~}L\017|ryzY\315^J\016\254\233\251\230sy|\264\364\314\271\270\007\f\262t\\\270\307o\210\241\220\247\364\252\371\277g:\364\032\025b\036\267\237\276=\261)\257g\241\022\362X\020\031S\0030\033\270\032\211\366\234\275\227\003\216\243\t\363\035\213!\361\264\337\344\034\321\237e\002\006\352\\\326\023\263\204\357\242\245\\\214w)\247h\300k\256@\322\250\264\352\315\360\215K8\234\031\232\033(T\270\211\220\357\312u\201>\036\362d$\307\030\257N\377G\236\007\3665e\244\323\nV\377\365\027dl\357\250\"%I\223\266\337\000\027\332X~]\356\305\033\260\321\321_!\020\307\371\363\272\002\n'\007\305\361\326\307\323\340\373\t`l0\202\001\2660\202\001[\240\003\002\001\002\002\023\006l\237\325t\2276f?;\013\232\331\350\236v\003\362J0\n\006\b*\206H\316=\004\003\002091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 30\036\027\r150526000000Z\027\r400526000000Z091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 30Y0\023\006\007*\206H\316=\002\001\006\b*\206H\316=\003\001\007\003B\000\004)\227\247\306A\177\300\r\233\350\001\033V\306\362R\245\272-\262\022\350\322.\327\372\311\305\330\252m\037s\201;;\230k9|3\245\305N\206\216\200\027hbEW}DX\035\2637\345g\b\353f\336\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\253\266\333\327\006\2367\2540\206\007\221p\307\234\304\031\261x\3000\n\006\b*\206H\316=\004\003\002\003I\0000F\002!\000\340\205\222\243\027\267\215\371+\006\245\223\254\032\230har\372\341\241\320\373\034x`\246C\231\305\270\304\002!\000\234\002\357\361\224\234\263\226\371\353\306*\370\266,\376:\220\024\026\327\214c$H\034\3370}\325h;0\202\001\3620\202\001x\240\003\002\001\002\002\023\006l\237\327\301\273\020L)C\345q{{,\310\032\301\0160\n\006\b*\206H\316=\004\003\003091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 40\036\027\r150526000000Z\027\r400526000000Z091\0130\t\006\003U\004\006\023\002US1\0170\r\006\003U\004\n\023\006Amazon1\0310\027\006\003U\004\003\023\020Amazon Root CA 40v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\322\253\2127O\243S\r\376\301\212{K\250{FKc\260b\366-\033\333\bq!\322\000\350c\275\232'\373\3609n]\352=\245\311\201\252\243[ \230E]\026\333\375\350\020m\343\234\340\343\275_\204b\363pd3\240\313$/p\272\210\241*\240u\370\201\256b\006\304\201\3339n)\260\036\372.\\\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\323\354\307:en\314\341\332v\232V\373\234\363\206mW\345\2010\n\006\b*\206H\316=\004\003\003\003h\0000e\0020:\213!\361\275~\021\255\320\357X\226/\326\353\235~\220\215+\317fU\303,\343(\251p\nG\016\3607Y\022\377-\231\224(N*O5M3Z\0021\000\352u\000N;\304:\224\022\221\311XF\235!\023r\247\210\234\212\344LJ\333\226\324\254\213kkI\022S3\255\327\344\276$\374\265\nv\324\245\274\0200\202\002\0250\202\001\233\240\003\002\001\002\002\020=\230;\246f=\220c\367~&W8\004\357\0000\n\006\b*\206H\316=\004\003\0030L1.0,\006\003U\004\003\f%Atos TrustedRoot Root CA ECC TLS 20211\r0\013\006\003U\004\n\f\004Atos1\0130\t\006\003U\004\006\023\002DE0\036\027\r210422092623Z\027\r410417092622Z0L1.0,\006\003U\004\003\f%Atos TrustedRoot Root CA ECC TLS 20211\r0\013\006\003U\004\n\f\004Atos1\0130\t\006\003U\004\006\023\002DE0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\226\206X(7\ng\320\240\336$\031\031\341\344\005\007\037\227\355\350d\202\271\366\304qP\316\212\f\377\327\265v\273\241l\223l\203\242hn\245\331\276,\210\225A\315]\335\261\312\203c\203\314\300\276t\331\340\235\244\356JNV\340\230)A\223R\020\325$8\0022g\361\224\022o\357\327\305\336.\375\031\200\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024v(%\326}\340f\232z\t\262j;\2163\3276\323O\2420\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020[\231)\363\2341\266\211kl\326\275w\341|\347Q~\270:\315\2436_|\367<w>\344P\255\250\347\322Y\f&\2160;n\b*\302\247Z\310\0021\000\231\343\f\347\243\303\257\323I.F\202#f]\311\000\024\022\3758\364\341\230kw)z\333$\317e@\277\322\334\214\021\350\364}\177 \204\251B\344(0\202\005d0\202\003L\240\003\002\001\002\002\020S\325\317\346\031\223\013\373+\005\022\330\302*\242\2440\r\006\t*\206H\206\367\r\001\001\f\005\0000L1.0,\006\003U\004\003\f%Atos TrustedRoot Root CA RSA TLS 20211\r0\013\006\003U\004\n\f\004Atos1\0130\t\006\003U\004\006\023\002DE0\036\027\r210422092110Z\027\r410417092109Z0L1.0,\006\003U\004\003\f%Atos TrustedRoot Root CA RSA TLS 20211\r0\013\006\003U\004\n\f\004Atos1\0130\t\006\003U\004\006\023\002DE0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\266\200\016\304y\275\005\214}\260\243\235M\"M\313\360A\227MY\340\321\376V\214\227\362\327\275\217l\267#\217_\325\304\330A\313\362\002\036q\345\351\366^\313\b*^0\362-f\307\204\033dW8\235u-V\306/a\357\226\374 F\275\353\324{??|G8\004\251\033\252R\337\0237\323\025\025N\275_|\257\255c\307y\334\b{\325\240\345\367[u\254\200U\231\222a\233\315*\027}\333\217\364\265j\352\027Jd(f\025)l\002\361k\325\272\2433\334Zg\247\005\342\277e\266\026\260\020\355\315P3\311pP\354\031\216\260\307\362t[kD\306}\226\271\230\bYf\336)\001\233\364*m\323\025:\220jg\361\264kf\331!\353\312\331b|F\020\\\336uIg\236B\371\376u\251\243\255\377v\ng@\343\305\367\215\307\205\232Y\236b\232j\355E\207\230g\262\325J<\327\264;\000\r\300\217\037\341@\304\256l!\334I~~\312\262\215m\266\277\223/\241\\>\217\312\355\200\216X\341\333W\317\20568\262q\244\t\214\222\211\b\210H\361@c\030\262[\214Z\343\303\323\027\252\253\031\243,\033\344\325\306\342fz\327\202\031\246;\026,/q\207_E\236\225s\223\302B\201!\023\226\327\235\273\223h\025\372\235\244\035\214\362\201\340X\006\275\311\266\343\366\211]\211\371\254D\241\313k\372\026\361\307P=$\332\367\303\344\207\325V\361O\2200\372E\tY\3324\316\340\023\034\004|\000\324\233\206\244@\274\331\334LW~\256\2673\266^v\341e\213f\337\215\312\327\230\257\3166\230\214\234\203\231\003p\363\257t\355\306\0166\347\275\354\301s\247\224Z\313\222d\202\246\000\301p\241n,)\341XW\354Z|\231k%\244\220:\200\364 \235\232\316\307-\371\262K)\225\203\3515\215\247IH\247\017L\031\221\320\365\277\020\340q\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024tI\231\321\377\264zhEu\303~\264\334\314\31693\332\b0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000#CS$b\\m\375>\302\317U\000l\305V\210\271\016\335:\342%\r\225J\227\312\200\211\356*\315e\370\333\026\340\t\222\340\030\307x\230\273\363\354BR\373\251\244\202\327M\330\212\374\344N\375\253\220\3048u2\204\237\377\263\260+\00236\300\020\220o\035\234\257\341i\223\354\243E/\024\237\365L*eCr\f\367\303\370\225\213\024\363\205 b\335TS\335,\334\030\225iO\203Gp@3Xw\022\f\242\353R1\036L\311\250\316\305\357\303\321\255\340k\003\0004&\264T!5\227\001\334_\033\361|\347U\372-hw{\323i\314\323\016k\272MvD\326\302\025\232&\354\260\305\365\273\321zt\302l\315\305\265^\366L\346[-\201\333\263\267:\227\236\355\317F\262P=\204`\231q\2653\265WE\346BGuj\016\260\b\f\256\275\336\367\273\017X=\217\0031\350=\202P\312/^\f]\264\227\276 4\007\364\304\022\341\356\327\260\331Y-i\3671\004\364\362\371\253\371\0231\370\001w\016=B#&\314\232rgQ!z\314<\205\250\352!j;\333Z<\2454\236\232\300,\337\200\234)\340\337w\224\321\242\200B\377jL[\021\320\365\315\242\276\256\314Q\\\303\325T{\f\256\326\271\006w\200\342\357\007\032h\314YQ\255~\\gk\271\333\342\007B[\270\001\005X9M\344\273\230\243\2612\354\331\243\326o\224#\377;\267)e\346\007\351\357\266\031\352\347\3028\0352\210\220<\023+n\314\357\253w\0064w\204Or\344\201\204\371\271t4\336vO\222*S\261%9\333<\377\345>\246\016\345k\236\377\333\354/t\203\337\216\264\263\251\336\024M\3771\243Es$\372\225)\314\022\227\004\2428\266\215\260\3607\374\310!\177?\263$\033=\213n\314M\260\026\r\226\035\203\037F\300\233\275C\231\347\304\226.\316_\3110\202\006\0240\202\003\374\240\003\002\001\002\002\b\033p\351\322\377\256lq0\r\006\t*\206H\206\367\r\001\001\013\005\0000Q1\0130\t\006\003U\004\006\023\002ES1B0@\006\003U\004\003\f9Autoridad de Certificacion Firmaprofesional CIF A626340680\036\027\r140923152207Z\027\r360505152207Z0Q1\0130\t\006\003U\004\006\023\002ES1B0@\006\003U\004\003\f9Autoridad de Certificacion Firmaprofesional CIF A626340680\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\312\226k\216\352\370\373\361\2425\340\177L\332\340\303R\327}\266\020\310\002^\263C*\304Oj\262\312\034](\232x\021\032iYW\257\265 B\344\213\017\346\337[\246\003\222/\365\021\344b\3272q8\331\004\fq\253=Q~\017\007\337c\005\\\351\277\224o\301)\202\300\264\332Q\260\301<\273\2557J\\\312\361K6\016$\253\277\303\204w\375\250P\364\261\347\306/\322-Y\215z\nN\226iR\002\2526\230\354\374\372\024\203\f7\037\311\2227\177\327\201-\345\304\271\340>4\376g\364>f\321\323\364@\317^b4\017p\006> \030Z\316\367r\033%l\223t\024\223\243s\261\016\252\207\020#Y_ \005\031G\355h\216\222\022\312]\374\326+\262\222< \317\341_\257 \276\240v\177v\345\354\032\206a3>\347{\264?\240\017\216\242\271jo\271\207&oAl\210\246P\375jc\013\365\223\026\033\031\217\262\355\233\233\311\220\365\001\f\337\031=\017>8#\311/\217\f\321\002\376\033U\326N\320\215<\257O\244\363\376\257*\323\005\235y\b\241\313W1\264\234\310\220\262g\364\030\026\223:\374G\330\321x\2261\037\272+\f_]\231\255c\211Z$ v\330\337\375\253N\246\"\252\235^\346'\212}h)\243\347\212\270\332\021\273\027-\231\235\023$F\367\305\342\330\237\216\177\307\217tmZ\262\350r\365\254\356$\020\255/\024\332\377-\232FqG\276B\337\273\001\333\364\177\323(\2171Y[\323\311\002\246\264R\312n\227\373C\305\b&o\212\364\273\375\237(\252\r\325E\363\023:\035\330\300x\217Ag<\036\224d\256{\013\305\350\331\001\2109\032\227\206dA\325;\207\fn\372\017\306\275H\024\2779M\324\236A\266\217\226\035c\226\223\331\225\006x1h\2367\006;\200\211Ea9#\307\033D\243\025\345\034\370\2220\273\002\003\001\000\001\243\201\3570\201\3540\035\006\003U\035\016\004\026\004\024e\315\353\2535\036\000>~\325t\300\034\264sG\016\032d/0\022\006\003U\035\023\001\001\377\004\b0\006\001\001\377\002\001\0010\201\246\006\003U\035 \004\201\2360\201\2330\201\230\006\004U\035 \0000\201\2170/\006\b+\006\001\005\005\007\002\001\026#http://www.firmaprofesional.com/cps0\\\006\b+\006\001\005\005\007\002\0020P\036N\000P\000a\000s\000e\000o\000 \000d\000e\000 \000l\000a\000 \000B\000o\000n\000a\000n\000o\000v\000a\000 \0004\0007\000 \000B\000a\000r\000c\000e\000l\000o\000n\000a\000 \0000\0008\0000\0001\00070\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000t\207(\002+w\037f\211d\355\217t.F\034\273\250\370\370\013\035\203\266:\247\350E\212\007\267\340> \313\341\b\333\023\b\370(\2415\262\200\263\013Q\300\323V\232\2153EI\257I\360\340=\007zE\023Z\377\310\227\330\323\030,}\226\370\335\242eCp\223\220\025\272\220\337\350\031\260\333,\212`\017\267o\224\007\036\035\246\311\205\366\2754\370@xb\020p:\276}K9\201\251\020\324\226A\273\370_\034\013\035\b\362\261\260\211z\362\367\240\340\304\217\213x\265;X\245#\216OU\3766;\340\f\267\312*0A \264\200\315\256\374vfs\250\256n\341|\332\003\350\224 \346\"\243\320\037\220] S\024&W\332T\227\337\026D\020\001\036\210f\217r8\223\335 \2674\276\327\361\356c\216Gy(\006\374\363YE%`\"3\033\243_\250\272*\332\032=\315@\352\214\356\005\025\225\325\245, /\247\230(\356E\374\361\270\210\000,\217B\332Q\325\234\345\023hqEC\213\236\013!<K\\\005\334\032\237\230\216\332\275\"\236r\315\255\n\313\314\243g\233(t\304\233\327\032<\004X\246\202\235\255\307{o\377\200\226\351\370\215j\275\030\220\035\377I\032\220R7\223/<\002]\202v\013Q\347\026\307W\3708\371\247\315\233\"T\357c\260\025mSe\003J^J\240\262\247\216I\000Y8\325\307\364\200d\365n\225P\270\021~\025p8J\260\177\320\3042p\300\031\377\3118-\024,f\364BD\346Uv\033\200\025W\377\300\247\247\2529\252\330\323p\320.\272\353\224j\372_4\206\347b\265\375\212\3600\205\224\311\257$\002/o\326\335g\376\343\260UO\004\230O\244AV\342\223\320j\350\326\363\373e\340\316u\3041Y\f\356\202\310\f`3J\031\272\204g'\017\274B]\275$T\r\354\035p\006_\244\274\372 |U0\202\005t0\202\003\\\240\003\002\001\002\002\020Uoe\343\264\331\220j\033\t\321l>\300l 0\r\006\t*\206H\206\367\r\001\001\013\005\0000T1\0130\t\006\003U\004\006\023\002CN1&0$\006\003U\004\n\f\035BEIJING CERTIFICATE AUTHORITY1\0350\033\006\003U\004\003\f\024BJCA Global Root CA10\036\027\r191219031617Z\027\r441212031617Z0T1\0130\t\006\003U\004\006\023\002CN1&0$\006\003U\004\n\f\035BEIJING CERTIFICATE AUTHORITY1\0350\033\006\003U\004\003\f\024BJCA Global Root CA10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\361f\b\275\331\305\025a\313\204\004A\245i7w\035\301\260{\372\303wH\220\023rd\321\270|\2205\235\030y\210\343\227\001<G\201\362\016\242\230\r\236?7\340\031\262\220\362F\034\222\261:a\316\372\267F\236\003\206\3273n\355\367E\214v7\336n\226\221\367\327~+\207\027\325\2135\356\204\221rW\334`\303\303\271\347\307g$#Oc\nc\366f}KU\247?xdIi\022\227\340L\r\323\t\24020:\372\237\300\362\234\305\022*.\034\265\0043\332\2448\021j\336\306\030\366G:\"A\207\"\374\304\211(T\330\214\2450\n\370\027\026\312\2547\375y\247\221\027x8\231\255X\355\262\336\314\211}\003\234\263\211e\347\343;\261\"\206\217\006mx\007\375\221\022\177\260k\034\211\r\371\270\313t[\007\302\310\3645\321dcz\351n\232(\3260\275\346\033\335\025\257\204\352\234\307\312\365\016\352\362])\207\217is9\276.$oE!\254\305\324i%\006\203\255zH\205\023,\r\006\270lyV\374\243g2\201\365W\245\312WBi\351\\$a\357\3420\030ND\230Uoz\302\223\330\031\266\336|G\212\021NIG\333(\224\002\013\224J,\371\022\320O\3501~lz\277\246?\2339=\002\026\243\030\263g\254[?,\203+g9\201\\\271~\224\325d\335\236\217n\256\350|[\264\327jGH\327~\263\324-\216VvN\317i\361nDl\324$\352\215$\241\030\277\275W\376\251\2315\265\333\020w\270=H\272\326\301\347\361#>\327\337\205\235'<\324@\275\n\f\275\365\347\215%\326\201t\207F\324)u\242Bl\367s\211\347}\277zJ\037\323\"\311\025U\317\337o|U\320\244\213\007\0217_\203\246&W\246\001[~\376Xh\007\251\351z\331\271\350\377P\037\253\302\264\300\316\350\352\375\017\275\215M\270\274q\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\305\357\355\314\330\215!\306H\344\343\327\024.\247\026\223\345\230\0010\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000R\202\254!4\037#\362\242\330\371\270\25776 \211\3217\003\326i\237\270a\020\272\2421\230YG\350\321\r%\036\025A\f\340*U\325WR\313\370\344\307i\243\035Mq\002^_!E`H\\\t\216I\020\301\004\334\251bk\002\360C\310N\2358It\3112pTm\301G\374\216\2646\236\324\234\275\335 \326S\311\030\251\265V\271v\213\225gf\356\275\230\376\256\357\276n\373`\366\375Y\306*\033?#J\224$0'\310\211\274\353D$\232\313=\276O\325z\316\216\027\313b\301\331\336\036\016z\377C\2064R\274a?<_\273\331v\264S\274\227\263\376\212L\022.+\363\327\316\341\242\377\335{p\373;\241M\244c\002\3758\227\225?\005p\240k\337b\201C\213\264Y\rJ\214T\234\305\273\201\237\315}\245\357\013%\036: \333\034\374\037\230g\002\n\324sD\023\333Q\204\032U\003V\340\000~t\006\3778\304r\035\323\250?h1]\323\t\307.\214[c\340\350\334\036\322\354a\036\362\336\345\357\366\231v`-\036\224rq\306\013*2\307\222N\325F\327\035\371\251\031\n\310\372\225\316m#\230\252\0138\255\232V\ro\215\3611\000\210\301\027\234\315\03165\376US\240\340<3_\226^\3422\351\3373\273\006J\251\330\204s\316w\322\306\254q\341\\\243\035\f\273\n\337_\342\243q\330\3327Z\240x+\364\324}\353v\355\362ap\245e\232\323\2114\030\253\373r>\327\264=y\\\330\037\2413{\331\202P\f\223\027\252l\334\302\202\273\002W6\257\230'*9P\341\260\211\365%\227~Gh\020\264\354s\312\263\227\321$\334\366b\240(\323\265\243\270d\267\210bB\317\235S\315\231\276dh\217O\036\022H\367\322)\303\230(\312\3622\013\223\214)O<`2\315\005\226a\354\362\257\376\263p,.\246\3620\202\002%0\202\001\253\240\003\002\001\002\002\020,\027\b}d*\300\376\205\030Y\006\317\264J\3530\n\006\b*\206H\316=\004\003\0030T1\0130\t\006\003U\004\006\023\002CN1&0$\006\003U\004\n\f\035BEIJING CERTIFICATE AUTHORITY1\0350\033\006\003U\004\003\f\024BJCA Global Root CA20\036\027\r191219031821Z\027\r441212031821Z0T1\0130\t\006\003U\004\006\023\002CN1&0$\006\003U\004\n\f\035BEIJING CERTIFICATE AUTHORITY1\0350\033\006\003U\004\003\f\024BJCA Global Root CA20v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\235\313\200\221\215Sg\265\271P\261\003\370\345I\037A\"\t\260QRX\326+4\217\305\022F\024\305\213/,\204\377,n\250\325\361\t\343\003!\024\304C=|\301,\304KjJ\315\351\207\340}\366\"\276\372JQ\2700\212\375\341\336\030\022\n\366G\267\347\027\277'\212\324AL\226<`\226\301\375\025\034\243B0@0\035\006\003U\035\016\004\026\004\024\322J\261Q\177\006\360\321\202\037Nn_\253\203\374H\324\260\2210\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020\032\274[\327\376\251\322T\016J]\322m\261@\334\364C\325\322J\231\031\022V\200\367\2034\3415NHm\004\017W100-\261\252\235\0038\333\006\0021\000\313\314\207S\313z\337 Qs\220\300\250[a\320\305P9\375\205\376\301\343x\370\246\326K\275\233\207\217\017\345\326S\226\253<\310@\332a\367S\243\3670\202\005Y0\202\003A\240\003\002\001\002\002\001\0020\r\006\t*\206H\206\367\r\001\001\013\005\0000N1\0130\t\006\003U\004\006\023\002NO1\0350\033\006\003U\004\n\f\024Buypass AS-9831633271 0\036\006\003U\004\003\f\027Buypass Class 2 Root CA0\036\027\r101026083803Z\027\r401026083803Z0N1\0130\t\006\003U\004\006\023\002NO1\0350\033\006\003U\004\n\f\024Buypass AS-9831633271 0\036\006\003U\004\003\f\027Buypass Class 2 Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\327\307^\367\301\007\324w\373C!\364\364\365i\344\3562\001\333\243\206\037\344Y\r\272\347u\203R\353\352\034a\025H\273\035\007\312\214\256\260\334\226\235\352\303`\222\206\202(s\234V\006\377Kd\360\f*7I\265\345\317\f|\356\361J\273s0e\363\325/\203\266~\343\347\365\236\253`\371\323\361\235\222t\212\344\034\226\254[\200\351\265\3641\207\243Q\374\307~\241o\216Sw\324\227\301U3\222>\030/u\324\255\206I\313\225\257T\006l\330\006\023\215[\377\341&\031Y\300$\272\201qy\220DPh$\224_\270\263\021\361)Aa\243A\313#6\325\301\3612P\020N\177\364\206\223\354\204\323\216\274K\277\\\001N\007=\334\024\212\224\n\244\352s\373\013Q\350\023\007\030\372\016\361+\321T\025}<\341\367\264\031Bgb^w\340\242U\354\266\331i\027\325:\257D\355J\305\236\344z'|\345u\327\252\313%\347\337k\n\333\017M\223N\250\240\315{.\362Y\001j\267\r\270\007\201~\2138\0338\346\nW\231=\356!\350\243\365\f\026\335\213\3544\216\234*\034\000\025\027\215h\203\322p\237\030\b\315\021h\325\311kR\315\304F\217\334\265\363\330Ws\036\351\2249\004\277\323\3368\336\264S\354i\034\242~\304\217\344\033p\255\362\242\371\373\367\026dfi\237IQ\242\342\025\030g\006J\177\325l\265M\2633\340a\353]\276\351\230\0172\327\035K<.Z\001R\221\t\362\337\352\215\330\006@c\252\021\344\376\3037\236\024R?\364\342\314\362a\223\321\375gk\327R\256\277h\253@C\240W5Sx\360S\370aB\007d\306\327o\233L8\rc\254b\2576\213\242s\n\r\365!\275t\252M\352r\003I\333\307_\035bc\307\375\335\221\3543\356\365m\264n0h\336\310\326&\260u^{\264\007 \230\241v2\270MlO\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\311\200w\340b\222\202\365F\234\363\272\367L\303\336\270\243\25590\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000S_!\365\272\260:R9,\222\260l\000\311\357\316 \357\006\362\226\236\351\244t\177z\026\374\267\365\266\373\025\033?\253\246\300r]\020\261q\356\274O\343\255\254\003m.q.\257\304\343\255\243\275\f\021\247\264\377J\262{\020\020\037\247WA\262\300\256\364,Y\326G\020\210\363!Q)0\312`\206\257F\253\035\355:[\260\224\336D\343A\b\242\301\354\035\326\375O\266\326G\320\024\013\312\346\312\265{w~A\037^\203\307\266\2149\226\260?\226\201Ao`\220\342\350\371\373\"q\331}\263=F\277\264\204\257\220\034\017\217\022j\257\357\356\036z\256\002J\212\027+v\376\254T\211$,O?\266\262\247N\214\250\221\227\373)\306{\\-\271\313f\266\267\250[\022Q\205\265\t~bxp\376\251j`\266\035\016y\f\375\312\352$\200r\303\227?\362w\253C\"\n\307\353\266\f\204\202,\200kA\212\b\300\353\245k\337\231\022\313\212\325^\200\f\221\340&\b6H\305\3728\0215\377%\203-\362z\277\332\375\216\376\245\313E,\037\304\210S\256w\016\331\232v\305\216,\035\243\272\325\3542\256\300\252\254\367\321zM\353\324\007\342H\367\"\216\260\244\237j\316\216\262\262`\364\243\"\320#\353\224Zzi\335\017\277@W\254kYP\331\243\231\341n\376\215\001y'#\025\336\222\235{\tMZ\347KH0Z\030\346\nm\346\217\340\322\273\346\337|n!\202\301h9M\264\230Xfb\314J\220^\303\372'\004\261y\025t\231\314\276\255 \336&`\034\353VQ\246\243\352\344\243?\247\377a\334\361ZMl2#C\356\254\250\356\356J\022\t<]q\302\276y\372\302\207h\035\013\375\\i\314\006\320\232}T\231*\3119\032\031\257K*C\363c]ZX\342/\343\035\344\251\326\320\n\320\236\277\327\201\t\361\311\307&\r\254\230\026V\2400\202\005Y0\202\003A\240\003\002\001\002\002\001\0020\r\006\t*\206H\206\367\r\001\001\013\005\0000N1\0130\t\006\003U\004\006\023\002NO1\0350\033\006\003U\004\n\f\024Buypass AS-9831633271 0\036\006\003U\004\003\f\027Buypass Class 3 Root CA0\036\027\r101026082858Z\027\r401026082858Z0N1\0130\t\006\003U\004\006\023\002NO1\0350\033\006\003U\004\n\f\024Buypass AS-9831633271 0\036\006\003U\004\003\f\027Buypass Class 3 Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\245\332\n\225\026P\343\225\362^\235v1\0062z\233\361\020v\270\000\232\265R6\315$G\260\237\030d\274\232\366\372\325y\330\220bL\"/\3368=\326\340\250\351\034,\333x\021\351\216hQ\025r\307\3633\207\344\240]\013\\\340W\007*0\365\315\3047w(M\030\221\346\277\325R\375q-p>\347\306\304\212\343\360(\013\364v\230\241\213\207U\262:\023\374\267>'7\216\"\343\250O*\357`\273=\2679\303\016\001G\231]\022O\333C\372W\241\355\371\235\276\021G&[\023\230\253]\026\212\2607\034W\235E\377\210\2266\277\273\312\007{o\207c\327\3202j\326]l\f\361\263n9\342k1.9\000'\024\3368\300\354\031f\206\022\350\235r\026\023dR\307\2517\034\375\2020\355\204\030\035\364\256\\\377p\023\000\353\261\3653zK\326U\370\005\215Ki\260\365\263(6\\\024\304QsMk\013\3614\007\333\0279\327\334({k\365\237\363.\301O\027*\020\363\314\312\350\353\375k\253.\232\237-\202n\004\324R\001\223-=\206\374~\374\337\357B\035\246k\357\271 \306\367\275\240\247\225\375\247\346\211$\330\314\2144l\342#/\331\022\032!\271U\221o\013\221y\031\f\255@\210\013p\342z\322\016\330hH\273\202\0239\020X\351\330*\007\306\022\333X\333\322;U\020G\005\025gb~\030c\246F?\t\016T2^\277\rbz'\357\200\350\333\331K\006Z7Z%\320\b\022w\324o\tP\227=\310\035\303\337\214E0V\306\323d\253f\363\300^\226\234\303\304\357\303|k\213:y\177\263I\317=\342\211\237\2400K\205\271\234\224$y\217}k\251Eh\017+\320\361\332\034\313i\270\312Ibm\310\320cb\335`\017X\252\217\241\274\005\245f\242\317\033v\262\204d\261L9R\3000\272\360\214K\002\260\266\267\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024G\270\315\377\345o\356\370\262\354/N\016\371%\260\216<k\3030\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\000 #A5\004\220\302@b`\357\3425L\327?\254\3424\220\270\241ov\372\026\026\244H7,\351\220\302\362<\370\n\237\330\201\345\273[\332%,\244\247Uq$2\366\310\013\362\274j\370\223\254\262\007\302_\237\333\314\310\212\252\276jo\341I\020\3141\327\200\273\273\310\330\242\016dW\352\242\365\302\2511\025\322 j\354\374\"\001(\317\206\270\200\036\251\314\021\245<\362\026\263G\235\374\322\200!\304\313\320GpA\241\312\203\031\b,m\362]w\234\212\024\023\3246\034\222\360\345\0067\334\246\346\220\2338\217\\k\033F\206CB_>\001\007ST]e}\367\212s\241\232TZ\037)C\024'\302\205\017\265\210{\032;\224\267\035`\247\265\234\347)iWZ\233\223zC0\033\003\327b\310@\246\252\374d\344J\327\221S\001\250 \210n\234_D\271\313`\2014\354o\323}\332H_\353\264\220\274-\251\034\013\254\034\325\242h \200\004\326\374\261\217/\273J1\rJ\206\034\353\3426)&\365\332\330\304\362ua\317~\256vcJz@e\223\207\370\036\200\214\206\345\206\326\217\016\374S,`\350\026a\032\242>C{\3159`Tj\365\362\211&\001h\203H\2423\350\311\004\221\262\0214\021>\352\320C\031\037\003\223\220\f\377Q=W\364An\341\313\240\276\353\311c\315m\314\344\3706\252h\235\355\275]\227pD\r\266\0165\334\341\f]\273\240Q\224\313~\026\353\021/\243\222E\310Lq\331\274\311\231RWF/P\317\2755i\364=\025\316\006\245,\017>\366\201\272\224\273\303\273\277ex\322\206y\377I;\032\203\f\360\336x\354\310\362ML\032\336\202)\370\301Z\332\355\356\346'^\350E\320\235\034Q\250h\253D\343\320\213j\343\370;\273\334M\327d\362Q\276\346\252\253Z\3511\356\006\274s\277\023b\n\237\307\271\2270\202\005i0\202\003Q\240\003\002\001\002\002\t\000\222\270\210\333\260\212\301c0\r\006\t*\206H\206\367\r\001\001\013\005\0000R1\0130\t\006\003U\004\006\023\002SK1\0230\021\006\003U\004\007\023\nBratislava1\0230\021\006\003U\004\n\023\nDisig a.s.1\0310\027\006\003U\004\003\023\020CA Disig Root R20\036\027\r120719091530Z\027\r420719091530Z0R1\0130\t\006\003U\004\006\023\002SK1\0230\021\006\003U\004\007\023\nBratislava1\0230\021\006\003U\004\n\023\nDisig a.s.1\0310\027\006\003U\004\003\023\020CA Disig Root R20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\242\243\304\000\t\326\205]-m\024\366\302\303s\2365\302qU~\201\373\253FP\340\301|Ix\346\253yX<\332\377|\034\237\330\227\002x>kA\004\351A\275\276\003,E\366/d\324\253]\243G=d\233\351h\232\306\314\033?\272\276\262\2134\002.\230U\031\374\214o\252_\332L\316M\003!\243\330\3224\223V\226\313L\f\000\026<_\032\315\310\307l\246\255\3231\247\274\350\345\341f\326\322\373\003\264Ae\311\020\256\016\005c\306\200ji0\375\322\356\220\357\r'\337\237\225s\364\341%\332l\026\336A84\352\213\374\321\350\004\024a-A~\254\307wN\313QT\373^\222\030\033\004Zh\306\311\304\372\267\023\240\230\267\021+\267\326W\314|\236\027\321\313%\376\206N$.V\fxM\236\001\022\246+\247\001en|b\035\204\204\337\352\300k\265\245*\225\203\303S\021\fs\035\013\262F\220\321B:\316@n\225\255\377\306\224\255n\227\204\216}o\236\212\200\rIms\342{\222\036\303\363\301\363\353.\005o\331\033\3177v\004\310\264Z\344\027\247\313\335v\037\320\031v\350,\005\263\326\2344\330\226\334a\207\221\005\344D\b3\301\332\271\be\324\256\2626\r\353\2728\272\f\345\233\236\353\215f\335\231\317\326\211A\366\004\222\212))mk:\034\347u}\002q\016\363\300\347\275\313\031\335\235`\262\302f`\266\261\004\356\311\346\206\271\232f@\250\347\021\355\201E\003\213\366gY\350\301\006\021\275\335\317\200\002Oe@x\\GP\310\233\346\037\201{\344D\250[\205\232\342\336Z\325\307\371:DfK\3442T|\344l\234\263\016=\027\242\2624\022\326~\262\250I\273\321z(@\276\242\026\037\337\3447\037\021s\373\220\neC\242\r|\370\006\001U3}\260\r\270\364\365\256\245BW|6\021\214{^\304\003\235\214y\235\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\265\231\370\257\260\224\365\343 \326\n\255\316NV\244.nB\3550\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000&\006^p\347e3\310\202n\331\234\027:\033zf\262\001\366x;i^/\352\377N\371(\303\230*aL\264$\022\212}m\021\024\367\234\265\312\346\274\236'\216L\031\310\251\275z\300\3276\016m\205rn\250\306\242m\366\372sc\177\274ny\b\034\235\212\237\032\212S\246\330\273\3315U\261\021\305\251\003\263V;\271\204\223\"^~\301\366\022R\213\352,g\274\3766L\365\270\317\321\263I\222;\323)\016\231\033\226\367a\270;\304+\266xl\264#o\360\375\323\262^u\037\231\225\250\254\366\332\341\3051{\373\321F\263\322\274g\264bT\272\t\367c\260\223\242\232\371\351R.\213`\022\253\374\365`V\357\020\\\213\304\032B\334\203[d\016\313\265\274\326O\301|<n\215\023m\373{\3530\320\334M\257\305\325\266\245L[q\311\3501\276\3508\006H\241\032\342\352\322\336\0229X\032\377\200\016\202u\346\267\311\007l\016\357\3778\361\230q\304\267\177\016\025\320%i\275\"\235+\355\005\366FG\254\355\300\360\324;\342\354\356\226[\220\023N\036V:\353\260\357\226\273\226#\021\272\362C\206td\225\310(u\337\0355\272\3227\2038S86;\317l\351\371k\016\320\373\004\350Ow\327e\001x\206\fz>!b\361\177cq\f\311\237D\333\250'\242u\276n\201>\327\300\353\033\230\017p\\4\262\212\314\300\205\030\353nz\263\367Z\241\007\277\251B\222\363`\"\227\344\024\241\007\233Nv\300\216}\375\244%\307G\355\377\037s\254\314\303\245\351o\n\216\233e\302P\205\265\243\240S\022\314U\207a\363\201\256\020Fa\275D!\270\302=t\317~$5\372\034\007\016\233=\"\312\3571/\214\254\022\275\357@(\374)g\237\262\023Of$\304S\031\351\036)\025\357\346m\260\177-g\375\363l\033uF\243\345J\027\351\244\327\0130\202\005\2150\202\003u\240\003\002\001\002\002\004\030J\314\3260\r\006\t*\206H\206\367\r\001\001\013\005\0000V1\0130\t\006\003U\004\006\023\002CN100.\006\003U\004\n\f'China Financial Certification Authority1\0250\023\006\003U\004\003\f\fCFCA EV ROOT0\036\027\r120808030701Z\027\r291231030701Z0V1\0130\t\006\003U\004\006\023\002CN100.\006\003U\004\n\f'China Financial Certification Authority1\0250\023\006\003U\004\003\f\fCFCA EV ROOT0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\327]k\315\020?\037\005Y\325\005M7\261\016\354\230+\216\025\035\372\223K\027\202!q\020R\327Qdp\026\302UiM\216\025m\237\277\f\033\302\340\243g\326\f\254\317\"\256\257wT*KL\212SRz\303\356.\336\263q%\301\351]=\356\241/\243\367*<\311#\035j\253\035\241\247\361\363\354\240\325D\317\025\317r/\035c\227\350\231\371\375\223\244T\200LR\324R\253.I\337\220\315\270_\276?\336\241\312M \324%\350\204)S\267\261\210\037\377\372\332\220\237\n\251-A?\261\361\030)\356\026Y,4I\032\250\006\327\250\210\322\003rz2\342\352hMn,\226e{\312Y\372\362\342\335\3560,\373\314F\254\304c\353o\1776+4s\022\224\177\337\314&\236\361r]PeY\217i\263\207^2o\303\030\212\265\225\217\260z7\336ZE;\3076\341\357g\3219\323\227[sb\031H-\207\034\006\373t\230 Is\360\005\322\033\261\240\243\267\033p\323\210i\271Z\3268\364b\334%\213x\277\370\350~\270\\\311\225O_\247-\271 k\317k\335\365\r\364\202\267\364\262f.\020(\366\227Z{\226\026\217\001\031-ln\1779X\006d\203\001\203\203\303M\222\3352\306\207\2447\351\026\316\252-h\257\n\201e:p\301\233\255MmT\312*-K\205\033\263\200\346pE\rk^5\360\177;\270\234\344\004p\211\022%\223\332\n\231\"`jc`Nv\006\230N\275\203\255\035X\212%\205\322\307e\036-\216\306\337\266\306\341\177\212\004!\025)t\360>\234\220\235\f.\361\212>Z\252\f\t\036\307\325<\243\355\227\303\0364\3728\371\b\016\343\300]+\203\321Vj\311\266\250TS.x2g=\202\177t\320\373\341\266\005`\271p\333\216\013\371\023Xoq`\020R\020\271\301A\t\357r\037g1x\377\226\005\215\002\003\001\000\001\243c0a0\037\006\003U\035#\004\0300\026\200\024\343\376-\375(\320\013\265\272\266\242\304\277\006\252\005\214\223\373/0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\343\376-\375(\320\013\265\272\266\242\304\277\006\252\005\214\223\373/0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000%\306\272k\353\207\313\336\2029\226=\360D\247k\204s\003\336\235+O\272 \177\274x\262\317\227\260\033\234\363\327y.\365H\266\322\373\027\210\346\323z?\355S\023\320\342/jy\313\000#(\346\0367W5\211\204\302vO46\255g\303\316A\006\210\305\367\356\330\032\270\326\013\177P\377\223\252\027K\214\354\355R`\262\244\006\352N\353\364k\031\375\353\365\032\340%*\232\334\307A6\367\310t\005\2049\2259\326\013;\244'\372\b\330\\\036\370\004`R\021((\003\377\357Sf\000\245J4\026f|\375\t\244\256\236g\032oA\013k\006\023\233\217\206q\005\264/\215\211f3)vT\232\021\370'\372\262?\221\340\316\r\033\3630\032\255\277\"]\033\323\277%\005M\341\222\032\177\231\237<D\223\312\324@Il\200\207\327\004:\3032R5\016V\370\245\335}\304\213\r\021\037S\313\036\262\027\266hwZ\340\324\313\310\007\256\365:.\2167\267\320\001KC)w\2149\227\217\202Z\370Q\345\211\240\030\347h\177]\n.\373\243G\016=\246#z\306\001\307\217\310^\277m\200V\276\212$\2723\352\237\3412\021\236\361\322O\200\366\033@\2578\236\021Pys\022\022\315\346l\235,\210r<0\201\006\221\"\352Y\255\332\031.\"\302\215\271\214\207\340f\274s#_!dc\200H\365\240<\030=\224\310HA\035@\272^\376\376V9\241\310\317^\236\031dF\020\332\027\221\267\005\200\254\213\231\222}\347\242\330\007\0136'\347Hy`\212\303\327\023\\\370r@\337J\313\317\231\000\n\000\013\021\225\332VE\003\210\n\237g\320\325y\261\250\215@m\r\302z@\372\363_dG\222\313S\271\273Y\316O\375\320\025S\001\330\337\353\331\346v\357\320#\273;\251y\263\325\002)\315\211\243\226\017J5\347NB\300u\315\007\317\346,\353{.0\202\002\2110\202\002\017\240\003\002\001\002\002\020\037G\257\252b\000pPTL\001\236\233c\231*0\n\006\b*\206H\316=\004\003\0030\201\2051\0130\t\006\003U\004\006\023\002GB1\0330\031\006\003U\004\b\023\022Greater Manchester1\0200\016\006\003U\004\007\023\007Salford1\0320\030\006\003U\004\n\023\021COMODO CA Limited1+0)\006\003U\004\003\023\"COMODO ECC Certification Authority0\036\027\r080306000000Z\027\r380118235959Z0\201\2051\0130\t\006\003U\004\006\023\002GB1\0330\031\006\003U\004\b\023\022Greater Manchester1\0200\016\006\003U\004\007\023\007Salford1\0320\030\006\003U\004\n\023\021COMODO CA Limited1+0)\006\003U\004\003\023\"COMODO ECC Certification Authority0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\003G{/u\311\202\025\205\373u\344\221\026\324\253b\231\365>R\013\006\316A\000\177\227\341\n$<\035\001\004\356=\322\215\t\227\f\340u\344\372\373w\212*\365\003`K6\213\026#\026\255\tq\364J\364(P\264\376\210\034n?l//\tY[\245[\0133\231\342\303=\211\371j,\357\262\323\006\351\243B0@0\035\006\003U\035\016\004\026\004\024uq\247\031H\031\274\235\235\352AG\337\224\304Hw\231\323y0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\357\003[z\254\267x\nr\267\210\337\377\265F\024\t\n\372\240\346}\b\306\032\207\275\030\250s\275&\312`\f\235\316\231\237\317\\\0170\341\276\0241\352\0020\024\364\223<I\2473z\220FG\263c}\023\233N\267o\0307\200S\376\335 \3405\2326\321\307\001\271\346\334\335\363\377\035,:\026W\331\2229\3260\202\005\3300\202\003\300\240\003\002\001\002\002\020L\252\371\312\333co\340\037\367N\330[\003\206\2350\r\006\t*\206H\206\367\r\001\001\f\005\0000\201\2051\0130\t\006\003U\004\006\023\002GB1\0330\031\006\003U\004\b\023\022Greater Manchester1\0200\016\006\003U\004\007\023\007Salford1\0320\030\006\003U\004\n\023\021COMODO CA Limited1+0)\006\003U\004\003\023\"COMODO RSA Certification Authority0\036\027\r100119000000Z\027\r380118235959Z0\201\2051\0130\t\006\003U\004\006\023\002GB1\0330\031\006\003U\004\b\023\022Greater Manchester1\0200\016\006\003U\004\007\023\007Salford1\0320\030\006\003U\004\n\023\021COMODO CA Limited1+0)\006\003U\004\003\023\"COMODO RSA Certification Authority0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\221\350T\222\322\nV\261\254\r$\335\305\317Dgt\231+7\243}#p\000q\274S\337\304\372*\022\217K\177\020V\275\237pr\267a\177\311K\017\027\247=\343\260\004a\356\377\021\227\307\364\206>\n\372>\\\371\223\3464z\331\024k\347\234\263\205\240\202zv\257q\220\327\354\375\r\372\234l\372\337\260\202\364\024~\371\276\304\246/O\177\231\177\265\374gCr\275\f\000\326\211\353k,\323\355\217\230\034\024\253~\345\343n\374\330\250\344\222$\332Ckb\270U\375\352\301\274l\266\213\363\016\215\232\344\233li\231\370xH0E\325\255\341\r<E`\3742\226Q'\274g\303\312.\266k\352F\307\307 \240\261\037e\336H\b\272\244N\251\362\203F7\204\353\350\314\201HCgNr*\233\\\275L\033(\212\\\"{\264\253\230\331\356\340Q\203\303\tFNm>\231\372\225\027\332|3WA<\215Q\355\013\266\\\257,c\032\337W\310?\274\351]\304\233\257E\231\342\243Z$\264\272\251V=\317o\252\377IX\276\360\250\377\364\270\255\3517\373\272\270\364\013:\371\350CB\036\211\330\204\313\023\361\331\273\341\211`\270\214(V\254\024\035\234\n\347q\353\317\016\335=\251\226\241H\275<\367\257\265\r\"L\300\021\201\354V;\366\323\242\342[\267\262\004\"R\225\200\223i\350\216Le\361\221\003-pt\002\352\213g\025)iR\002\273\327\337PjUF\277\240\243(a\177p\320\303\242\252,!\252G\316(\234\006Ev\277\202\030'\264\325\256\264\313P\346k\364L\206q0\351\246\337\026\206\340\330\377@\335\373\320B\210\177\2433:.\\\036A\021\201c\316\030qk+\354\246\212\2671\\:jG\340\303yY\326 \032\257\362j\230\252r\274WJ\322K\235\273\020\374\260LA\345\355\035=^(\235\234\314\277\263Q\332\247G\345\204S\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\273\257~\002=\372\246\361<\204\216\255\3568\230\354\33122\3240\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\n\361\325F\204\267\256Q\273l\262MA\024\000\223L\234\313\345\300T\317\240%\216\002\371\375\260\242\r\365 \230<\023-\254V\242\260\326~\021\222\351.\272\236.\232r\261\275\031Dla5\242\232\264\026\022iZ\214\341\327>\244\032\350/\003\364\256a\035\020\033*\244\213z\305\376\005\246\341\300\326\310\376\236\256\217+\272=\231\370\330s\tXFn\246\234\364\327'\323\225\3327\203r\034\323s\340\242G\231\0038]\325Iy\000)\034\307\354\233 \034\007$iWx\2629\374:\204\240\265\234|\215\277.\223b'\2679\332\027\030\256\275<\th\377\204\233<\325\326\013\003\343W\236\024\367\321\353O\310\275\207#\267\266ICy\205\\\272\353\222\013\241\306\350h\250L\026\261\032\231\n\350S,\222\273\241\t\030u\fe\250{\313#\267\032\302(\205\303\033\377\320+b\357\244{\t\221\230g\214\024\001\315h\006jc!u\003\200\210\212n\201\306\205\362\251\244-\347\364\245$\020G\203\312\315\364\215yX\261\006\233\347\032*\331\235\001\327\224}\355\003J\312\360\333\350\251\001>\365V\231\311\036\216I=\273\345\t\271\340OI\222=\026\202@\314\314Y\306\346:\355\022.i<l\225\261\375\252\035{\177\206\276\036\0162F\373\373\023\217u\177L\213KFc\376\0004@p\301\303\271\241\335\246p\342\004\263A\274\351\200\221\352d\234z\341\"\003\251\234no\016eOl\207\207^\363n\240\371u\245\233@\350S\262'\235J\271\300w!\215\377\207\362\336\274\214\357\027\337\267I\013\321\362n0\013\032\016Nv\355\021\374\365\351V\262}\277\307m\n\223\214\245\320\300\266\035\276:N\224\242\327nl\013\302\212|\372 \363\304\344\345\315\r\250\313\221\222\261|\205\354\265\024if\016\202\347\315\316\310-\246Q\177!\3015S\205\006J]\237\255\273\033_t0\202\001\3670\202\001}\240\003\002\001\002\002\020\006%3\261G\0033'\\\371\215\232\271\277\314\3700\n\006\b*\206H\316=\004\003\0030=1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tCertainly1\0320\030\006\003U\004\003\023\021Certainly Root E10\036\027\r210401000000Z\027\r460401000000Z0=1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tCertainly1\0320\030\006\003U\004\003\023\021Certainly Root E10v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\336o\370\177\034\337\355\371G\207\206\261\244\300\212\370\202\227\200\352\217\310J^*}\210h\247\001b\024\221$z\\\236\243\027}\212\206!4\030P\033\020\336\3207K&\307\031`\200\3514\275`\0316@\326)\207\t<\221z\366\274\023#\335YN\004^\317\310\002\034\030S\3011\330\332 \351D\215\344v\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\363(\030\313du\356)*\353\355\256#X8\205\353\310\"\0070\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\261\216Z \303\262\031bM\336\260O\337n\322p\212\361\237~j\214\346\272\336\203i\312i\263\251\005\265\226\222\027\207\302\322\352\320{\316\330A[|\256\0020F\336\352\313]\232\3542\302e\026\260L0\\0\363\332Ns\206\006\330\316\211\004H77\370\3353Q\235p\257{U\330\001.}\005d\016\206\270\2210\202\005G0\202\003/\240\003\002\001\002\002\021\000\216\017\371K\220qhe3T\364\324D9\267\3400\r\006\t*\206H\206\367\r\001\001\013\005\0000=1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tCertainly1\0320\030\006\003U\004\003\023\021Certainly Root R10\036\027\r210401000000Z\027\r460401000000Z0=1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tCertainly1\0320\030\006\003U\004\003\023\021Certainly Root R10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\3206\324\037\352\335\253\344\321\266\346\373\"\300\335\023\rj{\"\023\034\227<hcf2\234\003\265\215\244\201\203\332x0\021\317\334\262+\276\222\277\216\344\304\023\276\244hL\332\002h\026t\276\262\335\004\344k*\3357\037`,\333\365\367\241|\225\267\fp\206.\361:\357R\367\314\323\233\371\213\276\016\3371\267\235h\\\222\246\365\345\363\n4\265\377{\242\344\207\241\306\257\027\000\357\003\221\355\251\034Nq=\322\213l\211\364x\206\346jI\240\316\265\322\260\253\233\366\364\324.\343r\3716\306\353\025\267%\214:\374%\r\263\"s!t\310J\226a\222\365/\013\030\245\364\255\342\356A\275\001y\372\226\214\215\027\0020\264\371\257x\032\214\2646\020\020\007\005p\320\3641\220\212Q\305\206&y\262\021\210^\305\360\nT\315I\246\277\002\234\322D\247\355\343x\357F^mq\321yp\034F_Q\351\3117\334_~i{A\3374E\340;\204\364\241\212\n6\2367\314bR\341\211\r(\371z#\261\r==\232\375\235\201\357,\220\300{DN\273I\340\016JV\222\274\313\265\335y\027\211\221\336a\211t\222\250\3432\205\276N\205\244KY\313+\305x\216qT\320\0027\231\214\345I\352\340Tr\244\021\006/\013\214\301[\276\265\241\260Sn\234\270`\221\037Yk\371-\364\224\n\227\265\354\305v\003T\033eR\272L\222VQ5\240@\330)\333\256Rv;-0@\233\212\320BV\264\267\210\001\244\207;S\226\315\243\026\217\363f\252\027\261\307`\340\301C\005\f\356\233[`o\006\\\207['\371@\021\236\2343\301\267\3455W\005\177'\316\027 \214\034\374\361\373\3321)I\355\365\013\204\247O\301\366N\302(\234\372\356\340\257\007\3733\021z!O\013!\020\266@:\253\":\004\234\213\233\204\206r\232\322\247\245\304\264u\221\251+#\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\340\252?%\215\237D\\\301:\350.\256wL\204>g\f\3640\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\271W\257\270\022\332W\203\217h\0133\035\003SU\364\225p\344+=\2609\353\372\211b\375\367\326\030\004/!4\335\361h\360\325\226Z\336\302\200\243\301\215\306j\367Yw\256\025d\317[y\005wf\352\214\323k\r\335\361Y,\3013\2450\200\025E\007E\0321\"\266\222\000\253\231M:\217w\257\251\"\312/c\312\025\326\307\306\360=l\374\034\r\230\020a\236\021\242\"\327\n\362\221zk9\016/0\3036I\237\340\351\017\002DP7\224U}\352\237\366;\272\224\245L\351\274>Q\264\350\312\2226Tm\\%(\332\335\255\024\375\323\356\342\"\005\353\320\362\267h\022\327Z\212A\032\306\222\245Z;cEO\277\341:w\"/\\\277F\371Z\003\205\023B_\312\336S\327b\265\2465\004\302G\377\231\375\204\337\\\316\351^\200(A\362}\347\036\220\330Ov>\202<\r\374\245\003\372{\032\331E\036`\332\304\216\371\374+\311{\225\305*\377\252\211\337\2021\017r\377\f'\327\n\036V\000P\036\f\220\301\226\265\330\024\205\273\247\r\026\301\370\007$\033\272\205\241\032\005\t\200\272\225c\311:\354%\237\177\235\272\244G\025\233Dp\361jK\3268^C\363\030~Pn\351Z(\346e\346w\033:\375\035\276\003&\243\333\324\341\273~\226'+\035\356\244\373\332%T\023\003\3369\306\303\037M\220\354\217\033J\322\034\355\205\2258PyF\326\301\220P1\251\\\232n\035\3653V\213\247\231\322\362\310,3\223\2220\307N\214e3\020d\027\375$\027\226\321\215\302:j+\353\023\213D\362!\363J\032\267w_\327\355\210\244r\3459\037\225\235\276g\301p\021=\273\364\370I\267\343&\227:\237\322_|\373\300\231|9)\340{\035\277\r\247\217\322)4n$\025\313\336\220^\277\032\304f\352\302\346\2729_\212\231\251AY\007\260,\2570\202\006[0\202\004C\240\003\002\001\002\002\021\000\312\351\033\211\361U\003\r\243\346Am\304\343\246\3410\r\006\t*\206H\206\367\r\001\001\013\005\0000Z1\0130\t\006\003U\004\006\023\002FR1\0220\020\006\003U\004\n\f\tDhimyotis1\0340\032\006\003U\004\013\f\0230002 481463081000361\0310\027\006\003U\004\003\f\020Certigna Root CA0\036\027\r131001083227Z\027\r331001083227Z0Z1\0130\t\006\003U\004\006\023\002FR1\0220\020\006\003U\004\n\f\tDhimyotis1\0340\032\006\003U\004\013\f\0230002 481463081000361\0310\027\006\003U\004\003\f\020Certigna Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\315\0309e\032Y\261\352d\026\016\214\224$\225|\203\323\3059&\334\f\357\026W\215\327\330\254\243B\177\202\312\355\315[\333\016\267-\355E\b\027\262\331\263\313\326\027Rr(\333\216N\236\212\266\013\371\236\204\232Mv\336\")\\\322\263\322\006>09\251t\243\222V\034\241oL\n m\237#z\264\306\332,\344\035,\334\263(\320\023\362LN\002I\241T@\236\346\345\005\240-\204\310\377\230l\320\353\212\032\204\b\036\267h#\356#\325p\316mQi\020\356\241z\302\321\"1\302\202\205\322\362UvP|%z\311\204\\\013\254\335BN+\347\202\242$\211\313\220\262\320\356#\272fL\273b\244\371SZd{|\230\372\243H\236\017\225\256\247\030\364j\354.\003E\257\360t\370*\315z]\321\276D&2)\361\361\365l\314~\002!\013\237o\244?\276\235S\342\317}\251,|X\032\227\341=77\030f(\322@\305Q\212\214\303-\316S\210$Xd0\026\305\252\340\326\n\246@\337x\366\365\004|i\023\204\274\321\321\247\006\317\001\367h\300\250W\273:a\255\004\214\223\343\255\374\360\333DmY\334IY\256\254\232\23160A{v3\"\207\243\302\222\206n\371p\356\256\207\207\225\033\304z\2751\363\324\322\345\231\377\276H\354u\365x\026\035\246p\301\177<\033\241\222\373\317\310<\326\305\223\n\217\365U:v\225\316Y\230\212\t\225w2\232\203\272,\004:\227\275\324/\276\327l\233\242\312}m&\311U\325\317\303yR\b\t\231\007$-d%k\246!i\233j\335tMk\227zA\275\253\027\371\220\027H\2176\371-\325\305\333\356\252\205EA\372\315:E\261h\3466L\233\220W\354#\271\207\b\302\304\t\361\227\206*(M\342t\300\332\304\214\333\337\342\241\027Y\316$Yt1\332\177\3750m\331\334\341j\341\374_\002\003\001\000\001\243\202\001\0320\202\001\0260\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\030\207V\340nw\356$5<Ns\232\037\326\341\342y~+0\037\006\003U\035#\004\0300\026\200\024\030\207V\340nw\356$5<Ns\232\037\326\341\342y~+0D\006\003U\035 \004=0;09\006\004U\035 \000010/\006\b+\006\001\005\005\007\002\001\026#https://wwww.certigna.fr/autorites/0m\006\003U\035\037\004f0d0/\240-\240+\206)http://crl.certigna.fr/certignarootca.crl01\240/\240-\206+http://crl.dhimyotis.com/certignarootca.crl0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\224\270\236O\360\343\225\b\"\347\315hA\367\034U\325|\000\342-:\211]h8/Q\"\013J\215\313\351\273]>\273\\=\261(\376\344SU\023\317\241\220\033\002\035_fF\t3(\341\r$\227p\323\020\037\352dW\226\273]\332\347\304\214OLdF\035\\\207\343Y\336B\321\233\250~\246\211\335\217\034\3110\202\355;\234\315\300\351\031\340j\330\002u7\253\3674((\221\362\004\nO5\343`&\001\372\320\021\214\371\021j\356\257=\303P\323\217_3y<\206\250sE\220\214 \266rs\027#\276\007e\345x\222\r\272\001\300\353\214\034f\277\254\206w\001\224\r\234\346\3519\215\037\246Q\214\231\f9w\341\264\233\372\034gWojj\216\251+LWyzW\"\317\315_cF\215\\Y:\206\3702Gb\243g\r\030\221\334\373\246k\365Has#Y\216\002\247\274D\352\364I\235\361TX\371`\257\332\030\244/(E\334z\240\210\206]\363;\347\377)5\200\374dC\224\346\343\034o\276\255\016*c\231+\311~\205\366q\350\006\003\225\376\336\217H\034Z\324\222\350+\356\3471\333\272\004j\207\230\347\305_\357}\247\"\367\001\330M\371\211\320\016\232\005Y\244\236\230\331o+\312p\276d\302U\243\364\351\257\303\222)\334\210\026$\231<\215&\230\266[\267\314\316\2677\007\375&\331\230\205$\377Y#\003\232\355\235\235\250\344^8\316\327R\ro\322?m\261\005kI\316\212\221Fs\364\366/\360\250sw\016e\254\241\215fRi~Kh\f\307\0367'\203\245\214\307\002\344\024\315I\001\260s\263\375\306\220:o\322l\355;\356\354\221\276\242C]\213\000Jf%Dp\336@\017\370|\025\367\242\316<\327^\023\214\201\027\030\027\321\275\361w\020:\324e9\301'\254W,%T\377\242\332O\212a9^\256=J\214\2750\202\002e0\202\001\353\240\003\002\001\002\002\020x\217'\\\201\022R \245\004\320-\335\272s\3640\n\006\b*\206H\316=\004\003\0030t1\0130\t\006\003U\004\006\023\002PL1!0\037\006\003U\004\n\023\030Asseco Data Systems S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\0310\027\006\003U\004\003\023\020Certum EC-384 CA0\036\027\r180326072454Z\027\r430326072454Z0t1\0130\t\006\003U\004\006\023\002PL1!0\037\006\003U\004\n\023\030Asseco Data Systems S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\0310\027\006\003U\004\003\023\020Certum EC-384 CA0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\304(\216\253\030[j\276nd7c\344\315\354\253:\367\314\241\270\016\202I\327\206)\237\241\224\362\343`x\230\201x\006M\362\354\232\016W`\203\237\264\346\027/\032\263]\002[\211#<\302\021\005*\247\210\023\030\363P\204\327\2754,'\211U\377\316L\347\337\246\037(\304\360T\303\271|\267S\255\353\302\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\215\006ft$v:\363\211\367\274\326\275G}/\274\020_K0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020\003U-\246\346\030\304|\357\311Pn\301'\017\234\207\257n\325\033\b\030\275\222)\301\357\224\221x\322:\034U\211b\345\033\t\036\272dk\361v\264\324\0021\000\264B\204\231\377\253\347\236\373\221\227']\334\260[0q\316^8\032j\331%\347\352\367a\222V\370\352\3326\302\207e\226.r%/\177\337\303\023\3110\202\003\2730\202\002\243\240\003\002\001\002\002\003\004D\3000\r\006\t*\206H\206\367\r\001\001\005\005\0000~1\0130\t\006\003U\004\006\023\002PL1\"0 \006\003U\004\n\023\031Unizeto Technologies S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\"0 \006\003U\004\003\023\031Certum Trusted Network CA0\036\027\r081022120737Z\027\r291231120737Z0~1\0130\t\006\003U\004\006\023\002PL1\"0 \006\003U\004\n\023\031Unizeto Technologies S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\"0 \006\003U\004\003\023\031Certum Trusted Network CA0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\343\373}\243r\272\302\360\311\024\207\365k\001N\341n@\007\272m']\177\367[-\263Z\307Q_\253\2442\246a\207\266n\017\206\3220\002\227\370\327iW\241\0309]jdy\306\001Y\254<1J8|\322\004\322K(\350 _;\007\242\314Ms\333\363\256O\307V\325Z\247\226\211\372\363\253h\324#\206Y'\317\t'\274\254nr\203\0340r\337\340\242\351\322\341tu\031\275*\236{\025T\004\033\327C9\255U(\305\342\032\273\364\300\344\2568I3\314v\205\2379E\322\244\236\362\022\214Q\370|\344-\177\365\254_\353\026\237\261-\321\272\314\221BwL%\311\2208o\333\360\314\373\216\036\227Y>\325`N\346\005(\355Iy\023K\272H\333/\371r\3239\312\376\037\3304r\365\264@\3171\001\303\354\336\021-\027]\037\270P\321^\031\247i\336\0073(\312P\225\371\247T\313T\206PE\251\371I\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\bv\315\313\007\377$\366\305\315\355\273\220\274\342\2047Fu\3670\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\005\005\000\003\202\001\001\000\246\250\255\"\316\001=\246\243\377b\320H\235\213^r\260xD\343\334\034\257\t\375#H\372\275*\304\271U\004\265\020\243\215'\336\013\202c\320\356\336\f7yA[\"\262\260\232A\\\246p\340\324\320w\313#\323\000\340lV/\341i\r\r\331\252\277!\201P\331\006\245\250\377\2257\320\252\376\342\263\365\231-E\204\212\345B\t\327t\002/\367\211\330\231\351\274'\324G\215\272\rF\034w\317\024\244\034\271\2441\304\234(t\0034\3773\031&\245\351\rt\267>\227\306v\350'\226\243f\335\341\256\362A[\312\230V\203sp\344\206\032\3221A\272/\276-\023ZvoN\350N\201\016?[\003\"\240\022\276fX\021J\313\003\304\264**-\226\027\3409T\274H\323v'\235\232-\006\246\311\3549\322\253\333\237\232\013'\0025)\261@\225\347\371\350\234U\210\031F\326\2674\365~\3169\232\3318\361Q\367O,0\202\005\3220\202\003\272\240\003\002\001\002\002\020!\326\320JO%\017\31127\374\252^\022\215\3510\r\006\t*\206H\206\367\r\001\001\r\005\0000\201\2001\0130\t\006\003U\004\006\023\002PL1\"0 \006\003U\004\n\023\031Unizeto Technologies S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1$0\"\006\003U\004\003\023\033Certum Trusted Network CA 20\"\030\01720111006083956Z\030\01720461006083956Z0\201\2001\0130\t\006\003U\004\006\023\002PL1\"0 \006\003U\004\n\023\031Unizeto Technologies S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1$0\"\006\003U\004\003\023\033Certum Trusted Network CA 20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\275\371x\370\346\325\200\fd\235\206\033\226dg?\":\036u\001}\357\373\\g\214\311\314\\k\251\221\346\271B\345 K\233\332\233{\271\231]\331\233\200K\327\204@+'\323\350\2720\273>\t\032\247I\225\357+@$\302\227\307\247\356\233%\357\250\n\000\227\205Z\252\235\334)\311\3425\007\353pMJ\326\301\263V\270\241A8\233\321\3731\177\217\340_\341\261?\017\216\026I`\327\006\215\030\371\252&\020\253*\323\320\321g\215\033F\276G0\325.r\321\305c\332\347cyD~Kc$\211\206.4?)LR\213*\247\300\342\221(\211\271\300[\371\035\331\347'\255\377\232\002\227\301\306P\222\233\002,\275\251\2714Y\n\277\204J\377\337\376\263\237\353\331\236\340\230#\354\246kw\026*\333\314\255;\034\244\207\334Fs^\031bhEW\344\220\202B\273B\326\360a\340\301\243=f\243]\364\030\356\210\311\215\027E)\2312u\0021\356)&\310k\002\346\265bE\1777\025Z#h\211\324>\336N'\260\360@\f\274M\027\313M\242\263\036\320\006Z\335\366\223\317Wu\231\365\372\206\032gx\263\277\226\3764\334\275\347RV\345\263\345u{\327A\221\005\334]i\343\225\rC\271\374\203\2269\225{l\200ZO\023r\306\327})zD\272R\244*\325AF\t \376\"\240\266[0\215\274\211\f\325\327p\370\207R\375\332\357\254Q.\007\263N\376\320\t\332p\357\230\372V\346m\333\265WK\334\345,%\025\310\236.xN\370\332\234\236\206,\312W\363\032\345\310\222\213\032\202\226z\303\274P\022i\330\016ZF\213:\353&\372#\311\266\260\201\276B\000\244\370\326\3760.\307\322F\366\345\216u\375\362\314\271\320\207[\314\006\020`\273\2035\267^g\336G\354\231H\361\244\241\025\376\255\214b\2169UO9\026\271\261c\235\377\267\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\266\241T9\002\303\240?\216\212\274\372\324\370\034\246\321:\016\3750\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\r\005\000\003\202\002\001\000q\245\016\316\344\351\277?8\325\211Z\304\002a\373L\305\024\027-\213OSk\020\027\374e\204\307\020I\220\336\333\307&\223\210&op\326\002^9\240\367\217\253\226\265\245\023\\\201\024m\016\201\202\021\033\212N\306O\245\335b\036D\337\tY\364[w\0137\351\213 \306\370\nN.X\034\3533\320\317\206`\311\332\373\200/\236L`\204x=!d\326\373A\037\030\017\347\311uq\275\275\\\3364\207>A\260\016\366\271\326?\t\023\226\024/\336\232\035Z\271V\3165:\260_pM^\343)\361#(rY\266\253\302\214f&\034w,&v5\213(\247i\240\371;\365#\335\205\020t\311\220\003V\221\347\257\272G\324\022\227\021\"\343\242I\224l\347\267\224K\272-\244\3323\213L\246D\377Z<\306\035d\330\2651\344\246<z\250W\013\333\355a\032\313\361\316swc\244\207oLQ8\326\344_\307\237\266\201*\344\205HyX^;\370\333\002\202g\3019\333\303tK=6\036\371)\223\210h[\250D\031!\360\247\350\201\r,\350\2236\2647\262\312\260\033&z\232%\037\232\232\200\236K*?\373\243\232\376s2q\302\236\306r\341\212h'\361\344\017\264\304L\245a\223\370\227\020\007*0%\251\271\310q\270\357h\314-~\365\340~\017\202\250o\266\272l\203Cw\315\212\222\027\241\236[x\026=E\3423r\335\341f\312\231\323\311\305&\375\rh\004F\256\266\331\233\214\276\031\276\261\306\362\031\343\\\002\312,\330oJ\007\331\3115\332@u\362\304\247\031o\236B\020\230u\346\225\213`\274\355\305\022\327\212\316\325\230\\V\226\003\305\356w\0065\377\317\344\356?\023a\356\333\332-\205\360\315\256\235\262\030\tE\303\222\241r\027\374G\266\240\013,\361\304\336Ch\bj_;\360vc\373\314\006,\246\306\342\016\265\271\276$\2170\202\005\3000\202\003\250\240\003\002\001\002\002\020\036\277YP\270\311\2007L\006\367\353UO\265\3550\r\006\t*\206H\206\367\r\001\001\r\005\0000z1\0130\t\006\003U\004\006\023\002PL1!0\037\006\003U\004\n\023\030Asseco Data Systems S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\0370\035\006\003U\004\003\023\026Certum Trusted Root CA0\036\027\r180316121013Z\027\r430316121013Z0z1\0130\t\006\003U\004\006\023\002PL1!0\037\006\003U\004\n\023\030Asseco Data Systems S.A.1'0%\006\003U\004\013\023\036Certum Certification Authority1\0370\035\006\003U\004\003\023\026Certum Trusted Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\321-\216\273\2676\352m7\221\237N\223\247\005\344)\003%\316\034\202\367|\231\237A\006\315\355\243\272\300\333\t,\301|\337)~Ke/\223\247\324\001k\003(\030\243\330\235\005\301*\330E\361\221\336\337;\320\200\002\214\3178\017\352\247\\x\021\244\301\310\205\\%\323\323\262\347%\317\021T\227\2535\300\036v\034\357\000S\2379\334\024\245,\"%\263rr\374\215\263\345>\b\036\024*7\013\210<\312\260\364\310\302\241\256\274\301\276)gU\342\374\255Y\\\376\275W,\260\220\215\302\3557\266|\231\210\265\325\003\232=\025\r=:\250\250E\360\225N%Y\035\315\230i\273\323\3142\311\215\357\201\376\255}\211\273\272`\023\312e\225g\240\363\031\366\003V\324j\323'\342\241\255\203\360J\022\"w\034\005s\342\031qB\300\354uF\232\220X\340j\216+\245F0\004\216\031\262\027\343\276\251\272\177V\361$\003\327\262!(v\01660Ly\325A\232\232\250\2705\272\f:\362D\033 \210\367\305%\327=\306\343>C\335\207\376\304\352\365S>Le\377;J\313xZk\027_\r\307\303ON\232*\242\355WM\"\342F\232?\017\2214$}U\343\214\2257\323\032\360\t+,\322\311\215\264\r\000\253g)(\330\001\365\031\004\266\035\276v\376r\\\304\205\312\322\200A\337\005\250\243\325\204\220O\013\363\340?\233\031\3227\211?\362{R\034\214\366\341\367<\007\227\214\016\242Y\201\f\262\220=\323\343YF\355\017\251\247\336\200kZ\252\007\266\031\313\274W\363\227!z\f\261+t>\353\332\247g-L\304\230\2366\tvff\374\032?\352HT\034\2760\275\200P\277|\265\316\000\366\fa\331\347$\003\340\343\001\201\016\275\330\2054\210\275\2626\250{\\\b\345D\200\214o\370/\325!\312\035\034\320\373\304\265\207\321:N\307v\2655H\265\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\214\373\034u\274\002\323\237N.H\331\371`T\252\304\263O\3720\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\r\005\000\003\202\002\001\000H\242\325\000\013.\320?\274\034\325\265TI\036Zk\364\344\362\340@7\340\314\024{\271\311\3725\265u\027\223j\005i\205\234\315O\031x[\031\201\363c>\303\316[\217\365/^\001v\023?,\000\271\315\226R9Im\004N\305\351\017\206\r\341\372\263_\202\022\361:\316f\006$4+\350\314\312\347i\334\207\235\3024\327y\321\323w\270\252YX\376\235&\3728\206>\235\212\207dW\345\027:\342\371\215\271\3433x\301\220\330\270\335\267\203Q\344\304\314#\325\006|\346Q\323\31541\300\366F\273\013\255\374=\020\005*;J\221%\356\214\324\204\207\200*\274\t\214\252:\023_\3504yP\301\020\031\371\323(\036\324\321Q0)\263\256\220g\326\037\nc\261\305\251\306B1c\027\224\357i\313/\372\214\024}\304C\030\211\331\3602@\346\200\342F_\345\343\301\000Y\250\371\350 \274\211,\016G4\013\352W\302S6\374\247\324\2571\315\376\002\345u\372\271'\t\371\363\365;\312}\237\251\"\313\210\311\252\321G=6w\250Ydk'\317\357'\301\343$\265\206\367\256~2M\260yh\3219\350\220X\303\203\274\017,\326\227\353\316\f\341 \307\332\267>\303?\277/\3344\244\373+!\315g\217K\364\343\352\324?\347O\272\271\245\223E\034f\037!\372d^o\340v\2242\313u\365n\345\366\217\307\270\244\314\250\226}d\373$ZJ\003lk8\306\350\003C\232\367W\271\263)i\2238\364\003\362\273\373\202k\007 \321R\037\232d\002{\230f\333\\MZ\017\320\204\225\240<\024C\006\312\312\333\270A6\332jDg\207\257\257\343E\021\025i\b\262\276\0269\227$o\022E\321g]\t\250\311\025\332\372\322\246_\023a\037\277\205\254\264\255\255\005\224\b\203\036u\027\323q;\223P#Y\240\355<\221T\235v\000\305\303\2708\3330\202\002\3330\202\002`\240\003\002\001\002\002\020|\311\217+\204\327\337\352\017\311e\232\323KM\2260\n\006\b*\206H\316=\004\003\0030H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST BR Root CA 1 20200\036\027\r200211094500Z\027\r350211094459Z0H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST BR Root CA 1 20200v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\306\313\307(\321\373\204\365\232\357B\024 \341Cknu\255\374+\003\204\324v\223%\327Y;Aek\036\3464*\273t\366\022\316\350m\347\253\344<N?D\b\213\315\026q\313\277\222\231\364\244\327<PTR\220\205\203x\224gg\243\034\t\031=u4\205\336\355`}\307\f\264AR\271n\345\356B\243\202\001\r0\202\001\t0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024s\221\020\253\377U\263Z|\t%\325\262\272\b\240k\253\037m0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\201\306\006\003U\035\037\004\201\2760\201\2730>\240<\240:\2068http://crl.d-trust.net/crl/d-trust_br_root_ca_1_2020.crl0y\240w\240u\206sldap://directory.d-trust.net/CN=D-TRUST%20BR%20Root%20CA%201%202020,O=D-Trust%20GmbH,C=DE?certificaterevocationlist0\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\224\220-\023\372\341c\370ac\350\255\205xT\221\234\270\2238>\032A\332@\026SB\b\312/\216\361>\201V\300\252\330\355\030\304\260\256\364>\372&\0021\000\363(\342\306\333+\231\373\267Q\270$\243\244\224z\032?\3466\342\003W3\2120\313\202\307\326\024\021\325uc[\024\225\234\037\001\317\330\325r\247\017;0\202\005\2510\202\003\221\240\003\002\001\002\002\020s;0\004H[\331Mx.sK\311\241\334f0\r\006\t*\206H\206\367\r\001\001\r\005\0000H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST BR Root CA 2 20230\036\027\r230509085631Z\027\r380509085630Z0H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST BR Root CA 2 20230\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\256\377\tY\221\200\nJh\346$?\270\247\344\310:\n:\026\315\311#a\240\223q\362\253\213s\217\240ge`\322TkcQoI3\340r\007\023}8\315\006\222\007)RkNwl\004\323\225\372\335L\214\331]\301a}K\347(\263D\201{Q\257\3353\261h|\326NL\376+h\271\312fi\304\354^W\177\367\r\307\23466\345\007`\254\300L\352\bl\357\006|O[(z\b\374\223]\233\366\234\264\213\206\272!\271\364\360\350YZ(\2414\204\032%\221\266\265\217\357\262\371\200\372\371=<\021r\330\343/\206v\305y,\301\251\220\223F\230g\313\203j\240P#\247;\366\2019\340\355\360\271\277e\361\330\313z\373\357s\003\316\000\364}\327\340];f\270\334\216\272\203\313\207v\003\374%\331\347#o\006\375g\363\340\377\204\274G\277\265\026\030Fi\024\314\005\367\333\323I\254k\314\253\344\265\013C$^KkMg\337\326\265>Ox\037\224q$\352\336p\374\361\223\376\236\223Z\344\224Z\227T\f5{_l\356\000\037$\354\003\272\002\365v\364\237\324\232\355\205,8\"/\307\330/v\021O\375l\\\350\365\216'\207\177\031J!G\220\035y\215\034[\370\317J\205\344\355\263[\215\276\304d(]A\304n\2548ZO#tt\251\022\303\366\322\271\021\0253\007\221\330;7:c0\006\321\305\"6(b#\020\340F\314\227\254\326+]d$\325\356\034\016\336\373\bZu*\366cm\316\013B\276\321\272p\034\234!\345\0171i\027\327\374\n\264\336\355\200\234\313\222\264\213\365\336Y\242X\t\245cG\013\341A24A\331\232\261\331\250\260\033Z\336\r\r\364\342\262]5\200\271\201\324\204i\221\002\313u\320\215\305\265=\t\221\t\217\024\241\024ty>\326\311\025\035\244YY\"\334\366\212E=<\022\326>]2/\002\003\001\000\001\243\201\2160\201\2130\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024g\220\360\326\336\265\030\325F)~\\\253\370\236\b\274d\225\0200\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060I\006\003U\035\037\004B0@0>\240<\240:\2068http://crl.d-trust.net/crl/d-trust_br_root_ca_2_2023.crl0\r\006\t*\206H\206\367\r\001\001\r\005\000\003\202\002\001\0004\367\263wS\3330\026\271-\245!\361@!u\353\353H\026\201=s\340\236'*\353w\251\023\244j\nZZ\0243=h\037\201\256i\375\214\237el4B\331-\320\177x\026\261:\254#1\255^\177\256\347\256+\372\272\374<\227\225@\223_\303-\003\243\355\244oS\327\372@\0160\365\000 ,\000L\214;\264\243\037\266\277\2212\253\257\222\230\323\026\346\324\321T\\C[.\256\357W*\250\264o\244\357\rV\024\332!\253 v\236\003\374&\270\236?>\003&\346L\333\235_B\204=E\003\003\034Y\210\312\334.a$Z\244\352'\013s\022\276R\263\n\3172\027\342\036\207\032\026\225HmZ\340\320\317\t\222&f\221\330\243a\016\252\201\201\177\350R\202\321B\347\340\035\030\372\244\2056\347\206\340\r\353\274\324\311\326<C\361]In~\201\233i\265\211b\217\210R\330\327\376'\301#\305\313+\002\273\261_\376\373C\205\003F\276]\306\312!&\377\327\002\236tJ\334\370\023\025\261\201W6\313e\\\321\0351w\351%\303\303\26227\325\361\230\t\344mc\200\b\253\006\222\201\324\351p\217\247?\262\355\206\214\202j5\310BZ\202\321R\032E\017\025\245\000\360\224{e'W9C\317|\177\346\2755\263{\361\031L\336:\226\317\351v\356\003\347\302CR<j\201\350\301Z\200\275\021]\223k\373\307\346d?\273i\034\351\335%\213\257t\311T@\312\313\223\023\n\355\373f\222\021\312\365\300\372\330\203U\003|\323\305\"FupkyH\006*\202\232\277\346\353\026\016\"E\001\274\3356\2244\2515&\212\327\227\271\356\br\2774\222p\203\200\2538\252Yh\335@\244\030\220\262\363\325\003\312&\312\357\325\307\340\217S\216\360\000\343\250\355\237\371\255w\340+cO\236\303\3567\273x\t\204\236\271n\373)\231\220\350\200\323\237$0\202\002\3330\202\002`\240\003\002\001\002\002\020_\002A\327z\207|L\003\243\254\226\215\373\377\3200\n\006\b*\206H\316=\004\003\0030H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST EV Root CA 1 20200\036\027\r200211100000Z\027\r350211095959Z0H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST EV Root CA 1 20200v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\361\013\335\206C \031\337\227\205\350\"J\233\317\235\230\277\264\005&\311\313\343\246\322\217\305\236x{1\211\251\211\255'<e\020\202\374\337\303\235N\3603#\304\3222\365\034\260\3373\027]\305\360\261\212\371\357\271\267\024\312)J\302\017\251\177ueI*0g\364d\367\326\032w\332\303\302\227aB{I\255\243\202\001\r0\202\001\t0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\177\020\001\0267:\244(\344P\370\244\367\354k2\266\376\351\2130\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\201\306\006\003U\035\037\004\201\2760\201\2730>\240<\240:\2068http://crl.d-trust.net/crl/d-trust_ev_root_ca_1_2020.crl0y\240w\240u\206sldap://directory.d-trust.net/CN=D-TRUST%20EV%20Root%20CA%201%202020,O=D-Trust%20GmbH,C=DE?certificaterevocationlist0\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\312<\306*u\302^ub96\000`Z\213\301\223\231\314\331\333A;;\207\231\027;\325\314O\312\"\367\240\200\313\371\264\261\033V\365r\322\374\031\321\0021\000\221\3670\223?\020F+q\244\320;D\233\300)\002\005\262AwQ\363yZ\236\216\024\240NB\322[\201\3634j\003\347\"8P[\355\031OC\0260\202\005\2510\202\003\221\240\003\002\001\002\002\020i&\t~\200KL\240\247\214xbS_Zo0\r\006\t*\206H\206\367\r\001\001\r\005\0000H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST EV Root CA 2 20230\036\027\r230509091033Z\027\r380509091032Z0H1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\023\fD-Trust GmbH1\"0 \006\003U\004\003\023\031D-TRUST EV Root CA 2 20230\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\330\216\243\211\200\013\262WR\334\251SL7\271\177c\027\023\357\247[#[iu\260\231\n\027\301\213\304\333\250\340\3141\272\302\362\315]\351\267\370\035\257j\304\225\207\327G\311\225\330\202\004P=\201\b\377\344=\263\261\326\305\262\375\210\t\333\234\204\354%\027\024\207\1770x\233jX\311\266s(<4\367\231\367\177\323\246\370\034E|\255,\214\224?\330g\020S~\"\315N%Q\360%$5\021^\020\306\354\207f\211\201h\272\314+\235Gs\037\275\315\221\244rj\234\242\033\030\240o\354P\364}@\302\2500\317\275s\310\023+\020\023\036\213\232\250:\224s\323\030i\nJ\377\301\001\003\377y\177\265H\177{\356\350)o6L\225a\206\330\371\242s\212\356\256/\226\356h\315=M(B\371E+2\033FU\026j\246K)\371\273\225V\277F\035\354\035\223\035\300e\262\037\241C\256V\236\240\261\217k\022\267`mx\013\312\212\\\355\036\226\016\203\246H\225\215;\243!\304\256X\306\000\262\204\264#\244\226\2065\270\330\236\330\2544I\230c\225\305\313mHG\342\362.\030\036\3201\253\335t\354\371\334\214\270\034\216h#\272\320\363P\334\317e\217s:2\307|\376\312\202\"O\276\216bGf\345\315\207\342\350\325\017\030\237\345\004rKF<\020\362D\302dVqNu\350\234\311&t\305}Y\321\n[\017m\376\236u\034\030\306\032:|\330\r\004\314\315\267Eez\261\217\270\256\204H>\263zM\250\003\342\342~\001\026Yh\030C3\260\322\334\260\032C5\356\245\332\251F\\\256\206\201A\001Jt&\354\237\006\277\302\0057dux)h\375\305\365\353\376G\371\344\205\260\341{1\235\246\177r\243\271\304,.\314\231W\016!\fE\001\224e\353e\t\306c\"\0133I\222H<\374\315\316\260>\216\236\213\370\376I\3055rG\002\003\001\000\001\243\201\2160\201\2130\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\252\374\221\020\033\207\221_\026\271\277OK\221^\000\034\2612\2000\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060I\006\003U\035\037\004B0@0>\240<\240:\2068http://crl.d-trust.net/crl/d-trust_ev_root_ca_2_2023.crl0\r\006\t*\206H\206\367\r\001\001\r\005\000\003\202\002\001\000\223\313\245\037\231\021\354\232\r_,\025\223\306?\276\020\215xB\360n\220GG\216\243\2222\215p\217\366[\215\276\211\316G\001j\033  \211[\310\202\020l\340\347\231\252k\306*\240c5\221j\205%\255\0278\245\233~P\362v\352\205\005*'A+\261\201\321\242\366@u\251\016\313\361UH\330\354\321\354\263\350\316\024\2415\354\302^5\032\253\246\026\001\006\216\352\334/\243\212\312,\221\353R\216_\f\233\027\317\313s\007\031\304j\302sT\357|CRc\301\021\312\302E\261\364;S\365i\256<\343\245\336\254\350T\267\262\221\375\254\251\037\362\207\344\027\306I\250|\330\nA\364\362>\347w4\004R\335\350\201\362M/TE\235\025\341O\314\345\3364W\020\311#r\027p\215Pp\037Vl\314\271\377:ZOcz\303ne\007\035\204\241\377\251\fc\211m\262@\2109\327\037wh\265\374\234\325\326gi[\250t\333\374\211\366\0332\367\244$\246v\267GS\357\215I\217\251\266\203Z\245\226\220Ea\365\336\003O&\017\250\213\360\003\226\260\254\025\320qZj{\224\346p\223\332\361i\340\262bM\236\217\377\211\235\233]\315E\351\224\002\"\215\3405\177\350\361\004yqlT\203\3703\271\0052\033XU\021O\320\345'Gq\354\355\332g\326b\246KM\017i\242\311\274\354\"K\224\307h\224\027~\342\216(>\266\306\352\3654l\2377\210\0078\333\206q\372\315\225HCn\243O\202\207\3274\230nK\223y`ui\017\360\032\325S\372!\f\302?\351?\037\030\214\222]x\247vg\031\273\262\352\177\351p\tVV\243\260\f\013-6^\305\351\304\325\203\313\206\027\227,l\023o\207Z\257I\246\035\333\3158\004._\342J5\016-K\370\242$\004\215\330\341c^\002\2224\332\230a\\\034oXvd\263\374\002\270\365\235\n0\202\00430\202\003\033\240\003\002\001\002\002\003\t\203\3630\r\006\t*\206H\206\367\r\001\001\013\005\0000M1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\f\fD-Trust GmbH1'0%\006\003U\004\003\f\036D-TRUST Root Class 3 CA 2 20090\036\027\r091105083558Z\027\r291105083558Z0M1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\f\fD-Trust GmbH1'0%\006\003U\004\003\f\036D-TRUST Root Class 3 CA 2 20090\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\323\262J\317zG\357u\233#\372:/\326PE\2115:\306k\333\376\333\000h\250\340\003\021\0357P\b\237MJh\2245\263S\321\224c\247 V\257\336Qx\354*=\363HHP>\n\337FU\213'm\303\020M\r\221RC\330\207\340]N6\265!\312_9@\004_[~\314\243\306+\251@\036\3316\204\326H\363\222\0364F $\301\244Q\216J\032\357P?i]\031\177E\303\307\001\217Q\311#\350r\256\264\274V\t\177\022\313\034\261\257)\220\n\311U\314\017\323\264\032\355G5ZJ\355\234s\004!\320\252\275\f\023\265\000\312&l\304k\f\224Z\225\224\332P\232\361\377\245+f1\244\3118\240\337\035\037\270\t.\363\247\350gR\253\225\037\340F>\330\244\303\312Z\3051\200\350H\232\237\224i\376\031\335\330s|\201\312\226\336\216\355\2632\005e\2044\346\346\375W\020\265_v\277/\260\020\r\305\002\003\001\000\001\243\202\001\0320\202\001\0260\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\375\332\024\304\2370\336!\275\036B9\374\253c#I\340\361\2040\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\201\323\006\003U\035\037\004\201\3130\201\3100\201\200\240~\240|\206zldap://directory.d-trust.net/CN=D-TRUST%20Root%20Class%203%20CA%202%202009,O=D-Trust%20GmbH,C=DE?certificaterevocationlist0C\240A\240?\206=http://www.d-trust.net/crl/d-trust_root_class_3_ca_2_2009.crl0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\177\227\3330\310\337\244\234}!z\200p\316\024\022i\210\024\225`D\001\254\262\3510O\233P\302f\330~\2150\265p1\351\342i\307\363p\333 \025\206\320\r\360\276\254\001u\204\316~\237M\277\267`;\234\363\312\035\342^h\330\243\235\227\345@`\3226!\376\320\264\270\027\332t\243\177\324\337\260\230\002\254okk,%$r\241e\356%Z\345\3462\347\362\337\253I\372\363\220i#\333\004\331\347\\X\374e\324\227\276\314\374.\n\314%*5\004\370`\221\025u=A\377#\037\031\310l\353\202S\004\246\344L\"M\215\214\272\316[s\354dTPm\321\234U\373i\3036\303\214\274<\205\246k\n&\r\340\223\230`\256~\306$\227\212a_\221\216f\222\t\2076\315\213\233->\366Q\324P\324Y(\275\203\362\314({S\206m\330&\210p\327\352\221\315>\271\312\300\220nZ\306^te\327\\\376\243\3420\202\004C0\202\003+\240\003\002\001\002\002\003\t\203\3640\r\006\t*\206H\206\367\r\001\001\013\005\0000P1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\f\fD-Trust GmbH1*0(\006\003U\004\003\f!D-TRUST Root Class 3 CA 2 EV 20090\036\027\r091105085046Z\027\r291105085046Z0P1\0130\t\006\003U\004\006\023\002DE1\0250\023\006\003U\004\n\f\fD-Trust GmbH1*0(\006\003U\004\003\f!D-TRUST Root Class 3 CA 2 EV 20090\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\231\361\2044p\272/\2670\240\216\275|\004\317\276b\274\231\375\202\227\322z\ng\2268\t\366\020N\225\"s\231\215\332\025-\347\005\374\031s\"\267\216\230\000\274<=\254\241l\373\326y%K\255\360\314d\332\210>)\270\017\t\3234\3353\365b\321\341\315\031\351\356\030OLX\256\342\036\326\f[\025Z\330:\270\304\030d\036\3433\262\265\211wN\f\277\331\224k\023\227o\022\243\376\231\251\004\314\025\354`h6\355\b{\267\365\277\223\355f1\203\214\306q4\207N\027\352\257\213\221\215\034VA\256\"7^7\362\035\331\321-\r/iQ\247\276f\246\212:*\275\307\032\261\341\024\360\276:\035\271\317[\261j\376\264\261F \242\373\036;p\357\223\230}\214s\226\362\305\357\205p\255)&\374\036\004>\034\240\330\017\313R\203b|\356\213S\225\220\251W\242\352a\005\330\371M\304'\372n\255\355\371\327Q\367k\245\002\003\001\000\001\243\202\001$0\202\001 0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\323\224\212Lb\023*\031.\314\257r\212}6\327\232\034\334g0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\201\335\006\003U\035\037\004\201\3250\201\3220\201\207\240\201\204\240\201\201\206\177ldap://directory.d-trust.net/CN=D-TRUST%20Root%20Class%203%20CA%202%20EV%202009,O=D-Trust%20GmbH,C=DE?certificaterevocationlist0F\240D\240B\206@http://www.d-trust.net/crl/d-trust_root_class_3_ca_2_ev_2009.crl0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\0004\355{Z<\244\224\210\357\032\021u\007/\263\376<\372\036Q&\353\207\366)\336\340\361\324\306$\t\351\301\317U\033\2640\331\316\032\376\006Q\246\025\244-\357\262K\277 (%I\321\2466w4\350d\337R\261\021\307sz\3159\236\302\255\214q!\362Zk\257\337<NU\257\262\204e\024\211\271w\313*1\276\317\243m\317oH\2242Fo\347q\214\240\246\204\0317\007\362\003E\t+\206u|\337_iW\000\333n\330\246r\"KP\324u\230V\337\267\030\377CCP\256zD{\360yQ\327C=\247\323\201\323\360\311O\271\332\306\227\206\320\202\303\344Bm\376\260\342dN\016&\347@4&\265\b\211\327\bcc8'u\0363\352n\250\335\237\231OtM\201\211\200K\335\232\227)\\/\276\201A\271\214\377\352}`\006\236\315\327=\323.\243\025\274\250\346&\345o\303\334\270\003!\352\237\026\361,T\2650\202\003\2260\202\002~\240\003\002\001\002\002\020\013\223\034:\3269g\352g#\277\303\257\232\364K0\r\006\t*\206H\206\367\r\001\001\013\005\0000e1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1$0\"\006\003U\004\003\023\033DigiCert Assured ID Root G20\036\027\r130801120000Z\027\r380115120000Z0e1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1$0\"\006\003U\004\003\023\033DigiCert Assured ID Root G20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\331\347(/R?6rI\210\2234\363\370j\0361T\200\237\255TA\265G\337\226\250\324\257\200-\271\n\317u\375\211\245}$\372\343\"\f+\274\225\027\0133\277\031MA\006\220\000\275\fM\020\376\007\265\347\034n\"U1e\227\275\323\027\322\036b\363\333\352lP\214?\204\f\226\317\267\313\003\340\312m\241\024L\033\211\335\355\000\260R|\257\221l\2618\023\321\351\022\b\300\000\260\034+\021\332wp6\233\256\316y\207\334\202p\346\ttpUi\257\243h\237\277\335\266y\263\362\235p)U\364\253\377\225a\363\311@o\035\321\276\223\273\323\210*\273\235\277rZVq;?\324\363\321\n\376(\357\243\356\331\231\257\003\323\217`\267\362\222\241\261\275\211\211\0370\315\303\246.b3\256\026\002wDZ\347\201\n<\247D.y\270?\004\274\\\240\207\341\033\257Q\216\315\354,\372\370\376m\360:|\252\213\344g\2251\215\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\316\303J\271\231U\362\270\333`\277\251~\275V\265\2276\247\3260\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\312\245U\214\343\310Ani'\247u\021\357<\2066o\322\235\306x8\035i\226\242\222i.8l\233}\004\324\211\245\26117\212\311!\314\253l\315\213\034\232\326\277H\3222f\301\212\300\363/:\357\300\343\324\221\206\321P\343\003\333swoJ9S\355\336&\307\265}\257+B\321ub\343J+\002\307PK\340i\342\226l\016Df\020D\217\255\005\353\370y\254\246\033\35074\235S\311a\252\242R\257Jp\026\206\302:\310\261\023p6\330\317\356\364\n4\325[L\375\007\234\242\272\331\001r\\\363M\301\335\016\261\034\r\304c\276\255\364\024\373\211\354\242A\016L\314\310W@\320n\003\252\315\f\216\211\231\231l\360<0\2578\337o\274\243\276) '\253t\377\023\"x\336\227RU\036\203\265T \003\356\256\300OV\3367\314\303\177\252\004'\273\323w\270b\333\027|\234(\"\023sl\317&\365\212)\3470\202\002F0\202\001\315\240\003\002\001\002\002\020\013\241Z\372\035\337\240\265ID\257\315$\240l\3540\n\006\b*\206H\316=\004\003\0030e1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1$0\"\006\003U\004\003\023\033DigiCert Assured ID Root G30\036\027\r130801120000Z\027\r380115120000Z0e1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1$0\"\006\003U\004\003\023\033DigiCert Assured ID Root G30v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\031\347\274\254De\355\315\270?X\373\215\261W\251D-\005\025\362\357\013\377\020t\237\265bR_f~\037\345\334\033Ey\013\314\306S\n\235\215]\002\331\251Y\336\002Z\366\225*\016\2158J\212I\306\274\306\0038\007_U\332~\tn\342\177^\320E \017Yv\020\326\240$\360-\3366\362l)9\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\313\320\275\251\341\230\005Q\241M7\242\203y\316\215\035*\344\2040\n\006\b*\206H\316=\004\003\003\003g\0000d\0020%\244\201E\002k\022KutO\310#\343p\362ur\336|\211\360\317\221ra\236^\020\222YV\271\203\307\020\3478\351X&6}\325\3444\2069\0020|6S\3600\345bc:\231\342\266\243;\2334\372\036\332\020\222q^\221\023\247\335\244n\222\3142\326\365!f\307/\352\226cjeE\222\225\001\2640\202\003\2160\202\002v\240\003\002\001\002\002\020\003:\361\346\247\021\251\240\273(d\261\035\t\372\3450\r\006\t*\206H\206\367\r\001\001\013\005\0000a1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1 0\036\006\003U\004\003\023\027DigiCert Global Root G20\036\027\r130801120000Z\027\r380115120000Z0a1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1 0\036\006\003U\004\003\023\027DigiCert Global Root G20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\2737\3154\334{k\311\262h\220\255Ju\377F\272!\n\b\215\365\031T\311\373\210\333\363\256\362:\211\221<z\346\253\006\032k\317\254-\350^\t$D\272b\232~\326\243\250~\340Tu \005\254P\267\234c\032l0\334\332\037\031\261\327\036\336\375\327\340\313\224\2037\256\354\037CN\335{,\322\275.\245/\344\251\270\255:\324\231\244\266%\351\233k\000`\222`\377O!I\030\367g\220\253a\006\234\217\362\272\351\264\351\2222k\265\363W\350]\033\315\214\035\253\225\004\225I\3635-\226\343Im\335w\343\373IK\264\254U\007\251\217\225\263\264#\273LmE\360\366\251\262\2250\264\375LU\214'JW\024|\202\235\315s\222\323\026J\006\f\214P\321\217\036\t\276\027\241\346!\312\375\203\345\020\274\203\245\n\304g(\366s\024\024=Fv\303\207\024\211!4M\257\017E\f\246I\241\272\273\234\305\2613\203)\205\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024N\"T \030\225\346\343n\346\017\372\372\271\022\355\006\027\21790\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000`g(\224o\016Hc\3531\335\352g\030\325\211}<\305\213J\177\351\276\333+\027\337\260_sw*2\0239\201gB\204#\362Eg5\354\210\277\370\217\260a\f4\244\256 L\204\306\333\3705\341v\331\337\246B\273\307D\b\206\1776t$Z\332l\r\024Y5\275\362I\335\266\037\311\263\rG*=\231/\273\\\273\265\324 \341\231_SF\025\333h\233\360\3630\325>1\342\215\204\236\343\212\332\332\226>5\023\245_\360\371pPpGA\021W\031N\300\217\256\006\304\225\023\027/\033%\237u\362\261\216\231\241o\023\261Aq\376\210*\310O\020 U\327\363\024E\345\340D\364\352\207\2252\223\016\376SF\372,\235\377\213\"\271K\331\tE\244\336\244\270\232X\335\033}R\237\216YC\210\201\244\236&\325o\255\335\r\3067}\355\003\222\033\345w_v\356<\215\304]V[\242\331fn\26357\3452\2660\202\002?0\202\001\305\240\003\002\001\002\002\020\005UV\274\362^\24455\303\244\017\325\253Er0\n\006\b*\206H\316=\004\003\0030a1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1 0\036\006\003U\004\003\023\027DigiCert Global Root G30\036\027\r130801120000Z\027\r380115120000Z0a1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1 0\036\006\003U\004\003\023\027DigiCert Global Root G30v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\335\247\331\273\212\270\013\373\013\177!\322\360\276\276s\3633]\032\2744\352\336\306\233\274\320\225\366\360\314\320\013\272a[QF~\236-\237\356\216c\f\027\354\007p\365\317\204.@\203\234\350?Am;\255\323\244\024Y6x\235\003C\356\020\023lr\336\256\210\247\241k\265C\316g\334#\377\003\034\243\342>\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\263\333H\244\371\241\305\330\2566A\314\021cib)\274K\3060\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\255\274\362l?\022J\321-9\303\n\t\227s\364\2106\214\210'\273\346\210\215P\205\247c\371\2362\336f\223\017\361\314\261\t\217\335l\253\372k\177\240\00209f[\302d\215\270\236P\334\250\325I\242\355\307\334\321I\177\027\001\270\310\206\217N\214\210+\250\232\251\212\305\321\000\275\370T\342\232\345[|\263'\0270\202\002\0310\202\001\237\240\003\002\001\002\002\020\t\340\223e\254\367\331\310\271>\034\013\004*.\3630\n\006\b*\206H\316=\004\003\0030N1\0130\t\006\003U\004\006\023\002US1\0270\025\006\003U\004\n\023\016DigiCert, Inc.1&0$\006\003U\004\003\023\035DigiCert TLS ECC P384 Root G50\036\027\r210115000000Z\027\r460114235959Z0N1\0130\t\006\003U\004\006\023\002US1\0270\025\006\003U\004\n\023\016DigiCert, Inc.1&0$\006\003U\004\003\023\035DigiCert TLS ECC P384 Root G50v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\301D\241\317\021\227P\232\336#\2025\007\315\320\313\030\235\322\361\177w5O;\335\224rR\355\302;\370\354\372{kX \354\231\256\311\374h\263u\271\333\t\354\310\023\365N\306\n\035f0L\273\037G\n<a\020B)|\245\b\016\340\"\351\3235h\316\233c\237\204\265\231MX\240\216\365T\347\225\311\243B0@0\035\006\003U\035\016\004\026\004\024\301QEPY\253>\347,Z\372 \"\022\007\200\210|\021j0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\211j\215G\347\354\374nU\003\331gl&N\203\306\375\311\373+\023\274\267z\214\264e\322iic\023c;&P.\001\241y\006\221\235H\277\302\276\0020G\303\025{\261\240\221\231I\223\250<|\350F\006\213,\3621\000\224\235b\310\211\275\031\204\024\351\245\373\001\270\rvC\214.S\313|\337\f\027\226P0\202\005f0\202\003N\240\003\002\001\002\002\020\b\371\264x\250\372~\332j37\211\336|\317\2120\r\006\t*\206H\206\367\r\001\001\f\005\0000M1\0130\t\006\003U\004\006\023\002US1\0270\025\006\003U\004\n\023\016DigiCert, Inc.1%0#\006\003U\004\003\023\034DigiCert TLS RSA4096 Root G50\036\027\r210115000000Z\027\r460114235959Z0M1\0130\t\006\003U\004\006\023\002US1\0270\025\006\003U\004\n\023\016DigiCert, Inc.1%0#\006\003U\004\003\023\034DigiCert TLS RSA4096 Root G50\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\263\320\364\311y\021\235\375\374f\201\347\314\325\344\274\354\201>j5\216.\267\347\336\257\371\007M\3170\235\352\t\013\231\275lW\332\030J\270x\254:9\250\246H\254.r\345\275\353\361\032\315\347\244\003\251?\021\264\330/\211\026\373\224\001=\273/\370\023\005\241x\034\216(\340E\340\203\364Y\033\225\263\256~\003E\345\276\302B\376\356\362<\266\205\023\2302\235\026\250)\302\013\0348\334\2371w\\\277'\243\374'\254\267+\275t\233\027-\362\201\332]\260\341#\027>\210J\022#\320\352\317\235\336\003\027\261BJ\240\026L\244m\223\351?:\356:|\235X\235\364N\217\374;#\310m\270\342\005\332\314\353\354\3031\364\327\247)T\200\317D[Lo0\236\363\314\335\037\224C\235M\177pp\r\324:\3217\360l\235\233\300\024\223X\357\315A8u\274\023\003\225|\177\343\\\351\325\r\325\342|\020b\252k\360=v\363?\243\350\260\301\375\357\252WM\254\206\247\030\264)\301,\016\277d\276)\214\330\002-\315\\/\362\177\357\025\364\f\025\254\n\260\361\323\rOjMw\227\001\240\361f\267\267\316\357\316\354\354\245u\312\254\343\341c\367\270\241\004\310\274{?]-\026\"V\355HI\376\247/y0%\233\272k-?\235;\304\027\347\035.\373\362\317\246\374\343\024,\226\230!\214\264\221\351\031`\203\3620+\006sP\325\230;\006\351\307\212\f`\214(\370R\233n\341\366M\273\006$\233\327+&?\375*/q\365\326$\276\1771\236\017m\350\217OM\243?\3775\352\337I^A\217\206\371\361wyK\033\264\243^/\373F\002\320f\023^^\205O\316\330p\210{\316\001\265\226\227\327\315}\375\202\370\302$\301\312\0019O\215\242\301\024@\037\234f\325\f\tF\326\362\320\321HvV:C\313\266\n\0219\272\214\023l\006\265\236\317\353\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024Q3\034\3556@\257\027\323%\315ih\362\257N#>\263A0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000`\246\257[_W\332\211\333KP\251\304#5!\377\320a0\204\221\267?\020\317%\216\311\277F4\331\301!&\034p\031r\036\243\311\207\376\251Cd\226:\310S\004\n\266A\273\304G\000\331\237\030\030;\262\016\3634\352$\367\335\257 `\256\222(_6\347]\344\336\307<\333P9\255\273=(M\226|v\306[\364\301\333\024\245\253\031b\007\030@_\227\221\334\234\307\253\265Q\r\346iSU\3149}\332\305\021Ur\305;\213\211\3704-\244\027\345\027\346\231}0\210!7\3150\027=\270\362\274\250u\240C\334>\211K\220\256m\003\340\034\243\240\226\t\273}\243\267*\020DKF\0074c\3551\271\004\356\243\233\232\256\3461x\364\352$a;\253Xd\377\273\207'b%\201\337\334\241/\366\355\247\377z\217Q.0\370\244\001\322\2059_\001\231\226oZ[p\031F\376\206`>\255\200\020\t\3359%/X\177\273\322t\360\367F\037F9J\330S\320\363.;q\245\324o\374\363g\344\007\217\335&\031\341\215[\372\243\223\021\233\351\310:\303Uh\232\222\341Rv8\350\341\272\275\373O\325\357\263\347H\2031\360\202!\343\266\276\247\253o\357\237\337L\317\001\270bj#=\347\tM\200\033{0\244\303\335\007\1774\276\244&\262\366A\350\t\035\343 \230\2527O\377\367\361\342)p1G?t\320\024\026\372!\212\002\325\212\t\224w.\362Y(\213|P\222\nfx8\203u\304\265Z\250\021\306\345\301\235fU\317S\304\257\327u\205\251B\023V\354!w\201\223Z\f\352\226\331I\312\241\b\362\227;m\233\004\030$D\216|\001\362\334%\330^\206\232\2619\333\365\2212j\321\246p\212\242\367\336\244E\205&\250\036\214])[\310K\330\232j\003^p\362\205OlKh/\312T\366\214\3322\376\303k\203?8\306~0\202\005\2200\202\003x\240\003\002\001\002\002\020\005\233\033W\236\216!2\3429\007\275\247wu\\0\r\006\t*\206H\206\367\r\001\001\f\005\0000b1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1!0\037\006\003U\004\003\023\030DigiCert Trusted Root G40\036\027\r130801120000Z\027\r380115120000Z0b1\0130\t\006\003U\004\006\023\002US1\0250\023\006\003U\004\n\023\fDigiCert Inc1\0310\027\006\003U\004\013\023\020www.digicert.com1!0\037\006\003U\004\003\023\030DigiCert Trusted Root G40\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\277\346\220sh\336\273\344]J<0\"0i3\354\302\247%.\311!=\362\212\330Y\302\341)\247=X\253v\232\315\256{\033\204\r\3040\037\363\033\2448\026\353V\306\227m\035\253\262y\362\312\021\322\344_\326\005<R\017R\037\306\236\025\245~\276\237\251W\026YUr\257h\223p\302\262\272u\231js2\224\321\020D\020.\337\202\363\007\204\346t;mq\342-\f\033\356 \325\311 \035c)-\316\354^N\310\223\370!a\2334\353\005\306^\354[\032\274\353\311\317\315\2544@_\261zf\356w\310H\250fWW\237TX\216\f+\267O\2470\331V\356\312{]\343\255\311O^\3455\3471\313\332\223^\334\216\217\200\332\266\221\230@\220y\303x\307\266\261\304\265j\0308\003\020\215\330\3247\244.\005}\210\365\202>\020\221p\253U\202A2\327\333\004s*n\221\001|!L\324\274\256\033\003u]xf\331:1D\2323@\277\b\327ZI\244\302\346\251\240g\335\244'\274\241O9\265\021X\027\367$\\F\217d\367\301i\210v\230v=Y]Bv\207\211\227izH\360\340\242\022\033f\232t\312\336K\036\347\016c\256\346\324\357\222\222:\236=\334\000\344E%\211\266\232D\031+~\300\224\264\322am\3533\331\305\337K\004\000\314}\034\225\303\217\367!\262\262\021\267\273\177\362\325\214p,A`\252\261c\030D\225\032vb~\366\200\260\373\350d\2463\321\211\007\341\275\267\346C\244\030\270\246w\001\341\017\224\f!\035\262T)%\211l\345\016RQGt\276&\254\266Au\336z\254_\215?\311\274\323A\021\022[\345\020P\3531\305\312r\026\"\t\337|Lu?c\354!_\304 Qko\261\253\206\213O\302\326E_\235 \374\241\036\305\300\217\242\261~\n&\231\365\344i/\230\035-\365\331\251\262\035\345\033\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\035\006\003U\035\016\004\026\004\024\354\327\343\202\322q]dL\337.g?\347\272\230\256\034\017O0\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\273a\331}\251l\276\027\304\221\033\303\241\242\000\215\343dh\017V\317w\256p\371\375\232J\231\271\311x\\\f\f_\344\346\024)V\0136I]Dc\340\255\234\226\030f\033#\r=y\351mk\326T\370\322<\301C@\256\035P\365R\374\220;\273\230\231ik\307\301\247\250h\244'\334\235\371'\2560\205\271\366gM:>\217Y9\"SD\353\310]\003\312\355Pz}b!\n\200\310sf\321\240\005`_\350\245\264\247\257\250\367m5\234|Z\212\326\2428\231\363x\213\364M\322 \013\336\004\356\214\233G\201r\r\300\0242\3570Y.\256\340q\362V\344j\227o\222Pm\226\215hz\232\2626\024z\006\362$\271\t\021P\327\b\261\270\211z\204#aB)\345\243\315\242 A\327\321\234d\331\352&\241\213\024\327L\031\262PAq=?Mp#\206\fJ\334\201\322\3142\224\204\r\b\t\227\034O\300\356k t0\322\34094\020\205!\025\001\b\350U2\336qI\331(\027PM\346\276M\321u\254\320\312\373A\270C\245\252\323\303\005DO,6\233\342\372\342E\270#Sl\006ogU\177F\265L?n(Zy&\322\244\250b\227\322\036\342\355J\213\274\033\375GJ\r\337gf~\262[A\320;\344\364;\364\004c\351\357\302T\000Q\240\212*\311\316x\314\325\352\207\004\030\263\316\257I\210\257\363\222\231\266\263\346a\017\322\205\000\347P\032\344\033\225\235\031\241\271\234\261\233\261\000\036\357\320\017OBl\311\n\274\356C\372:q\245\310M&\2455\375\211]\274\205b\0352\322\240+T\355\232W\301\333\372\020\317\031\267\213J\033\217\001\266'\225S\350\266\211m[\274h\324#\350\213Q\242V\371\360\246\200\240\326\036\263\274\017\017Su)\252\352\023w\344\336\214\201!\255\007\020G\021\255\207=\007\321u\274\317\363f~0\202\005\2100\202\003p\240\003\002\001\002\002\b}\t\227\376\360G\352z0\r\006\t*\206H\206\367\r\001\001\013\005\0000b1\0130\t\006\003U\004\006\023\002CN1200\006\003U\004\n\f)GUANG DONG CERTIFICATE AUTHORITY CO.,LTD.1\0370\035\006\003U\004\003\f\026GDCA TrustAUTH R5 ROOT0\036\027\r141126051315Z\027\r401231155959Z0b1\0130\t\006\003U\004\006\023\002CN1200\006\003U\004\n\f)GUANG DONG CERTIFICATE AUTHORITY CO.,LTD.1\0370\035\006\003U\004\003\f\026GDCA TrustAUTH R5 ROOT0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\331\243\026\360\310ttw\233\3573\r;\006~U\374\265`\217v\206\022B}Vf>\210\202\355rc\016\236\213\3354,\002QQ\303\031\375YT\204\311\361k\263L\260\351\350F]8\306\242\247.\021W\272\202\025\242\234\217m\260\231J\n\362\353\211pcNy\304\267[\275\242]\261\362A\002+\255\251:\243\354y\n\354_:\343\375\357\200<\2554\233\032\253\210&{V\242\202\206\037\3535\211\203\177_\256)N=\266n\354\256\301\360'\233\256\343\364\354\357\256\177\367\206=rz\353\245\373YN\247\353\225\214\"9y\341-\b\217\314\274\221\270A\367\024\301#\251\303\255\232ED\263\262\327,\315\306)\342P\020\256\\\313\202\216\027\0306}\227\346\210\232\260M4\t\364,\271Zf*\260\027\233\236\036v\235Jf1A\337?\373\305\006\357\033\266~\032F6\367dc;\3439\030#\347gu\024\325uW\2227\275\276j\033&P\3626&\006\220\305p\001dmvf\341\221\333n\007\300a\200.\262./\214p\247\321;<\263\221\344n\266\304;p\362l\222\227\t\315G}\030\300\363\273\236\017\326\213\256\007\266Z\017\316\013\fG\247\345>\270\275}\307\2335\240a\227:Au\027\314+\226w*\222!\036\331\225v gh\317\r\275\337\326\037\tj\232\342\314sq\244/}\022\200\267S0F^KT\231\017g\311\245\310\362 \301\202\354\235\021\337\302\002\373\032;\321\355 \232\357ed\222\020\r*\342\336p\361\030g\202\214a\336\270\274\321/\234\373\017\320+\355\033v\271\3449U\370\370\241\035\270\252\200\000L\202\347\262\177\t\270\2740\240/\r\365R\236\216\367\222\263\n\000\035\000T\227\006\340\261\007\331\307\017\\e}<mYW\344\355\245\215\351@S\237\025K\240q\366\032!\343\332p\006!X\024\207\205wy\252\202y\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\342\311@\237M\316\350\232\241|\317\016?e\305)\210j\031Q0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\321IW\340\247\314hX\272\001\017+\031\315\215\260aE\254\021\355cPi\370\037\177\276\026\217\375\235\353\013\2522Gv\322g$\355\275|32\227*\307\005\206f\r\027}\024\025\033\324\353\375\037\232\366^\227i\267\032%\244\n\263\221?_6\254\213\354W\250>\347\201\212\030W9\205t\032B\307\351[\023_\217\371\b\351\222t\215\365G\322\253;\326\373xfN6}\371\351\222\351\004\336\375Ic\374m\373\024q\223g/GJ\267\271\377\036*spF0\277Z\362/y\245\341\215\f\331\371\262c7\2147e\205pj\\[\tr\271\255c<\261\335\370\3742\2777\206\344\273\216\230'~\272\037\026\341p\021\362\003\337%b2'&\0302\204\237\377\000:\023\272\232M\364O\270\024p\"\261\312+\220\316)\301p\364/\235\177\362\220\036\326Z\337\267F\374\346\206\372\313\340 vz\272\246\313\365|\336b\245\261\213\356\336\202f\212N:0\037?\200\313\255'\272\f^\327\320\261V\312wq\262\265u\241P\251@C\027\302(\331\317R\213[\310c\324B>\2403zF.\367\n FT~jO1\361\201~Bt8es'\356\306|\270\216\327\245:\327\230\241\234\214\020U\323\333K\354@\220\362\315nW\322b\016|W\223\261\247m\315\235\203\273*\347\345\266;qX\255\375\321E\274Z\221\356S\025o\323E\tun\272\220]\036\004\3177\337\036\250f\261\214\346 j\357\374HNt\230B\257)o.j\307\373}\321f1\"\314\206\000~f\203\fB\364\2754\222\303\032\352O\312~rM\013p\214\246H\273\246\241\024\366\373XD\231\024\256\252\013\223i\240)%J\245\313+\335\212f\007\026x\025Wq\033\354\365G\204\363\23617z\325\177$\255\344\274\375\375\314n\203\350\f\250\267Al\007\335\275<\206\227/\3220\202\005W0\202\003?\240\003\002\001\002\002\r\002\003\345\223o1\260\023I\210k\242\0270\r\006\t*\206H\206\367\r\001\001\f\005\0000G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R10\036\027\r160622000000Z\027\r360622000000Z0G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\266\021\002\213\036\343\241w\233;\334\277\224>\267\225\247@<\241\375\202\371}2\006\202q\366\366\214\177\373\350\333\274j.\227\227\243\214K\371+\366\261\371\316\204\035\261\371\305\227\336\357\271\362\243\351\274\022\211^\247\252R\253\370#'\313\244\261\234c\333\327\231~\360\n^\353h\246\364\306ZG\rM\0203\343N\261\023\243\310\030lK\354\374\t\220\337\235d)%#\007\241\264\322=.`\340\317\322\t\207\273\315H\360M\302\302z\210\212\273\272\317Y\031\326\257\217\260\007\260\2361\361\202\301\300\337.\246ml\031\016\265\330~&\032E\003=\260y\244\224(\255\017\177&\345\250\b\376\226\350<h\224S\356\203:\210+\025\226\t\262\340z\214.u\326\234\353\247Vd\217\226Oh\256=\227\302\204\217\300\274@\300\013\\\275\366\207\2635l\254\030P\177\204\340L\315\222\323 \3513\274R\231\2572\265)\263%*\264H\371r\341\312d\367\346\202\020\215\350\235\302\212\210\3728f\212\374c\371\001\371x\375{\\w\372v\207\372\354\337\261\016y\225W\264\275&\357\326\001\321\353\026\n\273\216\013\265\305\305\212U\253\323\254\352\221K)\314\031\2442%N*\361eD\320\002\316\252\316I\264\352\237|\203\260@{\347C\253\247l\243\217}\211\201\372L\245\377\325\216\303\316K\340\265\330\263\216E\317v\300\355@+\375S\017\260\247\325;\r\261\212\242\003\3361\255\314w\352o{>\326\337\221\"\022\346\276\372\3302\374\020c\024Qr\336]\326\026\223\275)h3\357:f\354\007\212&\337\023\327Wex'\336^I\024\000\242\000\177\232\250!\266\251\261\225\260\245\271\r\026\021\332\307lH<@\340~\rZ\315V<\321\227\005\271\313K\3559K\234\304?\322U\023n$\260\326q\372\364\301\272\314\355\033\365\376\201A\330\000\230=:\310\256z\2307\030\005\225\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\344\257+&q\032+H'\205/Rf,\357\360\211\023q>0\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\237\252B&\333\013\233\276\377\036\226\222.>\242eJj\230\272\"\313}\301:\330\202\n\006\306\366\245\336\300N\207fy\241\371\246X\234\252\371\265\346`\347\340\350\261\036BA3\0137=\316\211p\025\312\265$\250\317k\265\322@!\230\317\"4\317;\305\"\204\340\305\016\212|]\210\3445$\316\233>\032T\036n\333\262\207\247\374\363\372\201U\024b\nY\251\"\0051>\202\326\356\333W4\2743\225\323\027\033\350'\242\213{N&\032zZd\266\321\2547\361\375\240\3638\354r\360\021u\235\3134R\215\346vk\027\306\337\206\253'\216I+uf\201\020!\246\352>\364\256%\377|\025\336\316\214%?\312bp\n\367/\tf\007\310?\034\374\360\333E0\337b\210\301\265\017\235\303\237J\336YYG\305\207\"6\346\202\247\355\n\271\342\007\240\215{zJ<q\322\342\003\241\0372\007\335\033\344B\316\f\000Ea\200\265\013 Y)x\275\371U\313c\305<L\364\266\377\333j_1k\231\236,\301kP\244\327\346\030\024\275\205?g\253F\237\240\377B\247:\177\\\313]\260p\035+4\365\324v\t\f\353xLY\005\3633B\303a\025\020\033wM\316\"\214\324\205\362E}\267S\352\357@Z\224\n\\ _N@]b\"v\337\377\316a\275\214#x\3227\002\340\216\336\321\0217\211\366\277\355I\007b\256\222\354@\032\257\024\t\331\320N\262\242\367\276\356\356\330\377\334\032-\336\2706q\342\374y\267\224%\321Hs[\2415\347\263\231gu\301\031:+GN\323B\216\3751\310\026f\332\322\f<\333\263\216\311\241\r\200\017{\026w\024\277\377\333\t\224\262\223\274 X\025\351\333qC\363\336\020\303\000\334\250*\225\266\302\326?\220kv\333l\376\214\274\362p5\f\334\231\0315\334\327\310Fc\3256q\256W\373\267\202m\3340\202\002\t0\202\001\216\240\003\002\001\002\002\r\002\003\345\270\202\353 \370%'m=f0\n\006\b*\206H\316=\004\003\0030G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R30\036\027\r160622000000Z\027\r360622000000Z0G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R30v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\037O3\2073)\212\241\204\336\313\307!XA\211\352V\235+K\205\306\035L'\274\177&Qro\342\237\326\243\312\314E\024F\213\255\357~\206\214\354\261~/\377\251q\235\030\204E\004AUn+\352&\177\273\220\001\343K\031\272\344T\226E\t\261\325l\221D\255\204\023\216\232\214\r\200\f2\366\340'\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\301\361&\272\240-\256\205\201\317\323\361*\022\275\270\ng\375\2740\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\366\341 \225\024{T\243\220\026\021\277\204\310\352ok\027\236\036F\230 \233\237\323\r\331\254\323/\315|\370[.U\273\277\335\222\367\244\f\3341\341\242\0021\000\374\227ff\345C\026\023\203\335\307\337/\276\0248\355\001\316\261\027\032\021u\351\275\003\217&~\204\345\311`\246\225\327TY\267\347\021,\211\324\271\356\0270\202\002\t0\202\001\216\240\003\002\001\002\002\r\002\003\345\300h\357c\032\234r\220PR0\n\006\b*\206H\316=\004\003\0030G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R40\036\027\r160622000000Z\027\r360622000000Z0G1\0130\t\006\003U\004\006\023\002US1\"0 \006\003U\004\n\023\031Google Trust Services LLC1\0240\022\006\003U\004\003\023\013GTS Root R40v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\363ts\247h\213`\256C\2705\305\2010{KI\235\373\301a\316\346\336F\275k\325a\0305\256@\335s\367\211\2210Z\353<\356\205|\242@v;\251\306\270G\330*\347\222\221js\351\261r9\237)\237\242\230\323_^X\206e\017\241\204e\006\321\334\213\311\307s\310\214j/\345\304\253\321\035\212\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\200L\326\353t\377I6\243\325\330\374\265>\305j\360\224\035\2140\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\350@\377\203\336\003\364\237\256\035z\247.\271\257O\366\203\035\016-\205\001\035\321\331j\354\017\302\257\307^V^\\\325\034X\"(\013\3670\266/\261|\0021\000\360a<\247\364\240\202\343!\325\204\035s\206\234-\257\3124\233\361\237\271#6\342\274`\003\235\200\263\232V\310\341\342\273\024y\312\315!\324\224\265IC0\202\001\3340\202\001\203\240\003\002\001\002\002\r\002\003\345~\365?\223\375\245\t!\262\2460\n\006\b*\206H\316=\004\003\0020P1$0\"\006\003U\004\013\023\033GlobalSign ECC Root CA - R41\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\036\027\r121113000000Z\027\r380119031407Z0P1$0\"\006\003U\004\013\023\033GlobalSign ECC Root CA - R41\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0Y0\023\006\007*\206H\316=\002\001\006\b*\206H\316=\003\001\007\003B\000\004\270\306y\323\217l%\016\237.9\031\034\003\244\256\232\3459\007\t\026\312c\261\271\206\370\212W\301W\316B\372s\241\367eB\377\036\301\000\262ns\016\377\307!\345\030\244\252\331q?\250\324\271\316\214\035\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024T\260{\255E\270\342@\177\373\nn\373\2763\311<\243\204\3250\n\006\b*\206H\316=\004\003\002\003G\0000D\002 \"Otr\271`\257\361\346\234\240\026\005P_\303^;nat\357\276\001\304\276\030HYa\2022\002 &\235Tc@\3367`P\317\310\330\355\235\202\2567\230\274\243\217LL\2514+l\357\373\225\233&0\202\002\0360\202\001\244\240\003\002\001\002\002\021`YI\340&.\273U\371\nw\212q\371J\330l0\n\006\b*\206H\316=\004\003\0030P1$0\"\006\003U\004\013\023\033GlobalSign ECC Root CA - R51\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\036\027\r121113000000Z\027\r380119031407Z0P1$0\"\006\003U\004\013\023\033GlobalSign ECC Root CA - R51\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004GE\016\226\373}]\277\3519\321!\370\237\013\266\325{\036\222:HY\034\360b1-\300z(\376\032\247\\\263\266\314\227\347E\324X\372\321wmC\242\300\207e4\n\037z\335\353<3\241\305\235M\244oA\2258\177\311\036\204\353\321\236I\222\207\224\207\f:\205Jf\237\235Y\223M\227a\006\206J\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024=\346)H\233\352\007\312!DJ&\336n\336\322\203\320\237Y0\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\345i\022\311n\333\3061\272\tA\341\227\370\373\375\232\342}\022\311\355|d\323\313\005%\213V\331\240\347^]N\013\203\234[v)\240\t&!jb\0020q\322\265\217\\\352;\341x\t\205\250u\222;\310\\\375H\357\rt\"\250\b\342n\305I\316\307\f\274\247ai\361\367;\341*\313\371+\363f\22070\202\003_0\202\002G\240\003\002\001\002\002\013\004\000\000\000\000\001!XS\b\2420\r\006\t*\206H\206\367\r\001\001\013\005\0000L1 0\036\006\003U\004\013\023\027GlobalSign Root CA - R31\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\036\027\r090318100000Z\027\r290318100000Z0L1 0\036\006\003U\004\013\023\027GlobalSign Root CA - R31\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\314%v\220y\006x\"\026\365\300\203\266\204\312(\236\375\005v\021\305\255\210r\374F\002C\307\262\212\235\004_$\313.K\341`\202F\341R\253\f\201Gpl\335d\321\353\365,\243\017\202=\f+\256\227\327\266\024\206\020y\273;\023\200w\214\b\341I\322jb/\037^\372\226h\337\211'\2258\237\006\327>\311\313&Y\rs\336\260\310\351&\016\203\025\306\357[\213\322\004`\312I\246(\366i;\366\313\310(\221\345\235\212aW7\254t\024\334t\340:\356r/.\234\373\320\273\277\365=\000\341\0063\350\202+\256S\246:\026s\214\335A\016 :\300\264\247\241\351\262O\220.2`\351W\313\271\004\222hh\3458&`u\262\237w\377\221\024\357\256 I\374\255@\025H\321\0021a\031^\270\227\357\255w\267d\232z\277_\301\023\357\233b\373\rl\340Ti\026\251\003\332n\351\203\223qv\306i\205\202\027\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\217\360K\177\250.E$\256MP\372c\232\213\336\342\335\033\2740\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000K@\333\300P\252\376\310\f\357\367\226TEI\273\226\000\tA\254\263\023\206\206(\0073\312k\346t\271\272\000-\256\244\n\323\365\361\361\017\212\277sgJ\203\307D{x\340\257nlo\003)\21639E\303\216\344\271Wl\252\374\022\226\354S\306-\344$l\271\224c\373\334ShgV>\203\270\3175!\303\311h\376\316\332\302S\252\314\220\212\351\360]F\214\225\335zX(\032/\035\336\315\0007A\217\355Dm\327S(\227~\363g\004\036\025\327\212\226\264\323\336L'\244L\033ssv\364\027\231\302\037z\016\343-\b\255\n\034,\377<\253U\016\017\221~6\353\303WI\276\341.-|`\213\303AQ\023#\235\316\3672k\224\001\250\231\347,3\037:;%\322\206@\316;,\206x\311a/\024\272\356\333Uo\337\204\356\005\tM\275(\330r\316\323bPe\036\353\222\227\2031\331\263\265\312GX?_0\202\005\2030\202\003k\240\003\002\001\002\002\016E\346\273\003\2033\303\205eH\346\377EQ0\r\006\t*\206H\206\367\r\001\001\f\005\0000L1 0\036\006\003U\004\013\023\027GlobalSign Root CA - R61\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\036\027\r141210000000Z\027\r341210000000Z0L1 0\036\006\003U\004\013\023\027GlobalSign Root CA - R61\0230\021\006\003U\004\n\023\nGlobalSign1\0230\021\006\003U\004\003\023\nGlobalSign0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\225\007\350s\312f\371\354\024\312{<\367\r\b\361\264E\013,\202\264H\306\353[<\256\203\270A\2223\024\244o\177\351*\314\306\260\210k\305\266\211\321\306\262\377\024\316Q\024!\354J\335\033Z\306\326\207\356M:\025\006\355df\013\222\200\312D\336s\224N\363\247\211\177Oxc\b\310\022PmBf/M\271y(MR\032\212\032\200\267\031\201\016~\304\212\274dL!\034Ch\327=<\212\305\262f\325\220\232\2671\006\305\276\342m2\006\246\036\371\271\353\252\243\270\277\276\202cP\320\360\030\211\337\344\017y\365\352\242\037*\322p.{\347\274\223\273mS\342H|\214\020\0078\377f\262wa~\340\352\214<\252\264\244\366\363\225J\022\007m\375\214\262\211\317\320\240aw\310Xt\260\324#:\367]:\312\242\333\235\t\336]D-\220\361\201\315W\222\372~\274P\004c4\337k\223\030\276k6\2629\344\254$6\267\360\357\266\034\023W\223\266\336\262\370\342\205\267s\242\2705\252E\362\340\2356\241oT\212\361rVn.\210\305QBD\025\224\356\243\3058\226\233NNZ\013G\363\0066Iw0\274q7\345\246\354!\bu\374\346a\026?w\325\331\221\227\204\nl\324\002Mt\300\024\355\3759\373\203\362^\024\241\004\260\013\351\376\356\217\341n\013\262\b\263af\tj\261\006:e\226Y\300\3605\375\311\332(\215\032\021\207p\201\n\250\232u\035\236:\206\005\000\236\333\200\326%\371\334\005\236'YLv9[\352\371\245\241\330\203\017\321\377\3370\021\371\205\3173H\365\312md\024,zXO\323K\bI\305\225d\032c\016y=\365\263\214\312X\255\234BEyn\016\207\031\\T\261e\266\277\214\233\334\023\351\ro\270.\334gn\311\213\021\265\204\024\212\000\031p\203y\221\227\221\324\032'\2777\0362\007\330\024c<(L\257\002\003\001\000\001\243c0a0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\256l\005\243\223\023\342\242\347\342\327\034\326\307\360\177\310gS\2400\037\006\003U\035#\004\0300\026\200\024\256l\005\243\223\023\342\242\347\342\327\034\326\307\360\177\310gS\2400\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\203%\355\350\321\375\225R\315\236\300\004\240\221i\346\\\320\204\336\334\255\242O\350Gx\326e\230\251[\250<\207|\002\212\321n\267\026s\346_\300T\230\325t\276\301\315\342\021\221\255#\030=\335\341rD\226\264\225^\300{\216\231x\026C\023VW\263\242\263;\265w\334@r\254\243\353\2335>\261\b!\241\347\304C7y2\276\265\347\234,L\274C)\231\2160\323\254!\340\343\035\372\330\0073vT\000\"*\271M .ph\332\345S\374\203\\\323\235\362\377D\fDf\362\322\343\275F\000\032m\002\272%]\215\2411Q\335TF\034M\333\231\226\357\032\034\004\\\246\025\357x\340y\376]\333>\252LU\375\232\025\251o\341\246\373\337p0\351\303\356BF\355\302\223\005\211\372}c{?\320q\201|\000\350\230\256\016x4\303%\373\257\n\237 k\335;\023\217\022\214\342A\032Hzs\240wi\307\266\\\177\202\310\036\376X\033(+\250l\255^m\300\005\322{\267\353\200\376%7\376\002\233h\254B]\303\356\365\314\334\360Pu\3226i\234\346{\004\337n\006i\266\336\n\tHY\207\353{\024`zd\252iC\357\221\307L\354\030\335l\357S-\214\231\341^\362r>\317T\310\275g\354\244\017LE\377\323\2710#\007L\217\020\277\206\226\331\231Z\264\231W\034\244\314\273\025\211S\272,\005\017\344\304\236\031\261\0304\325L\235\272\355\367\037\257$\225\004x\250\003\273\356\201\345\332_|\213J\241\220t%\247\263>K\310,V\275\307\310\3578\342\\\222\360y\367\234\204\272t-a\001 ~~\321\362O\007Y_\213-CR\353F\f\224\341\365fGyw\325T[\037\255$7\313EZN\240DH\310\330\260\231\305\025\204\t\366\326II\300e\270\346\032qn\240\250\361\202\350E>l\326\002\327\ng\203\005Z\311\244\0200\202\002\0130\202\001\221\240\003\002\001\002\002\022\021\322\273\2723n\324\274\346$h\305\r\204\035\230\350C0\n\006\b*\206H\316=\004\003\0030F1\0130\t\006\003U\004\006\023\002BE1\0310\027\006\003U\004\n\023\020GlobalSign nv-sa1\0340\032\006\003U\004\003\023\023GlobalSign Root E460\036\027\r190320000000Z\027\r460320000000Z0F1\0130\t\006\003U\004\006\023\002BE1\0310\027\006\003U\004\n\023\020GlobalSign nv-sa1\0340\032\006\003U\004\003\023\023GlobalSign Root E460v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\234\016\261\317\267\350\236Rwu4\372\245F\247\2552\0312\264\007\251'\312\224\273\f\322\n\020\307\332\211\260\227\fp\023\t\001\216\330\352G\352\276\262\200+\315\374(\r\333\254\274\244\2067\355p\b\000u\352\223\013{.R\234#h#\006C\354\222/S\204\333\373G\024\007\350_\224g]\311z\201< \243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\0241\n\220\217\266\306\235\322DK\200\265\242\346\037\261\022O\033\2250\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\337T\220\355\233\357\213\224\002\223\027\202\231\276\263\236,\366\013\221\214\237J\024\261\366d\274\273hQ\023\f\003\367\025\213\204`\271\213\377R\216\347\214\274\034\0020<\371\021\324\214N\300\301a\302\025L\252\253\035\0131_;\034\342\000\227D1\346\376s\226/\332\226\323\376\b\007\2634\211\274\005\237\367\036\206\356\213p0\202\005Z0\202\003B\240\003\002\001\002\002\022\021\322\273\271\327#\030\236@_\n\235-\320\337%g\3210\r\006\t*\206H\206\367\r\001\001\f\005\0000F1\0130\t\006\003U\004\006\023\002BE1\0310\027\006\003U\004\n\023\020GlobalSign nv-sa1\0340\032\006\003U\004\003\023\023GlobalSign Root R460\036\027\r190320000000Z\027\r460320000000Z0F1\0130\t\006\003U\004\006\023\002BE1\0310\027\006\003U\004\n\023\020GlobalSign nv-sa1\0340\032\006\003U\004\003\023\023GlobalSign Root R460\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\254\254t2\350\263e\345\272\355C&\035\246\211\rE\272)\210\262\244\035c\335\323\301,\tW\2119\241U\351g4w\fn\344U\035R%\322\023k^\341\035\251\267}\2112_\r\236\237,zc`@\037\246\260\266x\217\231T\226\bX\256\344\006\274b\005\002\026\277\257\250#\003\266\224\017\274nl\302\313\325\246\273\f\351\366\301\002\373!\336f\335\027\253tB\357\360t/%\364\352kU[\220\333\235\337^\207\n@\373\255\031k\373\367\312`\210\336\332\301\217\326\256\325\177\324<\203\356\327\026L\203E3k'\320\206\320\034-k\363\253}\361\205\251\365(\322\255\357\363\204K\034\207\374\023\243:r\242Z\021+\326'q'\355\201-mf\201\222\207\264\033Xz\314?\n\372FOMx\\\370+H\343\004\204\313]\366\264j\263e\374B\236Q&# \313=\024\371\201\355e\026\000O\032d\227f\b\317\214{\343+\300\235\371\024\362\033\361Vj\026\277,\205\205\315x8\232\353Bj\0024\030\203\027N\224V\370\266\202\265\363\226\335=\363\276\177 w>{\031#k,\324rsCW}\340\370\327iO\0276\004\371\300\220`7E\336\346\f\330t\215\256\234\242mt]B\276\006\365\331dn\002\020\254\211\260L;\007M@~$\305\212\230\202y\216\244\247\202 \215#\372'q\311\337\306At\240M\366\221\026\334F\214_)c1Yq\f\330o\302\2662}\373\346]S\246~\025\374\273u|]\354\370\366\027\034\354\307k\031\313\363{\360+\007\245\331lyTvl\235\034\246n\016\351y\f\250#j\243\337\03301\237\261T{\376j\313f\252\334e\320\242\236J\232\007!k\201\217\333\304Y\372\336\"\300\004\234\343\252[6\223\350=\275z\241\235\013v\261\013\307\235\375\317\230\250\006\302\370*\243\241\203\240\267%r\245\002\343\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\003\\\253s\201\207\250\314\260\246\325\224\3426\226I\377\005\231,0\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000|x\354\366\002,\273[~\222+]9\334\276\330\035\242B3M\371\357\244*;Di\036\254\331E\243N<\247\330$Q\262T\034\223N\304\357{\223\205`&\352\tH\340\365\273\307\351h\322\273j1q\314y\256\021\250\360\231\375\345\037\274/\250\314W\353v\304!\246GSUMh\277\005\244\356\327&\253b\332C7K\342\306\265\345\262\203\031:\307\323\333M\236\bz\363\356\317>b\373\254\350`\314\321\307\241\\\203E\304E\314\363\027k\024\311\004\002>\322$\246y\351\036\316\242\347\301Y\025\237\035\342K\232>\237v\b-k\330\272W\024\332\203\352\376\214U\351\320N\251\314w1\261D\021z\\\261>\323\024E\025\030b$\023\322\313M\316\\\203\3016\362\020\265\016\210m\270\341V\237\211\336\226f9Gd,nM\256b{\277`t\031\270V\254\222\254\0262\355\255hU\376\230\272\3234\336\364\311a\303\016\206\366K\204`\356\r{\2652Xy\221U,\201C\263t\037z\252%\236\035\327\241\213\271\315B.\004\244f\203M\2115\266l\2506Jy!x\"\320B\274\321@1\220\241\276\004\317\312g\355\365\360\200\323`\311\203*\"\005\320\007;R\277\f\236\252+\371\273\346\037\217%\272\205\215\027\036\002\376]P\004W\317\376-\274\357\\\300\032\253\266\237$\306\337shH\220,\024\364?R\032\344\322\313\024\303ai\317\342\371\030\305\2723\237\024\243\004]\271q\367\265\224\330\3663\301Z\3014\213|\233\335\223:\347\023\242pa\237\257\217\353\330\305u\3703f\324tg:7w\234\347\335\244\017vCf\212C\362\237\373\fBxc\321\342\017o{\324\241=t\227\205\267H9A\326 \374\320:\263\372\350o\304\212\272q7\276\213\227\261x1O\263\347\266\003\023\316T\235\256%Y\314\1775_\b\367@E1x*z0\202\003\3050\202\002\255\240\003\002\001\002\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2031\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1\0320\030\006\003U\004\n\023\021GoDaddy.com, Inc.110/\006\003U\004\003\023(Go Daddy Root Certificate Authority - G20\036\027\r090901000000Z\027\r371231235959Z0\201\2031\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1\0320\030\006\003U\004\n\023\021GoDaddy.com, Inc.110/\006\003U\004\003\023(Go Daddy Root Certificate Authority - G20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\277qb\b\361\372Y4\367\033\311\030\243\367\200IX\351\"\203\023\246\305 C\001;\204\361\346\205I\237'\352\366\204\033N\240\264\333p\230\3072\001\261\005>\007N\356\364\372O/Y0\"\347\253\031Vk\342\200\007\374\363\026u\2009Q{\345\3715\266tN\251\215\202\023\344\266?\251\003\203\372\242\276\212\025j\177\336\013\303\266\031\024\005\312\352\303\250\004\224;F|2\r\363\000f\"\310\215im6\214\021\030\267\323\262\034`\2648\372\002\214\316\323\335F\007\336\n>\353]|\310|\373\260+S\244\222biQ%\005a\032D\201\214,\251C\226#\337\254:\201\232\016)\305\034\251\351]\036\266\236\2360\n9\316\361\210\200\373K]\3142\354\205bC%4\002V'\001\221\264;p*?n\261\350\234\210\001}\237\324\371\333Sm`\235\277,\347X\253\270_F\374\316\304\033\003<\t\353I1\\iF\263\340G\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024:\232\205\007\020g(\266\357\366\275\005An \301\224\332\017\3360\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\231\333]y\325\371\227Yg\003a\361~;\0061u-\241 \216Oe\207\264\367\246\234\274\330\351/\320\333Z\356\317t\214s\2648B\332\005{\370\002u\270\375\245\261\327\256\366\327\336\023\313S\020~\212F\321\227\372\267.+\021\253\220\260'\200\371\350\237Z\3517\237\253\344\337l\263\205\027\235=\331$Oy\2215\326_\004\353\200\203\253\232\002-\265\020\364\330\220\307\004s@\355r%\240\251\237\354\236\253h\022\231W\306\217\022:\t\244\275D\375\006\0257\301\233\3442\243\3558\350\330d\363,~\024\374\002\352\237\315\377\007h\027\333\"\2208-z\215\321T\361i\343_3\312z={\n\343\312\177_9\345\342u\272\305v\0303\316,\360/L\255\367\261\347\316O\250\304\233JT\006\305\177}\325\b\017\342\034\376~\027\270\254^\366\324\026\262C\t\fM\366\247k\264\231\204e\312z\210\342\342D\276\\\367\352\034\3650\202\002T0\202\001\333\240\003\002\001\002\002\020gt\235\215w\330;j\333\"\364\377Y\342\277\3160\n\006\b*\206H\316=\004\003\0030l1\0130\t\006\003U\004\006\023\002GR1705\006\003U\004\n\f.Hellenic Academic and Research Institutions CA1$0\"\006\003U\004\003\f\033HARICA TLS ECC Root CA 20210\036\027\r210219110110Z\027\r450213110109Z0l1\0130\t\006\003U\004\006\023\002GR1705\006\003U\004\n\f.Hellenic Academic and Research Institutions CA1$0\"\006\003U\004\003\f\033HARICA TLS ECC Root CA 20210v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\0048\b\376\261\240\226\322z\254\257I:\320\300\340\303;(\252\361rme\000G\210\204\374\232&k\252K\272l\004\n\210^\027\362U\207\3740\2604\3424XW\032\204S\3510\331\251\362\226t\303Q\037XI1\314\230N`\021\207u\323r\224\220O\233\020%*\250x-\276\220AX\220\025r\247\241\267\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\311\033S\201\022\376\004\325\026\321\252\274\232o\267\240\225\031n\3120\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\003\003g\0000d\0020\021\336\256\370\334N\210\260\251\360\"\255\302Q@\357`q-\356\217\002\304]\003pI\244\222\352\305\024\210p\246\323\r\260\252\312,@\234\373\351\202n\232\0020+G\232\007\306\321\302\201|\312\013\226\030A\033\243\3640\t\236\265#(\r\237\024\266<S\242L\006i}\372l\221\306*IE\346\354\267\023\341:l0\202\005\2440\202\003\214\240\003\002\001\002\002\0209\312\223\034\357C\363\306\216\223\307\364d\2118~0\r\006\t*\206H\206\367\r\001\001\013\005\0000l1\0130\t\006\003U\004\006\023\002GR1705\006\003U\004\n\f.Hellenic Academic and Research Institutions CA1$0\"\006\003U\004\003\f\033HARICA TLS RSA Root CA 20210\036\027\r210219105538Z\027\r450213105537Z0l1\0130\t\006\003U\004\006\023\002GR1705\006\003U\004\n\f.Hellenic Academic and Research Institutions CA1$0\"\006\003U\004\003\f\033HARICA TLS RSA Root CA 20210\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\213\302\347\257e\233\005g\226\311\r$\271\320\016d\374\316\342$\030,\204\177wQ\313\004\0216\270^\355iq\247\236\344%\t\227g\301G\302\317\221\0266b=8\004\341Q\202\377\254\322\264i\335.\354\021\243E\356kk;L\277\214\215\244\036\235\021\271\3518\371z\016\f\230\342#\035\321Nc\324\347\270AD\373k\257k\332\037\323\305\221\210[\244\211\222\321\201\346\2149X\240\326iC\251\255\230RXn\333\n\373k\317h\372\343\244^:Es\230\007\352_\002r\336\f\245\263\237\256\251\035\267\035\263\374\212Y\347nre\255\3650\224#\007\363\202\026K5\230\234S\273/\312\344Z\331\307\215\035\374\230\231\373,\244\202k\360*\037\216\013_q\\\\\256B{)\211\201\313\003\243\231\312\210\236\013@\tA3\333\346Xz\375\256\231p\300Z\017\326\023\206q/vi\374\220\335\333-n\321\362\233\365\032k\236o\025\214z\360K(\240\"8\200$l6\244;\3620\221\363x\023\317\301?5\253\361\035\021#\265C\"\236\001\222\267\030\002\345\021\321\202\333\025\000\314a7\301*|\232\341\320\272\263PF\356\202\254\2351\370\373#\342\003\000Hp\243\t&y\025S`\3638\\\2558\352\201\000c\024\2713^\335\013\333\240E\007\0323\t\370M\264\247\002\246i\364\302Y\005\210e\205V\256K\313\340\336<}-\032\310\351\373\037\243aJ\326*\023\255wL\032\030\233\221\017X\330\006T\305\227\370\252? \212\246\205\246w\366\246\374\034\342\356n\2243*\203P\204\n\345O\206\370PEx\000\201\353[h\343&\215\314{\\Q\364\024,@\276\032`\035zra\035\037c-\210\252\316\242E\220\b\374k\276\263P*Z\375\250H\030F\326\220@\222\220\n\204^h1\370\353\355\r\323\035\306}\231\030UV'e.\215E\305$\354\316\343\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\nH#\246`\244\222\n3\352\223[\305W\352%M\275\022\3560\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000>\220H\252nb\025%f{\f\325\214\213\211\235\327\355N\007\357\234\320\024_^P\275h\226\220\244\024\021\252hm\t59@\t\332\364\t,4\245{Y\204I)\227t\310\007\036Gm\362\316\034P&\343\236=@S?\367\177\226v\020\305F\245\320 KP\3645;\030\364UjA\033G\006h<\273\t\bb\331_UB\252\254S\205\254\225V6V\253\344\005\214\305\250\332\037\243i\275S\017\304\377\334\312\343~\362L\210\206GF\032\363\000\365\200\221\242\334CB\224\233 \360\321\315\262\353,S\302SxJO\004\224A\232\217'2\301\345I\031\277\361\362\302\213\250\n91(\264}b6,M\354\0373\266~wm~P\360\237\016\327\021\217\317\030\305\343'\376&\357\005\235\317\3177\305\320{\332;\260\026\204\f:\223\326\276\027\333\017>\016\031x\t\307\251\002r\"K\3677v\272u\304\205\003Zc\325\261u\005\302\271\275\224\255\214\025\231\247\223}\366\305\363\252t\317\004\205\224\230\000\364\342\371\312$e\277\340b\257\310\305\372\262\311\236VH\332y\375\226v\025\276\243\216V\304\2634\374\276G\364\301\264\250\374\3250\210h\356\313\256\311c\304v\276\2548\030\341^\\\317\256:\"Q\353\321\213\263\363+3\007T\207\372\264\262\023{\272S\004b\001\235\361\300O\356\341:\324\213 \020\372\002W\346\357\301\013\267\220F\234\031)\214\334o\240Jii\224\267$e\240\377\254?\316\001\373!.\375h\370\233\362\245\31718\\\025\252\346\227\000\301\337Z\245\2479\252\351\204\177<Q\250:\331\224[\214\277O\bq\345\333\250\\\324\322\246\376\000\243\306\026\307\017\350\200\316\034(dt\031\b\323B\343\316\000]\177\261\334\023\260\341\005\313\321 \252\206t\2369\347\221\375\377[\326\367\255\246/\003\013m\343WT\353vS\030\215\021\230\2720\202\002\3030\202\002J\240\003\002\001\002\002\001\0000\n\006\b*\206H\316=\004\003\0020\201\2521\0130\t\006\003U\004\006\023\002GR1\0170\r\006\003U\004\007\023\006Athens1D0B\006\003U\004\n\023;Hellenic Academic and Research Institutions Cert. Authority1D0B\006\003U\004\003\023;Hellenic Academic and Research Institutions ECC RootCA 20150\036\027\r150707103712Z\027\r400630103712Z0\201\2521\0130\t\006\003U\004\006\023\002GR1\0170\r\006\003U\004\007\023\006Athens1D0B\006\003U\004\n\023;Hellenic Academic and Research Institutions Cert. Authority1D0B\006\003U\004\003\023;Hellenic Academic and Research Institutions ECC RootCA 20150v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\222\240A\350K\202\204\\\342\3701\021\231\206dN\t%/\235A/\n\2565Ot\225\262Qdk\215k\346?p\225\360\005DG\246r8Pv\225\002Z\216\256(\236\371-N\231\357,HoL%)\350\321q[\337\035\301u7\264\327\372{zB\234j\nVZ|i\013\252\200\t$l~\301F\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\264\"\013\202\231$\001\016\234\273\344\016\375\277\373\227 \223\231*0\n\006\b*\206H\316=\004\003\002\003g\0000d\0020g\316\026b8\242\254bE\247\251\225$\300\032'\2342;\300\300\325\272\251\347\370\004CS\205\356R!\336\235\365%\203>\236XK/\327g\023\016!\0020\005\341u\001\336h\355*\037ML\t\b\r\354K\255d\027(\347u\316Eer!\027\313\"A\016\214\023\2308\232Tm\233\312\342|\352\002X\"\2210\202\006\0130\202\003\363\240\003\002\001\002\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2461\0130\t\006\003U\004\006\023\002GR1\0170\r\006\003U\004\007\023\006Athens1D0B\006\003U\004\n\023;Hellenic Academic and Research Institutions Cert. Authority1@0>\006\003U\004\003\0237Hellenic Academic and Research Institutions RootCA 20150\036\027\r150707101121Z\027\r400630101121Z0\201\2461\0130\t\006\003U\004\006\023\002GR1\0170\r\006\003U\004\007\023\006Athens1D0B\006\003U\004\n\023;Hellenic Academic and Research Institutions Cert. Authority1@0>\006\003U\004\003\0237Hellenic Academic and Research Institutions RootCA 20150\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\302\370\251?\033\211\374<<\004]=\2206\260\221:y<fZ\357m9\001I\032\264\267\317\177M#S\267\220\000\343\023*(\2461\361\221\000\343(\354\256!A\316\037\332\375}\022[\001\203\017\271\260_\231\341\362\022\203\200M\006>\337\254\257\347\241\210k1\257\360\213\320\0303\270\333Ej4\364\002\200$(\n\002\025\225^v*\r\231:\024[\366\313\313S\274\023M\001\2107\224%\033B\274\"\330\216\243\226^:\3312\333>\350\360\020e\355t\341/\247|\257'4\273)}\233\266\317\t\310\345\323\n\374\210eet\n\334s\034\\\315@\261\034\324\266\204\214LP\317h\216\250Y\256\302'N\202\2425\335\024\364\037\377\262w\325\207/\252n}$'\347\306\313&\346\345\376g\007c\330E\r\335:Ye9Xz\222\231r=\234\204^\210!\270\325\364,\374\331pROx\270\275<+\213\225\230\365\263\321h\317 \024~L\\_\347\213\345\3655\201\0317\327\021\b\267f\276\323J\316\203W\000:\303\201\370\027\313\2226]\321\243\330u\033\341\213'\352zHA\375E\031\006\255'\231N\301pG\335\265\237\201S\022\345\261\214H]1C\027\343\214\306zc\226K)0N\204Nb\031^<\316\227\220\245\177\001\353\235\340\370\213\211\335%\230=\222\266~\357\331\361QQ}-&\310iYa\340\254j\270*6\021\004zP\2752\204\276/\334r\325\327\035\026G\344Gf ?\364\226\305\257\216\001z\245\017zd\365\r\030\207\331\256\210\325\372\204\301:\300i(-\362\rhQ\252\343\245w\306\244\220\016\2417\2131#G\301\t\b\353n\367x\233\327\202\374\204 \231I\031\266\022F\261\373EU\026\251\243e\254\234\007\017\352k\334\037.\006r\354\206\210\022\344-\333_\005/\344\360\003\323&3\347\200\302\315B\241\0274\013\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024q\025g\310\310\311\275u]r\3208\030j\235\363q$T\0130\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000u\273mTK\252\020XF4\362b\327\0266]\b^\325l\310\207\275\264.F\3621\370|\352B\265\223\026U\334\241\f\022\240\332a~\017XXsdr\307\350E\216\334\251\362&?\306y\214\261S\b3\201\260V\023\276\346Q\\\330\233\nOK\234VS\002\351O\366\r`\352MBU\350|\033!!\323\033:\314w\362\270\220\361h\307\371Z\376\372-\364\277\311\365E\033\3168\020*7\212y\243\264\343\tl\205\206\223\377\211\226'x\201\217g\343FtT\216\331\ri\342J\364Mt\003\377\262w\355\225g\227\344\261\305\253\277j#\350\324\224\342D(b\304K\342\360\330\342)k\032p~$a\223{O\0032%\rE$+\226\264Fj\277J\013\367\232\217\301\254\032\305g\363o4\322\372sc\214\357\026\260\250\244F*\370\353\022\354r\264\357\370+~\214R\300\213\204T\371/>\343U\250\334f\261\331\341_\330\263\214Y4Y\244\253Ol\273\037\030\333u\253\330\313\222\315\2248a\016\007\006\037KF\020\361\025\276\215\205\\;J+\201y\017\264i\237IP\227M\367\016V]\300\225j\3026\303\033h\311\365*\334G\232\276\262\316\305%\350\372\003\271\332\371\026n\221\204\365\034(\310\374&\314\327\034\220V\247_o:\004\274\315x\211\013\216\017/\243\252O\242\033\022=\026\b@\017\361FL\327\252{\b\301\n\365m'\336\002\217\312\303\265+\312\351\353\310!S8\245\314;\330w70\242O\331o\321\362@\255Az\027\305\326J5\211\267A\325|\206\177UM\203J\245s \300:\257\220\361\232$\216\331\216q\312{\270\206\332\262\217\231>\035\023\r\022\021\356\324\253\360\351\025v\002\344\340\337\252 \036[a\205d@\251\220\227\r\255S\322Z\035\207j\000\227eb\264\276oj\247\365,B\3552\255\266!\236\276\2740\202\005j0\202\003R\240\003\002\001\002\002\020-\335\254\316b\227\224\241C\350\260\315vj^`0\r\006\t*\206H\206\367\r\001\001\013\005\0000O1\0130\t\006\003U\004\006\023\002TW1#0!\006\003U\004\n\f\032Chunghwa Telecom Co., Ltd.1\0330\031\006\003U\004\003\f\022HiPKI Root CA - G10\036\027\r190222094604Z\027\r371231155959Z0O1\0130\t\006\003U\004\006\023\002TW1#0!\006\003U\004\n\f\032Chunghwa Telecom Co., Ltd.1\0330\031\006\003U\004\003\f\022HiPKI Root CA - G10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\364\036\177Rs2\fs\344\275\023t\243\3240\250\320\256K\330\266\337uGf\364|\3479\004\036jp \322ZGrgU\364\245\350\235\325\036!\241\360g\272\314!h\276DS\277\215\371\342\334/U\3107?\037\244\300\234\263\344w\\\240F\376w\372\032\2408\352\355\232r\336+\275\224W:\272\354y\347_}Bd9z&6\367$\360\325/\272\225\230\021f\255\2275\326u\001\200\340\257\364\204a\214\r\036_|\207\226^A\257\353\207\352\370]\361.\210\005>L\"\273\332\037*\335RFd9\363B\316\331\236\f\263\260w\227d\234\300\364\243.\037\225\007\260\027\3370\333\000\030\226L\241\201K\335\004mS\243=\374\007\254\324\3057\202\353\344\225\b\031(\202\322B:\243\330S\354y\211`H`\310r\222P\334\003\217\203?\262BWZ\333j\351\021\227\335\205(\2740L\253\343\302\261EDG\037\340\212\026\007\226\322!\017S\300\355\251~\324N\354\233\t\354\257B\2540\326\277\321\020E\340\246\026\262\245\305\323Os\2243q\002\241j\243\3263\227O!c\036[\217\331\301^Eqw\017\201]_!\232\255\203\314\372^\326\215#_\033=A\257 ufZJ\366\237\373\253\030\367q\300\266\0351\354; \353\313\342\270\365\256\222\262\367\341\204K\362\242\362\223\232\"\236\323\024o6T\275\037^Y\025\271s\250\301|o{b\351\026lGZe\363\016\021\233F\331\375m\334\326\234\300\264}\245\260\335?Vo\241\371\366\344\022H\375\006\177\022W\266\251#O[\003\303\340q*#\267\367\260\261;\274\230\275\326\230\250\fk\366\216\022g\246\362\262X\344\002\t\023<\251\273\020\264\3220E\361\354\367\000\021\337e\370\334+CU\277\026\227\304\017\325,a\204\252r\206\376\346:~\302?}\356\374/\024>\346\205\335Po\267I\355\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\362w\027\372^\250\376\366=q\325h\272\311F\f8\330\257\2600\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000PQ\360u\334p\004\343\377\252u\324q\242\313\236\217\250\251\323\257u\307T\317:\034\004\231\"\254\304\021\342\3573J\246#\035\016\rG\3307\307o\2574\177O\201k5O\351r\2451\342x\347\367N\224\030[@}\317k!T\206\346\225z\373\306\312\352\234HNW\t]/\254\364\245\264\2273X\325\254y\251\314_\371\205\372R\305\215\370\221\024\353:\r\027\320R\302{\343\302s\216Fx\0068,\350\\\332f\304\364\244\360V\0313)Ze\222\005GFJ\253\204\303\036'\241\037\021\222\231'u\223\017\2746;\227W\217&[\f\273\234\017\324n0\007\324\334_6hf9\203\226'&\212\310\3049\376\232!o\325r\206\351\177b\345\227N\320$\320@\260\320u\b\216\275h\356\b\327n|\020pF\033|\340\210\262\236r\206\231\001\343\277\237I\031\264%\276Ve\256\027c\345\036\337\350\377G\245\277\341&\005\204\344\260\300\257\347\b\231\250\f^&\200E\324\370h/\226\217\256\342J\034\234\026\f\023o8\207\366\273\3104_\222\003Qyp\246\337\313\365\231My\315N\274W\237CNk.+\030\370js\214\272\3055\3579jA\036\317q\250\242\262\206\007[:\311\341\357?e\004\200G2Dp\225N1gjt[\020Eu\352\260\237\320\3465\376N\237\213\314+\222E[n%`\205F\315\321\252\260vf\223w\226\276\203\2768\266$N&\013\314\355zV\032\340\351Z\306d\255Lz\000HD/\271@\273\023>\276\025x\235\205\201J*W\336\325\031C\332\333\312[G\206\203\013?\266\rvxsy\"^\261\200\037\317\276\321?V\020\230+\225\207\241\037\235d\024`9,\263\000U.\344\365\263\016W\304\221A\000\234?\350\245\337\352\366\377\310\360\255mR\250\027\253\233a\374\022Q5\344%\375\257\252j\20690\202\005\3170\202\003\267\240\003\002\001\002\002\024\b\026_\212L\245\354\000\311\223@\337\304\306\256#\270\034Z\2440\r\006\t*\206H\206\367\r\001\001\013\005\0000o1\0130\t\006\003U\004\006\023\002HK1\0220\020\006\003U\004\b\023\tHong Kong1\0220\020\006\003U\004\007\023\tHong Kong1\0260\024\006\003U\004\n\023\rHongkong Post1 0\036\006\003U\004\003\023\027Hongkong Post Root CA 30\036\027\r170603022946Z\027\r420603022946Z0o1\0130\t\006\003U\004\006\023\002HK1\0220\020\006\003U\004\b\023\tHong Kong1\0220\020\006\003U\004\007\023\tHong Kong1\0260\024\006\003U\004\n\023\rHongkong Post1 0\036\006\003U\004\003\023\027Hongkong Post Root CA 30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\263\210\327\352\316\017 N\276\346\326\003m\356Y\374\302W\337)h\241\203\016>h\307hX\234\034`K\211C\f\271\324\025\262\356\301Nu\351\265\247\357\345\3515\231\344\314\034\347K_\21530 3S\331\246\273\325>\023\216\351\037\207I\255P-P\312\030\276\001X\242\023p\226\273\211\210V\200\\\370\275,<\341LW\210\273\323\271\225\357\313\307\366\3321t(\246\346T\211\365A1\312\345&\032\315\202\340p\332;)\273\325\003\365\231\272U\365d\321`\016\263\211I\270\212/\005\322\204E(|\217hP\022x\374\013\265S\313\302\230\034\204\243\236\260\276#\244\332\334\310+\036\332nE\036\211\230\332\371\000.\006\351\f;p\325P%\210\231\313\315s`\367\325\3775g\305\241\274^\253\315J\270E\353\310h\036\r\r\024F\022\343\322db\212B\230\274\264\306\b\b\370\375\250Ld\234v\001\275/\251l3\017\330?(\270<i\001B\206~i\301\311\006\312\345zFe\351\302\326PA.?\267\344\355l\327\277&\001\021\242\026)Jk4\006\220\354\023\322\266\373jv\322<\355\360\326-\335\341\025\354\243\233/,\311>+\344i;\377r%\2616\206[\307\177k\213U\033J\305 a=\256\313P\341\b:\276\260\217cAS0\bY<\230\035w\272c\221z\312\020P`\277\360\327\274\225\207\217\227\305\376\227j\001\224\243|[\205\035*9:\320T\241\3219q\235\375!\371\265{\360\342\340\002\217n\226$%,\240\036,\250\304\211\247\357\355\231\006/\266\nLO\333\242\3147\032\257G\205-\212_\30444L\000\375\030\223g\023\3217\346H\264\213\006\305W{\031\206\ny\313\000\311R\257B\3777\217\341\243\036z=P\253c\006\347\025\265?\266E7\2247\261~\362H\303\177\305u\376\227\215E\217\032\247\032r(\032@\017\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\037\006\003U\035#\004\0300\026\200\024\027\235\315\036\213\3269+p\323\\\324\240\270\037\260\000\374\305a0\035\006\003U\035\016\004\026\004\024\027\235\315\036\213\3269+p\323\\\324\240\270\037\260\000\374\305a0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000V\325{n\346\"\001\322B\233\030\325\016\327f#\\\343\376\240\307\222\322\351\224\255K\242\306\354\022|t\325H\322Y\024\231\300\353\271\321\353\364H0[\255\247Ws\231\251\323\345\267\321.Y$X\334h..b\330j\344p\013- P \2442\225\321\000\230\273\323\375\3672\362I\256\306z\340G\276n\316\313\243r:-i]\313\310\350E9\324\372B\301\021Lw]\222\373j\377XD\345\353\201\236\257\240\231\255\276\251\001f\3138\035<\337C\037\364Mn\264\272\027F\374}\375\207\201yj\r3\017\372/\370\024\271\200\263]M\252\227\341\371\344\030\305\370\3258\214&<\375\362(\342\356ZI\210,\337y=\216\236\220<\275AJ:\335[\366\232\264\316?%0\1772}\242\003\224\320\334z\241R\336n\223\215\030&\375U\254\275\217\233\322\317\257\347\206,\313\037\to\243o\251\204\324s\277M\241t\033N#`\362\314\016\252\177\244\234L%\250\262f;8\377\331\2240\366r\204\276hU\020\017\306s,\026i\223\007\376\261E\355\273\242Uj\260\332\265J\002%'\205\327\267\267\206D\026\211l\200+>\227\251\234\325~UL\306\336E\020\034\352\351;\237\003S\356\356z\001\002\026x\324\350\302\276Fv\210\023?\"\273H\022\035R\000\264\002~!\032\036\234%\364\363=^\036\322\034\371\263-\266\3677\\\306\313!N\260\367\231G\030\205\301+\272U\256\006\352\320\007\262\334\253\320\202\226u\316\322P\376\231\347\317/\237\347v\321a*\373!\2731\320\252\237G\244\262\"\312\026:PW\304[Cg\305eb\003I\001\353C\331\330\370\236\255\317\261c\016E\364\240Z,\233-\305\246\300\255\250G\364'L8\r.\033I;R\364\350\210\203+T(\324\3625R\2642\203bid\f\221\234\237\227\352t\026\375\037\021\006\232\233\3640\202\005k0\202\003S\240\003\002\001\002\002\021\000\202\020\317\260\322@\343YDc\340\273c\202\213\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000O1\0130\t\006\003U\004\006\023\002US1)0'\006\003U\004\n\023 Internet Security Research Group1\0250\023\006\003U\004\003\023\fISRG Root X10\036\027\r150604110438Z\027\r350604110438Z0O1\0130\t\006\003U\004\006\023\002US1)0'\006\003U\004\n\023 Internet Security Research Group1\0250\023\006\003U\004\003\023\fISRG Root X10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\255\350$s\364\0247\363\233\236+W(\034\207\276\334\267\3378\220\214n<\346W\240x\367u\302\242\376\365jn\366\000O(\333\336h\206lD\223\266\261c\375\024\022k\277\037\322\3521\233!~\3213<\272H\365\335y\337\263\270\377\022\361!\232K\301\212\206qiJffl\217~<p\277\255)\"\006\363\344\300\346\200\256\342K\217\267\231~\224\003\237\323G\227|\231H#S\3508\256O\no\203.\321IW\214\200t\266\332/\3208\215{\003p!\033u\3620<\372\217\256\335\332c\253\353\026O\302\216\021K~\317\013\350\377\265w.\364\262{J\340L\022%\fp\215\003)\240\341S$\354\023\331\356\031\277\020\263J\214?\211\243aQ\336\254\207\007\224\364cq\354.\342o[\230\201\341\211\\4ylv\357;\220by\346\333\244\232/&\305\320\020\341\016\336\331\020\216\026\373\267\367\250\367\307\345\002\007\230\2176\b\225\347\3427\226\r6u\236\373\016r\261\035\233\274\003\371I\005\330\201\335\005\264*\326A\351\254\001v\225\n\017\330\337\325\275\022\0375/(\027l\322\230\301\250\tdwnG7\272\316\254Y^h\235\177r\326\211\305\006A)>Y>\335&\365$\311\021\247Z\243L@\037F\241\231\265\247:Qn\206;\236}r\247\022\005xY\355>Qx\025\013\003\217\215\320/\005\262>{J\034Ks\005\022\374\306\352\340P\023|C\223t\263\312t\347\216\037\001\b\3200\324[q6\264\007\272\30100\\H\267\202;\230\246}`\212\242\243)\202\314\272\275\203\004\033\242\203\003A\241\326\005\361\033\302\266\360\250|\206;F\250H*\210\334v\232v\277\037j\245=\031\217\3538\363d\336\310+\r\n(\377\367\333\342\025B\324\"\320']\341y\376\030\347p\210\255N\346\331\213:\306\335'Qn\377\274d\3653CO\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024y\264Y\346{\266\345\344\001s\200\b\210\310\032X\366\351\233n0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000U\037X\251\274\262\250P\320\f\261\330\032i ')\b\254au\\\212n\370\202\345i/\325\366VK\271\270s\020Y\323!\227~\347Lq\373\262\322`\2559\250\013\352\027!V\205\361P\016Y\353\316\340Y\351\272\311\025\357\206\235\217\204\200\366\344\351\221\220\334\027\233b\033E\360f\225\322|o\302\352;\357\037\317\313\326\256'\361\251\260\310\256\375}~\232\372\"\004\353\377\331\177\352\221+\"\261\027\016\217\362\2124[X\330\374\001\311T\271\270&\314\212\2103\211L-\204<\202\337\356\226W\005\272,\273\367\304\267\307N;\202\2761\310\"ss\222\321\302\200\24499\0203#\202L<\237\206\262U\230\035\276)\206\214\"\233\236\342k;W:\202pM\334\t\307\211\313\n\007Ml\350]\216\311\357\316\253\307\273\265+NE\326J\320&\314\345r\312\bj\245\225\343\025\241\367\244\355\311,_\245\373\377\254(\002.\276\327{\273\343q{\220\026\323\007^FS|7\007B\214\323\304\226\234\325\231\265*\340\225\032\200H\256L9\007\316\314G\244R\225+\272\270\373\255\3223S}\345\035Mm\325\241\261\307Bo\346@'5\\\243(\267\007\215\347\2153\220\347#\237\373P\234ylF\325\264\025\263\226n~\233\f\226:\270R-?\326[\341\373\b\302\204\376$\250\243\211\332\254j\341\030*\261\250Ca[\323\037\334;\215v\362-\350\215u\337\0273l=S\373{\313A_\377\334\242\320a8\341\226\270\254]\2137\327u\3253\300\231\021\256\235A\301ru\204\276\002AB_g$H\224\321\233'\276\007?\271\270O\201tQ\341z\267\355\235#\342\276\340\325(\004\023<1\003\236\335zl\217\306\007\030\306\177\336G\216?(\236\004\006\317\245T4w\275\354\211\233\351\027C\337[\333_\376\216\036W\242\315@\235~b\"\332\336\030'0\202\002\0330\202\001\241\240\003\002\001\002\002\020A\322\235\321r\352\356\247\200\301,l\351/\207R0\n\006\b*\206H\316=\004\003\0030O1\0130\t\006\003U\004\006\023\002US1)0'\006\003U\004\n\023 Internet Security Research Group1\0250\023\006\003U\004\003\023\fISRG Root X20\036\027\r200904000000Z\027\r400917160000Z0O1\0130\t\006\003U\004\006\023\002US1)0'\006\003U\004\n\023 Internet Security Research Group1\0250\023\006\003U\004\003\023\fISRG Root X20v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\315\233\325\237\200\203\n\354\tJ\363\026J>\\\317w\254\336g\005\r\035\007\266\334\026\373Z\213\024\333\342q`\304\272E\225\021\211\216\352\006\337\367*\026\034\244\271\305\3052\340\003\340\036\202\0308\213\327E\330\njn\346\000w\373\002Q}\"\330\nn\232[w\337\360\372A\3549\334u\312h\007\f\037\352\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024|B\226\256\336KH;\372\222\370\236\214\317m\213\251r7\2250\n\006\b*\206H\316=\004\003\003\003h\0000e\0020{yNFP\204\302D\207F\033Ep\377X\231\336\364\375\244\322U\246 -t\3264\274A\243P_\001'V\264\276'u\006\257\022.u\230\215\374\0021\000\213\365wl\324\310e\252\340\013,\356\024\235'7\244\371S\245Q\344)\203\327\370\2201[B\237\n\365\376\256\000h\347\214I\017\266o[[\025\362\3470\202\005`0\202\003H\240\003\002\001\002\002\020\n\001B\200\000\000\001E#\310D\265\000\000\000\0020\r\006\t*\206H\206\367\r\001\001\013\005\0000J1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tIdenTrust1'0%\006\003U\004\003\023\036IdenTrust Commercial Root CA 10\036\027\r140116181223Z\027\r340116181223Z0J1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tIdenTrust1'0%\006\003U\004\003\023\036IdenTrust Commercial Root CA 10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\247P\031\336?\231=\3243F\361oQa\202\262\251O\217g\211]\204\331S\335\f(\331\327\360\377\256\225Cr\231\371\265]|\212\301B\3411Pt\321\201\r|\315\233!\253C\342\254\255^\206n\363\t\212\037Z2\275\242\353\224\371\350\\\n\354\377\230\322\257q\263\264S\237N\207\357\222\274\275\354O20\210K\027^W\304S\302\366\002\227\215\331b+\277$\037b\215\337\303\270)KIx<\223`\210\"\374\231\3326\310\302\242\324,T\000g5ns\277\002X\360\244\335\345\260\242&z\312\3406\245\031\026\365\375\267\357\256?@\365mZ\004\375\3164\312$\334t#\033]3\023\022]\304\001%\3660\335\002]\237\340\325G\275\264\353\033\241\273II\330\237[\002\363\212\344$\220\344bOO\301\257\213\016t\027\250\321r\210jz\001I\314\264Fy\306\027\261\332\230\036\007Y\372u!\205e\335\220V\316\373\253\245`\235\304\235\371R\260\213\275\207\371\217+#\n#v;\3673\341\311\000\363i\371K\242\340N\274~\2239\204\007\367Dp~\376\007Z\345\261\254\321\030\314\3625\345II\b\312V\311=\373\017\030}\213;\301\023\302M\217\311O\0167\351\037\241\016j\337b.\3135\006Qy,\310%8\364\372K\247\211\\\234\322\343\r9\206Jt|\325Y\207\302?N\f\\R\364=\367R\202\361\352\243\254\375I4\032(\363A\210:\023\356\350\336\377\231\035_\272\313\350\036\362\271P`\3001\323s\345\357\276\240\3553\013t\276  \304gl\360\b\003zU\200\177FN\226\247\364\036>\341\366\330\t\3413d+c\3272^\237\371\300{\017xo\227\274\223\232\371\234\022\220xz\200\207\025\327rt\234Utx\261\272\341np\004\272O\240\272h\303{\3771\360s==\224*\261\013A\016\240\376M\210eky3\264\327\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\355D\031\300\323\360\006\213\356\244{\276B\347&T\310\2166v0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\r\256\2202\366\246K|Dv\031a\036'(\315^T\357%\274\343\b\220\371)\327\256h\b\341\224\000X\357..~SR\214\266\\\007\352\210\272\231\213P\224\327\202\200\337a\t\000\223\255\r\024\346\316\301\3627\224x\260_\234\263\242s\270\217\005\2238\315\215>\260\270\373\300\317\261\362\354--\033\314\354\252\232\263\252`\202\033-;\303\204=W\212\226\036\234u\270\3230\315`\b\203\220\323\216T\361Mf\300]t\003@\243\356\205~\302\037w\234\006\350\301\247\030]R\225\355\311\335%\236m\372\251\355\243:4\320Y{\332\355P\3635\277\355\353\024M1\307`\364\332\361\207\234\342H\342\306\3057\373\006\020\372uYf1G)\332v\232\034\351\202\256\357\232\271Q\367\210#\232i\225b<\345U\2006\327T\002\377\361\271]\316\324#o\330E\204J[e\357\211\f\335\024\247 \313\030\245%\264\r\371\001\360\242\322\364\000\310t\216\241*H\216e\333\023\304\342%\027}\353\276\207[\027 TQ\223JS\003\013\354]\3123\355b\375E\307/[\334X\240\2009\346\372\327\376\023\024\246\355=\224JBt\324\303wYs\315\217F\276U8\357\372\350\2212\352\227X\004\"\3368\303\314\274m\3113:j\ni?\240\310\352r\217\214c\206#\275m<\226\236\225\340IL\252\242\271*\033\2346\201x\355\303\350F\342&YDu\036\331u\211Q\315\020\204\235a`\313]\371\227\"M\216\230\346\343\177\366[\273\256\315\312J\201k^\013\363Q\341t+\351~'\247\331\231IN\370\245\200\333%\017\034cb\212\3113gk<\020\203\306\255\336\250\315\026\216\215\360\0077q\237\362\253\374A\365\301\213\354\0007]\t\345N\200\357\372\261\\8\006\245\033J\341\3348-<\334\253\037\220\032\325J\234\356\321pl\314\356\364W\370\030\272\204n\2070\202\005f0\202\003N\240\003\002\001\002\002\020\n\001B\200\000\000\001E#\317F|\000\000\000\0020\r\006\t*\206H\206\367\r\001\001\013\005\0000M1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tIdenTrust1*0(\006\003U\004\003\023!IdenTrust Public Sector Root CA 10\036\027\r140116175332Z\027\r340116175332Z0M1\0130\t\006\003U\004\006\023\002US1\0220\020\006\003U\004\n\023\tIdenTrust1*0(\006\003U\004\003\023!IdenTrust Public Sector Root CA 10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\266\"\224\374\244H\257\350Gk\n\373'v\344\362?\212;zJ,1*\214\215\260\251\3031k\250wv\204&\266\254\201B\r\b\353UX\273z\370\274e}\362\240m\213\250G\351bv\036\021\356\b\024\321\262D\026\364\352\320\372\036/^\333\313sA\256\274\000\260J+@\262\254\341;K\302-\235\344\241\233\354\032:\036\360\b\263\320\344$5\007\237\234\264\311Rm\333\007\312\217\265[\360\203\363O\307-\245\310\255\313\225 \2441(WXZ\344\215\033\232\253\236\r\f\362\n39\"9\n\227.\363Sw\271DE\375\204\3136 \201Y-\232omHHa\312L\337S\321\257R\274D\237\253/k\203r\357u\200\332\0063\033]\310\332c\306M\315\254f1\315\321\336>\207\0206\341\271\244z\357`P\262\313\312\246V\3407\257\2534\0239%\3509f\344\230z\252\022\230\234Yf\206>\255\361\260\312>\006\017{\360\021K7\240Dm{\313\250\214q\364\325\265\2216\314\360\025\306+\336Q\027\261\227LP=\261\225Y|\005}-!\325\000\277\001g\242^{\246\\\362\367\"\361\220\r\223\333\252DQf\314}v\003\353j\250*8\031\227v\rk\212a\371\274\366\356v\375p+\335)<\370\n\036[B\034\213V/U\033\034\241.\265\307\026\346\370\252<\222\216i\266\001\301\265\206\235\211\017\0138\224T\350\352\334\236=%\274S&\355\325\2539\252\305@LT\253\262\264\331\331\370\327r\333\034\274m\275e_\357\2105*f/\356\366\263e\3603\215|\230AiF\017C\034i\372\233\265\320aj\315\312K\331L\220F\253\025Y\241GT).\203(_\034\302\242\253r\027\000\006\216E\354\213\3423=\177\332\031D\344br\303\337\"\306\362V\324\335_\225r\355m_\367H\003[\375\305*\240\366s#\204\020\033\001\347\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\343q\340\236\330\247B\331\333q\221k\224\223\353\303\243\321\024\2430\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000G\372\335\n\260\021\2218\255M]\367\345\016\227T\031\202H\207T\214\252d\231\330Z\376\210\001\305X\245\231\261#T#\267j\035 W\345\001bA\027\323\t\333u\313nT\220u\376\032\237\201\n\302\335\327\367\t\320[r\025\344\036\tj=3\363!\232\346\025~\255Q\325\r\020\355}B\300\217\356\300\232\b\325A\326\\\016!in\200a\016\025\300\270\317\305I\022R\314\276:\314\324.8\005\3365\375\037o\270\200h\230=M\240\312@e\322s|\365\213\331\n\225?\330?#m\032\321*$\031\331\205\263\027\357xn\251X\321#\323\307\023\355r%\177]\261sp\320\177\006\227\t\204)\200a\035\372^\377s\254\240\343\211\270\034q\025\306\3361\177\022\334\341m\233\257\347\350\237uxL\253F;\232\316\277\005\030]M\025<\026\232\031P\004\232\262\232oe\213R_<X\004(%\300fa1~\271\340u\271\032\250\201\326r\027\263\305\00315\021xx\242\340\3510\214\177\200\337X\337<\272'\226\342\2004m\343\230\323d'\254H~(w\\\306%a%\370\205\fe\372\3042/\245\230\005\344\370\013g\026\026\306\202\2702\031\371\371\271y\334\037\315\353\257\253\016\335\033\333E\344z\347\002\342\225]\374i\360Sia\225uy\013^U\3468\034\224\251Y3\236\310qty\177Q\211\266\310j\2700\310j8\303n\236\3417\026\352\005bL[\022G\355\247\264\263XV\307I\363\177\022h\t1q\360m\370NG\373\326\205\356\305X@\031\244\035\247\371KC7\334hZO\317\353\302dt\336\264\025\331\364TT\032/\034\327\227qT\220\216\331 \235S+\177\253\217\342\3520\274P7\357\361G\265}|,\004\354h\235\264ID\020\364rK\034d\347\374\346k\220\335i}i\375\000V\245\267\254\266\255\267\312>\001\357\2340\202\005\3610\202\003\331\240\003\002\001\002\002\020\000\260\267Z\026H_\277\341\313\365\213\327\031\346}0\r\006\t*\206H\206\367\r\001\001\013\005\000081\0130\t\006\003U\004\006\023\002ES1\0240\022\006\003U\004\n\f\013IZENPE S.A.1\0230\021\006\003U\004\003\f\nIzenpe.com0\036\027\r071213130828Z\027\r371213082725Z081\0130\t\006\003U\004\006\023\002ES1\0240\022\006\003U\004\n\f\013IZENPE S.A.1\0230\021\006\003U\004\003\f\nIzenpe.com0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\311\323z\312\017\036\254\247\206\350\026ej\261\302\033E2q\225\331\376\020[\314\257\347\245y\001\217\211\303\312\362Uq\367w\276w\224\363r\244,D\330\236\222\233\024:\241\347$\220\n\nV\216\305\330&\224\341\331H\341->\332\nr\335\243\231\025\332\201\242\207\364{n&w\211X\255\326\353\f\262Azsnm\333zxA\351\b\210\022~\207.f\021clT\373<\235r\300\274.\377\302\267\335\rv\343:\327\367\264h\276\242\365\343\201n\301Fo]\215\340M\306TU\211\03231\n\261W\271\243\212\230\303\354;4\305\225Ai~u\302< \305a\272QG\240 \220\223\241\220K\363N|\205ET\232\321\005&A\260\265M\0353\276\304\003\310%|\301p\333;\364\t-T'H\254/\341\304\254>\310\313\222LS97#\354\323\001\371\340\tDMMd\300\341\rZ\207\"\274\255\033\243\376&\265\025\363\247\374\204\031\351\354\241\210\264Di\204\203\363\211\321t\006\251\314\013\326\302\336'\205P&\312\027\270\311z\207V,\032\001\036l\276\023\255\020\254\265$\3658\221\241\326K\332\361\273\322\336G\265\361\274\201\366Yk\317\031S\351\215\025\313J\313\251oD\345\033A\317\341\206\247\312\320j\237\274L\215\0063Z\242\205\345\2205\240b\\\026N\360\343\242\372\003\032\264,q\263X,\336{\013\333\032\017\353\336!\037\006w\006\003\260\311\357\231\374\300\271O\013\206(\376\322\271\352\343\332\245\303Gi\022\340\333\360\366\031\213\355{p\327\002\326\355\207\030(,\004$Lw\344H\212\032\306;\232\324\017\312\372u\322\001@Z\215y\277\213\317K\317\252\026\301\225\344\255L\212>\027\221\324\261b\345\202\345\200\004\244\003~\215\277\332\177\242\017\227O\f\323\r\373\327\321\345r~\034\310w\377[\232\017\267\256\005F\345\361\250\026\354G\244\027\002\003\001\000\001\243\201\3660\201\3630\201\260\006\003U\035\021\004\201\2500\201\245\201\017info@izenpe.com\244\201\2210\201\2161G0E\006\003U\004\n\f>IZENPE S.A. - CIF A01337260-RMerc.Vitoria-Gasteiz T1055 F62 S81C0A\006\003U\004\t\f:Avda del Mediterraneo Etorbidea 14 - 01010 Vitoria-Gasteiz0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\035\034e\016\250\362%{\264\221\317\344\261\261\346\275Utl\0050\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000x\246\f\026J\237L\210:\300\313\016\245\026}\237\271H_\030\217\rb6\366\315\031k\254\253\325\366\221}\256q\363?\263\016x\205\233\225\244'!GBJ|H:\365E|\263\f\216Qx\254\225\023\336\306\375}\270\032\220L\253\222\003\307\355B\001\316\017\330\261\372\242\222\341`m\256zk\t\252\306)\356hIg0\200$z1\0269[~\361\034.\335l\t\255\3621\301\202N\271\273\371\276\277*\205?\300@\243:Y\374YK<($\333\264\025u\256\r\210\272.s\300\275X\207\345B\362\353^\356\0360\"\231\3137\321\304!l\201\354\276m&\346\034\344B \236G\260\254\203Yp,5\326\25764\264\315;\3702\250\357\343x\211\373\215E,\332\234\270~@\034a\347>\242\222,K\362\315\372\230\266)\377\363\362{\251\037.\240\223W+\336\205\003\371i7\313\236xj\005\264\3051x\211\354z\247\205\341\271{<\336\276\036y\204\316\237p\016Y\3025.\220*1\331\344EzA\244.\023\2334\016f{I\253d\227\320F\303y\235rPc\246\230[\006\275Hm\3309\203p\3505\360\005\321\252\274\343\333\310\002\352|\375\202\332\302[R5\256\230:\255\2725\223#\247\037H\3355F\230\262\020h\344\2451\302\nX.\031\201\020\311Pu\374\352Z\026\316\021\327\356\357P\210-a\377?Bs\005\224C\325\216<N\001:\031\245\037FNw\320]\345\201\"!\207\376\224}\204\330\223\255\326hCH\262\333\353s$\347\221\177T\244\266\200>\235\243<Lr\302W\304\240\324\3148'\316\325\006\236\242H\331\351\237\316\202p6\223\232;\337\226!\343Y\267\f\332\2217\360\375YZ\263\231\310ilC&\0015c`U\211\003:u\330\272J\331T\377\356\336\200\330-\3218\325^-\013\230}>l\333\374&\210\3070\202\004\n0\202\002\362\240\003\002\001\002\002\t\000\302~C\004NG?\0310\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2021\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1'0%\006\003U\004\003\f\036Microsec e-Szigno Root CA 20091\0370\035\006\t*\206H\206\367\r\001\t\001\026\020info@e-szigno.hu0\036\027\r090616113018Z\027\r291230113018Z0\201\2021\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1'0%\006\003U\004\003\f\036Microsec e-Szigno Root CA 20091\0370\035\006\t*\206H\206\367\r\001\t\001\026\020info@e-szigno.hu0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\351\370\217\363c\255\332\206\330\247\340B\373\317\221\336\246&\370\231\245cp\255\233\256\3123@}m\226n\241\016D\356\341\023\235\224BR\232\275u\205t,\250\016\035\223\266\030\267\214,\250\317\373\\q\271\332\354\376\350~\217\344/\035\262\250u\207\330\267\241\345;\317\231JF\320\203\031}\300\241\022\034\225mJ\364\330\307\245M3.\2059@u~\024|\200\022\230P\307Ag\270\240\200aT\246lN\037\340\235\016\007\351\311\2723\347\376\300U(,\002\200\247\031\365\236\334US\003\227{\007H\377\231\3737\212$\304Y\314P\020c\216\252\251\032\260\204\032\206\371_\273\261Pn\244\321\n\314\325q~\037\247\033|\365Sn\"_\313+\346\324|]\256\326\302\306L\345\005\001\331\355W\374\301#y\374\372\310$\203\225\363\265jQ\001\320w\326\351\022\241\371\032\203\373\202\033\271\260\227\364v\0063CI\240\377\013\265\372\265\002\003\001\000\001\243\201\2000~0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\313\017\306\337BC\314=\313\265H#\241\032z\246*\2734h0\037\006\003U\035#\004\0300\026\200\024\313\017\306\337BC\314=\313\265H#\241\032z\246*\2734h0\033\006\003U\035\021\004\0240\022\201\020info@e-szigno.hu0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\311\321\016^.\325\314\263|>\313\374=\377\r(\225\223\004\310\277\332\315y\270C\220\360\244\276\357\362\357!\230\274\324\324]\006\366\356B\3540l\240\252\251\312\361\257\212\372?\013sj>\352.@~\037\256Tay\353.\b7\327#\363\214\237\276\035\261\341\244u\333\240\342T\024\261\272\034)\244\030\366\022\272\242\024\024\34315\310@\377\267\340\005vW\301\034Y\362\370\277\344\355%b\\\204\360~~\037\263\276\371\267!\021\314\003\001Vp\247\020\222\036\0334\201\036\255\234\032\303\004<\355\002a\326\036\006\363_:\207\362+\361E\207\345=\254\321\307W\204\275k\256\334\330\371\266\033bp\013=6\311B\3622\327za\346\322\333=\317\310\251\311\233\334\333XD\327o8\257\177x\323\243\255\032u\272\034\3016|\217\036m\034\303uF\2565\005\246\366\\=!\356V\360\311\202\"-zT\253p\303}\"e\202p\2260\202\002Y0\202\001\337\240\003\002\001\002\002\020f\362=\257\207\336\213\261J\352\fW1\001\302\3540\n\006\b*\206H\316=\004\003\0030e1\0130\t\006\003U\004\006\023\002US1\0360\034\006\003U\004\n\023\025Microsoft Corporation1604\006\003U\004\003\023-Microsoft ECC Root Certificate Authority 20170\036\027\r191218230645Z\027\r420718231604Z0e1\0130\t\006\003U\004\006\023\002US1\0360\034\006\003U\004\n\023\025Microsoft Corporation1604\006\003U\004\003\023-Microsoft ECC Root Certificate Authority 20170v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\324\274=\002BuA\023#\315\200\004\206\002Q/j\250\201b\013e\314\366\312\235\036oJfQ\242\003\331\235\221\372\266\026\261\214n\336|\315\333y\246/\316\273\316q/\345\245\253(\354c\004f\231\370\372\362\223\020\005\341\201(B\343\306h\364\346\033\204`J\211\257\355y\017;\316\361\366D\365\001x\300\243T0R0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\310\313\231rpR\f\370\346\276\262\004W)*\317B\020\35550\020\006\t+\006\001\004\001\2027\025\001\004\003\002\001\0000\n\006\b*\206H\316=\004\003\003\003h\0000e\0020X\362M\352\f\371_^\356`)\313:\362\333\3262\204\031?|\325/\302\261\314\223\256P\273\t2\306\306\355~\3116\224\022\344h\205\006\242\033\320/\0021\000\231\351\026\264\016\372VH\324\2440\026\221x\333T\214e\001\212\347Pf\3021\2679\272\270\032\"\007N\374kT\026 \377+\265\347L\fM\246Os0\202\005\2500\202\003\220\240\003\002\001\002\002\020\036\323\227\t_\330\264\263Gp\036\252\276\177E\2630\r\006\t*\206H\206\367\r\001\001\f\005\0000e1\0130\t\006\003U\004\006\023\002US1\0360\034\006\003U\004\n\023\025Microsoft Corporation1604\006\003U\004\003\023-Microsoft RSA Root Certificate Authority 20170\036\027\r191218225122Z\027\r420718230023Z0e1\0130\t\006\003U\004\006\023\002US1\0360\034\006\003U\004\n\023\025Microsoft Corporation1604\006\003U\004\003\023-Microsoft RSA Root Certificate Authority 20170\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\312[\276\2243\214)\225\221\026\n\225\275Gb\301\211\363\2316\337F\220\311\245\355xjoG\221h\370'gP3\035\241\246\373\340\345C\243\204\002W\001]\234H@\202S\020\274\277\307;h\220\266\202-\345\364e\320\314m\031\314\225\371{\254J\224\255\016\336KC\035\207\007\222\023\220\200\203d59\004\374\345\351l\263\266\037P\2248eP\\\027F\271\266\205\265\034\265\027\350\326E\235\330\262&\260\312\304pJ\256`\244\335\263\331\354\374;\325Wr\274?\310\311\262\336Kk\370#l\003\300\005\275\225\307\315s;f\200d\343\032\254.\371G\005\362\006\266\233s\365x3[\307\241\373'*\241\264\232\221\214\221\323:\202>v@\264\315RaQp(?\305\305Z\362\311\214I\273\024[M\310\377gML\022\226\255\365\376x\250\227\207\327\375^ \200\334\241K\"\373\324\211\255\272\316G\227GU{\217E\310g(\204\225\034h0\357\357I\3405{d\347\230\260\224\332M\205;>U\304(\257W\363\236\023\333F'\237\036\242^D\203\244\245\312\325\023\263K?\304\343\302\346\206a\244R0\271z Oo\0178S\3133\f\023+\217\326\232\275*\310-\261\034}KQ\312G\321H'r]\207\353\325E\346He\235\257R\220\272[\242\030eW\022\237h\271\324\025k\224\304i\"\230\3643\340\355\371Q\216AP\3114Ov\220\254\3748\301\330\341{\271\343\343\224\341Fi\313\016\nPk\023\272\254\0177Z\267\022\265\220\201\036V\256W\"\206\331\311\322\321\327Q\343\253;\306U\375\036\016\323t\n\321\332\252\352i\270\227(\217H\304\007\370RC:\364\312U5,\260\246j\300\234\371\362\201\341\022j\300E\331g\263\316\377#\242\211\nT\324\024\271*\250\327\354\371\253\315%X2y\217\220[\2309\304\b\006\301\254\177\016=\000\245\002\003\001\000\001\243T0R0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\t\313Y\177\206\262p\217\032\3039\343\300\331\351\277\273M\262#0\020\006\t+\006\001\004\001\2027\025\001\004\003\002\001\0000\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\254\257>]\302\021\226\211\216\243\347\222\326\227\025\270\023\242\246B.\002\315\026\005Y'\312 \350\272\270\350\032\354M\250\227V\256eC\261\217\000\233R\315U\315S9mbL\213\r[|.D\277\203\020\217\363S\202\200\303O:\307n\021?\346\343\026\221\204\373m\204\1774t\255\211\247\316\271\327\327\237\204d\222\276\225\241\255\tS3\335\356\n\352JQ\216oU\253\272\265\224F\256\214\177\330\242P%e`\200F\3333\004\256l\265\230tT%\334\223\344\370\343U\025=\270m\303\n\244\022\301i\205n\337d\361S\231\341Ju \235\225\017\344\326\334\003\361Y\030\350G\211\262WZ\224\266\251\330\027+\027I\345v\313\301V\231:7\261\377i,\221\221\223\341\337L\2437vM\241\237\370m\036\035\323\372\354\373\364E\035\023m\317\367Y\345\"'r+\206\363W\2730\355$M\334}V\273\243\263\3704y\211\301\340\362\002a\367\246\374\017\273\034\027\013\256A\331|\275'\243\375.:\321\223\224\261s\035$\213\257[ \211\255\267gfy\365:\306\246\2263\376S\222\310F\261\021\221\306\231\177\217\311\326f1 A\020\207-\f\326\301\2574\230\312d\203\373\023W\321\301\360<z\214\245\301\375\225!\240q\301\223gq\022\352\217\210\ni\031d\231#V\373\254*.p\276f\304\f\204\357\345\213\363\223\001\370j\220\223gK\262h\243\265b\217\351?\214z;^\017\347\214\270\306|\3577\375t\342\310O3r\341\2249m\275\022\257\276\fNp|\033o\215\2632\223sD\026m\350\364\367\340\225\200\217\226]8\244\364\253\336\n0\207\223\330M\000qbE'K:B\204[\177e\267g4R-\234\026k\252\250\330{\243BLq\307\f\312>\203\344\246\357\267\0010^Q\243y\365pi\246AD\017\206\260,\221\306=\352\256\017\2040\202\005\2420\202\003\212\240\003\002\001\002\002\024\001\2240\036\242\013\335\365\3053*\261CDq\370\326PM\r0\r\006\t*\206H\206\367\r\001\001\f\005\0000i1\0130\t\006\003U\004\006\023\002KR1&0$\006\003U\004\n\f\035NAVER BUSINESS PLATFORM Corp.1200\006\003U\004\003\f)NAVER Global Root Certification Authority0\036\027\r170818085842Z\027\r370818235959Z0i1\0130\t\006\003U\004\006\023\002KR1&0$\006\003U\004\n\f\035NAVER BUSINESS PLATFORM Corp.1200\006\003U\004\003\f)NAVER Global Root Certification Authority0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\266\324\361\223\\\265@\211\n\253\r\220[Pc\256\220\224t\027Er\326{eZ)K\247V\240K\270/Bu\351\331{$Z1e\253\027\027\3213:\331\021\334@6\207\337\307j\351&^Y\212w\343\350H\2341\026\372>\221\261\312\311\243\342\237\316!S\243\00260\313R\002\345\3322]\303\305\346\371\356\021\307\213\311D\036\204\223\030J\264\237\345\022di\320&\205b\001\266\311\002\035\276\203Q\273\\\332\370\255\025j\231\367\222T\3674[\351\277\352)\201\022\324S\221\226\263\221Z\335\376\220s(\3730F\265\312\b\007\307qr\311f\3234\227\366\214\364\030J\341\320=ZE\266i\247)\373#\316\210\330\022\234\000H\250\246\017\263;\222\215q\016t\305\213\310L\371\364\233\216\270<i\355o;P/X\355\304\260\320\034\033j\f\342\274D\252\330\315\024]\224xa\277\016n\332*\274/\f\013q\246\263\026?\234\346\371\314\237S5\342\003\240\240\030\277\273\361\276\364\326\214\207\rB\367\006\271\361m\355\004\224\250\376\266\323\006\306@a\337\235\235\363Tv\316S:\001\246\222A\354\004\243\217\r\242\325\t\312\326\313\232\361\357C]\300\253\245A\317\\Spp\311\210\246-\324kasP&\206a\016_\033\302+\342\214\325\273\235\301\003B\272\224\332_\251\260\312\314M\n\357Gi\003/\"\373\361(\316\277]Pe\250\220m\263t\260\b\307\254\250\321\353>\234\374]\032\203.+\313\265\363D\235:\247\027a\226\242q\323p\226\025M\267Ls\356\031\\\305[>A\376\254u`;\033c\316\000\335\332\b\220b\264\345-\356H\247k\027\231T\276\207J\343\251^\004L\353\020mT\326\357\361\350\362b\026\313\200k\355=\355\365\0370\245\256K\311\023\355\212\001\001\311\270QX\300f:\261fK\304\3251\002b\351t\204\f\333MF-\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\322\237\210\337\241\315,\275\354\365;\001\001\2233'\262\353`K0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\0002\312\200\263\235=T\006\335\322\322.\360\244\001!\013gH\312m\216\340\310\252\r\252\215!W\217\306>z\312\333Q\324R\263\324\226\204\245X`\177\345\013\216\037\365\334\n\025\201\345;\266\267\"/\t\234\023\026\261l\f5\bm\253cr\355\334\276\354\307W\3460 q\326\327\020\301\023U\001\214*C\344A\361\317:zS\222\316\242\003\005\r8\337\002\273\020.\331;\322\233z\300\241\246\370\2651\346\364u\311\271S\231uG\"Z\024\025\307x\033\266\235\351\f\370\033v\361\205\204\336\241\332\022\357\244\342\020\227zx\336\fQ\227\250!@\213\206\275\r\360^NK6\273; \037\212BV\341\013\032\277{\320\"C,D\214\373\345*\264l\034\034\272\224\340\023~!\346\232\302\313\305Bd\264\036\224{\b%\310q\314\207EW\205\323\237)b\"\203Q\227\000\030\227wj\230\222\311|`l\337l}J\344pL\302\236\270\035\367\3204\307\017\314\373\247\377\003\276\255p\220\332\013\335\310m\227_\232\177\t2A\375\315\242\314ZmL\362\252I\376f\370\351\3305\353\016(\036\356H/:\320y\t8|\246\"\202\223\225\320\003\276\276\002\240\005\335 \"\343o\035\2104`\306\346\n\271\tu\013\360\007\350i\2265\307\373#\201\21689\270E+Cx\242\321,\024\377\r(rr\225\233^\t\333\211D\230\252\241I\273qR\362\277\366\377'\2416\257\270\266w\210\335:\244m\2334\220\334\024]0\277\267\353\027\344\207\267q\320\241\327w\025\324B\327\362\3631\231]\233\335\026m?\352\006#\370F\242\"\355\223\366\335\232\346*\207\261\230T\361\"\367kE\343\342\216v\035\232\215\304\006\2156\267\024\363\235Ti\267\216<\325\244m\223\201\267\255\366\275d{\302\311h9\240\222\234\3154\206\221\220\372dQ\235\376\376\353\245\365u\336\211\367r0\202\004\0250\202\002\375\240\003\002\001\002\002\006IA,\344\000\0200\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2471\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0250\023\006\003U\004\n\f\fNetLock Kft.1705\006\003U\004\013\f.Tan\303\272s\303\255tv\303\241nykiad\303\263k (Certification Services)1503\006\003U\004\003\f,NetLock Arany (Class Gold) F\305\221tan\303\272s\303\255tv\303\241ny0\036\027\r081211150821Z\027\r281206150821Z0\201\2471\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0250\023\006\003U\004\n\f\fNetLock Kft.1705\006\003U\004\013\f.Tan\303\272s\303\255tv\303\241nykiad\303\263k (Certification Services)1503\006\003U\004\003\f,NetLock Arany (Class Gold) F\305\221tan\303\272s\303\255tv\303\241ny0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\304$^s\276Km\024\303\241\364\343\227\220n\3220E\036<\356g\331d\340\032\212\177\3120\312\203\343 \301\343\364:\323\224_\032|[m\2770O\204'\366\237\037I\274\306\231\n\220\362\017\365\177C\2047cQ\213z\245p\374zX\315\216\233\355\303Fl\204p]\332\363\001\220#\374N0\251~\341'c\347\355d<\240\270\3113c\376\026\220\377\260\270\375\327\250\300\300\224C\013\266\325Y\246\236V\320$\037py\257\3339T\reu\331\025A\224\001\257^\354\366\215\361\377\255d\376 \232\327\\\353\376\246\037\bd\243\213vU\255\036;(`.\207%\350\252\257\037\306dF \267p\177<\336H\333\226S\2679w\344\032\342\307\026\204v\227[/\273\031\025\205\370i\205\365\231\247\251\3624\247\251\266\246\003\374o\206=T|v\004\233k\371@]\0004\307.\231u\235\345\210\003\252M\370\003\322Bv\300\033\002\003\000\250\213\243E0C0\022\006\003U\035\023\001\001\377\004\b0\006\001\001\377\002\001\0040\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\314\372g\223\360\266\270\320\245\300\036\363S\375\214S\337\203\327\2260\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\253\177\356\034\026\251\234<Q\000\240\300\021\b\005\247\231\346o\001\210Tan\361\271\030\255J\255\376\201@#\224/\373u|/(Kb$\201\202\013\365a\361\034n\270a8\353\201\372b\241;Zb\323\224e\304\341\346m\202\370/%p\262!&\301rQ\037\214,\303\204\220\303Z\217\272\317\364\247e\245\353\230\321\373\005\262Fu\025#jo\205c0\200\360\325\236\037)\034\302l\260PY]\220[;\250\r0\317\277}\177\316\361\235\203\275\311Fn \246\371aQ\272!/{\276\245\025c\241\324\225\207\361\236\271\363\211\363=\205\270\270\333\276\265\271)\371\3327\005\000I\224\003\204D\347\277C1\317u\213%\321\364\246d\365\222\366\253\005\353=\351\245\0136b\332\314\006_6\213\266^1\270*\373^\366q\337D&\236\304\346\r\221\264.u\225\200QjK0\246\260b\241\223\361\233\330\316\304cu?YG\2610\202\00250\202\001\272\240\003\002\001\002\002\020#\371\303\3265\257\217(K\037\360T\352~\227\2350\n\006\b*\206H\316=\004\003\0030K1\0130\t\006\003U\004\006\023\002CH1\0310\027\006\003U\004\n\f\020OISTE Foundation1!0\037\006\003U\004\003\f\030OISTE Server Root ECC G10\036\027\r230531144228Z\027\r480524144227Z0K1\0130\t\006\003U\004\006\023\002CH1\0310\027\006\003U\004\n\f\020OISTE Foundation1!0\037\006\003U\004\003\f\030OISTE Server Root ECC G10v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\027/\372\022\274\254\030\363\n\364D\326vB\236\263\350\037\267y\251X\266\370e\321:!O\250\353\243\276\2442r\363\266\001\311+\375w\205nS\335\255\352\252.%\222\266\351!\021\250\257\265L\013\363\226`\232;\347\352\032x.\264=\345(\336\034\200\272\\n\r\333\031\245\343?\234*\270@K\335\346O\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\0247M\210e\317\374=\212\325\243\361I\300N\f\020oB\264\2340\035\006\003U\035\016\004\026\004\0247M\210e\317\374=\212\325\243\361I\300N\f\020oB\264\2340\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\251*0\035\320\302\237\220QQ@>\225T!\315\026f\367Sl\b\0269\320\022|\177c\033\337\3438\0009\331-S E\013\034`g1C%\355\0021\000\222\211\256\351\\b\203ba\371-W\253V\271\021\335%\276jNJ\032\202k\334\317\323\274J\263<\327.\233\333\370(i\274k-\3541\241:\343W0\202\005\2030\202\003k\240\003\002\001\002\002\020U\245\331g\224(\306\355\f\372'\335[\001M\0300\r\006\t*\206H\206\367\r\001\001\f\005\0000K1\0130\t\006\003U\004\006\023\002CH1\0310\027\006\003U\004\n\f\020OISTE Foundation1!0\037\006\003U\004\003\f\030OISTE Server Root RSA G10\036\027\r230531143716Z\027\r480524143715Z0K1\0130\t\006\003U\004\006\023\002CH1\0310\027\006\003U\004\n\f\020OISTE Foundation1!0\037\006\003U\004\003\f\030OISTE Server Root RSA G10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\252\256\364\253\202\317\373\3457\013\347\325\226\255\220\350K)\334U`\343\314\274\263\274-\222\271\344\243z\361\201\264\236rrC\337?\253\013&\264\356{\032i\373(\320r\\Jmi\231\360c\036\f\322\261\377\326\2144\320\356\333\254H\271\352\260\024\216\330\007\251$\230\335\351\t\276\250\"\033Y9\321'\207\334\034\315\370\373\263\353\351\223x\355\017\3167|&wn\241\330,!L\344\212O\307\023<n\307\325\023\227\262\250\333$i\203V\323i\313\202\022\273\235\033\362\3704\362\230+*\216\004g\366\343\207\241\035\255n\3166t\016^3;\313\333Q\227\224j\225<\316\030ZnK\306\374\007\217.\032\271J\367d4)\334\246\215P\341\215\213K\345H\033n.\200\020?\344\237\033e?\021\264\352Wi\237\264\000\353\205$\231$\365!\235\227\252\3734\177\002k\025\220\255\273\236Z\031\177\244\214\330\372m(\3748\307\343L\255j\316\331N\223\222\216\314\fg\277\013K\226\316fgSh\313\027\021\216Y\367\254\234\033\271\216hD\267\030\257\346\345\017e\334\225\t\260\223\022\265\037>\224\245\307\210u!\261\336\t$*L\342\274\354LgG\302)\210\271\n\272\371\301t\316\214\030&e\332\367o\306\214{h\\\013\356c\300^K\361N\314\237/\017\341\350\232z\223\361\340\310\333\277'\346e){6\3403\025s\362\235k\204\bh+6\007+'\314x\330j\207\016Gt\364\252\240\023]d~\364\333\024\256\373:\344/\301e\343\271z@l\360\006\267{(\233\327\341_8s\224\254\331p\223-\334\204\257F\034\242z,?\201&B\347\324\330\305l\204f\021\213wkT\034\243\265\330\020\360\256)\367g\b\210\027\\\270\227y\317\352+*\356X3\345m\351)\252e\001\r\202\023\354%\013],@r\025)\323\220,\367\032C\325j\360i\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\362\311\301\017\rc\000\273\354E\016J\037\265\261\2636\315\016\2150\035\006\003U\035\016\004\026\004\024\362\311\301\017\rc\000\273\354E\016J\037\265\261\2636\315\016\2150\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\0004gy\262:\306\345=\367#r\271\t\357\222\255'\037\240N\n\262\365\332\027\f\242\205\322~\222Q\375\025e\327\\kd\026\356\212E\312\fC6D5\331\177\376y:\034\350\306\344=kw\324!\020\343\366\363 N\251\276\211\363\034\234\251\337\2740:\027\3212C\320\252\212r\034Q(L\3356\310\344-g}\221\207\034\235\274\374\253(\226^a\\\270\"3\030H\026P\352\312/\351\245I\334\177<\244\031\2746\255\222\342\271\364K\325\353\b\255\347x\376\027\300]\207w\350gwO\000f\257\364\261\003:\276\022|A5\345\364\246\033G\213\313y\367\326\277\027nNe\360\370\332W\301\224\201\345zV\r\273F\177o\221\375}\346\027\344\201'\273\005\210V\335 \245\367\230-\221\031i1_\2330\362\231\255r@\226\314\330wf\233\264\325\016\262\020\376\024\252\303\200q\235=\215\350}\024lad\206F\246\327T\305\266\327\220\026F\245\205\312\236:\343\346\023\026\266\025#\314\251)R\375\000\306\366\220\216V\217\211\b\335\226\252\346\323j\251\2065\366\325ExBJF\374\003\310^\330f\366Ee$\264\276\207{U \235\367\235\265*\374\271b\031\313l;\257\323m8l\253{\246\036\215\374\351\236\376k\025\271\333\202\232\313\230\337s\241\220\240\240\305\340\350\001\250\243\024\234\310\301\232\254\025P3\215\355|*\213s\225@C&\374\201\244*_9\220\267'\313Qw\370\226\223\036\317\362w}\037F\223\242Y\036\225D\305-ud\260\326\371\340<i\352\004\265\034\013\342FDMC;\227Iq\021\275$\266\302\255rT\006\376k\030\371w\333),R\236mw{b\375\017M\216\230200q\022\326%5\343\237\370o\234\265\353j\033\255\352\020\323\226\026r\006!%\306L\274\217p\273\f\344^\"\203-\322\276\376\205[\264\344\2750\202\003\2650\202\002\235\240\003\002\001\002\002\020v\261 Rt\360\205\207F\263\370#\032\366\302\3000\r\006\t*\206H\206\367\r\001\001\013\005\0000m1\0130\t\006\003U\004\006\023\002CH1\0200\016\006\003U\004\n\023\007WISeKey1\"0 \006\003U\004\013\023\031OISTE Foundation Endorsed1(0&\006\003U\004\003\023\037OISTE WISeKey Global Root GB CA0\036\027\r141201150032Z\027\r391201151031Z0m1\0130\t\006\003U\004\006\023\002CH1\0200\016\006\003U\004\n\023\007WISeKey1\"0 \006\003U\004\013\023\031OISTE Foundation Endorsed1(0&\006\003U\004\003\023\037OISTE WISeKey Global Root GB CA0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\330\027\267\034J$*\326\227\261\312\342\036\373}8\357\230\365\2629\230N'\270\021]{\322%\224\210\202\025&j\0331\273\250[!!+\330\017N\237Z\361\261Z\344y\3262#+\341S\314\231E\\{O\255\274\277\207J\013K\227Z\250\366H\354}{\r\315!\006\337\236\025\375A\212H\267 \364\241z\033W\324]P\377\272g\330#\231\037\310?\343\336\377o[w\261kn\270\311d\367\341\312AF\016)q\320\271#\374\311\201_N\367o\337\277\204\255sd\273\267B\216i\366\324v\035~\235\247\270W\212Qgr\327\324\250\270\225T@s\003\366\352\364\353\376(Bw?\235#\033\262\266=\200\024\007L.O\367\325\n\026\r\275fC7~#Cy\303@\206\365L)\332\216\232\255\r\245\004\207\210\036\205\343\351S\325\233\310\213\003cx\353\340\031Jn\273/k3dX\223\255i\277\217\033\357\202H\307\002\003\001\000\001\243Q0O0\013\006\003U\035\017\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\0245\017\3106c^\342\243\354\371;f\025\316QR\343\221\232=0\020\006\t+\006\001\004\001\2027\025\001\004\003\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000@L\373\207\262\231\201\220~\235\305\260\260&\315\210{+2\215n\270!qX\227}\2567\024\257>\347\367\232\342}\366q\230\231\004\252Ctx\243\343Ia>s\214M\224\340\371q\304\266\026\016Sx\037\326\242\207/\0029\201)<\257\025\230!0\376(\220\000\214\321\341\313\372^\310\375\370\020F;\242xB\221\027tU\n\336PgMf\321\247\377\375\331\300\265\250\243\212\316f\365\017C\315\247+W{cFj\252.R\330\364\355\341m\255)\220xH\272\341#\252\243\211\354\265\253\226\300\264K\242\035\227\236z\362n@q\337h\361eM\316|\005\337Se\251\245\360\261\227\004p\025F\003\230\324\322\277T\264\240X}Ro\332V&b\324\330\333\2111o\034\360\"\302\323b\0345\315Li\025T\032\220\230\336\353\036_\312w\307\313\216=Ci\234\232X\320$;\337\033@\226~5\255\201\307Nq\272\210\0230\202\002i0\202\001\357\240\003\002\001\002\002\020!*V\f\256\332\f\253@E\277+\242-:\3520\n\006\b*\206H\316=\004\003\0030m1\0130\t\006\003U\004\006\023\002CH1\0200\016\006\003U\004\n\023\007WISeKey1\"0 \006\003U\004\013\023\031OISTE Foundation Endorsed1(0&\006\003U\004\003\023\037OISTE WISeKey Global Root GC CA0\036\027\r170509094834Z\027\r420509095833Z0m1\0130\t\006\003U\004\006\023\002CH1\0200\016\006\003U\004\n\023\007WISeKey1\"0 \006\003U\004\013\023\031OISTE Foundation Endorsed1(0&\006\003U\004\003\023\037OISTE WISeKey Global Root GC CA0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004L\351P\300\306\017r\030\274\330\361\272\263\211\342yJ\243\026\247kT$\333Q\377\352\364\t$\303\013\"\237\313j'\202\201\r\322\300\2571\344t\202n\312%\331\214u\235\361\333\320\232\242K!~\026\247c\220\3229\324\261\207x_\030\226\017P\03357\017j\306\334\331\023M\244\216\2207\346\275[1\221\243T0R0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024H\207\024\254\343\303\236\220`:\327\312\211\356\323\255\214\264Pf0\020\006\t+\006\001\004\001\2027\025\001\004\003\002\001\0000\n\006\b*\206H\316=\004\003\003\003h\0000e\0020&\307i[\334\325\347\262\347\310\f\214\214\303\335y\214\033c\325\311R\224NM\202Js\036\262\200\204\251%\300LZmI)`x\023\342~H\353d\0021\000\3334 2\b\377\232I\002\266\210\336\024\257]l\231q\215\032?\213\327\340\2426\206\034\007\202:vS\375\302\242\355\357{\260\200OX\017KS9\2750\202\005`0\202\003H\240\003\002\001\002\002\024xX_.\255,\031K\3437\00754\023(\265\226\324e\2230\r\006\t*\206H\206\367\r\001\001\013\005\0000H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 1 G30\036\027\r120112172744Z\027\r420112172744Z0H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 1 G30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\240\276P\020\216\351\362l@\264\004\234\205\2711\312\334-\344\021\251\004<\033U\301\347X0\035$\264\303\357\205\336\214,\341\301=\337\202\346O\255G\207l\354[I\301J\325\273\217\354\207\254\177\202\232\206\354=\003\231R\001\3225\236\254\332\360S\311f<\324\254\002\001\332$\323;\250\002F\257\244\034\343\370sXv\267\366\016\220\r\265\360\317\314\372\371\306L\345\303\2060\n\215\027~5\353\305\337\273\016\234\300\215\207\343\2108\205g\372>\307\253\340\023\234\005\030\230\317\223\365\261\222\264\374#\323\317\325\304'I\340\236<\233\b\243\213]*!\340\3749\252S\332}~\317\032\tS\274]\005\004\317\241J\217\213v\202\r\241\370\322\307\024w[\2206\007\201\233>\006\372R^c\305\246\000\376\245\351R\033R\265\2229r\003\tb\275\260`\026n\246\335%\302\003f\335\363\004\321@\342N\213\206\364o\345\203\240'\204^\004\301\365\220\2750=\304\357\250i\2748\233\244\244\226\321b\332i\300\001\226\256\313\304Q4\352\f\252\377!\216Y\217J\\\344a\232\247\322\351*x\215Q=:\025\356\242Y\216\251\\\336\305\371\220\"\345\210Eq\335\221\231lz\237==\230|^\366\276\026h\240^\256\013#\374Z\017\252\"v-\311\241\020\035\344\323D#\220\210\237\306*\346\327\365\232\263X\036/0\211\b\033T\242\265\230#\354\bw\034\225]a\321\313\211\234_\242J\221\232\357!\252I\026\b\250\275a(1\311t\255\205\366\331\305\261\213\321\345\0202M_\213 :<I\0373\205Y\r\333\313\tuCis\373kq}\360\337\304L}\306\243.\310\225y\313s\242\216NM$\373^\344\004\276r\033\246'-IZ\231z\327\\\t \267\177\224\271O\361\r\034^\210B\033\021\267\347\221\333\236l\364j\337\214\006\230\003\255\314(\357\245G\363S\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\243\227\326\363^\242\020\341\253E\237<\027d<\356\001p\234\3140\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\030\372[u\374>z\307_w\307\312\337\317_\303\022\304@]\3242\252\270j\327\325\025\025F\230#\245\346\220[\030\231L\343\255B\243\20216\210\315\351\373\304\004\226H\213\001\307\215\001\317[3\006\226Fft\035O\355\301\266\271\264\ra\314c~\327.w\214\226\034*#hk\205Wvp3\023\376\341O\246#w\030\372\032\214\350\275e\311\317?\364\311\027\334\353\307\274\300\004.-F/if\303\033\217\376\354>\323\312\224\277v\n%\r\251{\002\034\251\320;_\013\300\201:=d\341\277\247-N\275M\304\330)\306\"\030\320\305\254r\002\202?\252:\242:\"\2271\335\bc\303u\024\271`(-[h\340\026\251f\202#Q\365\353S\3301\233{\351\267\235K\353\210\026\317\371]8\212I0\217\355\361\353\031\364w\0321\030MgTl/oe\371\333=\354!\354^\364\364\213\312`eT\321qd\364\371\246\243\201363q\360\244x_N\255\203!\3364I\215\350Y\254\235\362vZ6\362\023\364\257\340\t\307a*l\367\340\235\256\273\206J(o.\356\264y\315\2203\303\263v\372\365\360l\235\001\220\372\236\220\366\234r\317G\332\303\037\3445 S\362T\321\337a\203\246\002\342%8\336\2052-^s\220R]B\304\316=K\341\371\031\204\035\325\242P\314A\373A\024\303\275\326\311Z\243cf\002\200\275\005:;G\234\354\000&L\365\210Q\277\250#\177\030\007\260\013\355\213&\241d\323aJ\353\\\237\336\263\257g\003\263\037\335m]ihi\253^:\354|i\274\307;\205N\236\025\271\264\025O\303\225zX\327\311l\351l\271\363)c^\264,\360-=\355Ze\340\251[@\302H\231\201m\236\037\006*<\022\264\213\017\233\242$\360\246\215\326z\340K\266d\226c\225\204\302J\315\034.$\2073`\345\3030\202\005`0\202\003H\240\003\002\001\002\002\024DW4$[\201\211\2335\362\316\270+;[\247&\360u(0\r\006\t*\206H\206\367\r\001\001\013\005\0000H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 2 G30\036\027\r120112185932Z\027\r420112185932Z0H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 2 G30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\241\256%\262\001\030\334W\210?F\353\371\257\342\353#q\342\232\321af!_\252\257'Q\345n\033\026\324-}P\260Sw\275x:`\342d\002\233|\206\233\326\032\216\255\377\037\025\177\325\225\036\022\313\346\024\204\004\301\3376\263\026\237\212\343\311\333\2304\316\3303\027(F\374\247\311\360\322\264\325M\trI\371\362\207\343\251\332}\241}k\262:%\251mRD\254\370\276n\373\334\246s\221\220a\246\003\024 \362\347\207\243\210\255\255\240\214\377\246\013%R%\347\026\001\325\313\2705\201\f\243;\360\341\341\374Z]\316\200qm\370I\253>;\272\270\327\200\001\373\245\353[\263\305^`*1\240\2577\350 :\237\2502,\f\314\t\035\323\236\216]\274L\230\356\305\032h{\354S\246\351\0245\243\337\315\200\237\fH\373\034\364\361\277J\270\372\325\214qJ\307\037\255\376A\232\263\203]\362\204V\357\245WC\316)\255\214\253U\277\304\373[\001\335#!\241X\000\216\303\320j\023\355\023\343\022+\200\334g\346\225\262\315\036\"n*\370A\324\362\312\024\007\215\212U\022\306i\365\270\206h/S^\260\322\252!\301\230\3460\343gU\307\233n\254\031\250U\246E\006\320#:\333\353e]*\021\021\360;O\312m\3644\304q\344\377\000Z\366\\\256#`\205s\361\344\020\261%\256\325\222\273\023\301\f\3409\332\2649W\265\2535\252r!;\2035\3471\337z!n\2702\b}\0352\221\025Jbr\317\343w\241\274\325\021\033v\001g\b\340A\013\303\353\025n\370\244\031\331\242\253\257\342'RV+\002\212,\024$\371\277B\002\277&\310\306\217\340n8}S-\345\355\230\263\225ch\177\3715\364\337\210\305`5\222\300|i\034a\225\026\320\353\336\013\257>\004\020EeXP8\257H\362Y\266\026\362<\r\220\002\306p.\001\255<\025\327\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\355\347ovZ\277`\354I[\306\245w\273r\026q\233\304=0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\221\337\200?C\t~q\302\367\353\263\210\217\341Q\262\274=u\371(]\310\274\231\233{]\252\345\312\341\n\367\350\262\323\237\335g1~\272\001\252\307jA;\220\324\b\\\262`j\220\360\310\316\003b\371\213\355\373n*\334\006M<)\017\211\026\212XLH\017\350\204a\352<r\246w\344B\256\210\243CXy~\256\312\245S\r\251=p\275 \031a\244l8\374C2\341\301G\377\370\354\361\021\"2\226\234\302\366[i\226{ \fCA\232[\366Y\031\210\336U\2107Q\013x\\\n\036\243B\375\307\235\210\017\300\362x\002$T\223\257\211\207\210\311J\200\035\352\320n>a.6\2735\016'\226\375f4;ars\361\026\\G\006TI\000zX\022\260\n\357\205\375\261\2703uj\223\034\022\346`^o\035\177\311\037#\313\204a\237\036\202D\371_\255bU$\232R\230\355Q\347\241~\227:\346/\037\021\332S\200,\205\236\2535\020\333\"_j\305^\227S\3622\002\t0\243X\360\r\001\325r\306\261|i{\303\3656E\314an^L\224\305^\256\350\016^\213\277\367\315\340\355\241\016\0333\356T\030\376\017\276\357~\204kC\343p\230\333]u\262\rY\007\205\025#9\326\361\337\251&\017\326H\307\263\246\"\36537Z\225G\237{\272\030\025o\377\326\024d\203I\322\ng!\333\0175c`(\"\343\261\225\203\315\205\246\335/\017\347gRn\273/\205|\365Js\347\305>\300\275!\022\005?\374\267\003I\002[\310%\346\342T8\365y\207\214\035S\262N\205{\0068\307,\370\370\260r\215%\345wR\364\003\034H\246P_\210 0n\362\202C\253=\227\204\347S\373!\301O\017\"\232\206\270Y*\366G=\031\210-\350\205\341\236\354\205\bj\261l4\311\035\354H+;x\355f\304\216yi\203\336\177\2140\202\005`0\202\003H\240\003\002\001\002\002\024.\365\233\002(\247\333z\377\325\243\251\356\275\003\240\317\022j\0350\r\006\t*\206H\206\367\r\001\001\013\005\0000H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 3 G30\036\027\r120112202632Z\027\r420112202632Z0H1\0130\t\006\003U\004\006\023\002BM1\0310\027\006\003U\004\n\023\020QuoVadis Limited1\0360\034\006\003U\004\003\023\025QuoVadis Root CA 3 G30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\263\313\016\020g\216\352\024\227\2472*\nV6\177hL\307\263o:#\024\221\377\031\177\245\312\254\356\263v\235z\351\213\033\253k1\333\372\013SL\257\305\245\032y<\212L\377\254\337%\336N\331\2022\013D\336\312\333\214\254\243n\026\203;\246dK2\211\373\026\0268~\353C\342\323tJ\302b\ns\n\335I\263W\322\260\n\205\235q<\336\243\313\3002\363\0019 C\0335\321S\263\261\356\305\223i\202>\026\265(F\241\336\352\211\t\355C\270\005F\212\206\365YG\276\033o\001!\020\271\375\251\322(\312\0209\t\312\0236\317\234\255\255@ty+\002?4\377\372 i}\323\356a\365\272\263\3470\3207#\206raE)HYhow\246.\201\276\007Mo\257\316\304E\023\221\024p\006\217\037\237\370\207i\261\016\357\303\211\031\353\352\034a\374zl\212\334\326\003\013\236&\272\022\335\324T9\253&\2433\352u\201\332-\315\017O\344\003\321\357\025\227\033k\220\305\002\220\223f\002!\261G\336\213\232J\200\271U\217\265\242/\300\3263g\332~\304\247\264\004D\353G\373\346X\271\367\f\360{+\261\300p)\303@b-;Hi\334#<H\353{\ty\251m\332\2500\230\317\200r\003\210\246[F\256ry|\b\003!e\256\267\341\034\245\261*\2421\336f\004\367\300t\350q\336\377=Y\314\226&\022\213\205\225W\032\253ku\013D=\021(<{a\267\342\217gO\345\354<L`\200iW8\036\001[\215U\350\307\337\300\314w#4Iu|\366\230\021\353-\336\355A.\024\005\002\177\340\376 \3535\347\021\254\"\316W=\336\3110m\020\003\205\315\361\377\214\026\265\301\262>\210l`\177\220O\225\367\366-\255\0019\007\004\372u\200}\277IP\355\357\311\304|\034\353\200~\333\266\320\335\023\376\311\323\234\327\262\227\251\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\306\027\320\274\250\352\002C\362\033\006\231]+\220 \271\327\234\3440\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\0004a\331V\265\022\207UM\335\24351F\273\244\007r\274_ab\350\245\373\0137\261<\266\263\372)\235\177\002\365\244\311\250\223\267zq(i\217s\341R\220\332\325\276:\345\267vjV\200!\337]\346\351:\236\345>\366\242i\307*\n\260\030G\334 p}R\243>Y|\301\272\311\310\025@a\312r\326p\254\322\267\360\034\344\206)\360\316\357hc\320\265 \212\025a\232~\206\230\264\311\302v\373\314\2720\026\314\243a\306t\023\345k\357\243\025\352\003\376\023\213d\344\323\301\322\350\204\373I\321\020Myf\353\252\375\364\2151\036p\024\255\334\336g\023L\201\025a\274\267\331\221wq\031\201`\273\360X\245\265\234\013\367\217\"U'\300K\001m;\231\r\324\035\233cg/\320\356\r\312f\274\224O\246\255\355\374\356c\254W?e%\317\262\206\217\320\b\377\270v\024n\336\345'\354\253x\265S\271\266?\350 \371\322\250\276aF\312\207\214\204\363\371\361\240h\233\"\036\201&\233\020\004\221q\300\006\037\334\240\323\271V\247\343\230-\177\203\235\337\214+\2342\2162\224\360\001<\"*\237C\302.\303\2309\0078{\374^\000B\037\3632&y\203\204\366\345\360\301Q\022\300\013\036\004#\fT\245L/I\305J\321\266n`\rk\374k\213\205$d\267\211\016\253%G[<\317~I\275\307\351\n\306\332\367~\016\027\b\323H\227\320q\222\360\0179>4j\034}\330\362\"\256\273i\3643\264\246HU\321\017\016&\350\354\266\013-\247\2055\315\375Y\310\237\321\315>Z)4\271=\204\316\261e\324Y\221\221Vu!\301w\236\371z\341`\235\323\255\004\030\364|\353^\223\217SJ\")\370H+>M\206\254[\177\313\006\231Y`\330Xe\225\215D\321\367\177~'\177}\256\200\365\007L\266>\234qT\231\004K\375X\371\230\3640\202\002L0\202\001\321\240\003\002\001\002\002\t\000\201z,\357\217#zD0\n\006\b*\206H\316=\004\003\0030Z1\0130\t\006\003U\004\006\023\002JP1&0$\006\003U\004\n\023\035SECOM Trust Systems Co., Ltd.1#0!\006\003U\004\003\023\032SECOM TLS ECC Root CA 20240\036\027\r240131055234Z\027\r490114055234Z0Z1\0130\t\006\003U\004\006\023\002JP1&0$\006\003U\004\n\023\035SECOM Trust Systems Co., Ltd.1#0!\006\003U\004\003\023\032SECOM TLS ECC Root CA 20240v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\354\334\3052\333\275w4\027H\320\265\331\366\233\223O\206\224._\212pwG\265\332f\211\321Q\335\264hX\2269\273n4\020\213Q\224\237\223\244\027\000Ny\0061\027\261t?4o2R\250\234^;.\366K\003+rY\006\000\260,\345a\353\351\360%t\357\262\217\335\022?\306Q\201\371\230\027h\243c0a0\035\006\003U\035\016\004\026\004\024;v\021{)t\342N\006LV\202@\320!/z\263\311\3250\037\006\003U\035#\004\0300\026\200\024;v\021{)t\342N\006LV\202@\320!/z\263\311\3250\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\335\342o\307\342\326\223\030\264\003\3432)A\345\356\177\037\353y\b\2751<\277\234g\232\023M\233\222\n:@\237[\373\027\365@\257\306\305\305\005\300\243\0021\000\253\001T\355@\bZ{\262L3>\367o\324E\030\345\257=\355a\213O\211[\371\270\361\024\005\262\227\314\003q\222]\300f\177\244\001\361\267P\t\3260\202\005\2320\202\003\202\240\003\002\001\002\002\t\000\356\2114\320\313\200\340\2620\r\006\t*\206H\206\367\r\001\001\f\005\0000Z1\0130\t\006\003U\004\006\023\002JP1&0$\006\003U\004\n\023\035SECOM Trust Systems Co., Ltd.1#0!\006\003U\004\003\023\032SECOM TLS RSA Root CA 20240\036\027\r240131051155Z\027\r490114051155Z0Z1\0130\t\006\003U\004\006\023\002JP1&0$\006\003U\004\n\023\035SECOM Trust Systems Co., Ltd.1#0!\006\003U\004\003\023\032SECOM TLS RSA Root CA 20240\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\3418\342\315L3\305\262'\253\304\361\327X\032\025\203d\345\363\276\337\214\273O#8\235\350tR\002\371$\206[$\322\323\317l\177\374\277\301\357_\271\233\245\372\234b+\355\336%\024\220F\2663\272\357\270W;?w\316G\026iD\346\335V\316\0020e\267\206\026\306W\034p\021\327\271\236\350\335\017\270G\352+\232\260]\035\342u\t5\004\033\313mA\262\210\227q\2739\226\033\234\177?\244\377\034\214\373\233\377I\003T\333\214\316\236\361\261TQ8\350\254B\336w|\312\t.V \241\346\333\270\312a:\243\002\2669\t\355\036\236|C\037.\237\024\001X\275e\242\321\237\276\204O\360\211\222Ov\346wn\272\347\302\340\026\255K\211\247\\Y\2617K\324]\275\"\217\320|;\360\374\202,P\022\305R\017\201\212\360U\221>\035\333U\337\372o7d\034bc\313mW#L\236\215Z&eF\321\254\347\315\273=\033\240\361\225\326\233u\361\361B\337\322\007@Ka\334\341jo\223C;r\376\003\326\315\2518\000\311H\021\230\211\370\271\310\003s\364b\374\251\267W\235ny\230\362\327\374\244\322\254\tU\247@UZ\302\267\236\2425\345\316\310K\363$\000\306\2004<\023S\335j\247-\360,\247\317\376;E\344\f\353k\305`\355<\301\304$\2569\227\376\327\254\212J5W\\\262i\376\204|\374\324\0279\232\033/q\276@\260u\271\265\344GS\242S\243\023A\366U\276\177\000\360\316\310!D\242H\230\032e\323-\320\024\227L\ng\2022\216A\306\317-#\206\226\227\021q?\030\227\004\274\216\225\314G!\215\240K\323q\t\322\037i\033\203\252x\203\262p\253\300\243p>M\267\255\311\373+\201\214\207\315M\032\357\372\224\214f\255\324\000*\326ue\214\312J\252\230\247=;\037\375\337G\337\321SQ\342K\355:s\3165\002\003\001\000\001\243c0a0\035\006\003U\035\016\004\026\004\024,\353r\022\216Xwd5\025V5\001W\007\251}\r6\3460\037\006\003U\035#\004\0300\026\200\024,\353r\022\216Xwd5\025V5\001W\007\251}\r6\3460\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\025\302\313\345\271&\237i\354\371\264S\321\376\024S\0074q\023#\f@]\327%p\225\213|\236\201\234\212\241\347;\206a:\217\035\2313\302\2403Y'\333\"Q\300U\307_\314\324[\331\301,@\326s\214.\023\302\353\225\232\241\031\223=\244\224\027\032a\263E\353\003%^\211\201\020gk\350\370\260\rL\357\"\035\226\362\364\260\007\305\\P\223E\245\223\017\2015W\337Q.\261sY\364\334\013\347\265\363HC\270\323)\250\341(\343\257\2451\345\277Z\370{\211\363\220\263\351\"+C\266\200|P\f\334l\225&\257\234+8W\271|\035\020\311\330\266\265\322\216\364\006\216\325/7\365[\303\001\276\375\025N|A\370\330\323\346\244\300n\021\205\207\321\257\247\200Z&\231\235Q\375\002\344!\017\351\326\320\225\3701Y\374\330\257\257rU>\235=\000~\030Q\032cM\3101\217\200p\020\254\372\211\265|\334kA{}\316\212\0370\023El\270o\244\321\377&\305\326te3|\326\316\327k\254\3016\271\301\250|,\035|\0254\r\333\374\317\035\211\257\004J\013\273% gOU4\262h\345\2004\221r-U\211\013\214\307\266J,s+\213\034P{\374\324\202\275\364\217u\rl{\027\003\025+\r\261\200Z~d\266\001\331\331\351A\n\352\302U\272\342\tGQ\302\2667\320C\262x\313K\027\231\371C\304\n\037Q\304~\026\001\302\242eo\234\251\242\214\232\023\366X\027\321\340\207\021\354\323\213\337i\245\327Wl\363\270aWP\231YaB$\007\002\211\326\031\317\240\231k\307\261\314z#?\324\201\345\021\364\376\375Jtp\"\262\250R\216\322e\375B\000\034\2048\361\351N\237\314+M\321Z\247\206\033\345\241\340\226c\0367\037\237\000\210C\226\345\225\177\024\316\354~\035L\365>HUQ0\260!\373\f\ne\372\233\367\211\314y0\202\002\2240\202\002\032\240\003\002\001\002\002\b,)\234[\026\355\005\2250\n\006\b*\206H\316=\004\003\0020\1771\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation1402\006\003U\004\003\f+SSL.com EV Root Certification Authority ECC0\036\027\r160212181523Z\027\r410212181523Z0\1771\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation1402\006\003U\004\003\f+SSL.com EV Root Certification Authority ECC0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\252\022G\220\230\033\373\357\303@\007\203 N\3610\202\242\006\321\362\222\206a\362\366!h\312\000\304\307\352C\000T\206\334\375\037\337\000\270Ab\\\334p\0262\336\037\231\324\314\305\007\310\b\037a\026\007Q=}\\\007S\34358\214\337\315\237\331.\rJ\266\031.ZpZ\006\355\276\360\241\260\312\320\t)\243c0a0\035\006\003U\035\016\004\026\004\024[\312^\345\336\322\201\252\315\250-dQ\266\331r\233\227\346O0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024[\312^\345\336\322\201\252\315\250-dQ\266\331r\233\227\346O0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\002\003h\0000e\0021\000\212\346@\2117\353\351\325\023\331\312\324k$\363\260=\207FX\032\354\261\337o\373V\272pk\3078\314\350\261\214O\017\367\361gv\016\203\320\036Q\217\0020=\366#(&L\306`\207\223&\233\2625\036\272\326\367<\321\034\316\372%<\246\032\201\025[\363\022\017l\356e\212\311\207\250\371\007\340b\232\214\\J0\202\005\3530\202\003\323\240\003\002\001\002\002\bV\266)\3154\274x\3660\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2021\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation1705\006\003U\004\003\f.SSL.com EV Root Certification Authority RSA R20\036\027\r170531181437Z\027\r420530181437Z0\201\2021\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation1705\006\003U\004\003\f.SSL.com EV Root Certification Authority RSA R20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\2176e@\341\326M\300\327\264\351F\332k\3523G\315L\371}}\276\275-=\360\333x\341\206\245\331\272\tWh\355W>\240\320\bA\203\347(A$\037\343r\025\320\001\032\373^p#\262\313\2379\343\317\305N\306\222m&\306{\273\263\332'\235\n\206\351\2017\005\376\360qq\354\303\034\351c\242\027\024\235\357\033g\323\205U\002\002\326I\311\314Z\341\261\367o2\237\311\324;\210A\250\234\275\313\253\333m{\t\037\242Lr\220\332+\b\374\317<T\316g\017\250\317]\226\031\013\304\343r\353\255\321}\035'\357\222\353\020\277[\353;\257\317\200\335\301\322\226\004[z~\244\251<8v\244b\216\2409^\352w\317]\000Y\217f,>\007\242\243\005&\021i\227\352\205\267\017\226\013K\310@\341P\272.\212\313\367\017\232\"\347\177\2327\023\315\362M\023k!\321\300\314\"\362\241F\366Di\234\312a5\007\000o\326a\b\021\352\272\270\366\351\263`\345M\271\354\237\024f\311WX\333\315\207i\370\212\206\022\003G\277f\023v\254w}4$\205\203\315\327\252\234\220\032\237!,\177x\267d\270\330\350\246\364x\263U\313\204\3222\304x\256\243\217a\335\316\bS\255\354\210\374\025\344\232\r\346\237\032w\316L\217\270\024\025=b\234\2068\006\000f\022\344YvZS\300\002\230\242\020+hD{\216y\3163Jv\252[\201\026\033\265\212\330\320\000{^b\264\t\326\206c\016\246\005\225I\272(\213\210\223\2624\034\330\244Un\267\034\320\336\231U;#\364\"\340\371)f&\354 Pw\333J\013\217\276\345\002`pA^\324\256P9\"\024&\313\262;stUG\007y\2019\2500\023D\345\004\212\256\226\023%B\017\271S\304\233\374\315\344\034\336<\372\253\326\006J\037g\246\2300\034\335,\333\334\030\225Wf\306\377\\\213V\365w\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\371`\273\324\343\3254\366\270\365\006\200%\247s\333Fi\250\2360\035\006\003U\035\016\004\026\004\024\371`\273\324\343\3254\366\270\365\006\200%\247s\333Fi\250\2360\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000V\263\216\313\n\235I\216\277\244\304\221\273f\027\005Q\230u\373\345P,z\236\361\024\372\253\323\212>\377\221)\217c\213\330\264\251T\001\r\276\223\206/\371Jm\307^\365W\371\312U\034\022\276G\0176\305\337j\267\333u\302G%\177\271\361c\370h-U\004\321\362\215\260\244\317\274<^\037x\347\245\240 p\260\004\305\267\367r\247\336\"\r\2753%F\214d\222&\343>.c\226\332\233\214=\370\030\t\327\003\314}\206\202\340\312\004\007QP\327\377\222\325\f\357\332\206\237\231\327\353\267\257h\3429&\224\272h\267\277\203\323\352zg=bg\256%\345r\350\342\344\354\256\022\366K+<\237\351\260@\3638T\263\375\267h\310\332\306\217Q<\262\373\221\334\034\347\233\235\341\267\rr\217\342\244\304\251x\371\353\024\254\306C\005\302e9(\030\002\303\202\262\235\005\276e\355\226_et<\373\t5.{\234\023\375\033\017]\307m\201:V\017\314;\341\257\002/\"\254F\312F<\240\034L\326D\264^.\\\025f\t\341&)\376\306Ra\272\261s\377\303\f\234\345lj\224?\024\312@\026\225\204\363Y\251\254_La\223m\321;\314\242\225\f\"\246ggD.\271\331\322\212A\263f\013Z\373}#\245\362\032\260\377\336\233\203\224.\321?\337\222\267\221\257\005;e\307\240l\261\315b\022\303\220\033\343%\3164\274owv\261\020\303\367\005\032\300\326\257tbH\027w\222i\220a\034\336\225\200tT\217\030\034\303\363\003\320\277\244Cu\206S\030z\n.\t\0346\237\221\375\202\212\"K\321\016P%\335\313\003\f\027\311\203\000\bN5M\212\213\355\360\002\224f,D\177\313\225'\226\027\255\t0\254\266q\027n\213\027\366\034\t\324-;\230\245q\323T\023\331`\363\365KfO\372\361\356 \022\215\264\254W\261Ec\241\254v\251\302\3730\202\002\2150\202\002\024\240\003\002\001\002\002\bu\346\337\313\301h[\2500\n\006\b*\206H\316=\004\003\0020|1\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation110/\006\003U\004\003\f(SSL.com Root Certification Authority ECC0\036\027\r160212181403Z\027\r410212181403Z0|1\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation110/\006\003U\004\003\f(SSL.com Root Certification Authority ECC0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004En\251P\304\246#6\236_(\215\027\313\226\"d?\334z\216\035\314\b\263\242q$\272\216I\271\004\033G\226X\253-\225\310\355\236\b5\310'\353\211\214SX\353b\212\376\360[\017k1RcA;\211\315\354\354\266\215\031\3234\007\334\273\306\006\177\302E\225\354\313\177\250#\340\t\351\201\372\363G\323\243c0a0\035\006\003U\035\016\004\026\004\024\202\321\205s0\3475\004\323\216\002\222\373\345\244\321\304!\350\3150\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\202\321\205s0\3475\004\323\216\002\222\373\345\244\321\304!\350\3150\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\002\003g\0000d\0020o\347\353Y\021\244`\317a\260\226{\355\005\371/\023\221\334\355\345\374Pk\021FF\263\034!\000b\273\276\303\347\350\315\007\231\371\r\013]r>\304\252\0020\037\274\272\013\3420$\373|m\200U\n\231>\200\r3\345f\243\263\243\273\245\325\213\217\t,\246]~\342\360\007\bhm\322|in_\337\345je0\202\005\3350\202\003\305\240\003\002\001\002\002\b{,\233\323\026\2002\2310\r\006\t*\206H\206\367\r\001\001\013\005\0000|1\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation110/\006\003U\004\003\f(SSL.com Root Certification Authority RSA0\036\027\r160212173939Z\027\r410212173939Z0|1\0130\t\006\003U\004\006\023\002US1\0160\f\006\003U\004\b\f\005Texas1\0200\016\006\003U\004\007\f\007Houston1\0300\026\006\003U\004\n\f\017SSL Corporation110/\006\003U\004\003\f(SSL.com Root Certification Authority RSA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\371\017\335\243+}\313\320*\376\354g\205\246\347.\033\272w\341\343\365\257\244\354\372J]\221\304WGk\030wkv\362\375\223\344=\017\302\026\236\013f\303V\224\236\027\203\205\316V\357\362\026\375\000b\365\"\tT\350e\027NA\271\340OF\227\252\033\310\270nb^i\261_\333*\002~\374l\312\363A\330\355\320\350\374?aH\355\260\003\024\035\020\016K\031\340\273N\354\206e\3776\363^g\002\013\235\206Ua\375z8\355\376\342\031\000\267o\241Pbut<\240\372\310%\222\264nz\"\307\370\036\241\343\262\335\2211\253+\035\004\377\245J\0047\351\205\2443+\375\342\326U4|\031\244Jh\307\262\250\323\267\312\241\223\210\353\301\227\274\214\371\035\331\"\204$t\307\004=j\251)\223\314\353\270[\341\376_%\2524X\310\301#T\235\033\230\021\3038\234~=\206l\245\017@\206|\002\364\\\002O(\313\256q\237\017:\3103\376\021%5\352\374\272\305`=\331|\030\325\262\251\323ux\003r\"\312:\303\037\357,\345.\251\372\236,\266QF\375\257\003\326\352`h\352\205\0266k\205\351\036\300\263\335\304$\334\200*\201Am\224>\310\340\311\201A\000\236^\277\177\305\b\230\242\030,B@\263\371o8'KN\200\364=\201G\340\210|\352\034\316\265u\\Q.\034+\177\032r(\347\000\265\321t\306\327\344\237\255\007\223\266S55\3747\344\303\366]\026\276!s\336\222\n\370\240cj\274\226\222j>\370\274eU\233\336\365\r\211&\004\374%\032\246%i\313\302m\312|\342Y_\227\254\353\357.\310\274\327\033Y<+\314\362\031\310\223k'c\031\317\374\351&\370\312q\233\177\223\3764g\204N\231\353\374\263x\t3p\272f\246v\355\033s\353\032\245\r\304\"\023 \224V\nN,lN\261\375\317\234\t\272\2423\355\207\002\003\001\000\001\243c0a0\035\006\003U\035\016\004\026\004\024\335\004\t\007\242\365z}RS\022\222\225\3568\200%\r\246Y0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\335\004\t\007\242\365z}RS\022\222\225\3568\200%\r\246Y0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000 \030\021\224)\373&\235\034\036\036pa\361\225r\223q$\255h\223X\2162\257\033\263p\003\374%+t\205\220=xj\364\271\213\245\227;\265\030\221\273\036\247\371@[\221\371U\231\257\036\021\320\\\035\247f\343\261\224\007\f29\246\352\033\260y\330\035\234pD\343\212\335\304\371\225\037\2128C?\001\205\245G\247=F\262\274\345\"h\367{\234\330,>\n!\310-3\254\277\305\201\2311t\301uq\305\276\261\360#E\364\235k\374\031c\235\243\274\004\306\030\013%\273S\211\017\263\200P\336E\356D\177\253\224xd\230\323\366(\335\207\330pet\373\016\271\023\353\247\017a\2512\226\314\336\273\355cL\030\273\251@\367\240Tn \210qu\030\352z\2644r\340#'w\\\266\220\352\206%@\253\3573\017\313\237\202\276\242 \373\366\265-\032\346\302\205\261t\017\373\310e\002\244R\001G\335I\"\301\277\330\353k\254~\336\354c3\025\267#\b\217\306\017\215AZ\335\216\305\271\217\345E?x\333\272\322\033@\261\376qM?\340\201\242\272^\264\354\025\340\223\335\b\037~\341U\231\013!\336\223\236\n\373\346\243I\27560\376\347w\262\240u\227\265-\201\210\027e \367\332\220\000\237\311R\3142\3125|\365=\017\330+\327\365&l\311\0064\226\026\352pY\0322yy\013\266\210\177\017RH=\277l\330\242D.\321N\267rX\323\211\023\225\376D\253\370\327\213\033n\234\274,\240[\325j\000\257_7\341\325\372\020\013\230\234\206\347&\217\316\360\354n\212W\013\200\343N\262\300\240ca\220\272Uh7tj\266\222\333\237\241\206\"\266e'\016\354\266\237B`\344g\302\265\332A\013\304\323\213a\033\274\372\037\221+\327D\007^\272)\254\331\305\351\357SHZ\353\200\361(X!\315\260\006U\373'?S\220p\251\004\036W'\2710\202\002:0\202\001\300\240\003\002\001\002\002\020\024\003\365\253\3737\213\027@[\342C\262\245\321\3040\n\006\b*\206H\316=\004\003\0030N1\0130\t\006\003U\004\006\023\002US1\0300\026\006\003U\004\n\f\017SSL Corporation1%0#\006\003U\004\003\f\034SSL.com TLS ECC Root CA 20220\036\027\r220825163348Z\027\r460819163347Z0N1\0130\t\006\003U\004\006\023\002US1\0300\026\006\003U\004\n\f\017SSL Corporation1%0#\006\003U\004\003\f\034SSL.com TLS ECC Root CA 20220v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004E)5s\372\302\270#\316\024}\250\261M\240[6\356*,S\303`\t5\262$f&i\300\263\225\326]\222@\031\016\306\245\023p\364\357\022Q(]\347\314\275\371<\205\301\317\224\220\311+\316\222BXYg\375\224'\020d\214O\004\261MI\344{O\233\365\347\b\370\003\210\367\247\303\222K\031T\201\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\211\217/\243\350+\240\024T{\363V\270&_g8\013\234\3200\035\006\003U\035\016\004\026\004\024\211\217/\243\350+\240\024T{\363V\270&_g8\013\234\3200\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020U\343\"V\351\327\222$XO\036\2242\017\f\0026\302\375\254t2N\341\373\034\200\210\243\314\373\327\353+\3777}\360\355\327\236uj5vRE\340\0021\000\307\215oB \217\276\266MY\355wM)\304  Ed\206:P\306\304\255-\223\365\030}r\355\251\317\304\254W6(\be\337<yf~\240\3520\202\005\2110\202\003q\240\003\002\001\002\002\020o\276\332\255s\275\b@\342\213M\276\324\367[\2210\r\006\t*\206H\206\367\r\001\001\013\005\0000N1\0130\t\006\003U\004\006\023\002US1\0300\026\006\003U\004\n\f\017SSL Corporation1%0#\006\003U\004\003\f\034SSL.com TLS RSA Root CA 20220\036\027\r220825163422Z\027\r460819163421Z0N1\0130\t\006\003U\004\006\023\002US1\0300\026\006\003U\004\n\f\017SSL Corporation1%0#\006\003U\004\003\f\034SSL.com TLS RSA Root CA 20220\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\320\244\trO@\210\022a>5#\236\356\366t\317/{X=\316<\r\020(\220/\227\367\214H\330\240\330%\261L\260\021L\027sP\320\"Jc\273\201\323)n\325\265\t>&\030\177\262\022\177\223\230\267\257\3606\277\362\356\030\236\234;R\305G\031]t\363df\325]\307h\264\277\033\034\006\243\274\217@#\266\036\306\204\275Q\304\0339\301\225\322)\354K\256{-\2779\375\264b\336\226{A\306\234\240\340\006r\373\360\007\227\t9\201t\257\3674Y\021W\n\302[\301$\3641s0\202\306\235\272\002\367>|D_\203\r\363\361\335 i\026\tP\342\324U\266\340\200rvnLG\267uUY\264St\331\224\306A\255X\2121f\017\036\242\033)@N/\337{\346\026,-\374\277\354\363\264\372\276\030\366\233I\324\356\005n\3314\363\234\361\354\001\213\321 \306\017\240\265\274\027NH{Q\302\374\351\\i7Gf\263h\370\025(\360\271\323\244\025\314ZO\272Rp\243\022E\335\306\272N\373\302\320\367\250R'mny\265\214\374{\214\301\026L\356\200\177\276\360v\276AS\0223\256Z8B\253\327\017>A\215v\0072\325\253\211\366Ng\331\261Bu#n\363\315B\262\374U\365S\207\027;\3003X\361R\322\371\200\244\360\350\360;\2138\314\244\306\220\177\017\234\375\213\321\243\317\332\203\247i\311P6\325\\\005\322\nAt\333c\0217\301\245\240\226K\036\214\026\022w\256\2244{\036\177\302f\000\344\252\203\352\212\220\255\3166DM\321Q\351\274\037\363j\005\375\300t\037%\031@Qn\352\202Q@\337\233\271\b*\006\002\325#\034\023\326\351\333\333\306\260z\313{'\233\373\340\325F$\355\020KcK\245\005\217\272\270\035+\246\372\221\342\222R\275\354\353g\227m\232-\237\2012\005g2\373H\b?\331%\270\004%/\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\373.7\356\343\204z'.\315\0315\2613|\377\324DB\2710\035\006\003U\035\016\004\026\004\024\373.7\356\343\204z'.\315\0315\2613|\377\324DB\2710\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\215\211m\204E\030\361O\263\240\357h\244\300\035\2540\274gf\260\232\315\266\253\"\031f\323;A\265\020\235\020\272rn)$ \034\001\231b\323\226\340\342\373\fB\327\341Z\304\226MT\315\217\312CS\375*\270\352\370e\312\001\302\255`h\006\2379\032Q\331\340\215&\371\013N\245S%z#\244\034\316\b\033\337G\210\262\255>\340'\207\213I\214\037\251GX{\226\362\210\035\030\256\263\321\246\n\224\372\333\323\3458\nky\0223\373JY7\026@\016\273\336\365\211\f\361l\323\367Qk^5\365\333\300&\352\022sN\251\221\220\246\027\303l/8\324\243r\224C,b\341N\\2=\275L}\031G\242\303I\347\226?\217\232\323;\344\021\330\213\003\334\366\266`U\030\246\201Q\363\341\250\025j\353\340\013\360\0241\326\271\214E:\250\020\330\360\271'\353\367\313z\357\005r\226\265\304\217\226s\304\350Vs\234\274iQc\274\357g\034C\032_w\031\037\030\370\034%)\371I\231)\266\222=\242\2037\261 \221\250\2330\351jl\264#\223e\004\253\021\363\016\035S$IS\035\241?\235H\222\021\342}\rO\365\327\275\242X>x\235\036\037+\376!\273\032\023\266\261(d\375\260\002\000\307l\200\242\275\026P \017r\201_\314\224\377\273\231\346\272\220\313\352\371\306\f\302\256\305\031\3163\241k\\\273~|4W\027\255\360?\256\315\352\257\231\354,T~\214\316.\022VH\357\027;?J^`\322\334t6\274\245Cc\313\017[\243\002V\t\236$,\341\206\201\214\376\253\027,\372\310\3422\032:\377\205\b\311\203\237\362JH\020Tw7\355\242\274@\276\344\020t\367\344[\273\271\363\211\371\217A\330\307\344P\2205\200>\034\270M\220\323\324\367\303\260\241~\204\312w\2221,\270\220\261\202ztN\233\023&\264\325PfTx\256`0\202\003r0\202\002Z\240\003\002\001\002\002\024>\212]\007\354U\3222\325\267\343\266_\001\353-\334\344\326\3440\r\006\t*\206H\206\367\r\001\001\013\005\0000Q1\0130\t\006\003U\004\006\023\002PL1(0&\006\003U\004\n\f\037Krajowa Izba Rozliczeniowa S.A.1\0300\026\006\003U\004\003\f\017SZAFIR ROOT CA20\036\027\r151019074330Z\027\r351019074330Z0Q1\0130\t\006\003U\004\006\023\002PL1(0&\006\003U\004\n\f\037Krajowa Izba Rozliczeniowa S.A.1\0300\026\006\003U\004\003\f\017SZAFIR ROOT CA20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\267\274>P\250K\315@\265\316a\347\226\312\264\241\332\f\"\260\372\265{v\000w\214\013\317}\250\206\314&Q\344 =\205\f\326X\343\347\364*\030\235\332\321\256&\356\353S\334\364\220\326\023J\f\220<\303\364\332\322\216\r\222:\334\261\261\3778\336\303\272-_\200\271\002\275J\235\033\017\264\303\302\301g\003\335\334\033\234=\263\260\336\000\036\2504G\273\232\353\376\013\024\2756\204\332\r \277\372[\313\251\026 \2559`\356/u\266\347\227\234\371>\375~MoM/\357\210\rj\372\335\361=n \245\240\022\264Mp\271\316\327r;\211\223\247\200\204\034'IrI\265\377;\225\236\301\314\310\001\354\350\016\212\n\226\347\263\246\207\345\326\371\005+\r\227@p<\272\254uZ\234\325M\235\002\n\322K\233fKF\007\027e\255\237l\210\000\334\"\211\340\341d\324g\2741ya<\273\312A\315\\j\000\310<8\216X\257\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024.\026\251J\030\265\313\314\365oP\363#_\370]\347\254\360\3100\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\265s\370\003\334Y[\035v\351\243*{\220(\262M\3003O\252\232\261\324\270\344'\377\251\226\231\316F\340m|L\2428\244\006p\360\364A\021\354?G\215?r\207\371;\375\244o+S\000\340\3779\271j\007\016\353\035\034\366\242r\220\313\202=\021\202\213\322\273\237*\257!\346c\206\235y\031\357\367\273\f5\220\303\212\355O\017\365\314\022\331\244>\273\240\374 \225_O&/\021#\203Nu\007\017\277\233\321\264\035\351\020\004\376\312`\217\242L\270\255\317\341\220\017\315\256\n\307]{\267P\322\324a\372\325\025\333\327\237\207QT\353\245\343\353\311\205\240% 7\373\216\316\f4\204\341<\201\262wNC\245\210_\206g\241=\346\264\\a\266>\333\376\267(\305\242\007\256\265\312\312\215*\022\357\227\355\3020\244\311*z\373\363M#\033\23134\240.\365\251\013?\324]\341\317\204\237\342\031\302_\212\326 \036\343s\2670\202\002:0\202\001\301\240\003\002\001\002\002\020B\362\314\332\033i7D_\025\376u(\020\270\3640\n\006\b*\206H\316=\004\003\0030_1\0130\t\006\003U\004\006\023\002GB1\0300\026\006\003U\004\n\023\017Sectigo Limited1604\006\003U\004\003\023-Sectigo Public Server Authentication Root E460\036\027\r210322000000Z\027\r460321235959Z0_1\0130\t\006\003U\004\006\023\002GB1\0300\026\006\003U\004\n\023\017Sectigo Limited1604\006\003U\004\003\023-Sectigo Public Server Authentication Root E460v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004v\372\231\251n \355\371\327w\343\007;\250\333=_8\350\253U\246VO\326H\352\354\177-\252\303\262\305y\354\231a\177\020y\307\002Z\371\0047\36545+w\316\177 \217R\243\000\211\354\325\247\242m[\343K\222\223\240\200\365\001\224\334\360h\007\036\315\356\376%R\265 C\034\033\376\353\031\316C\243\243B0@0\035\006\003U\035\016\004\026\004\024\321\"\332LY\361K_&8\252\235\326\356\353\r\303\373\251a0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003g\0000d\0020'\356\244Z\250!\273\351G\227\224\211\245t myO\310\275\223^X\030\373-\032\000j\311\270=\320\244ODG\224\001V\242\3703%\fB\337\252\0020\035\352\341.\210.\341\371\247\035\0022N\362\237lUt\343\256\256\373\245\032\356\355\322\374\302\003\021\353E\\`\020=\\\177\231\003[mTH\001\212s0\202\005\2120\202\003r\240\003\002\001\002\002\020u\215\375\213\256|\007\000\372\251%\247\341\307\255\0240\r\006\t*\206H\206\367\r\001\001\f\005\0000_1\0130\t\006\003U\004\006\023\002GB1\0300\026\006\003U\004\n\023\017Sectigo Limited1604\006\003U\004\003\023-Sectigo Public Server Authentication Root R460\036\027\r210322000000Z\027\r460321235959Z0_1\0130\t\006\003U\004\006\023\002GB1\0300\026\006\003U\004\n\023\017Sectigo Limited1604\006\003U\004\003\023-Sectigo Public Server Authentication Root R460\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\223\276\3256Ru\330\001#\240\034GBI\356c\266\267!\375\304\225\325H+&|\024S\020\332y\375+\267-\244\324,\372\3522\335I\302\271\275\017H={Z\230T\257\236]1tO\007\374P!\335\244\317hO\033\022cm%\231L*\231\363H0a\372\201|\036\247\bJ\334>+\034\037\030Lq\2525\214\255\370n\350;J\331\345\224\002\326\211\204\023\252m\310O3\314P\2267\2223\334_\210\347\237T\331H\360\230C\326f\375\237\0278C\305\001Q\013\327\343#\017\024][\024\347K\276\335\364\310\332\0037\321\3269\241!Q0\203\260m\3270N\226[\221\360p$\253\277E\201dC\r\275!:/<\351\236\r\313 \265B'\314\332o\233\356d0\2209\315\223e\201!1\265#P37\"\3438\355\37010\314E\376b\371\321]2yB\207\337j\314V\031@M\316\252\273\371\265vI\224\361'\370\221\245\203\345\006\263c\016\200\334\340\022U\200\246;f\2649\207-\310\360\320\321\024\351\344\rM\016\366]Wr\305;\034GV\235\342\325\373\201a\214\314M\200\2204[\267\327\024u\334\330\004H\237\300\301(\210\264\351\034\312\247\261\361V\267{ILY\345 \025\250\204\002)\3728\224i\232I\006\217\315\037y\024\027\022\f\203z\336\037\261\227\356\371\227x(\244\310D\222\351}&\005\246Xr\233y\023\330\021_\256\3058b4h\262\2060\216\370\220a\2362l\365\0076\315\242Ln\354\2126\355\362\346\231\025Dp\303|\274\2349\300\264\341k\367\203%#W\331\022\200\345I\360u\017\357\215\353\034\233T(\264!<\374|\n\377\357{ku\377\213\035\240\031\005\253\372\370+\201B\3508\272\273\373\252\375=\340\363\312\337N\227\227)\355\363\030V\351\245\226\254\275\303\220\230\262\340\371\242\324\246GC|m\317\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024VsXd\225\371\222\032\260\022*\004by\241@\025\210!I0\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000/\\\231<\374\006^\214\224.p\352\32221\215\264\360Q\325\274\n\363d\237\007^\325\301shdz\242\271\016\350\371]\205-\2507E\252(\364\226\005P`\251I~\237\342\2316)\023DGj\235U <\330\233\361\0032\272\332@\241s\352\203\241\267D\246\016\231\001\233\344\274\177\276\023\224~\312\246\036v\2006=\204\006\2133&em\312~\236\376\037\214X8{\032\203\261\017\274\027\021\273\346\006\314c\372\201\362\201L\332\013\020k\241\372\325(\245\317\006@\026\377{}\030^9\022\244S\236~2B\020\246!\221\251\034N\027|\204\274\237\214\321\350\337\346Q\2716G?\220\271\307\274\002\334[\034O\016H\301%\203\234\n?\236\261\0033\022\032'\254\367\"l$\321\001A\370X\003\376%h\"\037\232Z<|l\236uH\363\201\361fgnL\202\300\356\272W\016\030\357.\232\367\022\330\240k\351\005\245\241\351h\370\274L?\022\036E\350R\300\243\277\022'y\271\3141<\303\366:\"\026\003\240\311\217f\244[\242M\326\201%\006\351v\244\000\n>\313\3155\233\340\3418\313`S\206(BA\034DW\350\250\255\253E\343%\020\274\333>eA\373\033\246\227\017\353\271ty\371\036\274\035W\rG\257\303/\237\207F\247\353&Z\017Vc\265b`n\000\373\343'\021\"\347\376\231\2174\365\271\350\303\221r\275\330\303\036\271.\362\221DQ\320W\315\f4\325H!\277\333\023\361f%CR\322p\"6\315\237\304\034u \255crc\006\017\016'\316\322j\r\274\2659\032\351\321vz\321\\\344\347II-U7h\360\032:\230>T\027\207T\351\246'P\211{ /?\377\277\241\213JG\230\377+{I>\303)F`\030B\2533)\272\300)\271\023\211\323\210\2129A;\311\375\246\355\037\364`c\337\322-U\001\2130\202\005r0\202\003Z\240\003\002\001\002\002\024d\333Z\f N\350\327)w\310P'\242Z'\335-\362\3130\r\006\t*\206H\206\367\r\001\001\f\005\0000Q1\0130\t\006\003U\004\006\023\002JP1#0!\006\003U\004\n\023\032Cybertrust Japan Co., Ltd.1\0350\033\006\003U\004\003\023\024SecureSign Root CA140\036\027\r200408070619Z\027\r450408070619Z0Q1\0130\t\006\003U\004\006\023\002JP1#0!\006\003U\004\n\023\032Cybertrust Japan Co., Ltd.1\0350\033\006\003U\004\003\023\024SecureSign Root CA140\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\305\322z\241\326\212\277\0261\320\230\321:\224\374Z\270n\"\301b\367\247\n'\357P\366.\261\236h\022\360l$c9\361\360\337\020\306\336\267R \325R[B\231\236\363\240\276R\037_\314gm\247.P\242\301\227\215\266\370\225\365\260\272\334\235\340\276\313\337\3678\362G\365\246\232\222\225*bYP\013\242\2615\347e\262a\262\352\222qi\344)\360O\201\201\004<\262\245[\324\305\250Yg{U\034I\253z\235\302\347sM\357\315\t\302\304W\022\333\001\016#y\t\007;\242\350\374\212\317\217\300F$\2348'\340\203\235\033\240\277x\025\020\353\206N\nZ\375\337\332,\202~\356\312\366)\341\372q\241\367\210h\234\234\360\215\276\017I\221\330\352:\371\375\320hq\333\351\265+N\202\222of\037\340\360\334L\354\312\321\352\272t\006\371\263\204\220\224\321_\216s\031\020]\002\345p\245\300\020\320\020|o\305XI\264\260n\232\332}\225\365\314\332\002\257\270,}y\217\276C\361\371((\215\tC\370\b\335k\310\213,$\261\215R\007\275x\233\313\312h\262\244\335\fLy`\306\231\321\223\3610\032\007\323\256\"\302\352\316\361\204\t\314\340\024n\177?~\322\202\205\254\334\251\026N\205\240`\313\366\234\327\310\263\216\355\306\233\230u\rU\350_\345\225\213\002\244\256C)(\021\244\346\0220\001Kuk\036f\235y/\245v/\035@\264m\311}y\b\354\321j\266]*\262\245f\275k\205\364tV\303\365\347uR(,\245\377fG\245\324\376\376\236T\277e~\001\3260\217\2456\234\242P\034\3568\200\001H\306\307t\364\306\254\303@I\026at,\257\214o5\355{\030\000[6<\234P\r\312\2223\020\361&Im\337u$7\202\"\327\350\226\375\025K\002\226>\007r\225~\253=L.\327\312\360\337\340X?-/\004\2328\243\001\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\006\223\243\n^(i7\252a\035\353\353\374-o#\344\363\2400\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\226\200r\t\006~\234\314\223\004\026\273\240:\215\222N\267\021\032\nqq\020\315\004\255\177\245EP\020fNJA\242\003\331\021Oz7\271K\342\306\2172fu%\373\353\316?\003)&\215\270\026\035\366\0373nH\346\350\370W\262\033y\337;\207\n\342d\272\000\312l\357~\320#\353x\217\377d\23347\2375e\242\244\000=\022#\226X]\312c\207\306\243\007\210M\347iv\212S\315\361O\354B\362\223\343\231\2447<\207\270b\333\360\354\0377?7_C\314Q\235\265\360\227\302\267\205jh\013D\036\345Q\356\223\316Kn\206\301\322\f$Y6\032\237,\221\217\343\030\333\224\225\n\355\221\252\016\231\334\226S\343a\203\306\026\272#\272\334\335~\032\306{B\266\331Z\005\334\232_\325\337\270\332G}\3328\333\2549\325\036kl*\027\214a\315\261mr\001\303\303 \000bh\0261\325v\252\206\273\016\252\236\306\371\360\331\370\r!\002\344\305(\026Y\021\271\331is*\222x\270\222W\233\b\362:\345/\225\260X\267k \024m\024\357\n\274~\330U\330\210\332/\372\031\245\373\213\340\1779\365r+\205\304,\254\357\031E\222L\263a\007\334M\037n\322\201\023\\\232\363\022g\203\317\233?\213\237\235\244\271\250\226\003z\305\356 \3363\332/\236\032zt\036\341\356\314Z:\004\335\263\032\004\250\024c\254\267G\022\203\232l\365\346\351\025\025\221\032\204\031\016\224D\347\022\216%[\200g\031\334c\223\020\013e.\212\372\t\232N\332\206(}\252a5\330\016\247(\032\273R\340x\370l\272l\260n\271\207^\351\23157\361=d+\251\2404\223\317c/\325\201\337\256c'\245\036N\215\334)xY\370\371\241 \214\247&@n\202r\315x\262\310\217<\036s\347\301\037\277\317\316\245*\233\333Dd2\240\273\177\\%\023H\265\177\2220\202\002#0\202\001\251\240\003\002\001\002\002\024\026\025\307\303\330I\247\276i\f\212\210\355\360p\371\335\267>\2070\n\006\b*\206H\316=\004\003\0030Q1\0130\t\006\003U\004\006\023\002JP1#0!\006\003U\004\n\023\032Cybertrust Japan Co., Ltd.1\0350\033\006\003U\004\003\023\024SecureSign Root CA150\036\027\r200408083256Z\027\r450408083256Z0Q1\0130\t\006\003U\004\006\023\002JP1#0!\006\003U\004\n\023\032Cybertrust Japan Co., Ltd.1\0350\033\006\003U\004\003\023\024SecureSign Root CA150v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\013Pt\215d2\231\231\263\322`\b\270\"\216Ft,x\300+D-m_\035\311\256KR \203=\270\024mS\207`\236_l\205\333\006\024\225\340\307(\377\235_\344\252\361\263\213m\355O/K\311J\224\221du\376\001\354\301\330\353z\224xV\030C_k\201\313\366\274\332\264\f\266)\223\bi\217\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\353A\310\256\374\325\236QH\365\275\213\364\207 \223A+\323\3640\n\006\b*\206H\316=\004\003\003\003h\0000e\0021\000\331.\211~^N\244\021\007\275Y\302\007\336\25328S*FD\006\027z\316Q\351\340\377f-\tN\340O\364\005\321\205\3665`\334\365r\263F}\0020D\230F\032\202\205\036ai\211K\007Kf\265\236\252\272\240\036A\331\001t:nE:\211\200\031{2\230Uc\253\353cn\223m\253\033\t`1N0\202\00280\202\001\276\240\003\002\001\002\002\t\000\326]\233\263x\201.\3530\n\006\b*\206H\316=\004\003\0030a1\0130\t\006\003U\004\006\023\002JP1%0#\006\003U\004\n\023\034SECOM Trust Systems CO.,LTD.1+0)\006\003U\004\003\023\"Security Communication ECC RootCA10\036\027\r160616051528Z\027\r380118051528Z0a1\0130\t\006\003U\004\006\023\002JP1%0#\006\003U\004\n\023\034SECOM Trust Systems CO.,LTD.1+0)\006\003U\004\003\023\"Security Communication ECC RootCA10v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\244\245o`\003\003\303\2751\364\323\027\234+\204u\254\345\375=Wn\327c\277\346\004\211\222\216\201\234\343\351Gn\312\220\022\310\023\340\247\235\367et\037l\020\262\350\344\351\357m\2052\231D\261^\375\314v\020\330[\275\242\306\371\326B\344Wv\334\220\3025\251K\210<\022Gm\\\377IO\032JP\261\243B0@0\035\006\003U\035\016\004\026\004\024\206\034\347\376-\245J\213\b\376(\021\372\276\243f\370`Y/0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003h\0000e\0020\025]B=\374\266\356\367;\2616\350\236\366\304F(I3\320XC*c)\314M\261\264z\242\271\r8\245]H*\375\313\262s]\243\210\b\307\f\0021\000\300\253-\016m\355\030\242\333S\351%\333U\b\340P\314\337Da\026\202\253I\260\262\201\354s\207x\264L\262b\033\022\372\026M%Kc\275\0367\3310\202\003w0\202\002_\240\003\002\001\002\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000]1\0130\t\006\003U\004\006\023\002JP1%0#\006\003U\004\n\023\034SECOM Trust Systems CO.,LTD.1'0%\006\003U\004\013\023\036Security Communication RootCA20\036\027\r090529050039Z\027\r290529050039Z0]1\0130\t\006\003U\004\006\023\002JP1%0#\006\003U\004\n\023\034SECOM Trust Systems CO.,LTD.1'0%\006\003U\004\013\023\036Security Communication RootCA20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\320\0259R\261R\263\272\305Y\202\304]R\256:Ce\200K\307\362\226\274\3336\227\326\246d\214\250^\360\343\n\034\367\337\227=K\256\366]\354!\265A\253\315\271~v\237\276\371>64\240;\301\3661\021Et\223=W\200\305\371\211\231\312\345\253j\324\265\332A\220\020\301\326\326B\211\302\277\3648\022\225LT\005\3676\344E\203{\024e\326\334\fM\321\336~\f\253;\304\025\276:V\246ZoviR\251z\271\310\353j\232]R\320-\nk5\026\t\020\204\320j\312:\006\0007G\344~WO?\213\353g\270\210\252\305\276SU\262\221\304}\271\260\205\031\006x.\333a\032\372\205\365J\221\241\347\026\325\216\2429\337\224\270p\037(?\213\374@^c\203<\203*\032\231k\317\336Yj;\374o\026\327\037\375J\020\353N\202\026:\254'\fS\361\255\325$\260k\003P\301-<\026\335D4'\032u\373\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\n\205\251we\005\230|@\201\370\017\227,8\361\n\354<\3170\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000L:\243D\254\271E\261\307\223~\310\013\nB\337d\352\034\356Yl\b\272\211_j\312J\225\236z\217\007\305\332Er\202q\016:\322\314o\247\264\241#\273\366$\237\313\027\376\214\246\316\302\322\333\314\215\374q\374\003)\301l]3_d\266e;\211o\030vx\365\334\242H\037\031?\216\223\353\361\372\027\356\315N\343\004\022U\326\345\344\335\373>\005|\342\035^\306\247\274\227Oh:\365\351.\nC\266\257W\\bh|\267\375\243\212\204\240\254b\276+\t\2074\360j\001\273\233)V<\376\0007\317#l\361N\252\266tF\022l\221\3564\325\354\232\221\347D\276\2201r\325I\002\366\002\345\364\037\353|\331\226U\251\377\354\212\371\231G\3775Z\002\252\004\313\212[\207q)\221\275\244\264z\r\275\232\365W#\000\007!\027?J9\321\005I\013\247\2667\201\245]\214\2523^\201(|\247}'\353\000\256\21570\202\003\3350\202\002\305\240\003\002\001\002\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2171\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1%0#\006\003U\004\n\023\034Starfield Technologies, Inc.1200\006\003U\004\003\023)Starfield Root Certificate Authority - G20\036\027\r090901000000Z\027\r371231235959Z0\201\2171\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1%0#\006\003U\004\n\023\034Starfield Technologies, Inc.1200\006\003U\004\003\023)Starfield Root Certificate Authority - G20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\275\355\301\003\374\366\217\374\002\261o[\237H\331\235y\342\242\267\003aV\030\303G\266\327\312=5.\211C\367\241i\233\336\212\032\375\023 \234\264Iw2)V\375\271\354\214\335\"\372r\334'a\227\356\366Z\204\354n\031\271\211,\334\204[\325t\373k_\305\211\245\020R\211FU\364\270u\034\346\177\344T\256K\370UrW\002\031\370\027qY\353\036(\007t\305\235H\276l\264\364\244\260\363d7y\222\300\354F^\177\341mSLb\257\315\037\013c\273:\235\373\374y\000\230at\317&\202@c\363\262rj\031\r\231\312\324\016u\3147\373\213\211\301Y\361b\177_\263_e0\370\247\267MvZ\036v^4\300\350\226V\231\212\263\360\177\244\315\275\33421|\221\317\340_\021\370k\252I\\\321\231\224\321\242\343c[\tv\265Vb\341Kt\035\226\324&\324\b\004Y\320\230\016\016\346\336\374\303\354\037\220\361\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024|\f2\037\247\3310\177\304}h\243b\250\241\316\253\007['0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\021Y\372%O\003o\224\231;\232\037\202\2059\324v\005\224^\341(\223mb]\t\302\240\250\324\260u8\3614j\235\344\237\212\206&Q\346,\321\306-n\225 J\222\001\354\270\212g{1\342g.\214\225\003&.C\235J1\366\016\265\f\273\267\3427\177\"\272\000\243\016{R\373k\273;\304\323yQN\315\220\364g\007\031\310<Fz\r\001}\305X\347m\346\2050\027\232$\304\020\340\004\367\340\362\177\324\252\n\377B\0357\355\224\345dY\022 w8\3232>8\201u\226s\372h\217\261\313\316\037\305\354\372\234~\317~\261\361\007-\266\374\277\312\244\277\320\227\005J\274\352\030(\002\220\275Tx\t!q\323\321}\035\331\026\260\251a=\320\n\000\"\374\307{\313\tdE\013;@\201\367}|2\365\230\312X\216}*\356\220Ysd\3716t^%\241\365f\005.\1779\025\251*\373P\213\216\205i\3640\202\003\3570\202\002\327\240\003\002\001\002\002\001\0000\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2301\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1%0#\006\003U\004\n\023\034Starfield Technologies, Inc.1;09\006\003U\004\003\0232Starfield Services Root Certificate Authority - G20\036\027\r090901000000Z\027\r371231235959Z0\201\2301\0130\t\006\003U\004\006\023\002US1\0200\016\006\003U\004\b\023\007Arizona1\0230\021\006\003U\004\007\023\nScottsdale1%0#\006\003U\004\n\023\034Starfield Technologies, Inc.1;09\006\003U\004\003\0232Starfield Services Root Certificate Authority - G20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\325\f:\304*\371N\342\365\276\031\227_\216\210S\261\037?\313\317\237 \023m):\310\017}<\367kv8c\3316`\250\233^\\\000\200\262/Y\177\366\207\371%C\206\347i\033R\232\220\341q\343\330-\rNo\366\310I\331\266\363\032V\256+\266t\024\353\317\373&\343\032\272\035\226.j;X\224\211GV\377%\240\223pS\203\332\204t\024\303g\236\004h:\337\216@Z\035JN\317C\221;\347V\326\000p\313R\356{}\256:\347\2741\371E\366\302`\317\023Y\002+\200\3144G\337\271\336\220em\002\317,\221\246\246\347\336\205\030I|fN\243:m\251\265\3564.\272\r\003\2703\337G\353\261k\215%\331\233\316\201\321EF2\226p\207\336\002\016IC\205\266ls\273d\352aA\254\311\324T\337\207/\307\"\262&\314\237YTh\237\374\276*/\304U\034u@`\027\205\002U9\213\177\005\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\234_\000\337\252\001\3270+8\210\242\270mJ\234\362\021\221\2030\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000K6\246\204wi\335;\031\237g#\bo\016a\311\375\204\334_\3306\201\315\330\033A-\237`\335\307\032h\331\321n\206\341\210#\317\023\336C\317\3424\263\004\235\037)\325\277\370^\310\325\301\275\356\222o2t\362\221\202/\275\202Bz\255*\267 }M\274zU\022\302\025\352\275\367j\225.lt\237\317\034\264\362\305\001\243\205\320r>\255s\253\013\233u\fmE\267\216\224\254\2267\265\240\320\217\025G\016\343\350\203\335\217\375\357A\001w\314'\251b\2053\3627\b\357q\317w\006\336\310\031\035\210@\317}F\035\377\036\307\341\316\377#\333\306\372\215UN\251\002\347G\021F>\364\375\275{)&\273\251ab7(\266-*\366\020\206d\311p\247\322\255\267)py\352<\332c%\237\375h\2670\354p\373u\212\267m`g\262\036\310\271\351\330\250o\002\213g\rM&Wq\332 \374\301JP\215\261(\2720\202\005\2230\202\003{\240\003\002\001\002\002\024C\372\f_N\033\200\030D\357\321\264O5\037D\364\200\355\3130\r\006\t*\206H\206\367\r\001\001\013\005\0000Q1\0130\t\006\003U\004\006\023\002CH1\0250\023\006\003U\004\n\023\fSwissSign AG1+0)\006\003U\004\003\023\"SwissSign RSA TLS Root CA 2022 - 10\036\027\r220608110822Z\027\r470608110822Z0Q1\0130\t\006\003U\004\006\023\002CH1\0250\023\006\003U\004\n\023\fSwissSign AG1+0)\006\003U\004\003\023\"SwissSign RSA TLS Root CA 2022 - 10\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\313*h\342\013\303W\2745c\274p\245;\363\214<NW\226n\303N6\244\366\002\312\036\252\256\270\336\250\257\035v\332\2725\320\221p\007\337\263\006\362\212\362.UQ{\273,$\313\177\222&\200\243\264\224\366\202\241\244\350\372u\035Y\363\007jad\342\306\214\225\257\243\273\216oV\317q\314^\201a\rm\362\253\002.\244\227\345q\374\212\260\221 [\234tRm\256\025'Yx\362\t\312e\016\177\313\364\353\347\334\251Lw\366+\026\004\225\256\234q\245?*\332AB\347<\204\020\364\341=\214k\342+\221GUO\270V\276E\336\"QMN(\331_\031A\006\217\016M\006\340p@#\001j\344\313\023\233s\254M\024H\222-\376m\247\370\207kyu\341\276\020\261\252\210@YT\327\317\304\320\233D\2638id\214\201\321#~\2529<;\017\237J{\202\312ko\312\">1\320\260\320*\034\222\212\217\330\031\234G\344>\f\271\302\315\276A\f\370\244G\005\333\301\02708:i\334\315\303i#\375\232\017\002\316\020j\316\312\370\271)\2436\211\206\256\013\300Oc\271\006YI^\016\301i\263\n\363w~.\235\214\263'\230\322\231\215%\247\037\206\263\246Tp8\374}]\350O\203\f\321\223\345\022\344T\332>\362\255:\336><E\360(\017\006\271\341\333\227{\231E\236\335\376\225Y\004/u?\323\256\211\231\206\254\024\264\250\204\372\310];\033X\223\301\027\224U\310\013\343\202y\204\237\363\000\2044\356\3341\325\217\362\372O\226L\006\252x\373\336d\242#\315\037>\305\214\2747T\016\273ZrU\357\310[\265r\370x\3377 LW\221s\222s\254\030wC\202 i\354\351\254)F\345\013N\3707s\211\226\212\034m\275\357\276\330\266\364\312\300\375G\360\256\013X \305\310\0356\256\227\215P\203&$)\367\235;\017\005\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\037\006\003U\035#\004\0300\026\200\024o\216b\213\223C\260\341@\366\247\303\375\361\017\270\017\0258\2450\035\006\003U\035\016\004\026\004\024o\216b\213\223C\260\341@\366\247\303\375\361\017\270\017\0258\2450\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\254,)A}\372\\\365\032\225\030\277,\251\212\251$Tu\365\270@\253\313\250$Q+\030?c\251\256\230V+\005C\"\243\267\327F\236\300*\022=\216\226\226@\337\f3\213k7\221:\225\2739)m\300\002l\212\224\013\007\002M\030>\373\373{\365v=\233\366^0\006X3\036\252x\325\346T\004:\262\202\t\215\316\0263YE(\361\245\243\227\016C#\375\013 \200\220\377\343&\317\270d\221\345\005\217\023\240v\r\3277\f\020\210\226\364>\276\225\275\361\303}\360\243\303yG\013\\\222\025c\355Ru\212\347Fi\313QU\013*L\365\362dO\251\\\377g2\216U-2\202\034\200/j\221\370\313\274~\030\242&\250.\243S(\207\355W\345ezN\000J[NS\311b6\275\302\216[\353\314n'\201\030Y\213Dc\237\325\fe\364)e\177\221,\345\177~\350\211\317\217 \313m\007B\021Q&2\212.:G\023\270\215\275G\r\t\360\026\244\355\226\206.\031\330\276\214:\350E.\021\272\256Z\347\271\277\261\314\217\340\240\377\270\263\321\205{yf\2439\265;f\330@\276\317\267g\213H\311\031%U\374\275\215\317^\332N\246\362i\316\375\177Lw\320\301F5\230\\#\233\002EC\224Z\335\274G\255\"\376\272^/\221))\206{!\336nd\267\313\r\2177[\243\bj\353\364\335\002\217P\003\002\261\2707h\226P\353\270_\324(\212\245\"\f\212\204\360Y.\3257\321a\345BsX*\201\367v\333\342\342M\r_\366\267\276\005\264\256N\r\336\026=\003\201\263&^K\270K\000\317\377\214\027\272l`-'\2077$\346z`/\265\323\203\004\252OCu\242\301\203\262'\230+\261\016\200\272\300\205^B\271\337\261`\221\323\353\030~px\256v\203\276qZ\320\220\343\312\301\026%gJ\360\266{\272\341\234\3310\202\003\3030\202\002\253\240\003\002\001\002\002\001\0010\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2021\0130\t\006\003U\004\006\023\002DE1+0)\006\003U\004\n\f\"T-Systems Enterprise Services GmbH1\0370\035\006\003U\004\013\f\026T-Systems Trust Center1%0#\006\003U\004\003\f\034T-TeleSec GlobalRoot Class 20\036\027\r081001104014Z\027\r331001235959Z0\201\2021\0130\t\006\003U\004\006\023\002DE1+0)\006\003U\004\n\f\"T-Systems Enterprise Services GmbH1\0370\035\006\003U\004\013\f\026T-Systems Trust Center1%0#\006\003U\004\003\f\034T-TeleSec GlobalRoot Class 20\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\252_\332\033_\350s\221\345\332\\\364\242\346G\345\363hU`\005\035\002\244\263\233Y\363\036\212\2574\255\374\r\302\331H\031\356i\217\311 \374!\252\007\031\355\260\\\254e\307_\355\002|{|-\033\326\272\271\200\302\030\202\026\204\372f\260\b\306T#\201\344\315\271I?\366On7H(8\017\305\276\347hp\3759\227M\322\307\230\221P\252\304D\263#}9G\351Rb\326\022\223^\2671\226B\005\373v\247\036\243\365\302\374\351z\305l\251qO\352\313x\274`\257\307\336\364\331\313\276~3\245n\224\203\3604\372!\253\352\216r\240?\244\3360[\357\206Mj\225[CD\250\020\025\034\345\001W\305\230\361\346\006(\221\252 \305\267S&QC\262\013\021\225X\341\300\017v\331\300\215|\201\363rp\236o\376\032\216\331_5\306\262o4|\276HO\342Z9\327\330\235x\236\237\206>\003^\031\213D\242\325\307\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\277Y 6\000y\240\240\"k\214\325\362a\322\270,\313\202J0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\0001\003\242a\013\037t\350r6\306m\371M\236\372\"\250\341\201V\317\315\273\237\352\253\221\0318\257\252|\025M\363\266\243\215\245\364\216\366D\251\247\350!\225\255>\000b\026\210\360\002\272\374a#\3463\2330zk6b{\255\004#\204Xe\342\333+\212\347%S7bS_\274\332\001b)\242\246'q\346:\"~\301o\035\225p J\0074\337\352\377\025\200\345\272\327z\330[u|\005z)G~@\2501\023w\315@;\264QGz.\021\343G\021\336\235f\320\213\325Tf\372\203U\352|\302)\211\033\351o\263\316\342\005\204\311/>x\205bn\311_\301xctX\300H\030\f\2319\353\244\314\032\265yZ\215\025\234\330\024\r\366z\007W\307\"\203\005-<\233%&=\030\263\251C|\310\310\253d\217\016\243\277\234\033\2350\333\332\320\031.\252<\361\3733\200v\344\315\255\031O\005'\216\023\241n\3020\202\003\3030\202\002\253\240\003\002\001\002\002\001\0010\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\2021\0130\t\006\003U\004\006\023\002DE1+0)\006\003U\004\n\f\"T-Systems Enterprise Services GmbH1\0370\035\006\003U\004\013\f\026T-Systems Trust Center1%0#\006\003U\004\003\f\034T-TeleSec GlobalRoot Class 30\036\027\r081001102956Z\027\r331001235959Z0\201\2021\0130\t\006\003U\004\006\023\002DE1+0)\006\003U\004\n\f\"T-Systems Enterprise Services GmbH1\0370\035\006\003U\004\013\f\026T-Systems Trust Center1%0#\006\003U\004\003\f\034T-TeleSec GlobalRoot Class 30\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\275u\223\360b\"o$\256\340zv\254}\275\331$\325\270\267\374\315\360B\340\353x\210V^\233\232T\035M\f\212\366\323\317p\364R\265\330\223\004\343F\206qAJ+\360*,U\003\326H\303\34098\355\362\\<?D\274\223=a\253N\315\r\276\360 'X\016D\177\004\032\207\245\327\226\0246\220\320I{\241u\373\032ks\261\370\316\251\t,\362S\325\303\024D\270\206\245\366\213+9\332\2433T\331\372r\032\367\"\025\034\210\221k\177f\345\303j\200\260$\363\337\206E\210\375\031\177u\207\037\037\261\033\ns$[\271e\340,T\310`\323f\027?\341\314T3s\221\002:\246\177{v9\242\037\226\2668\256\265\310\223t\035\236\271\264\345`\235/V\321\340\353^[L\022p\flD \253\021\330\364\031\366\322\234R7\347\372\266\3021;J\324\024\231\255\307\032\365]_\372\007\270|\r\037\326\203\036\263\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\265\003\367v;a\202j\022\252\030S\353\003!\224\277\376\316\3120\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000V=\357\224\325\275\332s\262X\276\256\220\255\230'\227\376\001\261\260R\000\270M\344\033!t\033~\300\356^i*%\257\\\326\035\332\322y\311\363\227)\340\206\207\336\004Y\017\361Y\324d\205K\231\257%\004\036\311F\251\227\336\202\262\033p\237\234\366\257q1\335{\005\245,\323\271\312G\366\312\362\366\347\255\271H?\274\026\267\301m\364\352\t\257\354\363\265\347\005\236\246\036\212SQ\326\223\201\314t\223\366\271\332\246%\005tyZ~@>\202K&\0210n\341?A\307G\0005\325\365\323\367T>\201=\332Ij\232\263\357\020=\346\353o\321\310\"G\313\314\317\0011\222\331\030\343\"\276\t\036\032>Z\262\344k\fTz}CN\270\211\245{\327\242=\226\206\314\362&4-j\222\235\232\032\3200\342]N\004\260_\213 ~w\301=\225\202\321F\232;<x\270o\241\320\rd\242x\036)N\223\303\244T\024[0\202\004c0\202\003K\240\003\002\001\002\002\001\0010\r\006\t*\206H\206\367\r\001\001\013\005\0000\201\3221\0130\t\006\003U\004\006\023\002TR1\0300\026\006\003U\004\007\023\017Gebze - Kocaeli1B0@\006\003U\004\n\0239Turkiye Bilimsel ve Teknolojik Arastirma Kurumu - TUBITAK1-0+\006\003U\004\013\023$Kamu Sertifikasyon Merkezi - Kamu SM1604\006\003U\004\003\023-TUBITAK Kamu SM SSL Kok Sertifikasi - Surum 10\036\027\r131125082555Z\027\r431025082555Z0\201\3221\0130\t\006\003U\004\006\023\002TR1\0300\026\006\003U\004\007\023\017Gebze - Kocaeli1B0@\006\003U\004\n\0239Turkiye Bilimsel ve Teknolojik Arastirma Kurumu - TUBITAK1-0+\006\003U\004\013\023$Kamu Sertifikasyon Merkezi - Kamu SM1604\006\003U\004\003\023-TUBITAK Kamu SM SSL Kok Sertifikasi - Surum 10\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\257u03\252\273k\323\231,\0227\204\331\215{\227\200\323n\347\377\233P\225>\220\225VB\327\031|&\204\215\222\372\001\035:\017\342d8\267\214\274\350\210\371\213$\253.\243\3657\344@\216\030%y\203u\037;\377l\250\305\306V\370\264\355\212D\243\253lL\374\035\320\334\357h\275\317\344\252\316\360U\367\2424\324\203k7|\034\302\376\265\003\354W\316\274\264\265\305\355\000\017S7*M\364O\f\203\373\206\317\313\376\214N\275\207\371\247\213!W\234z\337\003g\211,\235\227a\247\020\270U\220\177\016-'8t\337\347\375\332N\022\343M\025\"\002\310\340\340\374\017\255\212\327\311TP\314;\017\312\026\200\204\320QV\303\216V\177\211\"3/\346\205\n\275\245\250\0336\336\323\334,m;\307\023\275Y#,\346\345\244\367\330\013\355\352\220@D\250\225\273\223\325\320\2004\266Fx\016\037\000\223F\341\356\351\371\354O\027\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024e?\307\212\206\306<\335<T\\5\370:\355R\fGW\3100\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000*?\341\3612\216\256\341\230\\K^\317k\036j\t\322\"\251\022\307^W}sVd\200\204z\223\344\t\271\020\315\237*'\341\000w\276H\3105\250\201\237\344\270,\311\177\016\260\322K7]\352\271\325\013^4\275\364s)\303\355&\025\234~\bS\212X\215\320K(\337\301\263\337 \363\371\343\343:\337\314\234\224\330NO\303k\027\267\367r\350\255f3\265%S\253\340\370L\251\235\375\362\r\272\256\271\331\252\306k\371\223\273\256\253\270\227<\003\032\272C\306\226\271Er8\263\247\241\226=\221{~\300!SL\207\355\362\013T\225Q\223\325\"\245\r\212\361\223\016>T\016\260\330\311N\334\36212V\352d\371\352\265\235\026fBr\363\177\323\2611C\374\244\216\027\361m#\253\224f\370\255\373\017\bn&-\177\027\007\t\262\214\373P\300\237\226\215\317\266\375\000\235Z\024\232\277\002D\365\301\302\237\"^\242\017\241\3430\202\005\2150\202\003u\240\003\002\001\002\002\020@\0014\214\302\000\000\000\000\000\000\000\001<\362\3060\r\006\t*\206H\206\367\r\001\001\f\005\0000P1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\023\tTAIWAN-CA1\0200\016\006\003U\004\013\023\007Root CA1\0330\031\006\003U\004\003\023\022TWCA CYBER Root CA0\036\027\r221122065429Z\027\r471122155959Z0P1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\023\tTAIWAN-CA1\0200\016\006\003U\004\013\023\007Root CA1\0330\031\006\003U\004\003\023\022TWCA CYBER Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\306\370\312\036\331\t ~\035lN\316\217\343G3D\234\307\311i\252:[x\356p\322\222\370\004\263RR\035gr(\241\337\213]\225\n\376\352\315\355\367)\316\360o\177\254\315=\357\263\034Ej\367(\220\361aW\305\f\304\243P]\336\324\265\313\031\312\200\271u\316)\316\322\205\"\354\002c\314D0 \332\352\221[V\346\035\034\325\235f\307?\337\206\312KS\304\331\215\262\035\352\370\334'S\243G\341a\314}\265\260\370\356s\221\305\316so\316\356\020\037\032\006\317\351'`\305O\031\344\353\316\"&E\327`\231\335\316O7\340\177\347c\255\260\270Y\270\320\006h5`\3236\256qC\004\361iex|\363\037\363\312(\237Z \225f\264\315\267\356\217x\244E\030\351&/\215\233)(\261\244\267:m\271\324\0348rEX\261^\353\360(\233\267\202\312\375\317\3263\017\237\373\227\236\261\034\234\236\352_^\333\252\335T\3510!(m\216y\363u\222\214&\376\334\305\366\303\260\337DYC\243\266\003(\366\b0\252\r3\341\357\234\251\007\"\343Y[@\217\332\210\267i\b\250\267#.D\tY7[\307\343\027\362\"\353n9R\305\336T\247\230\311K \225\334F\211_\264\022\371\205)\216\353\310'\025 \300K\324\314|\fl4\f&\233&1\246<\247\366\331\320K\242d\377;\231Ar\301\340p\227\361$\273+\304t\"\261\254k\"2$\323x*\300\300\241/\361R\005\311?\357vf\342E\330\r=\255\225\310\307\211&\310\017\256\247\003.\373\301_\372 \341p\255\260e 73`\260\325\257\327\f\034\302\220p\327J\030\274~\001\260\260\353\025\036D\006\315\244O\350\f\321\303 \020\341Te\236\266Q\320\032vkBZXv4\352\2677\031\256.u\371\226\345\301Y\367\224W)%\215:L\253M\232A\320_&\003\002\003\001\000\001\243c0a0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\235\205a\024|\301bo\227h\344O7@\341\255\340\rV70\035\006\003U\035\016\004\026\004\024\235\205a\024|\301bo\227h\344O7@\341\255\340\rV70\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000d\217z\304b\016\265\210\314\270\307\206\016\241J\026\315p\013\267\247\205\013\263v\266\017\247\377\b\213\013%\317\250\324\203u*\270\226\210\266\373\337--\264iS!5W\326\211Ms\277i\217p\243a\314\232\333\036\232\340 \370l\273\233\"\235]\2041\232,\212\335j\241\327(i\312\376vUzFg\353\314C\210\026\242\003\326\271\027\370\031lm#\002\177\361_\320\n)#;\321\252\n\355\251\027&T\nM\302\245M\370\305\375\270\201\317+,x\243gL\251\007\232\363\337^\373|\365\211\315t\227a\020j\007+\201Z\322\216\267\347 \321 n$\250\204'\241W\254\252UX/\334\331\312\372h\004\236\355D$\371t@;#3\253\203Z\030&B\266mT\265\026`0l\261\240\370\270A\240]II\322e\005:\352\376\235a\274\206\331\277\336\323\272:\261\177~\2224\216\311\000n\334\230\275\334\354\200\005\255\002=\337e\355\013\003\367\367\026\204\0041\272\223\224\330\362\022\370\212\343\277B\257\247\324\315\021\027\026\310B\035\024\250B\366\322@\206\240O#\312\226EV`\006\315\267U\001\246\001\224e\376n\005\t\272\264\244\252\342\357X\276\275'V\330\357sq[D3\362\232r\352\260^>n\251R[\354pm\265\207\2177^<\214\234\316\344\360\316\fgA\314\316\366\200\253N\314LV\365\301aY\223\264>\246\332\2707\022\237*2\343\213\270!\354\303+e\f\357\"\336\210);L\327\372\376\267\341G\276\234>>\203\373Q]\365h\367.!\205\334\277\361Z\342|\327\305\344\203\301j\353\272\200Z\336\\-pv\370\310\345\207\207\312\240\235\241\345\"\022'\017D=\035l\352\324\302\213/oy\253\177P\246\304\031\247\241z\267\226\371\301\037bZ\242C\007@^&\306\254\355\256p\026\305\252\312r\212M\260\317\001\213\003?n\3270\202\005A0\202\003)\240\003\002\001\002\002\002\f\2760\r\006\t*\206H\206\367\r\001\001\013\005\0000Q1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\023\tTAIWAN-CA1\0200\016\006\003U\004\013\023\007Root CA1\0340\032\006\003U\004\003\023\023TWCA Global Root CA0\036\027\r120627062833Z\027\r301231155959Z0Q1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\023\tTAIWAN-CA1\0200\016\006\003U\004\013\023\007Root CA1\0340\032\006\003U\004\003\023\023TWCA Global Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\260\005\333\310\353\214\304n\212!\357\216M\234q\n\037Rp\355m\202\234\227\305\327LNEI\313@B\265\0224l\031\302t\2441_\205\002\227\354C3\nS\322\234\214\216\267\270y\333+\325j\362\216f\304\356+\001\007\222\324\263\320\002\337P\366U\257f\016\313\340G`/+295R:(\203\370{\026\306\030\270b\326G%\221\316\360\031\022M\255c\365\323?u_)\360\2410\034*\240\230\246\025\275\356\375\0316\360\342\221C\217\372\312\326\020'IL\357\335\301\361\205p\233\312\352\250ZC\374m\206os\3517E\251\3606\307\314\210u\036\273l\006\377\233k>\027\354a\252q|\306\035\242\367I\351\025\265<\326\241a\365\021\367\005o\035\375\021\276\3200\007\302)\260\tN&\334\343\242\250\221j\037\302\221E\210\\\345\230\270q\245\025\031\311|u\021\314ptO-\233\035\221D\375V(\240\376\273\206j\310\372\\\013X\334\306Kv\310\253\"\331s\017\245\364Z\002\211?O\236\"\202\356\242tS*=S'i\035l\2162,d\000&ca6N\243F\267?}\263-\254m\220\242\225\242\316\317\332\202\347\0074\031\226\351\270!\252)~\2468\276\216)J!fy\037\263\303\265\tg\336\326\324\007F\363*\332\346\"7`\313\201\266\017\240\017\351\310\225\177\277U\221\005z\317=\025\300o\336\t\224\001\203\3274\033\314@\245\360\270\233g\325\230\221;\247\204x\225&\244Z\b\370+t\264\000\004<\337\270\024\216\350\337\251\215lg\2223\035\300\267\322\354\222\310\276\t\277,)\005o\002k\236\357\274\277*\274[\300P\217Apq\207\262M\267\004\251\204\2432\257\256\356k\027\213\262\261\376l\341\220\214\210\250\227H\316\310M\313\363\006\317_j\nB\261\036\036w/\216\240\346\222\016\006\374\005\"\322&\3411Q}2\334\017\002\003\001\000\001\243#0!0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000_4\201v\357\226\035\325\345\265\331\002c\204\026\301\256\240pQ\247\367LG5\310\013\327(=\211q\331\2523A\352\024\033l!\000\300lB\031~\237i[ B\337\242\322\332\304|\227K\215\260\350\254\310\356\245i\004\231\n\222\246\253'.\032M\201\277\204\324p\036\255G\376\375J\2353\340\362\271\304E\b!\n\332iisr\r\2764\376\224\213\255\303\0365\327\242\203\357\3458\307\245\205\037\253\3174\354?(\376\f\361W\206N\311U\367\034\324\330\245}\006zo\325\337\020\337\201N!e\261\266\341\027y\225E\006\316_\314\334F\211chD\215\223\364dp\240=\235(\005\3039p\270b{ \375\344\333\351\b\241\270\236=\t\307O\373,\370\223vA\336R\340\341W\322\235\003\274w\236\376\236)^\367\301Q`\037\336\332\013\262-u\267CH\223\347\366y\306\204]\200Y`\224\374x\230\217<\223Q\355@\220\007\337dc$\313Nq\005\241\327\224\032\2102\361\"t\"\256\245\246\330\022iL`\243\002\356+\354\324c\222\013^\276/vk\243\266&\274\217\003\330\n\362LdF\2759b\345\226\3534c\021(\314\225\361\255\357\357\334\200XH\351K\270\352e\254\351\374\200\265\265\310E\371\254\301\237\331\271\352b\210\216\304\361K\203\022\255\346\213\204\326\236\302\353\203\030\237j\273\033$`3p\314\354\3672\363\\\331y}\357\236\244\376\311#\303$\356\025\222\261=\221O&\206\275fs$\023\352\244\256c\301\255}\204\003<\020x\206\033y\343\304\363\362\004\225 \256#\202\304\263:\000b\277\3466$\341W\272\307\036\220u\325_?\225a+\301;\315\345\263ha\320F&\251!Ri-\353.\307\353w\316\246:\265\0033Ov\321\347\\T\001]\313x\364\311\f\277\317\022\216\027-#h\224\347\253\376\251\262+\006\320\004\3150\202\003{0\202\002c\240\003\002\001\002\002\001\0010\r\006\t*\206H\206\367\r\001\001\005\005\0000_1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\f\tTAIWAN-CA1\0200\016\006\003U\004\013\f\007Root CA1*0(\006\003U\004\003\f!TWCA Root Certification Authority0\036\027\r080828072433Z\027\r301231155959Z0_1\0130\t\006\003U\004\006\023\002TW1\0220\020\006\003U\004\n\f\tTAIWAN-CA1\0200\016\006\003U\004\013\f\007Root CA1*0(\006\003U\004\003\f!TWCA Root Certification Authority0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\260~r\270\244\003\224\346\247\336\t8\221J\021@\207\247|Yd\024{\265\021\020\335\376\277\325\300\273V\342\205%\3645r\017\370S\320A\341D\001\302\264\034\3031B\026G\2053\"v\262\no\017\345%PO\205\206\276\277\230.\020g\036\276\021\005\206\005\220\304Y\320|x\020\260\200\\\267\341\307+u\313|\237\256\265\321\235#7c\247\334B\242-\222\004\033P\301{\270>\033\311V\004\213/R\233\255\251V\351\301\377\255\251X\2070\266\201\367\227E\374\031W;+o\344G\364\231E\376\035\361\370\227\243\210\0357\034\\\217\340v%\232P\370\240T\377D\220v#\3222\306\303\253\006\277\374\373\277\363\255}\222b\002[)\3235\243\223\232Cd`]\262\3722\377;\004\257M@j\371\307\343\357#\375k\313\345\017\2138\r\356\n\374\376\017\230\23701\335lRe\371\213\201\276\"\341\034X\003\272\221\033\211\007\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024j8[&\215\336\213Z\362OzT\203\031\030\343\b5\246\2720\r\006\t*\206H\206\367\r\001\001\005\005\000\003\202\001\001\000<\325w=\332\337\211\272\207\f\bTj P\222\276\260A=\271&d\203\n/\350@\300\227('\2020J\311\223\377j\347\246\000\177\211B\232\326\021\345S\316/\314\362\332\005\304\376\342P\304:\206}\314\332~\020\t;\2225*S\262\376\353+\005\331l]\346\320\357\323jf\236\025(\205z\350\202\000\254\036\247\tiVB\323hQ\030\276T\232\277DA\272I\276 \272i\\\356\270w\315\316l\037\255\203\226\030}\016\265\0249\204\361(\351-\243\236{\036zrZ\203\263yo\357\264\374\320\n\245XOF\337\373myY\362\204\"R\256\017\314\373|;\347j\312Ga\303z\370\323\222\004\037\270 \204\3416T\026\307@\336;\212s\334\337\306\tL\337\354\332\377\324SB\241\311\362b\035\"\203<\227\305\371\031b'\254e\"\327\323<\306\345\216\262S\314I\316\2740\376{\0163\220\373\355\322\024\221\037\007\2570\202\002B0\202\001\311\240\003\002\001\002\002\0206:\226\214\311\\\262X\315\320\001]\305\345W\0000\n\006\b*\206H\316=\004\003\0030c1\0130\t\006\003U\004\006\023\002DE1'0%\006\003U\004\n\f\036Deutsche Telekom Security GmbH1+0)\006\003U\004\003\f\"Telekom Security TLS ECC Root 20200\036\027\r200825074820Z\027\r450825235959Z0c1\0130\t\006\003U\004\006\023\002DE1'0%\006\003U\004\n\f\036Deutsche Telekom Security GmbH1+0)\006\003U\004\003\f\"Telekom Security TLS ECC Root 20200v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\316\277\376W\250\277\325\252\367\020\232\315\274\321\021\242\275gB\314\220\353\025\030\220\331\242\315\f*%\353>O\316\265\322\217\017\3635\332C\213\002\200\276oQ$\035\017k+\312\237\302oP2\3457 \266 \377\210\r\017mI\273\333\006\244\207\220\222\224\364\t\320\317\177\310\200\013\301\227\263\2735'\311\302\033\243B0@0\035\006\003U\035\016\004\026\004\024\343r\314n\225\231G\261\346\263aL\321\313\253\343\272\315\336\2370\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003g\0000d\0020uR\213\267\244\020O\256J\020\213\262\204[B\341\346*6\002\332\240n\031?%\277\332Y2\216\344\373\220\334\223d\316\255\264AG`\342\317\247\313\036\00207A\214f\337Ak\326\203\000A\375/Z\367P\264g\321,\250q\327C\312\234'$\221\203H\r\317\315\367T\201\257\354\177\344g\333\270\220\356\335%0\202\005\2630\202\003\233\240\003\002\001\002\002\020!\234T-\350\366\354qw\372N\350\303pW\2270\r\006\t*\206H\206\367\r\001\001\f\005\0000c1\0130\t\006\003U\004\006\023\002DE1'0%\006\003U\004\n\f\036Deutsche Telekom Security GmbH1+0)\006\003U\004\003\f\"Telekom Security TLS RSA Root 20230\036\027\r230328121645Z\027\r480327235959Z0c1\0130\t\006\003U\004\006\023\002DE1'0%\006\003U\004\n\f\036Deutsche Telekom Security GmbH1+0)\006\003U\004\003\f\"Telekom Security TLS RSA Root 20230\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\3555\241\201\200\363\313Ji[\302\373Q\203\256&\375\341n\363\201\022}q@\377\207uB)!\355\201R,\337\022\301\031\204\211\301\275\305(\325\325KlD\326L\333\007\226JUz\3126\202\0046\250\245\374'\366I\361\325r\236\221\371#\326p{\273\365\233\301\354\223\317\031\352e~\210p\240s\374\366\377\265Vb\341sj4\230>\202\270\254\225S\364\001\240'\007r\243\000S\240\344\262\253\2038W3%\224\237\276H\035\230\341\243\272\236\\\315\004qQ}ux\253\363Y\252\304\340`\276\217\203R\270u\032A5\355\274\363:c\351\251\024E\327\346R\321n\322\336\274\343\365\013;\346\340\304\275Cd\023\246\316\364\2307l\212\225\250\227\310G\017\360^\020\213\347\035\034\376\261;\240\0053h\005A\202\301\003+\001\310\347\217M\253\350\265\366\315kD\265\347\335\213\354\352%\264\000\"WM\260\261\2621\301\026\316\377\375\024\204\267G\372\262\361p\336\333\213l6X\244|\263\021\321\303w\177_\266%\340\r\305\322\263\371\270\270w\3337qqG\343`\030O$\266u7x\271\243b\257\275\311r\216/\314\273\256\333\344\025R\031\0073\373j\267-K\220(\202s\376\030\2135\215\333\247\004j\276\352\301M6;\0266\2212\357\266@\211\221C\340\362\242\253\004.\346\362L\016\0264 \254\207\301-~\311fG\027\024\021\244\363\367\241$\211\253\330\032\310\241\\\261\243\367\214m\310\001\311O\311\354\304\374\254Q3\321\310\203\321\311\237\035\324G4)>\313\260\016\372\203\013(X\345)\334?|\250\237\311\266\n\273\246\350F\026\017\226\345{\344jzHmv\230\005\245\334m\036B\036B\332\032\340R\367\265\203\300\032{x5,8\365\037\375I\243.\322Yc\277\200\260\214\223s\3135\246\231\225\"ae\003`\373/\223K\372\232\234\200;\002\003\001\000\001\243c0a0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\266\247\227\202=t\205\233\367<\237\223\232\225yuR\214mG0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\266\247\227\202=t\205\233\367<\237\223\232\225yuR\214mG0\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\250\314a\246\276u\236\025P\244k\373\250pE|\272~\261Z\374[#\372\nw\370\230q\202\fm\340^F\252\223\364\036\240\303\341\223\333K\255\262\246]\253\260\324b\313^\273f\365-\356\227@<b\353^\326\024\326\214\342\226\213Ai\2235\346\271\231kb\264\241\027f4\246kc\306\271N\362\"\351X\rVA\321\372\fJ\3603\315;\273m!:\256\216r\265\303J\373\351}\345\261\233\206\356\342\340}\264\3672\375\"\204\361\205\3117y\351\265?\277\\\344t\262\217\021b\000\335\030f\241\331{#_\361\216\325g\350T\332[:k6o\371\201\2613G3w@\371R\252\335\324\203\317\205x\231\232\223\271sgBF\021!\352\376\n\251\033\032ei\263\217\256\026\266\366KV\262-\371\245\310\354;b\243\355k\320N\325@\t\244\037\230\327:\245\222Y \344\260}\315[sh\275m\304\242\023\016g\031\270\215B~l\f\232n\240$-\325E\033\334\304\002\024\376\205[e\227\312N\220P\bzB5\371\352\302f\324\370\001\256\036\264\276\303\250\357\376v\232\242\246\037F\366\204\355\374\333\316\304\002\316wH,\214\262\354\303\000\243\354,U\030\301~\031\356\341/\362\255\203\233\236\253\031\337\306\212/\214w\345\267\005\354;\301\354\276\206\263\206\274\300\367\334\347\352[\256\262\314\2655\206K\320\342?\266\330\370\016\000\356]\343\367\215X\377\317\2137\351c_n\367\tq6\302\022]W\362\310\264\315\363\356\002\337\021\334j\271W\204\035YM\214\316\310\016#\302\267&\232\020\024q\376\223\262\212\270\200\360\016\020\236\323\250P\f7\202/\352\340\212\235\341,9\377\265\264s\000\344\367H\246s\254\277\262\336w\004\207\264\243\315\2335$7\372\220\223\023\201B\306\230&u7fA\020\254\273\365\224\343\3021+\255\347#V\3145%\222\263P0\202\00220\202\001\267\240\003\002\001\002\002\017\001\213\322\"TcM\004\213l\345G\037\322\2650\n\006\b*\206H\316=\004\003\0030J1\0130\t\006\003U\004\006\023\002SE1\0310\027\006\003U\004\n\f\020Telia Company AB1 0\036\006\003U\004\003\f\027Telia EC TLS Root CA v30\036\027\r231115085526Z\027\r480523110000Z0J1\0130\t\006\003U\004\006\023\002SE1\0310\027\006\003U\004\n\f\020Telia Company AB1 0\036\006\003U\004\003\f\027Telia EC TLS Root CA v30v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\301\310\226\025C-\271\205)JV\322\"\270v\232\362O\247\246`\347\222\337RO\301i\326>i\026F\260$M\263\327\343K\020|r=\232\224{E\271-\273y\340\203\245\276\004\024\227I\347!\264\300\247\006e\227\217\361\032VY\225\345\3065\214=\207\2417\341\005\r\300i\312B4\302\311+\203ie\243c0a0\037\006\003U\035#\004\0300\026\200\024\324d\350C\210:s/\320\032q\2026\013^\205\336\307\336C0\035\006\003U\035\016\004\026\004\024\324d\350C\210:s/\320\032q\2026\013^\205\336\307\336C0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003i\0000f\0021\000\227\001GR\377\326\333'\3005%\206\206\177\366\326\267\373;M\255(\267\225%\236\217\016\215#XEd\b\225.-Ui]\2750\025\003\270^8X\0021\000\257*\277>gdg\370\340k\345A\363\226\000Nn\226\235\324\273\26054\\t\330\024'\022\026i\327$\213\345\001,H\265\374\005\021)^fwc0\202\005\2020\202\003j\240\003\002\001\002\002\017\001\213\322P\253BU,GZ\275\241\334\032\3050\r\006\t*\206H\206\367\r\001\001\f\005\0000K1\0130\t\006\003U\004\006\023\002SE1\0310\027\006\003U\004\n\f\020Telia Company AB1!0\037\006\003U\004\003\f\030Telia RSA TLS Root CA v30\036\027\r231115094742Z\027\r480523110000Z0K1\0130\t\006\003U\004\006\023\002SE1\0310\027\006\003U\004\n\f\020Telia Company AB1!0\037\006\003U\004\003\f\030Telia RSA TLS Root CA v30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\261_=(m}\204'\370KQo\223\300\367O \304F\031\234\277\037\005\354\251\233\341`\023\307x\243{X\235\334\241\361DM\023*g\r\t\260\020\347\266\357\034Q\030k\210Q\332]\264V5ZtLj9o\266\225\337}1\261\";\350\321T\354\376\005\274K\304\231\346\033\000\252#\340_\2718\343U\027\203\306\314cB\370\340\006\300\245h\357\354\233\230\273\322yYqa\221\264\211/X2\2674\331\023\345\033p]\317\316\360\324\305V\226\324\251>\234F2#\336\211@nT~\225\027\370\025\374\271\243\344=}\246\343b\177Y\365.\"\266\273\204\225\301\005\177\322\343\223\267\360u<\234O\372\357%op\374\035\306\331\255\353\321\377\363\\\323\225\256\342\001r\241:\246D\250\262\220\002Sf\306\343g\330*\266\314\374e\247\247\273\276\247\321k\317\210\3327\n[\341\201\356\021\344\274\006\266\2555\303\374_\255\243\\\213\357(|e\260\300\311\nv\370S\302s\024\342\354S\251\250\205V9\360\027Y\256\370\264\032OT:\352\246\202\201\272v\311\007\242K#e9J\353P\377\"|\346\022\2005\310\006\t\0245r\2624q\rC\256\365\3000\000\326\352\232\256\373X\201K\350\032gf\005j>\323\037\033\254\r\360\032\323)\326\251\276)U\261\204y\364\021`\"\300\025\004\314k\032\037\226\371\007/\230\226\237R\220\022\276P+*\365F\330R8\213\243\342.4\201OO\272\027\241\020.\266*y\363\220\027\367\3014E\333\372x\324CD\224V\260*\264~\030\370\350\302#\366\270\374\222P\246\234^zf\\CD\224J\030\"#\220\f\347\021\316\346,\232R\264\343`~3\305L\375\217\355E\021\260\307\377\032l\266\275`\\\034\244\262\233\251\372\024Sh\227\033\003\345\033\244\232\255Y\231\335\000\367]&kz`\224>uM\351\016\357\002\003\001\000\001\243c0a0\037\006\003U\035#\004\0300\026\200\024\260\307\251\322\335\262(Vs\004\224\214\024\\Ho7R\222\2500\035\006\003U\035\016\004\026\004\024\260\307\251\322\335\262(Vs\004\224\214\024\\Ho7R\222\2500\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000]c1l4`\321\223\266\321\374\b\021*\257\271\353~\330\270\345\276\303\253\241\246\204\264Vr\214R\234\207\013\t.\363\250D\276\250\257jC\355~if\341\261p\267\357\254o\377\016^\305\201\252\327\333\\\306\20144\331\227\305\3210\233\213X\345\266&\266\312\221\034\340\033G\201Q\313\354i\321\265\256\270[\231\232\230\274U\332\001\223\273\243\204\3359\234\361\204\020y\030\340\026Ypw!\352\3324\376\t\353|\362\243\331\374\032\2547\260\220F\343\207\246\346\032\030\214\027\337?\351\351\211\274\254\226{%F.\013\353\021\354\t\210\377=\246\376:Z\2330 z\277\353\023\b\267\204\"\351\021W:\021\365\2448\346\221\n\355\235P\006t\254l\002\220\266\3134$\240\375w\371\227\327\215\307\327\027\217\214\370S^[\371$)!\255\310\376I(s\320\377~\020z\026{\251\275\227%\0048\205g\322\272~\311RV5\271\262\016\375\325\223\001q\034-@\245$,\201(\246\214d8\302\332\372q)\250\255\3261\221_\221\243\311N \210Q\222\305\317\31096\356\005\272\"5\027\nFJ\247\021c\220\275\343\210\024\234\361)1\237\000\226\265x<\307\003ptUM\004b\302\n\342g\262w\230^2M\2534jQ\312\006\303;/\027t\"\375\231\307P\333\310I\327\257\226\002\000\\\276\026\276\274Z\252\372\032\323\\\001\370`\237\263\236\321La8N\360\006\204\243J\272\317\n\336\024S\324\024\251\212\f\314!\034\322\306\320\016\256\243\315\352?\377A)\226\365\377\trw+\213\210\366\212\024\251V\261T\320\327M\220\310Yx\002\242u1O\263\020\225\026\345\270\002x\263\356:\242\303\233\026\2666\320\256U\264\337\230\263 E8\261\214\020\240-M\307D\257\313\351\214M\026\242\347B\352\025\017\200\327\361\352\353\021\307\f\334{\b\2177wm\304\2570\202\005t0\202\003\\\240\003\002\001\002\002\017\001g_'\326\376z\343\344\254\276\t[\005\2360\r\006\t*\206H\206\367\r\001\001\013\005\0000D1\0130\t\006\003U\004\006\023\002FI1\0320\030\006\003U\004\n\f\021Telia Finland Oyj1\0310\027\006\003U\004\003\f\020Telia Root CA v20\036\027\r181129115554Z\027\r431129115554Z0D1\0130\t\006\003U\004\006\023\002FI1\0320\030\006\003U\004\n\f\021Telia Finland Oyj1\0310\027\006\003U\004\003\f\020Telia Root CA v20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\262\320?\007\274\342{\320k\231\370\342wi\347\316\235\244\003\274\202m\241\376\201e\037L'\254\216\000\272\026{\3530j\000\300\263th~\262\257\307\325b\263z?P\312\2146D$c\3226\351\f\205\366Cv\325L\241`rg\342(3\245\3131\270:\"#4\270}\275V\"@\235\352\364{\003\255h\374\262\201O\230\320t\352\215\345}\315c\303\243\366\336\222\302X\031\340\226\273\305\304\251=\245t\226\376\257\371\211\252\275\225\027T\330xD\361\fw\025\222\340\230B\247\244\326\252 \222\315\301\240\263\226\262:\204B\215}\325\225\344\326\333\351b\304X\263y\305\214\32353\203\237u\241R'a8\361Y=\216P\340\275y<\347l\226\376^\331\002e\264\216\\\320\0214\337]\277R\247\201\000\303\177\231E\231\025\325\027\310\nS\354c\363\231}\314i\022\206\302\027\360\001\236\277\204\274\321R\313\033\222f\316\244S\345\241\277\304\333\t\326\346\211V+\310\343|\336\343\377\211\3455n(\350l\013#Q\251%\005\353H\370\335\261\312\372l\bQ\357\267\030lD\312&\341s\306\211\006\201\345\212\254\260\342)\306\271$\263kD\021\364\245C\302LC\345p6\214\2663Wz\225.\202\240\364\\\020\263a\203\366\002\005\206.|-l\334\003Fn5\223\325z\225/\336 \330[~\224\220\004j\272Y=\004\005u\2357\242\016.=\353\301\244R\203\376\320k\324f\216\334\306\351\022N\035*W\252\020\274|^\202}\246\246\311\362-\271\365\027'\255\321\016\211T+\225\372\300\255\035\230\024x3B\206\n\251s\265\373t\r\267\0330\031\304Z\016\034'\267\332\030\320\377\212\310\005\272\361\252\034\2427\267\346H\244F,\224\352\250vbG\213\020S\007HWl\342\222M\266\256\005\313\334\301J^\217\254=\031N\302\355`u+\333\301\312B\325\002\003\001\000\001\243c0a0\037\006\003U\035#\004\0300\026\200\024r\254\3443y\252E\207\366\375\254\035\236\326\307/\206\330$90\035\006\003U\035\016\004\026\004\024r\254\3443y\252E\207\366\375\254\035\236\326\307/\206\330$90\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\240;Y\247\t\224>6\204\322~/9\245\226\227\372\021\255\374g\363q\t\362\262\211\204gD\257\271\357\355\226\354\234d\33320og\232\254~_\262\253\0016~\201\372\344\204^\322\2546\340kb\305}K\016\202m\322vb\321\376\227\370\2370|\030\371\264Rw\202\035v\333\323\035\251\360\301\232\000\275mu\330}\347\372\3078\243\234p\350Fy\003\257.t\333u\370nS\f\003\310\231\032\2115\031<\323\311T|\250\360,\346n\007yoj\341\346\352\221\202i\n\035\303~Y\242\236kF\025\230[\323\257F\035b\310\316\200RI\021?\311\004\022\303\023|?;\212\226\333<\240\036\n\264\213T\262$g\r\357\202\313\276<}\321\342\177\256\026\326VX\271\332 \261\203\025\241\357\212M2oA/\023R\202\224\327\032\301x\242Q\335+pm\267\032\371\367\260\340g\227V\333|aS\t\003(\002@\307\263\330\375\234pj\306(\303\205\351\342\355\032\223\240\336K\230\242\204>\005w\001\226=\373\264 \017\234r\002z\022/\325\243\272Qx\257*+DeN\265\375\n\350\301\315y\207a+\336\200WE\277g\361\233\221^\245\244\354YH\020\r8\307\260\372\303Dm\004\365xP\034\222\226[\332\365\270.\272[\317\345\360j\235K/Xs-O-\304\034>\364\263?\253\025\016;\031A\212\244\301W\022fqL\372S\343W\353b\225\t\236T\335\321\302<W<\2758\255\230d\267\270\003\232SV`]\263\330B\033\\K\022\212\034\353\353}\306zi\307'\177\244\370\213\362\344\224f\207K\351\224\007\t\022y\212\262\353t\004\334\316\364DY\340\026\312\305,X\327<{\317b\206jP}56f\247\3737\347(\307\330\320\255\245i\224\217\350\301\337$\370\033\0071\207\201\330]\366\350(\330JR\200\254\023\356P\024\036\230\3070\202\005\2450\202\003\215\240\003\002\001\002\002\024d\366\016ewaj\253;\264\352\205\204\273\261\211\270q\223\0170\r\006\t*\206H\206\367\r\001\001\f\005\0000Z1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\f\034TrustAsia Technologies, Inc.1$0\"\006\003U\004\003\f\033TrustAsia Global Root CA G30\036\027\r210520021019Z\027\r460519021019Z0Z1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\f\034TrustAsia Technologies, Inc.1$0\"\006\003U\004\003\f\033TrustAsia Global Root CA G30\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\3001\202a\222\344\224\033\n*e\320\276\006\251\207;Q\022\352pA\256\342\373t\352\n\215\271\263L\334\217\267\023ROT\030\341,s\225\221\305f;j\317\254cm\207S\360\367\3619\267\240Cc\260\304\003]W\251\347D\316\304\241\203e\366P>\261~\026\270:\212\002\320\226\037\000\315\005!\357\006m\335!\234\031CE\241\305\350\200\312\302\255@b\027\006\306\252\274\363\326\346\374P~fB\037<\213\246yy\206@5\237 \357?\353\213G\037\217\216\305\324\216\266,\311D\004\343\324Cu?\325?\257\034\314~F_\254\337d\020\212\357F\360\220\360\017-\364\210\013\261)\252\257\205\252IX\250\277c\2408\221\346\263\346wh\304\371*\031\204\273\016\341\365\257\211\354\245/P t\036\022As\036$\331\312\316,\241Y5\300\310\035F'aZ\217\371M\323ryf\036\237\025\220!-\375\355\213Vp\003JI>\177i1\022i\307\036\\\312z\023\213\350\346\365`\017\314\223,\204\177\361\374j\374\233G\235\333\255\210=\363vu3\327K\244\310\213\371\365CXO\313\310\003T\217\245\205x\004\032\363s\362\327\207\035A\237\347\330\027\316\032\234\017J\374\334DhTh\342A<\376,\204\2067<\315?/\242\333\347\367T\003_Y\323\367\221x\307\213wj\026\345I\205\220Erp/\221]\370>e@\013\031\231\311& Zh\3015\277O\247Q\361\330\021+[\340\232\236(;\n:\n\037\301\201\345.\360\246\271i\245\210\224\346k\023\177\321d?=\234pF\345\242\205{X\204'\334\304\200>g\232\232\307\2321\0160\354\346\027@\225\331E\355\001\226\252\277\f\363K\321c\367\023X\300\270\363\372g\335\233}mJ\3772L\265%;\377\034g\017\205\"Y\005\221\221Aw\201\320\205L\207\020q\377\236C\033\256\225u-\201\002\003\001\000\001\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024@\344\344\362#\3578\312\260\256W\177\362!0\0264\333\274\2220\035\006\003U\035\016\004\026\004\024@\344\344\362#\3578\312\260\256W\177\362!0\0264\333\274\2220\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000&;Q\341M8\3632\030\264\264^\341e^\304\224O\324\247a\243\370\300\3173\001\002\351\303\2525\017\361\224\023ww5\236-VQDn\341\306.(\036\377\332\354G\315\227D\027\367\340L\302\341||2zf\310Z\266\\SEWZE\324\005\231/.#U\356ch\337\323\033x\247\022\224\006\000u\rr\204\351.\274Zj\325\336/Y\307\243\354\322\207f\333\267T\265$\253\364Cx\333K\004\304o\335\346>f>)\362Khq\"\207\240\370\2613cv\343\r\205rD\"U?\034|\351\374\270\025\350R\372\252>\243!95t\211\246j\3029\372x\317\266\254\347\347\326V\377#\222.P\013\251\265\0073\3648_\244I\246\313epv\350\n\205\200K6=3\367\225Tu%\332\254\304s\202e\351R\365\\\3758\225\002ji0\305\034\nW\007\256\"\244,\371\305A\267\270\354\237OH\000\371\001\004U\314\254\37121\304u\225\006\240\177\321\215'\335\263\251\244r\207\376Y\213\232zt\026\335\026\245b)\353:\226\334\213\247hY\323\353w\2219\370\327\313\331\217_Z'\001}]h\031b\330\310\315\364\267rG\276[\227\316\362\255\242\231\223\255\224\313\223\366\022\t\225\266\253\327;\320?\021\3130\026.y\200\344g\201-]\355px\266`Y\254\341]Ec\217\310\337rh[\352\035\270\001\361~\373\347\212\263\343T\2408\t\340<\336B\362\302\355.\233\363\0375\2666\330\343\200\241\213\315\231d\017\302\252\253\261\312\365o\236C\215\204T\231\263n\300\022f\330p\020\361\00653C\250\234.\272\0241\316\020\177\034\206\343\217\322\325\370w\354\233\253\361/c\331B_\340g\201d\221\361\227/\374n&\3663\370\323\265\370\304b\2531Q%\002z\370\335ke\325mM0\310e\272h\024e\254'\013t\212\362\2070\202\002U0\202\001\334\240\003\002\001\002\002\024O#d\270\216\227c\236\306S\201\301vN\313*t\025\326\3270\n\006\b*\206H\316=\004\003\0030Z1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\f\034TrustAsia Technologies, Inc.1$0\"\006\003U\004\003\f\033TrustAsia Global Root CA G40\036\027\r210520021022Z\027\r460519021022Z0Z1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\f\034TrustAsia Technologies, Inc.1$0\"\006\003U\004\003\f\033TrustAsia Global Root CA G40v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\361\263\3158\344%C\345\336\031\t\273\201y\242\025_\025c\001\336\302\253\335\263\246\033gK\200\203\257\231\313\254\027\333+\226\312|RU\342\032\341=V\360/\026\b\372\025\274\233\273G\346?\356\250\341L\214\365\3236\3718]\253p\232G\r\342\201A\006\353I\371\260)\3353\354P\245\177y)\270 \230\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\245\273J\227\316\263+\177\2441\336\227\203Y\203\246oq\313\3360\035\006\003U\035\016\004\026\004\024\245\273J\227\316\263+\177\2441\336\227\203Y\203\246oq\313\3360\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003g\0000d\0020^\362\353\006\314I1\237@\000m\267~6\360M\021O\363\313\211:,x\221P\243[\300\312u&\362\277\220]\013\202\214`(\237\306p\232h\344\361\0020\\X\016Vv\317X\303\327\020\214\272\216\256\343\274duG\305U\220\343\375\272U\353\007\304S\2537\251\356!\262![`\217=2\361\325#\224\326X0\202\00210\202\001\267\240\003\002\001\002\002\0246t\341M|e\023\311\254\203U%\240>R~/Ph\3070\n\006\b*\206H\316=\004\003\0030X1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\023\034TrustAsia Technologies, Inc.1\"0 \006\003U\004\003\023\031TrustAsia TLS ECC Root CA0\036\027\r240515054156Z\027\r440515054155Z0X1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\023\034TrustAsia Technologies, Inc.1\"0 \006\003U\004\003\023\031TrustAsia TLS ECC Root CA0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\270\177\245[?\001>}\360\210m\256)\230\341\233\\S\231\333\367\b\377\325j\340\216\313D\246\360\301\214\275O\324\316\324\210S\350^W\327N\276,?\363\022\247\000\351\202\343*[2|K\233\024)\236\370-\203\265\353\2161I=&a\351\035r\213\211\266\n\273\23435\017\332\354\336\251J\037\3113\261\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024,\205S\273\261C\3152\352\236\243\207\376\242\230\250\246\223\351\0200\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020TG\327\303-a\206H\364yZU\r5/_\r\366glw@\032F\347\370h[N'\035\270\230}\177\223\277\bM\304\332E0\241\017^Jx\0021\000\243\221\207\362\0213\203\303\301\212\221:L+P\261\275\"\224]5\211s\203\305\233\031\376\264\241\351\324\241f\266\001\2456\371\330ha(\267t\341\24210\202\005\2000\202\003h\240\003\002\001\002\002\024\034\030\330\317\345S?\"5FST$<lG\321\\J\2340\r\006\t*\206H\206\367\r\001\001\f\005\0000X1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\023\034TrustAsia Technologies, Inc.1\"0 \006\003U\004\003\023\031TrustAsia TLS RSA Root CA0\036\027\r240515054157Z\027\r440515054156Z0X1\0130\t\006\003U\004\006\023\002CN1%0#\006\003U\004\n\023\034TrustAsia Technologies, Inc.1\"0 \006\003U\004\003\023\031TrustAsia TLS RSA Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\303\026\270\033j\244Ds\345\326N\364\271\317[\013\301\321\232\201\365c\260\217C\301\273\bZ\032z\341\007v&\037\217iV\276\3766`\320\f\203\315\224\352\347\305-\\/\005\026\002\236\n\250/\345`&T\226\370\230@\035\254\256\235tg/T\373\224c\230\343&J\203\306\225\266\tCP\315\r}\336D\016`\022O[5\275\277\2318m}l\332\342hs\037\3711\245\031\020s\005*\3032\031\205\3524\252\335B\0360\215?\236\265\036a\325o\275\000rr\255\022?\252\246Is\362\206\025\225\f\020_Qd\316\377w\270\311m\254\345\325\230\361\231.l\343\311D\371\265C'\bM\366~\336Dy\273\262\214\034\332\323Kl.\326\303x\267L\325\244\344\332\334\212\216\016\377\017\303\246`&(\3176\277\372W\n\354[?\3510\026{\304\333\304\324d\2400\373\345\375\035q\222\335)\217AX\336\000\255:\375=|\032\250\261\027\360N4xX%\326\205!\353y\035\320\334\253\317b<\260\307\227\213\326\320\237\323\376<\336\305\343\374:\203p\204!\035\t\302\241\374\273(!eS`z\220m\2268[\377\361\327z[m\323\311pIJ\272\035:\320P\3322 \031\344\213?\353\325\026&7<\373u\236\260\007p\270\024`w\334\366\017\\R\n\274]m\215Q\n\332\305\030\310\233m\334\260\203\263\177\243NxL\230%\253\362~. ^\202\025\246\326\330\217\254\345\3152\206\310\371\344\332\211\342;>\223\305\023j\377\307\367\030\374g\265\357\030,T\253@\323lM\355\305\310\2678Od\304\224LO\240\315\256\245\306'%u'm\306\332\234\216\260\005\231\325(\021\305!\324\270\374\307\226\253JdYak\023\374K\314\222\246\017\244Q\277\016X\220\331\202\2039\246_\263\372n\222\263\3153\016\205\250\361)\323\253Y\255\326\333\336\324+\201\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\270\007\221y\\\006\364F\375{Y\312Z&\221\247E+\370S0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000!\233j\005 ]\030\026\247\022\244\367G?\315\312;\256\216\300\202\316\334H%x\027l\340\340p\304\326\226\331\331\366\277z\234\023\273S\225\222\377\317\222\340\363\305'5W\250;\242\031\353\370\212\243\004\336i\213\344<<\275\345\257\320\022\033\345\211ks\233o%\002K\220\202\257@\302\255\272\232`$Z\201M\005\030\243\3423yz\013\037\223\355\3549J\365\023\004\354\215t\235\201\n\250o\350v\376\213O+i\022\206\n46\335\202\233oO\340s\335I\177(>\311;\243W\004\330\223\331<)\333\022\020h\341\304\211\270\006 \347\033z\274\261\223a\232\031@\021\265j\205W\001\361\266Z-&s'\226\371\271?[\320\210\235\344\240\375\272N\225\t\203\177w\334Q\005\224\235 qv\261\354\372\211\265\234.\205\361\271[$Z\261\t\253\332\312\032\007\315\206\337\333i\333\264H\030\000-\274\242\304\211E#\245\016\341De>\212\301j0\035\342`\370:\252\207\tB\271\201\222\334%\210\230\211\361|5\361b\312\356y\370\031/\376_\370\333\207\316\352\250\017\f\246\350\013\240<\340k\224\230\234\177\255\006\346\034\352B\020_\342&\025<79\367\327\274\356\270\345\357\003\356\275\"\373(\2064X\304Z\177a\242x\017^\363\312\235\274\033<\247\310-\366\247\"\021\312\003\330\347g\n\212\016\3135\21649\330\310\352\215\237d\3407\260l\327\305\217\301\220a&\333$\214\036J\300\210\3375\220\316?\002\364da\336\307\310\007\225\3362\030:\217\242B@$\345\3263]|\256\357\261MO\324W\2205j\334\256\004\227I\2114\227.0\004\347\230\367\333\013\001\220\301\037\n?\370\302\376N\372\333\232ss\026\274\005\270y\330Y\257\006\347?g89\261|\253\224\340)\024\246(\362\337m\342\232\333TC\370GX\243]t\025\234\301\253\260\30740\202\005\2630\202\003\233\240\003\002\001\002\002\024\023\002\325\342@L\222F\206\026g]\264\273\273\262k>\374\0230\r\006\t*\206H\206\367\r\001\001\013\005\0000a1\0130\t\006\003U\004\006\023\002TN1705\006\003U\004\n\f.Agence Nationale de Certification Electronique1\0310\027\006\003U\004\003\f\020TunTrust Root CA0\036\027\r190426085756Z\027\r440426085756Z0a1\0130\t\006\003U\004\006\023\002TN1705\006\003U\004\n\f.Agence Nationale de Certification Electronique1\0310\027\006\003U\004\003\f\020TunTrust Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\303\315\323\374\275\004S\335\f :\325\210.\005KA\365\203\202~\367Y\237\236\236c\350s\332\366\006\251O\037\264\371\013\0379\214\232 \320~\006\324\3544\331\206\274u[\207\210\360\322\331\324\243\n\262l\033\353I,>\254]\330\224\003\240\3544\3450\3045}\373&M\033n0T\330\365\200E\2349\255\234\311%\004M\232\220>N@n\212k\315)g\306\314-\340t\350\005W\nHP\372zC\332~\354[\232\016bv\376\352\235\035\205r\354\021\2735\350\037'\277\301\241\307\273H\026\335V\327\314N\240\341\271\254\333\325\203\031\032\205\321\224\227\327\312\243e\013\3638\371\002\256\335\366g\317\311?\365\212,G\032\231o\005\r\375\320\035\2021\374)\314\000X\227\221L\200\000\0343\205\226/\313A\302\213\020\204\303\t$\211\037\265\017\331\331wG\030\222\224`\\\307\231\003<\376\367\225\247}P\241\200\302\251\203\255X\226U!\333\206Y\324\257\306\274\335\201n\007\333`b\376\354\020n\332h\001\364\203\033\251>\242[#\327d\306\337\334\242}\330K\272\202\322Q\370f\277\006F\344y*&6y\217\037N\231\035\262\217\f\016\034\377\311]\300\375\220\020\246\2617\363\315:$n\264\205\220\277\200\271\f\214\325\233\326\310\361V?\032\200\211z\251\342\0332Q,>\362\337{\366]z)\031\216\345\310\2756q\213]L\302\035?\255X\242\317=pM\246P\230%\334#\371\270XA\bq\277O\270\204\240\217\000T\025\374\221mX\247\226;\353K\226'\315k\242\241\206\254\r|T\346fLf_\220\276!\232\002F-\344\203\302\200\271\317K>\350\177<\001\354\217^\315\177\322(B\001\225\212\342\227=\020!}\366\235\034\3054\241\354,\016\nR,\022Up$=\313\302\0245C]'N\276\300\275\252|\226\347\374\236a\255D\323\000\227\002\003\001\000\001\243c0a0\035\006\003U\035\016\004\026\004\024\006\232\233\037S}\361\365\244\310\323\206>\241sY\264\367D!0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\037\006\003U\035#\004\0300\026\200\024\006\232\233\037S}\361\365\244\310\323\206>\241sY\264\367D!0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\252\005n\266\335\025\311\277\263\306 \366\006G\260\206\223%\323\215\271\310\000?\227\365R'\210q\311t\375\353\312d\333[\357\036]\272\277\321\353\356\\i\272\026\310\363\271\217\3236.@I\007\rY\336\213\020\260I\005\342\377\221?K\267\335\002\216\370\201(\\\314\334m\257_\024\234}Xx\r\366\200\t\271\351\016\227)\031\270\267\353\370\026\313U\022\344\306}\273\304\354\370\265\034N>g\277\305_\033mmG(\252\004Xa\326v\277\"\177\320\007j\247dS\360\227\215\235\200?\273\301\007\333e\257\346\2332\232\303T\223\304\034\b\303D\373{c\021C\321j\032ajym\220O)\216G\005\301\022ii\326\30661\341\374\372\200\272\\O\304\353\2672\254\370ua\027\327\020\031\271\361\322\t\357zB\235[Z\013\324\306\225N*\316\377\007\327O~\030\006\210\361\031\265\331\230\273\256q\304\034\347tYX\357\f\211\317\213\037u\223\032\004\024\222HP\251\353W)\000\026\3436\034\310\370\277\3603\325A\017\304\314<\335\3513C\001\221\020+\036\321\271]\3152\031\213\217\214 w\327\"\304B\334\204\026\233%m\350\264Uq\177\260|\263\323qI\271\317R\244\004?\334=\240\273\2573\236\n0`\216\333\235]\224\250\275`\347b\200v\201\203\f\214\3140FI\342\f\322\250\257\353aq\357\347\"b\251\367\\dl\237\026\214g6'E\365\t{\277\366\020\n\361\260\215TC\214\004\272\243?\357\3425\307\371t\340o4A\320\277seW \371\233gzfh$N\200e\275\020\231\006Y\362e\257\270\306G\273\375\220x\213As.\257U\037\334;\222rn\204\323\320aL\r\314vW\342-\205\"\0256\r\353\001\235\353\330\353\304\204\231\373\300\f\3142\350\343w\332\203D\213\236U(\300\213X\323\220>N\033\000\361\025\255\203+\2320\202\005Z0\202\003B\240\003\002\001\002\002\020O\322+\217\365d\3103\236O4Xf#p`0\r\006\t*\206H\206\367\r\001\001\013\005\0000G1\0130\t\006\003U\004\006\023\002CN1\0210\017\006\003U\004\n\f\bUniTrust1%0#\006\003U\004\003\f\034UCA Extended Validation Root0\036\027\r150313000000Z\027\r381231000000Z0G1\0130\t\006\003U\004\006\023\002CN1\0210\017\006\003U\004\n\f\bUniTrust1%0#\006\003U\004\003\f\034UCA Extended Validation Root0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\251\t\007(\023\002\260\231\340d\252\036C\026zs\261\221\240u>\250\372\3438\000z\354\211j \017\213\305\260\2333\003Z\206\306X\206\325\301\205\273O\306\234@M\312\276\356i\226\270\255\2010\232|\222\005\353\005+\232H\320\270v>\226\310 \273\322\260\361\217\330\254EF\377\252g`\264w~j\037<\032Rz\004=\007<\205\r\204\320\037v\n\367j\024\337r\3434|WNV\001>y\361\252);l\372\370\217mM\3105\337\256\353\334$\356yE\247\205\266\005\210\336\210]%|\227dg\t\331\277Z\025\005\206\363\t\036\354X23\021\363wd\260v\037\344\0205\027\033\362\016\261l\244*\243s\374\t\037\0362\031S\021\347\331\263,.v.\241\243\336~j\210\t\350\362\007\212\370\262\315\020\347\342s@\223\273\b\321?\341\374\013\224\263%\357|\246\327\321\257\237\377\226\232\365\221{\230\013w\324~\350\007\322b\265\2259\343\363\361m\017\016e\204\212cT\305\200\266\340\236K}G&\247\001\b]\321\210\236\327\3032D\372\202J\nhT\1778S\003\314\244\0003dQY\013\243\202\221z^\354\026\302\363*\346b\332*\333Yb\020%J*\201\013G\007C\006p\207\322\372\223\021)zHM\353\224\307pM\257g\325Q\261\200 \001\001\264z\b\246\220\177N\340\357\007A\207\257j\245^\213\373\317P\262\232T\257\303\211\272X-\3650\230\2616r9~I\004\375)\247Ly\344\005W\333\224\271\026S\215F\263\035\225aWV\177\257\360\026[aXo6P\021\013\330\254+\225\026\032\016\037\b\31564e\020bf\325\200_\024 _-\f\240x\nh\326,\327\351o+\322J\005\223\374\236okg\377\210\361N\245iJR7\005\352\306\026\215\322\304\231\321\202+;\2725u\367QQX\363\310\007\335\344\264\003\177\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024\331t:\3440=\r\367\022\334~Z\005\237\0364\232\367\341\0240\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\2060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\0006\215\227\314B\025d)7\233&,\326\373\256\025i,k\032\032\367_\266\371\007LY\352\363\311\310\271\256\314\272.z\334\300\365\260-\300;\257\237p\005\021j\237%O\001)p\343\345\f\341\352Z|\334I\273\301\036*\201\365\026Kr\221\310\2421\271\252\332\374\235\037\363]@\002\023\374N\034\006\312\263\024\220T\027\031\022\032\361\037\327\fiZ\366qx\364\224}\221\013\216\354\220T\216\274o\241L\253\374td\375q\232\370A\007\241\315\221\344<\232\340\23329s\253*\325i\310x\221&1}\342\3070\361\374\024xw\022\016\023\364\335\026\224\277Kg{pS\205\312\260\273\3638M,\2209\300\r\302]k\351\342\345\325\210\215\326,\277\253\033\276\265(\207\022\027tn\374}\374\217\320\207&\260\033\373\271l\253\342\236=\025\301;.g\002X\221\237\357\370B\037,\267h\365u\255\317\265\366\377\021}\302\360$\245\255\323\372\240<\251\372]\334\245\240\357D\244\276\326\350\345\344\023\226\027{\006>2\355\307\267B\274v\243\330e8+85Q!\016\016o.4\023@\341+g\fmJA0\030#Z2U\231\311\027\340<\336\366\354y\255+X\031\242\255,\"\032\225\216\276\226\220]BW\304\371\024\0035+\034-QW\b\247:\336?\344\310\264\003s\302\301&\200\273\013B\037\255\r\257&r\332\314\276\263\243\203X\r\202\305\037FQ\343\234\030\314\215\233\215\354I\353uP\325\214(Y\312t4\332\214\013!\253\036\352\033\345\307\375\025>\300\027\252\373#n&F\313\372\371\261rki\317\"\204\013b\017\254\331\031\000\224\242v<\324-\232\355\004\236-\006b\0207R\034\205r\033'\345\314\3061\3547\354cY\233\013\035v\314~2\232\210\225\b6R\273\336v_vII\255\177\275e \262\311\301+v\030v\237V\2610\202\005F0\202\003.\240\003\002\001\002\002\020]\337\261\332Z\243\355]\276Ze e\003\220\3570\r\006\t*\206H\206\367\r\001\001\013\005\0000=1\0130\t\006\003U\004\006\023\002CN1\0210\017\006\003U\004\n\f\bUniTrust1\0330\031\006\003U\004\003\f\022UCA Global G2 Root0\036\027\r160311000000Z\027\r401231000000Z0=1\0130\t\006\003U\004\006\023\002CN1\0210\017\006\003U\004\n\f\bUniTrust1\0330\031\006\003U\004\003\f\022UCA Global G2 Root0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\305\346+o|\357&\005'\243\201$\332o\313\001\371\231\232\2512\302\"\207aA\221;\313\303h\033\006\305L\251+\301g\027\"\035+\355\371)\211\223\242x\275\222k\240\243\r\242~\312\223\263\246\321\2145\325u\371\027\366\317E\305\345z\354w\223\240\217#\256\016\032\003\177\276\324\320\355.{\253F#[\377,\346Tz\224\300*\025\360\311\215\260z;$\341\327h\3421<\0063F\266T\021\246\245/\"T*X\r\001\002\361\372\025Qgl\300\372\327\266\033\177\321V\210/\032:\215;\273\202\021\340G\000\320R\207\253\373\206~\017$k@\2354g\274\215\307-\206oy>\216\251<\027K\177\260\231\343\260q`\334\013\365d\303\316C\274mq\271\322\336'[\212\350\330\306\256\341Y}\317(-5\270\225V\032\361\262XK\267\0227\310|\263\355K\200\341\215\3722#\266o\267H\225\b\261DN\205\214:\002T /\337\277WO;:\220!\327\301&5T \354\307?G\354\357Z\277Kz\301\255;\027P\\b\330\017KJ\334+\372n\274s\222\315\354\307P\350A\226\327\251~m\330\351\035\217\212\265\271X\222\272J\222+\fV\375\200\353\b\360^)n\033\034\f\257\217\223\211\255\333\275\243\236!\312\211\031\354\337\265\303\032\353\026\376x6L\326n\320>\027\034\220\027k&\272\373z/\277\021\034\030\016-s\003\217\240\3455\240Z\342Lu\035q\34198Sx@\314\203\223\327\n\236\235[\217\212\344\345\340H\344H\262G\315N*u*{\362\"\366\311\276\t\221\226Wz\210\210\254\356p\254\371\334)\343\f\034;\022ND\326\247N\260&\310\363\331\032\227\221h\352\357\215F\006\322VEX\232<\f\017\203\270\005%\3039\317;\2444\211\267y\022/G\305\347\251\227i\374\246wg\265\337{\361ze\025\344aVe\002\003\001\000\001\243B0@0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\201\304\214\314\365\3440\377\245\f\b_\214\025g!t\001\337\3370\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\023e\"\365\216+\255D\344\313\377\271h\346\303\200H=\004{\372#/z\3556\332\262\316m\366\346\236\345_X\217\31372\241\310e\266\2568=5\033>\274;\266\004\320\274\371I\365\233\367\205\3056\266\313\274\370\3109\325\344_\007\275\025T\227t\312\312\355O\272\272dv\237\201\270\204EIL\215o\242\353\261\314\321\303\224\332D\302\346\342\352\030\350\242\037'\005\272\327\345\326\251\315\335\357v\230\215\000\016\315\033\372\003\267\216\200X\016'?R\373\224\242\312^e\311\326\204\332\2715q\363&\300Ow\346\201'\322w;\232\024oy\364\366\320\341\323\224\272\320WQ\275'\005\r\301\375\310\0220\356o\215\021+\b\235\324\324\277\200E\024\232\210D\3320\352\264\247\343\356\357[\202\325>\326\255x\222\333\\<\363\330\255\372\270k\177\3046(\266\002\025\212T,\234\260\027s\216\3207\243\024<\230\225\000\f)\005[\236II\261_\307\343\313\317'e\2165\027\267W\3100\331A[\271\024\266\350\302\017\2241\247\224\230\314j\353\265\341'\365\020\250\001\350\216\022b\350\210\314\265\177F\227\300\233\020f8\0326F_\"h=\337\311\306\023'\253S\006\254\242<\206\006eo\261~\261)D\232\243\272Ii(i\217\327\345_\255\004\206do\032\240\f\305\bb\316\200\243\320\363\354h\336\2763\307\027[\177\200\304LL\261\246\204\212\303;\270\t\315\024\201\272\030\343TW6\376\333/|G\241:3\310\371X;DO\261\312\002\211\004\226(h\305K\270&\211\273\3263/P\325\376\232\211\272\0302\222T\306[\340\235\371^\345\r\"\233\366\332\342\310!\262b!\252\206@\262.d\323_\310\343~\021gE\037\005\376\343\242\357\263\250\263\363}\217\370\f\037\"\037-p\264\270\0014v0\000\345#x\247V\327P\037\212\373\006\365\302\031\360\3200\202\002\2170\202\002\025\240\003\002\001\002\002\020\\\213\231\305Z\224\305\322qV\336\315\211\200\314&0\n\006\b*\206H\316=\004\003\0030\201\2101\0130\t\006\003U\004\006\023\002US1\0230\021\006\003U\004\b\023\nNew Jersey1\0240\022\006\003U\004\007\023\013Jersey City1\0360\034\006\003U\004\n\023\025The USERTRUST Network1.0,\006\003U\004\003\023%USERTrust ECC Certification Authority0\036\027\r100201000000Z\027\r380118235959Z0\201\2101\0130\t\006\003U\004\006\023\002US1\0230\021\006\003U\004\b\023\nNew Jersey1\0240\022\006\003U\004\007\023\013Jersey City1\0360\034\006\003U\004\n\023\025The USERTRUST Network1.0,\006\003U\004\003\023%USERTrust ECC Certification Authority0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004\032\254TZ\251\371h#\347z\325$oS\306Z\330K\253\306\325\266\321\346sq\256\335\234\326\fa\375\333\240\211\003\270\005\024\354W\316\356]?\342!\263\316\367\324\212y\340\243\203~-\227\320a\304\361\231\334%\221c\253\1770\243\264p\342\307\2413\234\363\277.\\S\261_\263}2\177\2124\343yy\243B0@0\035\006\003U\035\016\004\026\004\024:\341\t\206\324\317\031\302\226vtIv\334\3405\306cc\2320\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\n\006\b*\206H\316=\004\003\003\003h\0000e\00206g\241\026\b\334\344\227\000A\035N\276\341c\001\317;\252B\021d\240\235\2249\002\021y\\{\035\372d\271\356\026B\263\277\212\302\t\304\354\344\261M\0021\000\351*aG\214RJKN\030p\366\326D\326n\365\203\272mX\275$\331VH\352\357\304\242F\201\210j:F\321\251\233M\311a\332\321]Wj\0300\202\005\3360\202\003\306\240\003\002\001\002\002\020\001\375m0\374\243\312Q\250\033\274d\0165\003-0\r\006\t*\206H\206\367\r\001\001\f\005\0000\201\2101\0130\t\006\003U\004\006\023\002US1\0230\021\006\003U\004\b\023\nNew Jersey1\0240\022\006\003U\004\007\023\013Jersey City1\0360\034\006\003U\004\n\023\025The USERTRUST Network1.0,\006\003U\004\003\023%USERTrust RSA Certification Authority0\036\027\r100201000000Z\027\r380118235959Z0\201\2101\0130\t\006\003U\004\006\023\002US1\0230\021\006\003U\004\b\023\nNew Jersey1\0240\022\006\003U\004\007\023\013Jersey City1\0360\034\006\003U\004\n\023\025The USERTRUST Network1.0,\006\003U\004\003\023%USERTrust RSA Certification Authority0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\200\022e\0276\016\303\333\b\263\320\254W\rv\355\315'\323L\255P\203a\342\252 M\t-d\t\334\316\211\237\314=\251\354\366\317\301\334\361\323\261\326{7(\021+G\3329\306\274:\031\264_\246\275}\235\243cB\266v\362\251;+\221\370\342o\320\354\026 \220\t>\342\350t\311\030\264\221\324bd\333\177\243\006\361\210\030j\220\"<\274\376\023\360\207\024{\366\344\037\216\324\344Q\306\021gF\bQ\313\206\024T?\2743\376~l\234\377\026\235\030\275Q\2165\246\247f\310rg\333!f\261\324\233x\003\300P:\350\314\360\334\274\236L\376\257\005\2265\037WZ\267\377\316\371=\267,\266\366T\335\310\347\022:M\256L\212\267\\\232\264\267 =\312\177\"4\256~;hf\001D\347\001NFS\2333`\367\224\276S7\220sC\3632\303S\357\333\252\376tNi\307k\214`\223\336\304\307\f\337\3412\256\314\223;Qx\225g\213\356=V\376\f\320i\017\033\017\363%&k3m\367nG\372sC\345~\016\245f\261)|2\204cU\211\304\r\301\223T0\031\023\254\323}7\247\353]:l5\\\333A\327\022\332\251I\013\337\330\200\212\t\223b\216\265f\317%\210\315\204\270\261?\2449\017\331\002\236\353\022L\225|\363k\005\251^\026\203\314\270g\342\350\023\235\314[\202\323L\263\355[\377\336\345s\254#;-\000\2775Ut\tI\330IX\032\177\2226\346Q\222\016\363&}\034M\027\274\311\354C&\320\277A_@\251DD\364\231\347W\207\236P\037WT\250>\375tc/\261Pe\t\346XB.C\032L\264\360%GY\372\004\036\223\324&FJP\201\262\336\276x\267\374g\025\341\311W\204\036\017c\326\351b\272\326_U.\352\\\306(\b\004%9\270\016+\251\362L\227\034\007?\rR\365\355\357/\202\017\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024Sy\277Z\252+J\317T\200\341\330\233\300\235\362\262\003f\3130\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\r\006\t*\206H\206\367\r\001\001\f\005\000\003\202\002\001\000\\\324|\r\317\367\001}A\231e\fs\305R\237\313\370\317\231\006\177\033\332C\025\237\236\002UW\226\024\361R<'\207\224(\355\037:\0017\242v\374SP\300\204\233\306kN\272\214!O\242\216Ub\221\363i\025\330\274\210\343\304\252\013\375\357\250\351KU*\006 mUx)\031\356_0\\K$\021U\377$\232n^*+\356\013M\237\177\367\0018\224\024\225C\007\t\373`\251\356\034\253\022\214\240\232^\247\230jYm\213?\b\373\310\321E\257\030\025d\220\022\017s(.\305\342$N\374X\354\360\364E\376\"\263\353/\216\322\331Ea\005\301\227o\250vr\217\213\2146\257\277\r\005\316q\215\346\246o\037l\246qb\305\330\320\203r\f\361g\021\211\f\234\023Lr4\337\274\325q\337\252q\335\341\271l\214<\022]e\332\275W\022\266Ck\377\345\336Mf\021Q\317\231\256\354\027\266\350q\221\214\336I\376\3355q\242\025'\224\034\317a\343&\273o\243g%!]\346\335\035\013.h\033;\202\257\354\203g\205\324\230Qt\261\271\231\200\211\377\177x\031\\yJ`.\222@\256L7*,\311\307b\310\016]\3676[\312\340%%\001\264\335\032\007\234w\000?\320\334\325\354=\324\372\273?\314\205\326o\177\251-\337\271\002\367\365\227\232\2655\332\303g\260\207J\251(\236#\216\377\\'k\341\260O\363\007\356\000.\324Y\207\313RA\225\352\364G\327\356dAU|\215Y\002\225\335b\235\302\271\356Z(t\204\245\233\267\220\307\f\007\337\365\2116t2\326(\301\260\260\013\340\234L\303\034\326\374\343i\265GF\201/\242\202\253\323cDp\304\215\377-3\272\255\217{\265p\210\256>\031\317@(\330\374\310\220\273]\231\"\365R\346X\305\037\2101C\356\210\035\327\306\216<Cj\035\247\030\336}=\026\361b\371\312\220\250\3750\202\005G0\202\003/\240\003\002\001\002\002\t\021\0004\266N\3066-60\r\006\t*\206H\206\367\r\001\001\013\005\0000A1\0130\t\006\003U\004\006\023\002RO1\0240\022\006\003U\004\n\023\013CERTSIGN SA1\0340\032\006\003U\004\013\023\023certSIGN ROOT CA G20\036\027\r170206092735Z\027\r420206092735Z0A1\0130\t\006\003U\004\006\023\002RO1\0240\022\006\003U\004\n\023\013CERTSIGN SA1\0340\032\006\003U\004\013\023\023certSIGN ROOT CA G20\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\300\305u\031\221}Dtt\207\376\016;\226\334\330\001\026\314\356c\221\347\013o\316;\ni\032|\302\343\257\202\216\206\327^\217W\353\323!Y\37597B0\276P\352\266\017\251\210\330.-i!\347\3217\030N}\221\325\026_k[\000\3029C\r6\205R\271Se\017\035B\345\217\317\005\323\356\334\f\032\331\270\213x\"g\344i\260h\305<\344lZF\347\315\307\372\357\304\354K\275j\244\254\375\314(Q\357\222\264)\253\2535\232L\344\304\b\306&\314\370i\237\344\234\360)\323\\\371\306\026%\236#\303 \301=\017?8@\260\376\202D8\252Z\032\212kcX8\264\025\323\266\021i{\036T\356\214\032\"\254r\227?#Y\233\311\"\204\301\007O\314\177\342W\312\022p\273\246e\363iuc\275\225\373\033\227\315\344\250\257\366\321N\250\331\212q$\3156=\274\226\304\361l\251\256\345\317\rn(\r\260\016\265\312Q{x\024\303 /\177\373\024U\341\021\231\375\325\n\241\236\002\343b_\3535K,\270r\350>=O\254,\273.\206\342\243v\217\345\223*\317\245\253\310\\\215K\006\377\022F\254x\313\024\0075\340\251\337\213\351\257\025O\026\211[\275\366\215\306Y\256\210\205\016\301\211\353\037g\305E\216\377m76+xf\203\221Q+=\377Qwvb\241\354g>>\201\203\340V\251P\037\037z\231\253c\277\204\027w\361\r;\337\367\234a\2635\230\212:\262\354<\0327?~\217\222\317\331\022\024d\332\020\002\025A\377O\304\353\034\243\311\372\231\367F\351\341\030\331\261\2702-\313\024\fP\330\203e\203\356\271\\\317\313\005ZL\372\031\227k\326]\023\323\302\\T\2742s\240x\365\361m\036\313\237\245\246\237\"\334\321Q\236\202yd`)\023>\243\375Orj\253\342\324\345\270$U,DK\212\210D\234\312\204\323*;\002\003\001\000\001\243B0@0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\202!-f\306\327\240\340\025\353\316L\tw\304`\236Tn\0030\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000`\336\032\270\347\362`\202\325\0033\201\313\006\212\361\"I\351\350\352\221\177\3063^h\031\003\206;C\001\317\007p\344\b\036e\205\221\346\021\"\267\365\002#\216\256\271\036}\037~l\346\275%\325\225\032\362\005\246\257\205\002o\256\370\3261\377%\311J\310\307\212\251\331\237KI\233\021W\231\222C\021\336\2663\244\314\327\215d}\324\315<(,\264\232\226\352M\365\304D\304%\252 \200\330)U\367\340A\374\006&\377\2716\365C\024\003fx\341\021\261\332 _F\000x\000!\245\036\000(axo\250\001\001\217\2354\232\377\3648\220\373\270\321\263r\006\311q\346\201\305y\355\013\246y\362\023\013\234\367]\016{$\223\264H\333\206_\336P\206x\347@\3461\250\220vpa\257\2347,\021\265\202\267\252\256$4[r\fi\r\315Y\237\366q\257\234\013\321\n8\371\006\"\203S%\f\374Q\304\346\276\3429\225\013$\255\257\321\225\344\226\327tdkqN\002<\252\205\363 \243C9v[lP\376\232\234\024\036e\024\212\025\275\243\202EZIVj\322\234\261c2\345a\340S\"\016\247\nI\352\313~\037\250\342b\200\366\020ER\230\006\030\336\245\315/\177\252\324\351>\br\354#\003\002<\246\252\330\274gt=\024\027\373TK\027\343\323y=mkI\311(\016.tP\277\f\331F:\020\206\311\247?\351\240\354\177\353\245wXiq\346\203\n7\362\206Ij\276y\b\220\366\002\026d>\345\332L~\f4\311\371_\266\263(Q\247\247+\252I\372\215e)N\343k\023\247\224\243-Qmx\fD\313\337\336\bo\316\243d\253\323\225\204\324\271RTr{\226%\314\274i\343Hn\r\320\307\235'\232\252\370\023\222\335\036\337c\2375\251\0266\354\214\270\203\364=\211\217\315\264\027^\327\263\027A\020]'s`\205WI\"\0070\202\002@0\202\001\345\240\003\002\001\002\002\f\001TH\357!\375\227Y\r\365\004\n0\n\006\b*\206H\316=\004\003\0020q1\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1\0270\025\006\003U\004a\f\016VATHU-235844971\0360\034\006\003U\004\003\f\025e-Szigno Root CA 20170\036\027\r170822120706Z\027\r420822120706Z0q1\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1\0270\025\006\003U\004a\f\016VATHU-235844971\0360\034\006\003U\004\003\f\025e-Szigno Root CA 20170Y0\023\006\007*\206H\316=\002\001\006\b*\206H\316=\003\001\007\003B\000\004\226\334=\212\330\260{o\306'\276D\220\261\263V\025{\216C$}\032\204Y\356ch\262\306^\207\320\025H\036\250\220\255\275S\242\332\336:\220\246`_h2\265\206A\337\207[,{\305\376|z\332\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024\207\021\025\b\321\252\301x\f\261\257\316\306\311\220\357\2770\004\3000\037\006\003U\035#\004\0300\026\200\024\207\021\025\b\321\252\301x\f\261\257\316\306\311\220\357\2770\004\3000\n\006\b*\206H\316=\004\003\002\003I\0000F\002!\000\265W\335\327\212U\0136\341\206D\372\324\331h\215\270\334#\212\212\r\324/}\352s\354\277Ml\250\002!\000\313\245\264\022\372\347\265\350\317~\223\374\3635\217oNZ|\264\274N\262\374r\252[Y\371\347\33410\202\002\3170\202\0021\240\003\002\001\002\002\r\000\350o\030{\3269k\230JI\230\n0\n\006\b*\206H\316=\004\003\0040u1\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1\0270\025\006\003U\004a\f\016VATHU-235844971\"0 \006\003U\004\003\f\031e-Szigno TLS Root CA 20230\036\027\r230717140000Z\027\r380717140000Z0u1\0130\t\006\003U\004\006\023\002HU1\0210\017\006\003U\004\007\f\bBudapest1\0260\024\006\003U\004\n\f\rMicrosec Ltd.1\0270\025\006\003U\004a\f\016VATHU-235844971\"0 \006\003U\004\003\f\031e-Szigno TLS Root CA 20230\201\2330\020\006\007*\206H\316=\002\001\006\005+\201\004\000#\003\201\206\000\004\000h\017\337\242|<\252t\210a\n\215\302L\245\001\"\024\324\367`wB\234\n8`\241\214g>\263c\351\372\221\260\213K\3469\337\002\3020\001R\000\277\337\214\355Y\2552e\253\tYP\265\031\302h\034\000\340\005_\332P&\034\303\254\004\"\305:M\357\351WX6\243\301\031S\020\n\321\315?\357K5\032C\217B\023L\271,\032\234\2760\266\304\336\334K\235\344\244<\313.\331\255\337\337}\t\337.\222\377\241\243c0a0\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\035\006\003U\035\016\004\026\004\024Y\204\002bZFx\365]\334\217\n\020(#\334\325\326\373E0\037\006\003U\035#\004\0300\026\200\024Y\204\002bZFx\365]\334\217\n\020(#\334\325\326\373E0\n\006\b*\206H\316=\004\003\004\003\201\213\0000\201\207\002B\001-\332\256\365.x\266f\270\237\266p\177ft\317\354\216|\376\300\001y\232\316R\002\347\303\321\fzm\313\265^\356\027\244\233\333\004v\356))\350\257\373\255\254R\364\327+\326w\204\020\275\305\322(h4\002A5vZu\363\222\206\b\365\262\036\n\366e\013\332v\307R\377\013\036\200p\"0\3033\333\030\355\204\327\213\354\355\323\250c\201\265V|G\307V0\224hsk\322.\251\271\331,\034)\275\f\272\271e\2130\202\002\0170\202\001\225\240\003\002\001\002\002\024nj\274Y\252S\276\2309g\242\322k\244;\346m\034\326\3320\n\006\b*\206H\316=\004\003\0030G1\0130\t\006\003U\004\006\023\002CN1\0340\032\006\003U\004\n\023\023iTrusChina Co.,Ltd.1\0320\030\006\003U\004\003\023\021vTrus ECC Root CA0\036\027\r180731072644Z\027\r430731072644Z0G1\0130\t\006\003U\004\006\023\002CN1\0340\032\006\003U\004\n\023\023iTrusChina Co.,Ltd.1\0320\030\006\003U\004\003\023\021vTrus ECC Root CA0v0\020\006\007*\206H\316=\002\001\006\005+\201\004\000\"\003b\000\004ePJ\256\214y\226J\252\034\b\303\243\242\315\376YVAw\375&\224B\273\035\315\b\333s\262[u\363\317\234N\202\364\277\370a&\205l\326\205[rp\322\375\333b\264\337S\213\275\261DXbB\t\307\372\177[\020\347\376@\375\300\330\303+2\347p\246\267\246 U\035{\200]K\217gL\361\020\243B0@0\035\006\003U\035\016\004\026\004\024\2309\315\276\330\262\214\367\262\253\341\255$\257{|\241\333\037\3170\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\n\006\b*\206H\316=\004\003\003\003h\0000e\0020W\235\335V\361\307\343\351\270IPk\233i\303o\354\303}%\344W\225\023@\233R\323;\363@\031\274&\307-\006\236\265{6\237\365%\324ck\000\0021\000\351\323\306\236V\232*\314\241\332?\310f+\323X\234 \205\372\253\221\212pp\0218`d\013b\t\221X\000\371M\3734h\332\t\255!\006\030\224\3160\202\005V0\202\003>\240\003\002\001\002\002\024C\343q\023\330\263Y\024]\267\316\214\3755\375o\274\005\215E0\r\006\t*\206H\206\367\r\001\001\013\005\0000C1\0130\t\006\003U\004\006\023\002CN1\0340\032\006\003U\004\n\023\023iTrusChina Co.,Ltd.1\0260\024\006\003U\004\003\023\rvTrus Root CA0\036\027\r180731072405Z\027\r430731072405Z0C1\0130\t\006\003U\004\006\023\002CN1\0340\032\006\003U\004\n\023\023iTrusChina Co.,Ltd.1\0260\024\006\003U\004\003\023\rvTrus Root CA0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\275U|a\323\270\035\004b\005\240\256l\267p\264A\352K\003^\020?\220Z\034\213;\260f\213lH\246\034\"\272\325@\222\3563\262#Y\311\216\274X\332\213\236\320\031\362/Y\306\214cZ\272\237\243\013\260\263\232\\\272\021\270\022\351\f\273\317nl\200\207)\024\003,\215$\232\310d\203\265j\254\023,3\361\237\334,a<\032?pU\233\255\000R\177\317\004\271\3766\372\234\300\026\256b\376\226LC~U\024\276\032\263\322m\302\257vf\225k*\260\224w\205^\004\017b\035cu\367k\347\313[\232p\354>g\005\360\376\007\b\200\317(\333\005\306\024'/\206}\360'\336\377\346~3H\347\013\036X\321'+S\016WJe\327\373\242\200`\374L\2745S\001j\227r\202\257\361\035p\350\234\365\357^\302l\307G~Z\224\205&M;\272\353L\350\260\t\302e\302\235\235\t\233N\265\227\005\254\365\006\240\3676\005~\364\220\262k\304\264\371d\352\351\032\n\310\r\250\355'\311\324\347\263\271\253\202\"\220'=*\350|\220\357\274O\375\342\n$\247\336e$\244]\352\300v0\323wP\370\r\004\233\2246\001s\312\006X\246\323;\334\372\004F\023U\212\311DG\270Q9\032.\3504\342y\313YJ\n\177\274\246\357\037\003gjY+%b\223\331S\031f<'b)\206M\244k\356\377\324N\272\325\264\342\216HZ\000\031\t\361\005\331\316\221\261\367\353\3519O\366o\004C\232U\365>\005\024\275\277\263Y\264\330\2163\204\243\220R\252\263\002\225`\371\fLh\371\356\325\027\r\370qW\265%\344)\356e]\257\321\356<\027\013ZC\305\245\206\352$\236\342\005\007\3344B\022\221\3269t\256LA\202\333\362\246H\321\263\233\3633\252\363\246\300\305N\365\364\235vc\346\002\306\"K\301\225?Pd,T\345\266\360<)\317W\002\003\001\000\001\243B0@0\035\006\003U\035\016\004\026\004\024Tbpc\361u\204CX\216\321\026 \261\306\254\032\274\366\2110\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000)\272\222I\247\255\360\361p\303\344\227\360\237\251%\325k\2364\376\346\032d\366:kR\262\020x\032\237L\332\212\332\354\0347R\340BK\373lv\312$\0139\022\025\235\237\021-\374yd\334\340\340\365\335\340W\311\245\262vpP\244\376\267\np\325\2404\361u\327MI\272\021\321\263\330\354\202\377\353\016\304\277d-}cn\027x\354]|\210\310\353\216Wv\331Y\004\372\274R\037E\254\360z\200\354\354ov\256\221\333\020\216\004\334\222\337\240\366\346\256I\323\301l\022\033\314)\252\371\b\245\3427\024\312\261\270f\357\032\202\344\360\370\361\247\026i\267\333\251a<\237\3651\313\344\000F\302/t\261\261\327\201\356\250&\225\274\210\257L5\007*\002\312x\024mG+@V\351\313*`\241g\003\240\316\214\274\260rg\3041\316\3334\345%\003`%{q\230\344\300\033+_tB\322K\305Y\b\007\207\276\305\303\177\347\226\331\341\334(\227\326\217\005\343\365\233N\312\035PG\005S\260\3129\347\205\240\211\301\005;\0017\323?I\342w\353#\310\210f;=9v!F\361\354_#\270\353\242fut\301@\367\330h\232\223\342-\251.\275\034\243\036\310t\306\244-z \253;\270\260F\375o\335_RUub\360\227\240|\3278\375%\337\315\240\233\020\317\213\2708^^\305\264\246\0026\241\036_\034\317\342\226\235)\252\375\230\256R\341\363AR\373\251.r\226\237'\343\252s}\370\032#f{;\253e\2602\001K\025>=\242O\f+5\242\306\331g\02250\315v.\026\263\231\236MON-;4C\341\232\016\r\244f\227\272\322\034JL,*\213\213\201Oq\032\251\335\\{{\b\305\000\r7@\343|{T_/\205_v\366\367\247\260\034WV\301r\350\255\242\257\2153I\272\037\212\334\346t|`\206o\207\227{0\202\005\2270\202\003\177\240\003\002\001\002\002\024vi\226\266\324\032y\221\"\244t\274\032\277M\305U\037?\2670\r\006\t*\206H\206\367\r\001\001\013\005\0000S1=0;\006\003U\004\003\f4CCR agent-proxy interception CA (production) 2026-081\0220\020\006\003U\004\n\f\tAnthropic0\036\027\r260805230004Z\027\r360802230004Z0S1=0;\006\003U\004\003\f4CCR agent-proxy interception CA (production) 2026-081\0220\020\006\003U\004\n\f\tAnthropic0\202\002\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\002\017\0000\202\002\n\002\202\002\001\000\262\2755\024\376\227\267o\212\351d\002~\f\321\314X\374\300\021\330t\004m\312\225\353'\323\221\223\221\355M\235\177\236q\361Co6\006>\346\3170)\326=\254\313\261w~V`\265F\3448\215\334j{5\341T)\f\341\002\276g\342+\003\223 \025\0241Cf\261y\347\337\276\225k\214>\335\351\235\206\032\030\211\360d\371\257\200\234+D\206\373\016\367\204V\002\004\377\212\3232f**\357\342\032\241!\300\367iJ=\366r\020\020\310\227\301#\304\241\256x\200\302\235bI\267\006\323\215\366 \301\375\20293x\245}\001\003\016\301\205\027))\241\371\334\210\t\031|\005\022\336\305\021\013r\2468\241\254\317\313Z\205\207\023\350\341HR\267\371\253\363\350\277\333\343\336\275\240o\030\344\025v&\006\253\024\256\325\210B{\004\326R\237\226\371\314\351\200[\252\376\331iw4//L\333,\261!W\177b\020\2315j\273?\374\352\241 \256O?;\223\345\267\n\311\276\347\020\000\375\314\274\257\347\206~\221\325,\314)F&\251\rh\212-\277\241\230qI\243J\2440\342\342\322\303S\305\232\321t29\033\332\305\212s\326\247\310N\360\253\b\326\035\323g\341\204\301\365em}\3563\3044\312\265\273=\220\223\364d\016\3011\316_\000\f\340\347\"\305_\204\006\327I\351\355\177\b3\304\330\276|\027rm\264\216%\3525:Jq\265\354\334)\352\207\331b\004\335\n \232\237:\257\025\314\0222\256\254\314\216]P\242\302\264\"\373\236\3266\022\177FTk;s\253\256\033\274\001px\027\212!\3461#%\226\242d:oz\212R\362`\226Z\305\362\022yJ&\327\310b\233T\235\356e\007%\346\331\261a\212\374\031L\315\021Q\020\325\371\232#,\007\033/\260U\203\267\323\302\226\251z\313\215\312m\234!s\026\017~\302\001R<\314U\002\003\001\000\001\243c0a0\037\006\003U\035#\004\0300\026\200\024\237\347\251-a\234t^\310\334\213\373\024\fci\223\351K\3140\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\016\006\003U\035\017\001\001\377\004\004\003\002\002\0040\035\006\003U\035\016\004\026\004\024\237\347\251-a\234t^\310\334\213\373\024\fci\223\351K\3140\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\002\001\000\022\224\332\3439\316\007\f\3466\334\247Z\003s&\262\017\374\027\374\301\302\037%\324\307\233\353T{\324,\262\332`\273\362m\322\376X\246\266\364\322\307\247\257U\254.\000\003\342Em\025b+cu*\002\361\026\267\024\202\365 \253\357H\277)U\224E\303\346\257\024\020\262\367\211Kq\201\314\2567\347\201\037lQ\267z\251\226\032C\373\346\317'\333\224d\242\216\274\023\227\\T?q%\tP\217$\251\200\002d\273\034k\n\315\235\252 \333\002\373\275\366\201y\341\200\341t\322G\375I\3102x`(\223T\032\013\277DN%Hrt\300\351$]\305+(\3440\361\352i\366\227\261\035\370 \244\216\037\217\013<Q\001\343\231\345*V\332\221\321\017\365l,\204\353VF{H]\r\017\3249,\2471pHDv\336\367bY\245\030\245\226W\330\310\007x\262\243\215\352L\244\027\377\260\304\023\340\355\245\026\177\257\203\030\214-\274\037Kr\214\022to-\276\236\236\367\213I\274\347\200O:\245\017_<&%\361~u\216\fG\001!1EL\025\031\227\330\331G\360\217j\314U\371c\254\361\251\026\372\340t\001v\007\316\261\221\247a;}\267\370@\235@|\037\305\341\204\b\315\272K^\344\347{\023\252y\022U\256\373&\312\260n\345\367\337\315\372\223\0215\242/\370\023=\223\361\312P\367\003\311v\030\276\256n.\343\276\262\266\272\024VHXE>\213\235B\354/\276\247\337\342\347\206vX\200\322\036\377\360\212\2077|\017\365{\225\202\253k\345\262\322<\316\350@\330&\312E>\355\3706\241\\\032SO\203Jx\035\202\275\202F\354j\273\313\261\217\250\344J\373(R\363&\371\364\021\343REO\225\\F\207\261\026`^\210\251\206%\306\254\277\234\f\200\375^\213\351\361\315\321J\347\320\372\203\030\357\003\200'\215\263#\346\262\177?\3750\202\003\2510\202\002\221\240\003\002\001\002\002\023\016%\351.$\367f<&\220<!8\342L\250\247\032\2360\r\006\t*\206H\206\367\r\001\001\013\005\0000R1\0220\020\006\003U\004\n\023\tAnthropic1<0:\006\003U\004\003\0233sandbox-egress-gateway-production Egress Gateway CA0\036\027\r260213224616Z\027\r360211224615Z0R1\0220\020\006\003U\004\n\023\tAnthropic1<0:\006\003U\004\003\0233sandbox-egress-gateway-production Egress Gateway CA0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\251\001\345\343o\f\350\266`?B\327\372\006\364\312\221O\036\f`\210w\353H+[\300\n\032>@\260%.\256\225\016\0249c~\207~\f\250\035\315\013\004\262\342@\354/\367\355\371+D6\201\366\273\302\227\341\275\2735\312\006Y\213\211\224\221W\360\316A\262\351g\357\037\022\215\333\005+?\370\337%I\276R\273\321q|\260\305\024\300\313\237d\276+\365\222\232\200\017\2055t\344\372\223Z\257v&\2559G\351\241\226\273\205\222UD\241\210\377j*%\342\0239S\024O\213\255\035\2129\317\017\250\330K\330\030H\207\252\243V,`\203\016\274\001\340/B\365\373N9\210+ 9\330\275\333\243\211\365?\216M\364Q\t\276'CP\032\327\353.\245^)\263\227\205\330~\024\215T\000{\226\241\361\271-\227\227,^\217{\022G5\357\365\211\355\256\346\f\241xeK_\351\260\366\3343\225Q\375\0026\006P\3531\002\003\001\000\001\243x0v0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\023\006\003U\035%\004\f0\n\006\b+\006\001\005\005\007\003\0010\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\334\205>B\335\2316Z\342$\366\n\341\276@W8\240 \3040\037\006\003U\035#\004\0300\026\200\024\334\205>B\335\2316Z\342$\366\n\341\276@W8\240 \3040\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000\027JIO\336'{r\201\226D\251h\337q\252H\263\346\026\2630\234O@+\2703\333W\306(\212\335F\311\257\235^.!\334\272]2\232\254\237\f\317\177e\027\021\273`\032\244<\321o#\025\356\217\202\316\001{6\355\312\234Is\311\375 \210S\"V94:\332+K7\203 2\022\027[\236\332\375B\\\217[9=\322\257*\332\326\356\200\031\000d)\245\213\b\\\007\364\213\244\347\343}\203Go#I83\330\220W\002Z\177\002\243\253\374<\352\375\247\221L<\330\2546\303\224a?\351\377\237\023\273\005\224T\317\353\213\247>U%\244\002\331|\344i\206;V\255&\224V,\262%\353\b\250\031\035\310\374h`.\214\375\004\260\254\272\f\233\005\356\340]\343\202d\255t\231\323P\200\270}k\360\235\3563\200\235\025\367/A\nE/\242\3016\020\363\033\001_wk\257v\314{\313\r\"\257\374\364\3300\202\003\2440\202\002\214\240\003\002\001\002\002\024\000\314\"\350[\355p\024\006\0179(u\260 \361\032\335\376Q0\r\006\t*\206H\206\367\r\001\001\013\005\0000O1\0220\020\006\003U\004\n\023\tAnthropic1907\006\003U\004\003\0230sandbox-egress-gateway-staging Egress Gateway CA0\036\027\r260213221301Z\027\r360211221300Z0O1\0220\020\006\003U\004\n\023\tAnthropic1907\006\003U\004\003\0230sandbox-egress-gateway-staging Egress Gateway CA0\202\001\"0\r\006\t*\206H\206\367\r\001\001\001\005\000\003\202\001\017\0000\202\001\n\002\202\001\001\000\215a\263h\255\363\365\337d\260Q\320Q\325?\204\340\2767\006\243J\224\312\245\037\244\337\005B\b\3670\336\230\325\271{\301\360\214\027X\253\252$\201\316\363\341nl\310\270\217_\nd\274\342\203\356\3522\207\375\003\3173s<\202o5\233\260\267\323\346\270\274G\242\243\215_\303\277#_\366\205D\333O\2158?\030k\364<\246\214\342\007V\032\217\347\271\tN\213\212T<\036\211\rd\244h\333\224\211zSN6n\027Y\326\202b\006\3051\241\\\031\215\352?\r\367\367(\334\007`u\376\323L\215\267\370\"\306\365o\263t\035\376p\371i\336\347\242@&\f+3\032|\032\r@\r[D\224\037q\252\305l/\334\026@AsZ\266\305\264\\\364\334It\263\224\221\240\205\244\262\336\273\240^\031\270\274\245=\357\301\372)\217\353\256A+\353\272\354\227\270\313\276\214\021Tk\376_\360Dy^8\222H\037\274\226\267\002\003\001\000\001\243x0v0\016\006\003U\035\017\001\001\377\004\004\003\002\001\0060\023\006\003U\035%\004\f0\n\006\b+\006\001\005\005\007\003\0010\017\006\003U\035\023\001\001\377\004\0050\003\001\001\3770\035\006\003U\035\016\004\026\004\024\277\032\005y\357l\b5E_LLV\215@8\332\320o]0\037\006\003U\035#\004\0300\026\200\024\277\032\005y\357l\b5E_LLV\215@8\332\320o]0\r\006\t*\206H\206\367\r\001\001\013\005\000\003\202\001\001\000~9\300u-\005\254X\250\263\025#v3\255\371\3702!\200n4\222\223\201Tvx\004}q\204UO\227\241w\370\203u\235o\266\314G4\214\352\277\306\177\377\316\r\256\351c\177\363\004\270\241F\003!\030\337\336\352\342\024t%^m\357\007\213\343\204cm>nf\263\023\3129\303b\022\314~\214s7\347\356^\001C?Z\261\325\330\205\211sA{V\305\242\033{\350.\260\261\247;\203\271\374\347H\215\223\321A\243\230$k\360vn\016[\333s\343Z\313\354\211\302\013\206{\305\355\252\273Q;\356\244X\301\272\234\3045{\376\347\236\242x\323\255\313\253;i4\307\nk\t\0305\3216\212\237^\317jK(r\022>o\331\237\371%\022\222\003\244\345\031*\3060\210\023\314BKg\017#\2337\033)\224\314\202,\311\333o\272\026p\321\270\347\0166\314\252\303v\225\227f\205\"~\333\200\262k\265\270\230t"
	.size	radacini, 129495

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
	.section	.rodata.str1.1,"aMS",@progbits,1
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
	.weak	Retea5.Pas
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
	.weak	Cert1.radAdr
	.weak	Cert1.radLen
	.weak	Tls2.sare
	.weak	Tls1.sare
	.ident	"Ubuntu clang version 18.1.3 (1ubuntu1)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym Sunet1.Porneste
	.addrsig_sym Retea5.Pas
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
	.addrsig_sym Cert1.radAdr
	.addrsig_sym Cert1.radLen
	.addrsig_sym radacini
	.addrsig_sym Tls2.sare
	.addrsig_sym Tls1.sare
