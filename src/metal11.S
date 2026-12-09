/* metal0.S - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
   apoi cheama main() - programul Oberon. Ofera port serial COM1: metal_putc, metal_puts.
   metal0v (metal11): cere placa video de la incarcator (Limine/GRUB) si mapeaza 64 GB.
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
	.file	"rt11all.c"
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
	movl	$.L.str.8, %edi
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
	jne	.LBB5_5
# %bb.1:
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	je	.LBB5_5
# %bb.2:
	cmpl	$3361863, (%rsi)                # imm = 0x334C47
	jne	.LBB5_6
# %bb.3:
	movq	glpix(%rip), %rax
	testq	%rax, %rax
	je	.LBB5_36
# %bb.4:
	movq	glz(%rip), %rdx
	jmp	.LBB5_37
.LBB5_5:
	movq	%rdx, %rcx
	movq	%rbx, %rdi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB5_51
.LBB5_6:
	movl	lat(%rip), %eax
	cmpl	%eax, pas(%rip)
	jne	.LBB5_20
# %bb.7:
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_51
# %bb.8:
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
	jmp	.LBB5_10
	.p2align	4, 0x90
.LBB5_9:                                #   in Loop: Header=BB5_10 Depth=1
	incq	%r9
	addq	%r8, %rdi
	cmpq	$17, %r9
	je	.LBB5_51
.LBB5_10:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_15 Depth 2
	movq	sageata.f(,%r9,8), %r10
	movzbl	(%r10), %r15d
	testb	%r15b, %r15b
	je	.LBB5_9
# %bb.11:                               #   in Loop: Header=BB5_10 Depth=1
	leaq	(%r9,%rcx), %r11
	incq	%r10
	movq	%rax, %r14
	jmp	.LBB5_15
.LBB5_12:                               #   in Loop: Header=BB5_15 Depth=2
	xorl	%r15d, %r15d
.LBB5_13:                               #   in Loop: Header=BB5_15 Depth=2
	movl	%r15d, (%rdi,%r14,4)
.LBB5_14:                               #   in Loop: Header=BB5_15 Depth=2
	movzbl	(%r10), %r15d
	incq	%r10
	incq	%r14
	testb	%r15b, %r15b
	je	.LBB5_9
.LBB5_15:                               #   Parent Loop BB5_10 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %r14
	jge	.LBB5_14
# %bb.16:                               #   in Loop: Header=BB5_15 Depth=2
	cmpq	%rsi, %r11
	jge	.LBB5_14
# %bb.17:                               #   in Loop: Header=BB5_15 Depth=2
	cmpb	$88, %r15b
	je	.LBB5_12
# %bb.18:                               #   in Loop: Header=BB5_15 Depth=2
	movzbl	%r15b, %r15d
	cmpl	$79, %r15d
	jne	.LBB5_14
# %bb.19:                               #   in Loop: Header=BB5_15 Depth=2
	movl	$16777215, %r15d                # imm = 0xFFFFFF
	jmp	.LBB5_13
.LBB5_20:
	movq	glpix(%rip), %rdi
	testq	%rdi, %rdi
	jne	.LBB5_22
# %bb.21:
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
.LBB5_22:
	cltq
	movslq	ina(%rip), %rcx
	imulq	%rax, %rcx
	shlq	$2, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movq	glpix(%rip), %rdi
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_50
# %bb.23:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	movslq	lat(%rip), %rdx
	movslq	ina(%rip), %rsi
	movq	%rcx, %r8
	imulq	%rdx, %r8
	leaq	(%rdi,%r8,4), %r8
	leaq	(,%rdx,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_25
	.p2align	4, 0x90
.LBB5_24:                               #   in Loop: Header=BB5_25 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_50
.LBB5_25:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_30 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r12d
	testb	%r12b, %r12b
	je	.LBB5_24
# %bb.26:                               #   in Loop: Header=BB5_25 Depth=1
	leaq	(%r10,%rcx), %r14
	incq	%r11
	movq	%rax, %r15
	jmp	.LBB5_30
.LBB5_27:                               #   in Loop: Header=BB5_30 Depth=2
	xorl	%r12d, %r12d
.LBB5_28:                               #   in Loop: Header=BB5_30 Depth=2
	movl	%r12d, (%r8,%r15,4)
.LBB5_29:                               #   in Loop: Header=BB5_30 Depth=2
	movzbl	(%r11), %r12d
	incq	%r11
	incq	%r15
	testb	%r12b, %r12b
	je	.LBB5_24
.LBB5_30:                               #   Parent Loop BB5_25 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %r15
	jge	.LBB5_29
# %bb.31:                               #   in Loop: Header=BB5_30 Depth=2
	cmpq	%rsi, %r14
	jge	.LBB5_29
# %bb.32:                               #   in Loop: Header=BB5_30 Depth=2
	cmpb	$88, %r12b
	je	.LBB5_27
# %bb.33:                               #   in Loop: Header=BB5_30 Depth=2
	movzbl	%r12b, %r12d
	cmpl	$79, %r12d
	jne	.LBB5_29
# %bb.34:                               #   in Loop: Header=BB5_30 Depth=2
	movl	$16777215, %r12d                # imm = 0xFFFFFF
	jmp	.LBB5_28
.LBB5_36:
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
.LBB5_37:
	movl	lat(%rip), %ecx
	movl	ina(%rip), %r8d
	movq	%rsi, %rdi
	movq	%rax, %rsi
	callq	gl_deseneaza
	movq	glpix(%rip), %rdi
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_50
# %bb.38:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	movslq	lat(%rip), %rdx
	movslq	ina(%rip), %rsi
	movq	%rcx, %r8
	imulq	%rdx, %r8
	leaq	(%rdi,%r8,4), %r8
	leaq	(,%rdx,4), %r9
	xorl	%r10d, %r10d
	jmp	.LBB5_40
	.p2align	4, 0x90
.LBB5_39:                               #   in Loop: Header=BB5_40 Depth=1
	incq	%r10
	addq	%r9, %r8
	cmpq	$17, %r10
	je	.LBB5_50
.LBB5_40:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_45 Depth 2
	movq	sageata.f(,%r10,8), %r11
	movzbl	(%r11), %r12d
	testb	%r12b, %r12b
	je	.LBB5_39
# %bb.41:                               #   in Loop: Header=BB5_40 Depth=1
	leaq	(%r10,%rcx), %r14
	incq	%r11
	movq	%rax, %r15
	jmp	.LBB5_45
.LBB5_42:                               #   in Loop: Header=BB5_45 Depth=2
	xorl	%r12d, %r12d
.LBB5_43:                               #   in Loop: Header=BB5_45 Depth=2
	movl	%r12d, (%r8,%r15,4)
.LBB5_44:                               #   in Loop: Header=BB5_45 Depth=2
	movzbl	(%r11), %r12d
	incq	%r11
	incq	%r15
	testb	%r12b, %r12b
	je	.LBB5_39
.LBB5_45:                               #   Parent Loop BB5_40 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	%rdx, %r15
	jge	.LBB5_44
# %bb.46:                               #   in Loop: Header=BB5_45 Depth=2
	cmpq	%rsi, %r14
	jge	.LBB5_44
# %bb.47:                               #   in Loop: Header=BB5_45 Depth=2
	cmpb	$88, %r12b
	je	.LBB5_42
# %bb.48:                               #   in Loop: Header=BB5_45 Depth=2
	movzbl	%r12b, %r12d
	cmpl	$79, %r12d
	jne	.LBB5_44
# %bb.49:                               #   in Loop: Header=BB5_45 Depth=2
	movl	$16777215, %r12d                # imm = 0xFFFFFF
	jmp	.LBB5_43
.LBB5_50:
	callq	pe_ecran
.LBB5_51:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r12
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
	jb	.LBB13_82
# %bb.3:
	cmpb	$46, -3(%rdi,%rcx)
	jne	.LBB13_82
# %bb.4:
	movzbl	-2(%rdi,%rcx), %eax
	cmpl	$105, %eax
	je	.LBB13_81
# %bb.5:
	cmpl	$102, %eax
	jne	.LBB13_82
# %bb.6:
	cmpb	$98, -1(%rdi,%rcx)
	jne	.LBB13_82
# %bb.7:
	movl	$3, %eax
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB13_83
# %bb.8:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB13_9
# %bb.10:
	movb	$1, ecran_activ(%rip)
	cmpb	$0, ps2_gata(%rip)
	jne	.LBB13_75
# %bb.11:
	movb	$1, ps2_gata(%rip)
	#APP
	cli
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_12:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_14
# %bb.13:                               #   in Loop: Header=BB13_12 Depth=1
	testb	%dl, %dl
	je	.LBB13_12
.LBB13_14:
	movb	$-83, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_15:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_17
# %bb.16:                               #   in Loop: Header=BB13_15 Depth=1
	testb	%dl, %dl
	je	.LBB13_15
.LBB13_17:
	movb	$-89, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$64, %ecx
.LBB13_18:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB13_19
# %bb.84:                               #   in Loop: Header=BB13_18 Depth=1
	#APP
	inb	$96, %al
	#NO_APP
	decl	%ecx
	jne	.LBB13_18
.LBB13_19:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_20:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_22
# %bb.21:                               #   in Loop: Header=BB13_20 Depth=1
	testb	%dl, %dl
	je	.LBB13_20
.LBB13_22:
	movb	$32, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$200000, %ecx                   # imm = 0x30D40
.LBB13_23:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_26
# %bb.24:                               #   in Loop: Header=BB13_23 Depth=1
	decl	%ecx
	jne	.LBB13_23
# %bb.25:
	movl	$-1, ps2_cfg0(%rip)
	movl	$71, %ecx
	jmp	.LBB13_27
.LBB13_81:
	movl	$4, %eax
	cmpb	$110, -1(%rdi,%rcx)
	je	.LBB13_83
.LBB13_82:
	movl	$-1, %eax
.LBB13_83:
	retq
.LBB13_9:
	movl	$-1, %eax
	jmp	.LBB13_80
.LBB13_26:
	#APP
	inb	$96, %al
	#NO_APP
	movzbl	%al, %ecx
	movl	%ecx, ps2_cfg0(%rip)
	andl	$-116, %ecx
	orl	$67, %ecx
.LBB13_27:
	movl	$99999, %edx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_28:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %edx
	setb	%sil
	testb	$2, %al
	je	.LBB13_30
# %bb.29:                               #   in Loop: Header=BB13_28 Depth=1
	testb	%sil, %sil
	je	.LBB13_28
.LBB13_30:
	movb	$96, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %edx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_31:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %edx
	setb	%sil
	testb	$2, %al
	je	.LBB13_33
# %bb.32:                               #   in Loop: Header=BB13_31 Depth=1
	testb	%sil, %sil
	je	.LBB13_31
.LBB13_33:
	movl	%ecx, %eax
	#APP
	outb	%al, $96
	#NO_APP
	movl	%ecx, ps2_cfg1(%rip)
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_34:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_36
# %bb.35:                               #   in Loop: Header=BB13_34 Depth=1
	testb	%dl, %dl
	je	.LBB13_34
.LBB13_36:
	movb	$-82, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_37:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_39
# %bb.38:                               #   in Loop: Header=BB13_37 Depth=1
	testb	%dl, %dl
	je	.LBB13_37
.LBB13_39:
	movb	$-88, %al
	#APP
	outb	%al, $100
	#NO_APP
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
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$200000, %ecx                   # imm = 0x30D40
.LBB13_44:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_45
# %bb.43:                               #   in Loop: Header=BB13_44 Depth=1
	decl	%ecx
	jne	.LBB13_44
	jmp	.LBB13_46
.LBB13_45:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_46:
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
.LBB13_47:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_49
# %bb.48:                               #   in Loop: Header=BB13_47 Depth=1
	testb	%dl, %dl
	je	.LBB13_47
.LBB13_49:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_50:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_52
# %bb.51:                               #   in Loop: Header=BB13_50 Depth=1
	testb	%dl, %dl
	je	.LBB13_50
.LBB13_52:
	movb	$-10, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB13_54:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_55
# %bb.53:                               #   in Loop: Header=BB13_54 Depth=1
	decl	%ecx
	jne	.LBB13_54
	jmp	.LBB13_56
.LBB13_55:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_56:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_57:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_59
# %bb.58:                               #   in Loop: Header=BB13_57 Depth=1
	testb	%dl, %dl
	je	.LBB13_57
.LBB13_59:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB13_60:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB13_62
# %bb.61:                               #   in Loop: Header=BB13_60 Depth=1
	testb	%dl, %dl
	je	.LBB13_60
.LBB13_62:
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB13_64:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB13_65
# %bb.63:                               #   in Loop: Header=BB13_64 Depth=1
	decl	%ecx
	jne	.LBB13_64
	jmp	.LBB13_66
.LBB13_65:
	#APP
	inb	$96, %al
	#NO_APP
.LBB13_66:
	movl	$64, %ecx
.LBB13_67:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB13_68
# %bb.85:                               #   in Loop: Header=BB13_67 Depth=1
	#APP
	inb	$96, %al
	#NO_APP
	decl	%ecx
	jne	.LBB13_67
.LBB13_68:
	movl	mx(%rip), %eax
	movl	%eax, inbuf+4(%rip)
	movl	my(%rip), %eax
	movl	%eax, inbuf+8(%rip)
	movl	ps2_cfg0(%rip), %esi
	movl	ps2_cfg1(%rip), %edx
	movl	$.L.str.9, %edi
	xorl	%eax, %eax
	callq	printf
	movq	$-160, %rax
	movabsq	$156130651668480, %rcx          # imm = 0x8E0000080000
	jmp	.LBB13_69
	.p2align	4, 0x90
.LBB13_71:                              #   in Loop: Header=BB13_69 Depth=1
	addq	$8, %rax
	je	.LBB13_72
.LBB13_69:                              # =>This Inner Loop Header: Depth=1
	cmpq	$-40, %rax
	je	.LBB13_71
# %bb.70:                               #   in Loop: Header=BB13_69 Depth=1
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
	jmp	.LBB13_71
.LBB13_72:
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
	je	.LBB13_74
# %bb.73:
	andl	$-4096, %eax                    # imm = 0xF000
	orl	$256, 240(%rax)                 # imm = 0x100
	movl	$1792, 848(%rax)                # imm = 0x700
	movl	$0, 128(%rax)
.LBB13_74:
	#APP
	sti
	#NO_APP
.LBB13_75:
	cmpq	$0, tsc_ms(%rip)
	movl	$3, %eax
	jne	.LBB13_79
# %bb.76:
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
.LBB13_77:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB13_77
# %bb.78:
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
.LBB13_79:
	movl	lat(%rip), %ecx
	movl	%ecx, fbhdr+4(%rip)
	movl	ina(%rip), %ecx
	movl	%ecx, fbhdr+8(%rip)
	movabsq	$4294967296, %rcx               # imm = 0x100000000
	movq	%rcx, fbhdr+12(%rip)
	movl	$0, fbhdr+20(%rip)
.LBB13_80:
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
	subq	$4, %rsp
	#APP
	sti
	#NO_APP
	movzbl	kb_e0(%rip), %ecx
	movl	kb_shift(%rip), %esi
	movl	inbuf+64(%rip), %eax
	movzbl	rkr(%rip), %edx
	cmpb	rkw(%rip), %dl
	jne	.LBB19_10
.LBB19_7:
	movl	mn(%rip), %r12d
	movq	mt_ultim(%rip), %r10
	movl	mx(%rip), %ecx
	movl	my(%rip), %edx
	movl	mjos(%rip), %r14d
	movl	inbuf+12(%rip), %eax
	movzbl	rmr(%rip), %edi
	cmpb	rmw(%rip), %dil
	jne	.LBB19_36
.LBB19_8:
	addq	$4, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB19_9:
	retq
.LBB19_10:
	movl	$kb_mic, %edx
	jmp	.LBB19_13
	.p2align	4, 0x90
.LBB19_11:                              #   in Loop: Header=BB19_13 Depth=1
	movb	$1, kb_e0(%rip)
.LBB19_12:                              #   in Loop: Header=BB19_13 Depth=1
	incb	rkr(%rip)
	movzbl	rkr(%rip), %edi
	cmpb	rkw(%rip), %dil
	je	.LBB19_7
.LBB19_13:                              # =>This Inner Loop Header: Depth=1
	movl	%ecx, %r9d
	movzbl	rkr(%rip), %ecx
	movzbl	rk(%rcx), %r8d
	cmpl	$224, %r8d
	sete	%cl
	je	.LBB19_11
# %bb.14:                               #   in Loop: Header=BB19_13 Depth=1
	movl	%r8d, %edi
	andl	$127, %edi
	movb	$0, kb_e0(%rip)
	testb	$1, %r9b
	je	.LBB19_19
# %bb.15:                               #   in Loop: Header=BB19_13 Depth=1
	testb	%r8b, %r8b
	js	.LBB19_12
# %bb.16:                               #   in Loop: Header=BB19_13 Depth=1
	addl	$-28, %edi
	cmpl	$55, %edi
	ja	.LBB19_12
# %bb.17:                               #   in Loop: Header=BB19_13 Depth=1
	jmpq	*.LJTI19_0(,%rdi,8)
.LBB19_18:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1019, inbuf+60(%rip)           # imm = 0x3FB
	jmp	.LBB19_32
	.p2align	4, 0x90
.LBB19_19:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$54, %edi
	je	.LBB19_21
# %bb.20:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$42, %edi
	jne	.LBB19_22
.LBB19_21:                              #   in Loop: Header=BB19_13 Depth=1
	shrl	$7, %r8d
	xorl	$1, %r8d
	movl	%r8d, kb_shift(%rip)
	movl	%r8d, %esi
	jmp	.LBB19_12
.LBB19_22:                              #   in Loop: Header=BB19_13 Depth=1
	testb	%r8b, %r8b
	js	.LBB19_12
# %bb.23:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$28, %edi
	je	.LBB19_28
# %bb.24:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$14, %edi
	je	.LBB19_27
# %bb.25:                               #   in Loop: Header=BB19_13 Depth=1
	cmpl	$1, %edi
	jne	.LBB19_33
# %bb.26:                               #   in Loop: Header=BB19_13 Depth=1
	movl	$1111, inbuf+60(%rip)           # imm = 0x457
	jmp	.LBB19_32
.LBB19_27:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1067, inbuf+60(%rip)           # imm = 0x42B
	jmp	.LBB19_32
.LBB19_28:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1066, inbuf+60(%rip)           # imm = 0x42A
	jmp	.LBB19_32
.LBB19_29:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1021, inbuf+60(%rip)           # imm = 0x3FD
	jmp	.LBB19_32
.LBB19_30:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1022, inbuf+60(%rip)           # imm = 0x3FE
	jmp	.LBB19_32
.LBB19_31:                              #   in Loop: Header=BB19_13 Depth=1
	movl	$1020, inbuf+60(%rip)           # imm = 0x3FC
.LBB19_32:                              #   in Loop: Header=BB19_13 Depth=1
	incl	%eax
	movl	%eax, inbuf+64(%rip)
	jmp	.LBB19_12
.LBB19_33:                              #   in Loop: Header=BB19_13 Depth=1
	cmpl	$57, %edi
	ja	.LBB19_12
# %bb.34:                               #   in Loop: Header=BB19_13 Depth=1
	testl	%esi, %esi
	movl	$kb_mare, %r8d
	cmoveq	%rdx, %r8
	movzbl	(%r8,%rdi), %edi
	leal	-32(%rdi), %r8d
	cmpb	$94, %r8b
	ja	.LBB19_12
# %bb.35:                               #   in Loop: Header=BB19_13 Depth=1
	movl	%edi, inbuf+60(%rip)
	jmp	.LBB19_32
.LBB19_36:
	movq	tsc_ms(%rip), %rdi
	movq	%rdi, %r8
	shlq	$5, %r8
	subq	%rdi, %r8
	subq	%rdi, %r8
	movl	lat(%rip), %r9d
	leal	-1(%r9), %esi
	movl	%esi, -44(%rbp)                 # 4-byte Spill
	movl	ina(%rip), %r11d
	leal	-1(%r11), %ebx
	jmp	.LBB19_40
	.p2align	4, 0x90
.LBB19_38:                              #   in Loop: Header=BB19_40 Depth=1
	movl	%r14d, %r15d
.LBB19_39:                              #   in Loop: Header=BB19_40 Depth=1
	incb	rmr(%rip)
	movzbl	rmr(%rip), %esi
	movl	%r13d, %r12d
	movl	%r15d, %r14d
	cmpb	rmw(%rip), %sil
	je	.LBB19_8
.LBB19_40:                              # =>This Inner Loop Header: Depth=1
	movq	%r10, %r13
	movzbl	rmr(%rip), %esi
	movzbl	rm(%rsi), %r15d
	movzbl	rmr(%rip), %esi
	movq	rmt(,%rsi,8), %r10
	testl	%r12d, %r12d
	jle	.LBB19_44
# %bb.41:                               #   in Loop: Header=BB19_40 Depth=1
	testq	%rdi, %rdi
	je	.LBB19_44
# %bb.42:                               #   in Loop: Header=BB19_40 Depth=1
	movq	%r10, %rsi
	subq	%r13, %rsi
	cmpq	%r8, %rsi
	jbe	.LBB19_47
# %bb.43:                               #   in Loop: Header=BB19_40 Depth=1
	movl	$0, mn(%rip)
	movq	%r10, mt_ultim(%rip)
	jmp	.LBB19_45
	.p2align	4, 0x90
.LBB19_44:                              #   in Loop: Header=BB19_40 Depth=1
	movq	%r10, mt_ultim(%rip)
	testl	%r12d, %r12d
	jne	.LBB19_48
.LBB19_45:                              #   in Loop: Header=BB19_40 Depth=1
	movl	%r15d, %esi
	andb	$-56, %sil
	xorl	%r13d, %r13d
	cmpb	$8, %sil
	jne	.LBB19_38
# %bb.37:                               #   in Loop: Header=BB19_40 Depth=1
	movl	$1, mn(%rip)
	movl	%r15d, mpkt(%rip)
	movl	$1, %r13d
	jmp	.LBB19_38
	.p2align	4, 0x90
.LBB19_47:                              #   in Loop: Header=BB19_40 Depth=1
	movq	%r10, mt_ultim(%rip)
.LBB19_48:                              #   in Loop: Header=BB19_40 Depth=1
	leal	1(%r12), %r13d
	movl	%r13d, mn(%rip)
	movslq	%r12d, %rsi
	movl	%r15d, mpkt(,%rsi,4)
	cmpl	$3, %r13d
	jne	.LBB19_38
# %bb.49:                               #   in Loop: Header=BB19_40 Depth=1
	movl	$0, mn(%rip)
	movl	mpkt+4(%rip), %esi
	movl	mpkt(%rip), %r15d
	movl	%r15d, %r12d
	andl	$16, %r12d
	shll	$4, %r12d
	subl	%r12d, %esi
	movl	%r15d, %r12d
	andl	$32, %r12d
	shll	$3, %r12d
	subl	mpkt+8(%rip), %r12d
	addl	%r12d, %edx
	addl	%esi, %ecx
	movl	%ecx, mx(%rip)
	movl	%edx, my(%rip)
	js	.LBB19_55
# %bb.50:                               #   in Loop: Header=BB19_40 Depth=1
	testl	%edx, %edx
	js	.LBB19_56
.LBB19_51:                              #   in Loop: Header=BB19_40 Depth=1
	cmpl	%r9d, %ecx
	jge	.LBB19_57
.LBB19_52:                              #   in Loop: Header=BB19_40 Depth=1
	cmpl	%r11d, %edx
	jge	.LBB19_58
.LBB19_53:                              #   in Loop: Header=BB19_40 Depth=1
	andl	$1, %r15d
	jne	.LBB19_59
	jmp	.LBB19_61
.LBB19_55:                              #   in Loop: Header=BB19_40 Depth=1
	movl	$0, mx(%rip)
	xorl	%ecx, %ecx
	testl	%edx, %edx
	jns	.LBB19_51
.LBB19_56:                              #   in Loop: Header=BB19_40 Depth=1
	movl	$0, my(%rip)
	xorl	%edx, %edx
	cmpl	%r9d, %ecx
	jl	.LBB19_52
.LBB19_57:                              #   in Loop: Header=BB19_40 Depth=1
	movl	-44(%rbp), %ecx                 # 4-byte Reload
	movl	%ecx, mx(%rip)
	cmpl	%r11d, %edx
	jl	.LBB19_53
.LBB19_58:                              #   in Loop: Header=BB19_40 Depth=1
	movl	%ebx, my(%rip)
	movl	%ebx, %edx
	andl	$1, %r15d
	je	.LBB19_61
.LBB19_59:                              #   in Loop: Header=BB19_40 Depth=1
	testl	%r14d, %r14d
	jne	.LBB19_61
# %bb.60:                               #   in Loop: Header=BB19_40 Depth=1
	incl	%eax
	movl	%eax, inbuf+12(%rip)
.LBB19_61:                              #   in Loop: Header=BB19_40 Depth=1
	movl	%r15d, mjos(%rip)
	movl	%r15d, inbuf(%rip)
	movl	%ecx, inbuf+4(%rip)
	movl	%edx, inbuf+8(%rip)
	xorl	%r13d, %r13d
	jmp	.LBB19_39
.Lfunc_end19:
	.size	intrare, .Lfunc_end19-intrare
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI19_0:
	.quad	.LBB19_28
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_18
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_29
	.quad	.LBB19_12
	.quad	.LBB19_30
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_31
	.quad	.LBB19_12
	.quad	.LBB19_12
	.quad	.LBB19_27
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function gl_deseneaza
.LCPI20_0:
	.quad	0x408f400000000000              # double 1000
	.quad	0x408f400000000000              # double 1000
.LCPI20_3:
	.zero	8
	.quad	0x408f400000000000              # double 1000
.LCPI20_6:
	.quad	0xbfef5c28f5c28f5c              # double -0.97999999999999998
	.quad	0x3ff0000000000000              # double 1
.LCPI20_18:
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
.LCPI20_20:
	.quad	0x4008000000000000              # double 3
	.zero	8
.LCPI20_21:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI20_22:
	.quad	0x406fe00000000000              # double 255
	.quad	0x406fe00000000000              # double 255
.LCPI20_25:
	.quad	0x3ff0000000000000              # double 1
	.quad	0x3ff0000000000000              # double 1
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI20_1:
	.quad	0x3d719799812dea11              # double 9.9999999999999998E-13
.LCPI20_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI20_4:
	.quad	0x400921fb54442d11              # double 3.14159265358979
.LCPI20_5:
	.quad	0x3fef5c28f5c28f5c              # double 0.97999999999999998
.LCPI20_7:
	.quad	0xbff0000000000000              # double -1
.LCPI20_8:
	.quad	0x8000000000000000              # double -0
.LCPI20_9:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI20_10:
	.quad	0x4076800000000000              # double 360
.LCPI20_11:
	.quad	0x3fe0c152382d7361              # double 0.52359877559829837
.LCPI20_12:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI20_13:
	.quad	0x408f400000000000              # double 1000
.LCPI20_14:
	.quad	0x3fd6666666666666              # double 0.34999999999999998
.LCPI20_15:
	.quad	0x3feee147ae147ae2              # double 0.96500000000000008
.LCPI20_16:
	.quad	0x3fe999999999999a              # double 0.80000000000000004
.LCPI20_17:
	.quad	0x3fdccccccccccccd              # double 0.45000000000000001
.LCPI20_19:
	.quad	0x4008000000000000              # double 3
.LCPI20_23:
	.quad	0x406fe00000000000              # double 255
.LCPI20_24:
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
	jle	.LBB20_7
# %bb.1:
	movl	%edi, %eax
	cmpl	$8, %edi
	jae	.LBB20_3
# %bb.2:
	xorl	%ecx, %ecx
	jmp	.LBB20_6
.LBB20_3:
	movl	%eax, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movd	%r15d, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	xorl	%edi, %edi
	xorps	%xmm1, %xmm1
	.p2align	4, 0x90
.LBB20_4:                               # =>This Inner Loop Header: Depth=1
	movdqu	%xmm0, (%rsi,%rdi,4)
	movdqu	%xmm0, 16(%rsi,%rdi,4)
	movups	%xmm1, (%rdx,%rdi,4)
	movups	%xmm1, 16(%rdx,%rdi,4)
	addq	$8, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB20_4
# %bb.5:
	cmpq	%rax, %rcx
	je	.LBB20_7
	.p2align	4, 0x90
.LBB20_6:                               # =>This Inner Loop Header: Depth=1
	movl	%r15d, (%rsi,%rcx,4)
	movl	$0, (%rdx,%rcx,4)
	incq	%rcx
	cmpq	%rcx, %rax
	jne	.LBB20_6
.LBB20_7:
	cvtsi2sdl	20(%rbx), %xmm2
	movss	24(%rbx), %xmm0                 # xmm0 = mem[0],zero,zero,zero
	movss	36(%rbx), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm0, %xmm1                    # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	cvtdq2pd	%xmm1, %xmm8
	movapd	.LCPI20_0(%rip), %xmm6          # xmm6 = [1.0E+3,1.0E+3]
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
	cmpltsd	.LCPI20_1(%rip), %xmm4
	movapd	%xmm4, %xmm5
	andnpd	%xmm3, %xmm5
	movsd	.LCPI20_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	andpd	%xmm3, %xmm4
	orpd	%xmm5, %xmm4
	divsd	%xmm4, %xmm8
	divsd	%xmm4, %xmm1
	movsd	%xmm8, Cf.0(%rip)
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	movapd	.LCPI20_3(%rip), %xmm2          # xmm2 = [u,1.0E+3]
	movsd	%xmm4, %xmm2                    # xmm2 = xmm4[0],xmm2[1]
	divpd	%xmm2, %xmm0
	ucomisd	.LCPI20_5(%rip), %xmm0
	movsd	%xmm1, Cf.2(%rip)
	movlpd	%xmm0, Cf.1(%rip)
	seta	%cl
	movapd	%xmm0, %xmm2
	cmpltpd	.LCPI20_6(%rip), %xmm2
	movmskpd	%xmm2, %eax
	orb	%al, %cl
	xorpd	%xmm6, %xmm6
	xorpd	%xmm3, %xmm3
	testb	$1, %cl
	jne	.LBB20_9
# %bb.8:
	movsd	.LCPI20_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
.LBB20_9:
	jne	.LBB20_11
# %bb.10:
	xorpd	%xmm4, %xmm4
	jmp	.LBB20_12
.LBB20_11:
	movsd	.LCPI20_7(%rip), %xmm4          # xmm4 = [-1.0E+0,0.0E+0]
.LBB20_12:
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
	movsd	.LCPI20_8(%rip), %xmm4          # xmm4 = [-0.0E+0,0.0E+0]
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
	cmpltsd	.LCPI20_1(%rip), %xmm6
	movapd	%xmm6, %xmm7
	andnpd	%xmm5, %xmm7
	movsd	.LCPI20_2(%rip), %xmm5          # xmm5 = [1.0E+0,0.0E+0]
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
	mulsd	.LCPI20_9(%rip), %xmm1
	movsd	%xmm1, -64(%rbp)                # 8-byte Spill
	testb	$2, %al
	jne	.LBB20_14
# %bb.13:
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	mulsd	.LCPI20_4(%rip), %xmm0
	divsd	.LCPI20_10(%rip), %xmm0
	jmp	.LBB20_15
.LBB20_14:
	movsd	.LCPI20_11(%rip), %xmm0         # xmm0 = [5.2359877559829837E-1,0.0E+0]
.LBB20_15:
	movapd	%xmm0, -128(%rbp)               # 16-byte Spill
	callq	sin
	movsd	%xmm0, -144(%rbp)               # 8-byte Spill
	movapd	-128(%rbp), %xmm0               # 16-byte Reload
	addsd	.LCPI20_12(%rip), %xmm0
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
	movsd	.LCPI20_14(%rip), %xmm0         # xmm0 = [3.4999999999999998E-1,0.0E+0]
	movsd	.LCPI20_15(%rip), %xmm1         # xmm1 = [9.6500000000000008E-1,0.0E+0]
	#APP
	sqrtsd	%xmm1, %xmm2
	#NO_APP
	movsd	.LCPI20_1(%rip), %xmm1          # xmm1 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm2, %xmm1
	movsd	.LCPI20_16(%rip), %xmm1         # xmm1 = [8.0000000000000004E-1,0.0E+0]
	movl	%r15d, -164(%rbp)               # 4-byte Spill
	ja	.LBB20_17
# %bb.16:
	movapd	%xmm0, %xmm3
	divsd	%xmm2, %xmm3
	movapd	%xmm3, -288(%rbp)               # 16-byte Spill
	movapd	%xmm2, %xmm4
	divsd	%xmm2, %xmm1
	movsd	%xmm1, -80(%rbp)                # 8-byte Spill
	jmp	.LBB20_18
.LBB20_17:
	movsd	%xmm1, -80(%rbp)                # 8-byte Spill
	movapd	%xmm2, %xmm4
	movapd	%xmm0, -288(%rbp)               # 16-byte Spill
.LBB20_18:
	movq	-152(%rbp), %rsi                # 8-byte Reload
	xorpd	%xmm3, %xmm3
	testl	%esi, %esi
	jle	.LBB20_47
# %bb.19:
	movsd	.LCPI20_13(%rip), %xmm5         # xmm5 = [1.0E+3,0.0E+0]
	xorps	%xmm1, %xmm1
	cvtsi2sdl	56(%rbx), %xmm1
	divsd	%xmm5, %xmm1
	movapd	%xmm1, %xmm2
	cmpnlesd	%xmm3, %xmm2
	andpd	%xmm2, %xmm1
	andnpd	%xmm0, %xmm2
	orpd	%xmm1, %xmm2
	movsd	.LCPI20_17(%rip), %xmm0         # xmm0 = [4.5000000000000001E-1,0.0E+0]
	xorps	%xmm6, %xmm6
	cvtsi2sdl	48(%rbx), %xmm6
	cvtsi2sdl	64(%rbx), %xmm7
	cvtsi2sdl	68(%rbx), %xmm8
	cvtsi2sdl	72(%rbx), %xmm9
	cvtsi2sdl	76(%rbx), %xmm11
	movapd	%xmm0, %xmm1
	divsd	%xmm4, %xmm1
	divsd	%xmm5, %xmm6
	movsd	.LCPI20_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	minsd	%xmm2, %xmm3
	divsd	%xmm5, %xmm7
	movsd	%xmm7, -544(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm8
	movsd	%xmm8, -536(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm9
	movsd	%xmm9, -528(%rbp)               # 8-byte Spill
	divsd	%xmm5, %xmm11
	cmpltsd	.LCPI20_1(%rip), %xmm4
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
	movsd	.LCPI20_2(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	movapd	%xmm3, -480(%rbp)               # 16-byte Spill
	subsd	%xmm3, %xmm0
	movsd	%xmm0, -160(%rbp)               # 8-byte Spill
	movd	%eax, %xmm0
	shrl	$8, %eax
	movd	%eax, %xmm1
	punpckldq	%xmm0, %xmm1            # xmm1 = xmm1[0],xmm0[0],xmm1[1],xmm0[1]
	pand	.LCPI20_18(%rip), %xmm1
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
	jmp	.LBB20_22
	.p2align	4, 0x90
.LBB20_20:                              #   in Loop: Header=BB20_22 Depth=1
	movq	-152(%rbp), %rsi                # 8-byte Reload
	leaq	-752(%rbp), %rdi
	movl	$255, %r9d
.LBB20_21:                              #   in Loop: Header=BB20_22 Depth=1
	incq	%r13
	cmpq	%rsi, %r13
	je	.LBB20_47
.LBB20_22:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_36 Depth 2
                                        #     Child Loop BB20_41 Depth 2
                                        #     Child Loop BB20_44 Depth 2
	leaq	(,%r13,4), %rax
	addq	%r13, %rax
	cvtdq2pd	256(%rbx,%rax,8), %xmm3
	cvtdq2pd	264(%rbx,%rax,8), %xmm4
	cvtdq2pd	272(%rbx,%rax,8), %xmm5
	movapd	.LCPI20_0(%rip), %xmm0          # xmm0 = [1.0E+3,1.0E+3]
	divpd	%xmm0, %xmm3
	cvtdq2pd	280(%rbx,%rax,8), %xmm1
	divpd	%xmm0, %xmm4
	divpd	%xmm0, %xmm5
	xorps	%xmm2, %xmm2
	cvtsi2sdl	288(%rbx,%rax,8), %xmm2
	divpd	%xmm0, %xmm1
	divsd	.LCPI20_13(%rip), %xmm2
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
	cmpltsd	.LCPI20_1(%rip), %xmm6
	movapd	%xmm6, %xmm7
	andnpd	%xmm0, %xmm7
	movsd	.LCPI20_2(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	andpd	%xmm0, %xmm6
	orpd	%xmm7, %xmm6
	divsd	%xmm6, %xmm9
	divsd	%xmm6, %xmm8
	addsd	%xmm3, %xmm12
	addsd	%xmm1, %xmm12
	movsd	.LCPI20_19(%rip), %xmm7         # xmm7 = [3.0E+0,0.0E+0]
	divsd	%xmm7, %xmm12
	movapd	.LCPI20_20(%rip), %xmm0         # xmm0 = [3.0E+0,u]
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
	ja	.LBB20_24
# %bb.23:                               #   in Loop: Header=BB20_22 Depth=1
	movsd	-72(%rbp), %xmm14               # 8-byte Reload
                                        # xmm14 = mem[0],zero
	movapd	.LCPI20_21(%rip), %xmm10        # xmm10 = [-0.0E+0,-0.0E+0]
	jmp	.LBB20_25
	.p2align	4, 0x90
.LBB20_24:                              #   in Loop: Header=BB20_22 Depth=1
	movapd	.LCPI20_21(%rip), %xmm10        # xmm10 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm10, %xmm0
	xorpd	%xmm10, %xmm8
	movsd	-72(%rbp), %xmm14               # 8-byte Reload
                                        # xmm14 = mem[0],zero
.LBB20_25:                              #   in Loop: Header=BB20_22 Depth=1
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
	pand	.LCPI20_18(%rip), %xmm0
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
	jbe	.LBB20_27
# %bb.26:                               #   in Loop: Header=BB20_22 Depth=1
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
	divpd	.LCPI20_22(%rip), %xmm8
	cvttpd2dq	%xmm8, %xmm7
	paddd	%xmm7, %xmm0
	mulsd	-512(%rbp), %xmm9               # 8-byte Folded Reload
	mulsd	%xmm6, %xmm9
	divsd	.LCPI20_23(%rip), %xmm9
	cvttsd2si	%xmm9, %ecx
	addl	%ecx, %eax
.LBB20_27:                              #   in Loop: Header=BB20_22 Depth=1
	movdqa	.LCPI20_18(%rip), %xmm7         # xmm7 = [255,0,0,0,255,0,0,0,0,0,0,0,0,0,0,0]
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
	je	.LBB20_32
# %bb.28:                               #   in Loop: Header=BB20_22 Depth=1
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
	jae	.LBB20_32
# %bb.29:                               #   in Loop: Header=BB20_22 Depth=1
	ucomisd	.LCPI20_2(%rip), %xmm11
	movl	-164(%rbp), %r14d               # 4-byte Reload
	jae	.LBB20_33
# %bb.30:                               #   in Loop: Header=BB20_22 Depth=1
	movl	%ecx, %edx
	shrl	$16, %edx
	movzbl	%dl, %edx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%edx, %xmm0
	movsd	.LCPI20_2(%rip), %xmm6          # xmm6 = [1.0E+0,0.0E+0]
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
	jmp	.LBB20_33
	.p2align	4, 0x90
.LBB20_32:                              #   in Loop: Header=BB20_22 Depth=1
	movl	%ecx, %r14d
.LBB20_33:                              #   in Loop: Header=BB20_22 Depth=1
	movapd	%xmm3, -768(%rbp)
	movapd	%xmm4, -752(%rbp)
	movapd	%xmm5, -736(%rbp)
	movapd	%xmm1, -720(%rbp)
	movsd	%xmm2, -704(%rbp)
	xorl	%r15d, %r15d
	movl	$1, %eax
	movq	%rdi, %rcx
	movsd	.LCPI20_24(%rip), %xmm11        # xmm11 = [-5.0000000000000003E-2,0.0E+0]
	movapd	-224(%rbp), %xmm12              # 16-byte Reload
	movapd	-192(%rbp), %xmm13              # 16-byte Reload
	jmp	.LBB20_36
	.p2align	4, 0x90
.LBB20_34:                              #   in Loop: Header=BB20_36 Depth=2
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
.LBB20_35:                              #   in Loop: Header=BB20_36 Depth=2
	incq	%rax
	addq	$24, %rcx
	cmpq	$4, %rax
	je	.LBB20_39
.LBB20_36:                              #   Parent Loop BB20_22 Depth=1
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
	jae	.LBB20_38
# %bb.37:                               #   in Loop: Header=BB20_36 Depth=2
	ucomisd	%xmm15, %xmm5
	jae	.LBB20_34
	jmp	.LBB20_35
	.p2align	4, 0x90
.LBB20_38:                              #   in Loop: Header=BB20_36 Depth=2
	movslq	%r15d, %rdx
	incl	%r15d
	leaq	(%rdx,%rdx,2), %rdx
	movupd	%xmm1, -864(%rbp,%rdx,8)
	movsd	%xmm0, -848(%rbp,%rdx,8)
	ucomisd	%xmm15, %xmm5
	jae	.LBB20_35
	jmp	.LBB20_34
	.p2align	4, 0x90
.LBB20_39:                              #   in Loop: Header=BB20_22 Depth=1
	cmpl	$3, %r15d
	jl	.LBB20_21
# %bb.40:                               #   in Loop: Header=BB20_22 Depth=1
	movsd	Cr.0(%rip), %xmm1               # xmm1 = mem[0],zero
	movsd	Cr.1(%rip), %xmm2               # xmm2 = mem[0],zero
	movsd	Cr.2(%rip), %xmm3               # xmm3 = mem[0],zero
	movsd	Cu.0(%rip), %xmm4               # xmm4 = mem[0],zero
	movsd	Cu.1(%rip), %xmm5               # xmm5 = mem[0],zero
	movsd	Cu.2(%rip), %xmm6               # xmm6 = mem[0],zero
	cvtsi2sdl	GW(%rip), %xmm15
	xorps	%xmm11, %xmm11
	cvtsi2sdl	GH(%rip), %xmm11
	movsd	.LCPI20_9(%rip), %xmm0          # xmm0 = [5.0E-1,0.0E+0]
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
.LBB20_41:                              #   Parent Loop BB20_22 Depth=1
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
	movapd	.LCPI20_25(%rip), %xmm4         # xmm4 = [1.0E+0,1.0E+0]
	divpd	%xmm2, %xmm4
	movapd	%xmm3, -608(%rbp,%rsi)
	movapd	%xmm4, -576(%rbp,%rsi)
	addq	$48, %rdi
	addq	$16, %rsi
	cmpq	%rsi, %rdx
	jne	.LBB20_41
# %bb.42:                               #   in Loop: Header=BB20_22 Depth=1
	cmpq	%rax, %rcx
	movsd	.LCPI20_2(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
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
	je	.LBB20_45
# %bb.43:                               #   in Loop: Header=BB20_22 Depth=1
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
.LBB20_44:                              #   Parent Loop BB20_22 Depth=1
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
	jne	.LBB20_44
.LBB20_45:                              #   in Loop: Header=BB20_22 Depth=1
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
	jne	.LBB20_20
# %bb.46:                               #   in Loop: Header=BB20_22 Depth=1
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
	jmp	.LBB20_20
.LBB20_47:
	cmpl	$0, -248(%rbp)                  # 4-byte Folded Reload
	jle	.LBB20_66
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
	movsd	.LCPI20_23(%rip), %xmm0         # xmm0 = [2.55E+2,0.0E+0]
	movsd	.LCPI20_2(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	xorpd	%xmm2, %xmm2
	xorl	%edx, %edx
	jmp	.LBB20_50
	.p2align	4, 0x90
.LBB20_49:                              #   in Loop: Header=BB20_50 Depth=1
	movq	-432(%rbp), %rdx                # 8-byte Reload
	incq	%rdx
	cmpq	-248(%rbp), %rdx                # 8-byte Folded Reload
	je	.LBB20_66
.LBB20_50:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_56 Depth 2
                                        #       Child Loop BB20_60 Depth 3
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
	je	.LBB20_49
# %bb.51:                               #   in Loop: Header=BB20_50 Depth=1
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
	jge	.LBB20_53
# %bb.52:                               #   in Loop: Header=BB20_50 Depth=1
	movl	%r9d, %r10d
	movl	%r8d, %r11d
	cmpl	-208(%rbp), %edx                # 4-byte Folded Reload
	jg	.LBB20_49
	jmp	.LBB20_54
	.p2align	4, 0x90
.LBB20_53:                              #   in Loop: Header=BB20_50 Depth=1
	movl	%esi, %r10d
	movl	%edi, %r11d
	movl	%r9d, %esi
	movl	%r8d, %edi
	cmpl	-208(%rbp), %edx                # 4-byte Folded Reload
	jg	.LBB20_49
.LBB20_54:                              #   in Loop: Header=BB20_50 Depth=1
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
	jmp	.LBB20_56
	.p2align	4, 0x90
.LBB20_55:                              #   in Loop: Header=BB20_56 Depth=2
	movq	-112(%rbp), %rcx                # 8-byte Reload
	incq	%rcx
	addq	-192(%rbp), %r11                # 8-byte Folded Reload
	movq	%rcx, %rax
	movq	%rcx, -112(%rbp)                # 8-byte Spill
	cmpq	-208(%rbp), %rcx                # 8-byte Folded Reload
	je	.LBB20_49
.LBB20_56:                              #   Parent Loop BB20_50 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB20_60 Depth 3
	movq	-304(%rbp), %rax                # 8-byte Reload
	cmpl	%eax, -320(%rbp)                # 4-byte Folded Reload
	movq	-96(%rbp), %rax                 # 8-byte Reload
	jg	.LBB20_55
# %bb.57:                               #   in Loop: Header=BB20_56 Depth=2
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
	jmp	.LBB20_60
	.p2align	4, 0x90
.LBB20_58:                              #   in Loop: Header=BB20_60 Depth=3
	movl	%r8d, (%r11,%rcx,2)
.LBB20_59:                              #   in Loop: Header=BB20_60 Depth=3
	addq	$2, %rcx
	decq	%r14
	je	.LBB20_55
.LBB20_60:                              #   Parent Loop BB20_50 Depth=1
                                        #     Parent Loop BB20_56 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	movl	%ecx, %edx
	orl	$1, %edx
	movq	%rbx, %r8
	subq	%rdx, %r8
	imulq	%rsi, %r8
	addq	%r12, %r8
	js	.LBB20_59
# %bb.61:                               #   in Loop: Header=BB20_60 Depth=3
	movq	%rax, %r8
	subq	%rdx, %r8
	imulq	%rdi, %r8
	addq	%r15, %r8
	js	.LBB20_59
# %bb.62:                               #   in Loop: Header=BB20_60 Depth=3
	movq	-144(%rbp), %r8                 # 8-byte Reload
	subq	%rdx, %r8
	imulq	-64(%rbp), %r8                  # 8-byte Folded Reload
	addq	%r13, %r8
	js	.LBB20_59
# %bb.63:                               #   in Loop: Header=BB20_60 Depth=3
	movl	%r10d, %r8d
	testb	%r9b, %r9b
	jne	.LBB20_58
# %bb.64:                               #   in Loop: Header=BB20_60 Depth=3
	ucomisd	%xmm6, %xmm2
	movl	(%r11,%rcx,2), %edx
	movl	%r10d, %r8d
	cmovael	%edx, %r8d
	testb	$1, -128(%rbp)                  # 1-byte Folded Reload
	jne	.LBB20_58
# %bb.65:                               #   in Loop: Header=BB20_60 Depth=3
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
	jmp	.LBB20_58
.LBB20_66:
	addq	$840, %rsp                      # imm = 0x348
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end20:
	.size	gl_deseneaza, .Lfunc_end20-gl_deseneaza
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function pe_ecran
.LCPI21_0:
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
.LCPI21_1:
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
.LCPI21_2:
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
	je	.LBB21_14
# %bb.1:
	movl	ina(%rip), %eax
	movq	%rax, -64(%rbp)                 # 8-byte Spill
	testl	%eax, %eax
	jle	.LBB21_18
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
	movdqa	.LCPI21_0(%rip), %xmm0          # xmm0 = [0,255,0,0,0,255,0,0,0,255,0,0,0,255,0,0]
	movdqa	.LCPI21_1(%rip), %xmm1          # xmm1 = [255,0,0,0,255,0,0,0,255,0,0,0,255,0,0,0]
	movdqa	.LCPI21_2(%rip), %xmm2          # xmm2 = [0,0,255,0,0,0,255,0,0,0,255,0,0,0,255,0]
	xorl	%edx, %edx
	movq	%rcx, %rax
	jmp	.LBB21_3
	.p2align	4, 0x90
.LBB21_12:                              #   in Loop: Header=BB21_3 Depth=1
	incq	%rdx
	addq	%r14, %rbx
	addq	%r12, %r15
	addq	%r12, %rsi
	addq	%r14, %rax
	cmpq	-64(%rbp), %rdx                 # 8-byte Folded Reload
	je	.LBB21_18
.LBB21_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB21_7 Depth 2
                                        #     Child Loop BB21_13 Depth 2
	testl	%edi, %edi
	jle	.LBB21_12
# %bb.4:                                #   in Loop: Header=BB21_3 Depth=1
	cmpl	$8, %edi
	setb	%r10b
	orb	-41(%rbp), %r10b                # 1-byte Folded Reload
	je	.LBB21_6
# %bb.5:                                #   in Loop: Header=BB21_3 Depth=1
	xorl	%r10d, %r10d
	jmp	.LBB21_9
	.p2align	4, 0x90
.LBB21_6:                               #   in Loop: Header=BB21_3 Depth=1
	xorl	%r10d, %r10d
	.p2align	4, 0x90
.LBB21_7:                               #   Parent Loop BB21_3 Depth=1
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
	jne	.LBB21_7
# %bb.8:                                #   in Loop: Header=BB21_3 Depth=1
	movq	-96(%rbp), %rcx                 # 8-byte Reload
	movq	%rcx, %r10
	cmpq	%rdi, %rcx
	je	.LBB21_12
.LBB21_9:                               #   in Loop: Header=BB21_3 Depth=1
	movq	%r10, %r11
	testb	$1, %dil
	je	.LBB21_11
# %bb.10:                               #   in Loop: Header=BB21_3 Depth=1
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
.LBB21_11:                              #   in Loop: Header=BB21_3 Depth=1
	cmpq	-104(%rbp), %r10                # 8-byte Folded Reload
	je	.LBB21_12
	.p2align	4, 0x90
.LBB21_13:                              #   Parent Loop BB21_3 Depth=1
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
	jne	.LBB21_13
	jmp	.LBB21_12
.LBB21_14:
	movslq	pas(%rip), %rcx
	cmpl	lat(%rip), %ecx
	jne	.LBB21_15
# %bb.19:
	movq	lfb(%rip), %rdi
	movslq	ina(%rip), %rax
	imulq	%rax, %rcx
	shlq	$2, %rcx
	movq	-56(%rbp), %rsi                 # 8-byte Reload
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB21_18
.LBB21_15:
	cmpl	$0, ina(%rip)
	jle	.LBB21_18
# %bb.16:
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB21_17:                              # =>This Inner Loop Header: Depth=1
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
	jl	.LBB21_17
.LBB21_18:
	addq	$64, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end21:
	.size	pe_ecran, .Lfunc_end21-pe_ecran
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
	jbe	.LBB22_1
# %bb.3:
	testq	%rdx, %rdx
	je	.LBB22_2
# %bb.4:
	leaq	(%rsi,%rdx), %r8
	leaq	(%rbx,%rdx), %rdi
	cmpq	$4, %rdx
	jb	.LBB22_5
# %bb.6:
	subq	%rbx, %rsi
	cmpq	$16, %rsi
	jb	.LBB22_5
# %bb.7:
	cmpq	$16, %rdx
	jae	.LBB22_19
# %bb.8:
	xorl	%r9d, %r9d
	jmp	.LBB22_9
.LBB22_1:
	movq	%rbx, %rdi
	callq	memcpy
.LBB22_2:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB22_19:
	movq	%rdx, %r9
	andq	$-16, %r9
	movq	%r9, %rax
	negq	%rax
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB22_20:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r8,%rcx), %xmm0
	movups	%xmm0, -16(%rdi,%rcx)
	addq	$-16, %rcx
	cmpq	%rcx, %rax
	jne	.LBB22_20
# %bb.21:
	cmpq	%rdx, %r9
	je	.LBB22_2
# %bb.22:
	testb	$12, %dl
	je	.LBB22_23
.LBB22_9:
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
.LBB22_10:                              # =>This Inner Loop Header: Depth=1
	movl	-4(%r8,%r9), %r14d
	movl	%r14d, -4(%rdi,%r9)
	addq	$-4, %r9
	cmpq	%r9, %r11
	jne	.LBB22_10
# %bb.11:
	cmpq	%rdx, %r10
	je	.LBB22_2
	jmp	.LBB22_12
.LBB22_23:
	andl	$15, %edx
	subq	%r9, %rdi
	subq	%r9, %r8
.LBB22_5:
	movq	%r8, %rax
	movq	%rdi, %rcx
	movq	%rdx, %rsi
.LBB22_12:
	leaq	-1(%rsi), %rdx
	movq	%rsi, %rdi
	andq	$7, %rdi
	je	.LBB22_16
# %bb.13:
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB22_14:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %r9d
	decq	%rax
	movb	%r9b, -1(%rcx)
	decq	%rcx
	incq	%r8
	cmpq	%r8, %rdi
	jne	.LBB22_14
# %bb.15:
	subq	%r8, %rsi
.LBB22_16:
	cmpq	$7, %rdx
	jb	.LBB22_2
# %bb.17:
	negq	%rsi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB22_18:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB22_18
	jmp	.LBB22_2
.Lfunc_end22:
	.size	memmove, .Lfunc_end22-memmove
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
	subq	$72, %rsp
	movq	%rsi, %r15
	movq	%rdi, %r14
	callq	fis_porneste
	cmpb	$114, (%r15)
	jne	.LBB23_76
# %bb.1:
	leaq	1(%r14), %rcx
	movq	%r14, %rax
	jmp	.LBB23_2
	.p2align	4, 0x90
.LBB23_8:                               #   in Loop: Header=BB23_2 Depth=1
	movq	%rcx, %rax
.LBB23_9:                               #   in Loop: Header=BB23_2 Depth=1
	incq	%rcx
.LBB23_2:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB23_8
# %bb.3:                                #   in Loop: Header=BB23_2 Depth=1
	testl	%edx, %edx
	jne	.LBB23_9
# %bb.4:
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB23_5:                               # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.2(%rcx), %esi
	testb	$-33, %sil
	je	.LBB23_11
# %bb.6:                                #   in Loop: Header=BB23_5 Depth=1
	movzbl	(%rax,%rcx), %edx
	cmpb	%dl, %sil
	jne	.LBB23_10
# %bb.7:                                #   in Loop: Header=BB23_5 Depth=1
	incq	%rcx
	jmp	.LBB23_5
.LBB23_11:
	movzbl	(%rax,%rcx), %edx
.LBB23_12:
	testb	%dl, %dl
	jne	.LBB23_76
# %bb.13:
	movq	%r15, -48(%rbp)                 # 8-byte Spill
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4, 0x90
.LBB23_14:                              # =>This Inner Loop Header: Depth=1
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
	jns	.LBB23_16
# %bb.15:                               #   in Loop: Header=BB23_14 Depth=1
	testb	%dl, %dl
	je	.LBB23_14
.LBB23_16:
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
	movzbl	%al, %esi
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
	movzbl	%al, %r15d
	movb	$8, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r13d
	movb	$9, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %r12d
	movb	$11, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	testb	$4, %al
	jne	.LBB23_17
# %bb.18:
	movl	%edx, %ecx
	andl	$15, %ecx
	shrl	$4, %edx
	leal	(%rdx,%rdx,4), %edx
	leal	(%rcx,%rdx,2), %ecx
	movq	%rcx, -64(%rbp)                 # 8-byte Spill
	movl	%esi, %ecx
	andl	$15, %ecx
	shrl	$4, %esi
	leal	(%rsi,%rsi,4), %edx
	leal	(%rcx,%rdx,2), %esi
	movl	%ebx, %ecx
	andl	$15, %ecx
	movl	%ebx, %edx
	shrl	$4, %edx
	andl	$7, %edx
	leal	(%rdx,%rdx,4), %edx
	leal	(%rcx,%rdx,2), %ecx
	andl	$-128, %ebx
	orl	%ecx, %ebx
	movl	%r15d, %ecx
	andl	$15, %ecx
	shrl	$4, %r15d
	leal	(%r15,%r15,4), %edx
	leal	(%rcx,%rdx,2), %r15d
	movl	%r13d, %ecx
	andl	$15, %ecx
	shrl	$4, %r13d
	leal	(%r13,%r13,4), %edx
	leal	(%rcx,%rdx,2), %r13d
	movl	%r12d, %ecx
	andl	$15, %ecx
	shrl	$4, %r12d
	leal	(%r12,%r12,4), %edx
	leal	(%rcx,%rdx,2), %r12d
	jmp	.LBB23_19
.LBB23_10:
	testb	%sil, %sil
	jne	.LBB23_76
	jmp	.LBB23_12
.LBB23_17:
	movq	%rdx, -64(%rbp)                 # 8-byte Spill
.LBB23_19:
	testb	$2, %al
	movq	%rsi, -56(%rbp)                 # 8-byte Spill
	jne	.LBB23_22
# %bb.20:
	movl	%ebx, %eax
	andl	$-128, %eax
	je	.LBB23_22
# %bb.21:
	andb	$127, %bl
	addb	$12, %bl
	movzbl	%bl, %eax
	imull	$171, %eax, %ecx
	shrl	$9, %ecx
	andl	$-8, %ecx
	leal	(%rcx,%rcx,2), %ecx
	subb	%cl, %al
	movzbl	%al, %ebx
	jmp	.LBB23_23
.LBB23_22:
	andl	$127, %ebx
.LBB23_23:
	addl	$2000, %r12d                    # imm = 0x7D0
	callq	fus
	testl	%eax, %eax
	je	.LBB23_24
# %bb.25:
	imull	$60, %ebx, %ecx
	addl	-56(%rbp), %ecx                 # 4-byte Folded Reload
	addl	%eax, %ecx
	js	.LBB23_26
# %bb.29:
	cmpl	$1440, %ecx                     # imm = 0x5A0
	jae	.LBB23_30
.LBB23_36:
	movzwl	%cx, %eax
	imull	$34953, %eax, %ebx              # imm = 0x8889
	shrl	$21, %ebx
	imull	$60, %ebx, %eax
	subl	%eax, %ecx
	movzwl	%cx, %r9d
	jmp	.LBB23_37
	.p2align	4, 0x90
.LBB23_34:                              #   in Loop: Header=BB23_30 Depth=1
	xorl	%eax, %eax
	cmpl	$12, %r13d
	leal	1(%r13), %edx
	setge	%al
	movl	$1, %r15d
	cmovgel	%r15d, %edx
	addl	%eax, %r12d
	movl	%edx, %r13d
.LBB23_35:                              #   in Loop: Header=BB23_30 Depth=1
	addl	$-1440, %ecx                    # imm = 0xFA60
	cmpl	$1439, %ecx                     # imm = 0x59F
	jbe	.LBB23_36
.LBB23_30:                              # =>This Inner Loop Header: Depth=1
	movslq	%r13d, %rax
	movl	%eax, %edx
	xorl	$2, %edx
	movl	%r12d, %esi
	andl	$3, %esi
	xorl	%edi, %edi
	orl	%edx, %esi
	sete	%dil
	addl	ceas_text.zl-4(,%rax,4), %edi
	cmpl	%edi, %r15d
	jge	.LBB23_34
# %bb.31:                               #   in Loop: Header=BB23_30 Depth=1
	incl	%r15d
	jmp	.LBB23_35
.LBB23_24:
	movq	-56(%rbp), %r9                  # 8-byte Reload
.LBB23_37:
	xorl	%eax, %eax
	cmpl	$3, %r13d
	setl	%al
	movl	%r12d, %edx
	subl	%eax, %edx
	negl	%eax
	leal	(%r12,%rax), %ecx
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
	leal	-1(%r13), %edi
	movslq	%edi, %rdi
	imulq	$715827883, %rdi, %rdi          # imm = 0x2AAAAAAB
	movq	%rdi, %r8
	shrq	$63, %r8
	shrq	$33, %rdi
	addl	%r8d, %edi
	shll	$2, %edi
	leal	(%rdi,%rdi,2), %edi
	negl	%edi
	addl	%r13d, %edi
	decl	%edi
	movslq	%edi, %rdi
	addl	%r15d, %eax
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
	movl	%r12d, -96(%rbp)
	movl	%r13d, -92(%rbp)
	movl	%r15d, -88(%rbp)
	movl	%ebx, -84(%rbp)
	movl	%r9d, -80(%rbp)
	movq	-64(%rbp), %rcx                 # 8-byte Reload
	movl	%ecx, -76(%rbp)
	movl	%eax, -72(%rbp)
	xorl	%edx, %edx
	leaq	-109(%rbp), %rsi
	movl	$10, %edi
	pxor	%xmm0, %xmm0
	xorl	%ecx, %ecx
	jmp	.LBB23_38
	.p2align	4, 0x90
.LBB23_47:                              #   in Loop: Header=BB23_38 Depth=1
	leaq	(%r12,%r15), %rcx
	decq	%rcx
.LBB23_48:                              #   in Loop: Header=BB23_38 Depth=1
	addq	%r9, %r10
	cmpq	$6, %rdx
	movl	$32, %eax
	cmovel	%edi, %eax
	addl	$2, %ecx
	movslq	%r10d, %r8
	movb	%al, ceasbuf(%r8)
	incq	%rdx
	cmpq	$7, %rdx
	je	.LBB23_49
.LBB23_38:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB23_39 Depth 2
                                        #     Child Loop BB23_45 Depth 2
                                        #     Child Loop BB23_43 Depth 2
	movl	-96(%rbp,%rdx,4), %r10d
	movl	$1, %eax
	movl	$1, %ebx
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB23_39:                              #   Parent Loop BB23_38 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r9, %r8
	movl	%eax, %r13d
	movq	%rbx, %r11
	movslq	%r10d, %r15
	imulq	$1717986919, %r15, %r10         # imm = 0x66666667
	movq	%r10, %rax
	shrq	$63, %rax
	sarq	$34, %r10
	addl	%eax, %r10d
	leal	(%r10,%r10), %eax
	leal	(%rax,%rax,4), %eax
	movl	%r15d, %ebx
	subl	%eax, %ebx
	addb	$48, %bl
	incq	%r9
	movb	%bl, -108(%rbp,%r8)
	addl	$9, %r15d
	leal	1(%r13), %eax
	leaq	1(%r11), %rbx
	cmpl	$18, %r15d
	ja	.LBB23_39
# %bb.40:                               #   in Loop: Header=BB23_38 Depth=1
	movslq	%r9d, %rbx
	movslq	%ecx, %r15
	movl	%r15d, %r10d
	cmpq	$32, %r9
	jae	.LBB23_44
# %bb.41:                               #   in Loop: Header=BB23_38 Depth=1
	movq	%r15, %rcx
	jmp	.LBB23_42
	.p2align	4, 0x90
.LBB23_44:                              #   in Loop: Header=BB23_38 Depth=1
	movq	%r9, %r12
	andq	$-32, %r12
	leaq	(%r12,%r15), %rcx
	subq	%r12, %rbx
	movslq	%r13d, %r13
	leaq	-124(%rbp), %rax
	addq	%rax, %r13
	andq	$-32, %r11
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB23_45:                              #   Parent Loop BB23_38 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	-16(%r13), %xmm1
	movdqu	(%r13), %xmm2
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
	movdqu	%xmm2, ceasbuf(%r15,%rax)
	movdqu	%xmm1, ceasbuf+16(%r15,%rax)
	addq	$32, %rax
	addq	$-32, %r13
	cmpq	%rax, %r11
	jne	.LBB23_45
# %bb.46:                               #   in Loop: Header=BB23_38 Depth=1
	cmpq	%r12, %r9
	je	.LBB23_47
.LBB23_42:                              #   in Loop: Header=BB23_38 Depth=1
	addq	%rsi, %rbx
	decq	%rcx
	addq	%r10, %r8
	.p2align	4, 0x90
.LBB23_43:                              #   Parent Loop BB23_38 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rbx), %eax
	movb	%al, ceasbuf+1(%rcx)
	incq	%rcx
	decq	%rbx
	cmpl	%ecx, %r8d
	jne	.LBB23_43
	jmp	.LBB23_48
.LBB23_49:
	movl	$.L.str.2, %edx
	movl	$.L.str.2+1, %eax
	movq	-48(%rbp), %r15                 # 8-byte Reload
	jmp	.LBB23_50
	.p2align	4, 0x90
.LBB23_58:                              #   in Loop: Header=BB23_50 Depth=1
	movq	%rax, %rdx
.LBB23_59:                              #   in Loop: Header=BB23_50 Depth=1
	incq	%rax
.LBB23_50:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %esi
	cmpl	$47, %esi
	je	.LBB23_58
# %bb.51:                               #   in Loop: Header=BB23_50 Depth=1
	testl	%esi, %esi
	jne	.LBB23_59
# %bb.52:
	movl	$fis, %esi
	xorl	%eax, %eax
	jmp	.LBB23_53
	.p2align	4, 0x90
.LBB23_60:                              #   in Loop: Header=BB23_53 Depth=1
	testb	%r9b, %r9b
	je	.LBB23_62
	.p2align	4, 0x90
.LBB23_63:                              #   in Loop: Header=BB23_53 Depth=1
	incq	%rax
	addq	$96, %rsi
	cmpq	$128, %rax
	je	.LBB23_65
.LBB23_53:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB23_55 Depth 2
	leaq	(%rax,%rax,2), %rdi
	shlq	$5, %rdi
	cmpl	$0, fis+88(%rdi)
	je	.LBB23_63
# %bb.54:                               #   in Loop: Header=BB23_53 Depth=1
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB23_55:                              #   Parent Loop BB23_53 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rsi,%rdi), %r9d
	testb	$-33, %r9b
	je	.LBB23_61
# %bb.56:                               #   in Loop: Header=BB23_55 Depth=2
	movzbl	(%rdx,%rdi), %r8d
	cmpb	%r8b, %r9b
	jne	.LBB23_60
# %bb.57:                               #   in Loop: Header=BB23_55 Depth=2
	incq	%rdi
	jmp	.LBB23_55
	.p2align	4, 0x90
.LBB23_61:                              #   in Loop: Header=BB23_53 Depth=1
	movzbl	(%rdx,%rdi), %r8d
.LBB23_62:                              #   in Loop: Header=BB23_53 Depth=1
	testb	%r8b, %r8b
	jne	.LBB23_63
# %bb.64:
	testl	%eax, %eax
	js	.LBB23_65
# %bb.138:
	andl	$2147483647, %eax               # imm = 0x7FFFFFFF
	jmp	.LBB23_75
.LBB23_65:
	movl	$fis+88, %esi
	xorl	%eax, %eax
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB23_66:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rsi)
	je	.LBB23_74
# %bb.67:                               #   in Loop: Header=BB23_66 Depth=1
	cmpl	$0, 96(%rsi)
	je	.LBB23_71
# %bb.68:                               #   in Loop: Header=BB23_66 Depth=1
	cmpl	$0, 192(%rsi)
	je	.LBB23_72
# %bb.69:                               #   in Loop: Header=BB23_66 Depth=1
	cmpl	$0, 288(%rsi)
	je	.LBB23_73
# %bb.70:                               #   in Loop: Header=BB23_66 Depth=1
	addq	$4, %rdx
	addq	$384, %rsi                      # imm = 0x180
	cmpq	$128, %rdx
	jne	.LBB23_66
	jmp	.LBB23_137
.LBB23_26:
	movl	$12, %eax
	jmp	.LBB23_27
	.p2align	4, 0x90
.LBB23_32:                              #   in Loop: Header=BB23_27 Depth=1
	leal	-1(%r13), %edx
	xorl	%esi, %esi
	cmpl	$2, %r13d
	setl	%sil
	cmovll	%eax, %edx
	subl	%esi, %r12d
	leal	-1(%rdx), %esi
	movl	%edx, %r13d
                                        # kill: def $edx killed $edx killed $rdx
	xorl	$2, %edx
	movl	%r12d, %edi
	andl	$3, %edi
	xorl	%r15d, %r15d
	orl	%edx, %edi
	sete	%r15b
	addl	ceas_text.zl(,%rsi,4), %r15d
.LBB23_33:                              #   in Loop: Header=BB23_27 Depth=1
	addl	$1440, %ecx                     # imm = 0x5A0
	movl	%ecx, %edx
	addl	$-1440, %edx                    # imm = 0xFA60
	jae	.LBB23_36
.LBB23_27:                              # =>This Inner Loop Header: Depth=1
	cmpl	$1, %r15d
	jle	.LBB23_32
# %bb.28:                               #   in Loop: Header=BB23_27 Depth=1
	decl	%r15d
	jmp	.LBB23_33
.LBB23_71:
	incq	%rdx
	jmp	.LBB23_74
.LBB23_72:
	addq	$2, %rdx
	jmp	.LBB23_74
.LBB23_73:
	addq	$3, %rdx
.LBB23_74:
	movl	%edx, %eax
	movq	%rax, %rdx
	shlq	$5, %rdx
	movabsq	$8679613420614413411, %rsi      # imm = 0x78742E6B636F6C63
	movq	%rsi, fis(%rdx,%rdx,2)
	movw	$116, fis+8(%rdx,%rdx,2)
	movl	$1, fis+88(%rdx,%rdx,2)
.LBB23_75:
	shlq	$5, %rax
	movq	$ceasbuf, fis+64(%rax,%rax,2)
	movslq	%ecx, %rcx
	movq	%rcx, fis+72(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
.LBB23_76:
	leaq	1(%r14), %rcx
	movq	%r14, %rax
	jmp	.LBB23_77
	.p2align	4, 0x90
.LBB23_85:                              #   in Loop: Header=BB23_77 Depth=1
	movq	%rcx, %rax
.LBB23_86:                              #   in Loop: Header=BB23_77 Depth=1
	incq	%rcx
.LBB23_77:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB23_85
# %bb.78:                               #   in Loop: Header=BB23_77 Depth=1
	testl	%edx, %edx
	jne	.LBB23_86
# %bb.79:
	movl	$fis, %ecx
	xorl	%r12d, %r12d
	jmp	.LBB23_80
	.p2align	4, 0x90
.LBB23_87:                              #   in Loop: Header=BB23_80 Depth=1
	testb	%dil, %dil
	je	.LBB23_89
	.p2align	4, 0x90
.LBB23_90:                              #   in Loop: Header=BB23_80 Depth=1
	incq	%r12
	addq	$96, %rcx
	cmpq	$128, %r12
	je	.LBB23_91
.LBB23_80:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB23_82 Depth 2
	leaq	(%r12,%r12,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB23_90
# %bb.81:                               #   in Loop: Header=BB23_80 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB23_82:                              #   Parent Loop BB23_80 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %edi
	testb	$-33, %dil
	je	.LBB23_88
# %bb.83:                               #   in Loop: Header=BB23_82 Depth=2
	movzbl	(%rax,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB23_87
# %bb.84:                               #   in Loop: Header=BB23_82 Depth=2
	incq	%rdx
	jmp	.LBB23_82
	.p2align	4, 0x90
.LBB23_88:                              #   in Loop: Header=BB23_80 Depth=1
	movzbl	(%rax,%rdx), %esi
.LBB23_89:                              #   in Loop: Header=BB23_80 Depth=1
	testb	%sil, %sil
	jne	.LBB23_90
	jmp	.LBB23_92
.LBB23_91:
	movl	$-1, %r12d
.LBB23_92:
	movzbl	(%r15), %eax
	cmpl	$119, %eax
	je	.LBB23_94
# %bb.93:
	cmpl	$97, %eax
	jne	.LBB23_122
.LBB23_94:
	testl	%r12d, %r12d
	jns	.LBB23_115
# %bb.95:
	movl	$fis+88, %ecx
	xorl	%eax, %eax
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB23_96:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rcx)
	je	.LBB23_104
# %bb.97:                               #   in Loop: Header=BB23_96 Depth=1
	cmpl	$0, 96(%rcx)
	je	.LBB23_101
# %bb.98:                               #   in Loop: Header=BB23_96 Depth=1
	cmpl	$0, 192(%rcx)
	je	.LBB23_102
# %bb.99:                               #   in Loop: Header=BB23_96 Depth=1
	cmpl	$0, 288(%rcx)
	je	.LBB23_103
# %bb.100:                              #   in Loop: Header=BB23_96 Depth=1
	addq	$4, %r12
	addq	$384, %rcx                      # imm = 0x180
	cmpq	$128, %r12
	jne	.LBB23_96
	jmp	.LBB23_137
.LBB23_122:
	testl	%r12d, %r12d
	jns	.LBB23_121
# %bb.123:
	xorl	%eax, %eax
	jmp	.LBB23_137
.LBB23_101:
	incq	%r12
	jmp	.LBB23_104
.LBB23_102:
	addq	$2, %r12
	jmp	.LBB23_104
.LBB23_103:
	addq	$3, %r12
.LBB23_104:
	leaq	1(%r14), %rax
	jmp	.LBB23_105
	.p2align	4, 0x90
.LBB23_109:                             #   in Loop: Header=BB23_105 Depth=1
	movq	%rax, %r14
.LBB23_110:                             #   in Loop: Header=BB23_105 Depth=1
	incq	%rax
.LBB23_105:                             # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB23_109
# %bb.106:                              #   in Loop: Header=BB23_105 Depth=1
	testl	%ecx, %ecx
	jne	.LBB23_110
# %bb.107:
	movzbl	(%r14), %ecx
	movl	%r12d, %eax
	testb	%cl, %cl
	je	.LBB23_108
# %bb.111:
	leaq	(%rax,%rax,2), %rdx
	shlq	$5, %rdx
	leaq	fis(%rdx), %rsi
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB23_112:                             # =>This Inner Loop Header: Depth=1
	movb	%cl, (%rsi,%rdi)
	leaq	1(%rdi), %rdx
	cmpq	$61, %rdi
	ja	.LBB23_114
# %bb.113:                              #   in Loop: Header=BB23_112 Depth=1
	movzbl	1(%r14,%rdi), %ecx
	movq	%rdx, %rdi
	testb	%cl, %cl
	jne	.LBB23_112
	jmp	.LBB23_114
.LBB23_108:
	xorl	%edx, %edx
.LBB23_114:
	shlq	$5, %rax
	leaq	(%rax,%rax,2), %rcx
	movb	$0, fis(%rdx,%rcx)
	movl	$1, fis+88(%rax,%rax,2)
	pxor	%xmm0, %xmm0
	movdqa	%xmm0, fis+64(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
	movzbl	(%r15), %eax
.LBB23_115:
	movl	%r12d, %ecx
	leaq	(%rcx,%rcx,2), %rbx
	cmpb	$119, %al
	jne	.LBB23_117
# %bb.116:
	movq	%rbx, %rax
	shlq	$5, %rax
	movq	$0, fis+72(%rax)
.LBB23_117:
	shlq	$5, %rbx
	cmpq	$0, fis+80(%rbx)
	jne	.LBB23_121
# %bb.118:
	movq	%r15, -48(%rbp)                 # 8-byte Spill
	leaq	fis+80(%rbx), %r13
	movl	$4096, %r14d                    # imm = 0x1000
	addq	fis+72(%rbx), %r14
	movq	%r14, %rdi
	callq	malloc
	movq	%rax, %r15
	movq	fis+72(%rbx), %rdx
	testq	%rdx, %rdx
	je	.LBB23_120
# %bb.119:
	movq	fis+64(%rbx), %rsi
	movq	%r15, %rdi
	callq	memcpy
.LBB23_120:
	movq	%r15, fis+64(%rbx)
	movq	%r14, (%r13)
	movq	-48(%rbp), %r15                 # 8-byte Reload
.LBB23_121:
	movl	$3, %ecx
	xorl	%eax, %eax
	xorl	%esi, %esi
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB23_128:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, man(%rsi)
	je	.LBB23_129
# %bb.124:                              #   in Loop: Header=BB23_128 Depth=1
	cmpl	$0, man+24(%rsi)
	je	.LBB23_130
# %bb.125:                              #   in Loop: Header=BB23_128 Depth=1
	cmpl	$0, man+48(%rsi)
	je	.LBB23_131
# %bb.126:                              #   in Loop: Header=BB23_128 Depth=1
	cmpl	$0, man+72(%rsi)
	je	.LBB23_132
# %bb.127:                              #   in Loop: Header=BB23_128 Depth=1
	addq	$4, %rdx
	addq	$4, %rcx
	addq	$96, %rsi
	cmpq	$768, %rsi                      # imm = 0x300
	jne	.LBB23_128
	jmp	.LBB23_137
.LBB23_129:
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-3, %rcx
	jmp	.LBB23_133
.LBB23_130:
	orq	$1, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	addq	$-2, %rcx
	jmp	.LBB23_133
.LBB23_131:
	orq	$2, %rdx
	leaq	(%rdx,%rdx,2), %rax
	leaq	man(,%rax,8), %rax
	decq	%rcx
	jmp	.LBB23_133
.LBB23_132:
	leaq	man+72(%rsi), %rax
.LBB23_133:
	leal	1(%r12), %edx
	movl	%edx, (%rax)
	cmpb	$97, (%r15)
	jne	.LBB23_134
# %bb.135:
	movslq	%r12d, %rdx
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$5, %rdx
	movq	fis+72(%rdx), %rdx
	jmp	.LBB23_136
.LBB23_134:
	xorl	%edx, %edx
.LBB23_136:
	shlq	$3, %rcx
	movq	%rdx, man+8(%rcx,%rcx,2)
	xorl	%edx, %edx
	cmpb	$114, (%r15)
	setne	%dl
	movl	%edx, man+16(%rcx,%rcx,2)
.LBB23_137:
	addq	$72, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end23:
	.size	fopen, .Lfunc_end23-fopen
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fis_porneste
	.type	fis_porneste,@function
fis_porneste:                           # @fis_porneste
# %bb.0:
	cmpb	$0, fis_gata(%rip)
	jne	.LBB24_14
# %bb.1:
	movb	$1, fis_gata(%rip)
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB24_14
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$8, (%rax)
	je	.LBB24_13
# %bb.3:
	movl	20(%rax), %edx
	testl	%edx, %edx
	je	.LBB24_13
# %bb.4:
	movl	24(%rax), %eax
	cmpl	$128, %edx
	movl	$128, %ecx
	cmovbl	%edx, %ecx
	movl	$fis, %edx
	xorl	%esi, %esi
	jmp	.LBB24_5
	.p2align	4, 0x90
.LBB24_12:                              #   in Loop: Header=BB24_5 Depth=1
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
	je	.LBB24_13
.LBB24_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB24_16 Depth 2
                                        #     Child Loop BB24_9 Depth 2
	movq	%rsi, %rdi
	shlq	$4, %rdi
	movl	8(%rax,%rdi), %edi
	testq	%rdi, %rdi
	je	.LBB24_6
# %bb.15:                               #   in Loop: Header=BB24_5 Depth=1
	movq	%rdi, %r8
	jmp	.LBB24_16
	.p2align	4, 0x90
.LBB24_18:                              #   in Loop: Header=BB24_16 Depth=2
	movq	%r8, %rdi
.LBB24_16:                              #   Parent Loop BB24_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	incq	%r8
	movzbl	-1(%r8), %r9d
	cmpl	$47, %r9d
	je	.LBB24_18
# %bb.17:                               #   in Loop: Header=BB24_16 Depth=2
	testl	%r9d, %r9d
	jne	.LBB24_16
	jmp	.LBB24_7
	.p2align	4, 0x90
.LBB24_6:                               #   in Loop: Header=BB24_5 Depth=1
	movl	$.L.str.27, %edi
.LBB24_7:                               #   in Loop: Header=BB24_5 Depth=1
	movzbl	(%rdi), %r9d
	xorl	%r8d, %r8d
	testb	%r9b, %r9b
	je	.LBB24_12
	.p2align	4, 0x90
.LBB24_9:                               #   Parent Loop BB24_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	$62, %r8
	ja	.LBB24_12
# %bb.10:                               #   in Loop: Header=BB24_9 Depth=2
	cmpb	$32, %r9b
	je	.LBB24_12
# %bb.11:                               #   in Loop: Header=BB24_9 Depth=2
	movb	%r9b, (%rdx,%r8)
	movzbl	1(%rdi,%r8), %r9d
	incq	%r8
	testb	%r9b, %r9b
	jne	.LBB24_9
	jmp	.LBB24_12
.LBB24_13:
	popq	%rbp
.LBB24_14:
	retq
.Lfunc_end24:
	.size	fis_porneste, .Lfunc_end24-fis_porneste
                                        # -- End function
	.globl	fclose                          # -- Begin function fclose
	.p2align	4, 0x90
	.type	fclose,@function
fclose:                                 # @fclose
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	testq	%rdi, %rdi
	je	.LBB25_2
# %bb.1:
	movl	$0, (%rdi)
.LBB25_2:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end25:
	.size	fclose, .Lfunc_end25-fclose
                                        # -- End function
	.globl	fgetc                           # -- Begin function fgetc
	.p2align	4, 0x90
	.type	fgetc,@function
fgetc:                                  # @fgetc
# %bb.0:
	movl	$-1, %eax
	testq	%rdi, %rdi
	je	.LBB26_4
# %bb.1:
	movslq	(%rdi), %rdx
	testq	%rdx, %rdx
	je	.LBB26_4
# %bb.2:
	decq	%rdx
	movq	8(%rdi), %rcx
	leaq	(%rdx,%rdx,2), %rdx
	shlq	$5, %rdx
	cmpq	fis+72(%rdx), %rcx
	jae	.LBB26_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	fis+64(%rdx), %rax
	leaq	1(%rcx), %rdx
	movq	%rdx, 8(%rdi)
	movzbl	(%rax,%rcx), %eax
	popq	%rbp
.LBB26_4:
	retq
.Lfunc_end26:
	.size	fgetc, .Lfunc_end26-fgetc
                                        # -- End function
	.globl	fputc                           # -- Begin function fputc
	.p2align	4, 0x90
	.type	fputc,@function
fputc:                                  # @fputc
# %bb.0:
	movl	$-1, %eax
	testq	%rsi, %rsi
	je	.LBB27_10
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
	je	.LBB27_9
# %bb.2:
	cmpl	$0, 16(%rsi)
	je	.LBB27_9
# %bb.3:
	decq	%r12
	movq	8(%rsi), %rax
	leaq	(%r12,%r12,2), %r15
	shlq	$5, %r15
	movq	fis+80(%r15), %rcx
	cmpq	%rcx, %rax
	jae	.LBB27_5
# %bb.4:
	movq	fis+64(%r15), %rbx
	jmp	.LBB27_6
.LBB27_5:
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
.LBB27_6:
	leaq	1(%rax), %rcx
	movq	%rcx, 8(%rsi)
	movb	%dil, (%rbx,%rax)
	movq	8(%rsi), %rax
	cmpq	fis+72(%r15), %rax
	jbe	.LBB27_8
# %bb.7:
	leaq	fis+72(%r15), %rcx
	movq	%rax, (%rcx)
.LBB27_8:
	movl	%edi, %eax
.LBB27_9:
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB27_10:
	retq
.Lfunc_end27:
	.size	fputc, .Lfunc_end27-fputc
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
	jmp	.LBB28_1
	.p2align	4, 0x90
.LBB28_9:                               #   in Loop: Header=BB28_1 Depth=1
	movq	%rax, %rbx
.LBB28_10:                              #   in Loop: Header=BB28_1 Depth=1
	incq	%rax
.LBB28_1:                               # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB28_9
# %bb.2:                                #   in Loop: Header=BB28_1 Depth=1
	testl	%ecx, %ecx
	jne	.LBB28_10
# %bb.3:
	movl	$fis, %eax
	xorl	%ecx, %ecx
	jmp	.LBB28_4
	.p2align	4, 0x90
.LBB28_11:                              #   in Loop: Header=BB28_4 Depth=1
	testb	%dil, %dil
	je	.LBB28_13
	.p2align	4, 0x90
.LBB28_14:                              #   in Loop: Header=BB28_4 Depth=1
	incq	%rcx
	addq	$96, %rax
	cmpq	$128, %rcx
	je	.LBB28_15
.LBB28_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB28_6 Depth 2
	leaq	(%rcx,%rcx,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB28_14
# %bb.5:                                #   in Loop: Header=BB28_4 Depth=1
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB28_6:                               #   Parent Loop BB28_4 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rax,%rdx), %edi
	testb	$-33, %dil
	je	.LBB28_12
# %bb.7:                                #   in Loop: Header=BB28_6 Depth=2
	movzbl	(%rbx,%rdx), %esi
	cmpb	%sil, %dil
	jne	.LBB28_11
# %bb.8:                                #   in Loop: Header=BB28_6 Depth=2
	incq	%rdx
	jmp	.LBB28_6
	.p2align	4, 0x90
.LBB28_12:                              #   in Loop: Header=BB28_4 Depth=1
	movzbl	(%rbx,%rdx), %esi
.LBB28_13:                              #   in Loop: Header=BB28_4 Depth=1
	testb	%sil, %sil
	jne	.LBB28_14
# %bb.16:
	movl	$-1, %eax
	testl	%ecx, %ecx
	js	.LBB28_18
# %bb.17:
	andl	$2147483647, %ecx               # imm = 0x7FFFFFFF
	leaq	(%rcx,%rcx,2), %rax
	shlq	$5, %rax
	movl	$0, fis+88(%rax)
	xorl	%eax, %eax
	jmp	.LBB28_18
.LBB28_15:
	movl	$-1, %eax
.LBB28_18:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end28:
	.size	remove, .Lfunc_end28-remove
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
	jne	.LBB29_4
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
.LBB29_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB29_2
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
.LBB29_4:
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
	je	.LBB29_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	movq	%rax, %rcx
	jmp	.LBB29_7
.LBB29_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
	movl	%eax, %ecx
.LBB29_7:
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
.Lfunc_end29:
	.size	clock_gettime, .Lfunc_end29-clock_gettime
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
.Lfunc_end30:
	.size	socket, .Lfunc_end30-socket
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
.Lfunc_end31:
	.size	setsockopt, .Lfunc_end31-setsockopt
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
.Lfunc_end32:
	.size	bind, .Lfunc_end32-bind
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
.Lfunc_end33:
	.size	listen, .Lfunc_end33-listen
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
.Lfunc_end34:
	.size	accept4, .Lfunc_end34-accept4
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
.Lfunc_end35:
	.size	recv, .Lfunc_end35-recv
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
.Lfunc_end36:
	.size	send, .Lfunc_end36-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4, 0x90
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4, 0x90
.LBB37_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB37_1
.Lfunc_end37:
	.size	abort, .Lfunc_end37-abort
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
	pushq	%rax
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB38_2
# %bb.1:
	movl	lat(%rip), %eax
	movl	%eax, -44(%rbp)                 # 4-byte Spill
	movl	ina(%rip), %r14d
	movl	vpoz.0(%rip), %r15d
	movl	vpoz.1(%rip), %r12d
	movl	vpoz.2(%rip), %r13d
	cmpl	$0, rosu_jos(%rip)
	movl	$.L.str.5, %eax
	movl	$.L.str.4, %ebx
	cmoveq	%rax, %rbx
	callq	fus
	movl	%eax, %r10d
	movl	$.L.str.3, %edi
	movl	-44(%rbp), %esi                 # 4-byte Reload
	movl	%r14d, %edx
	movl	%r15d, %ecx
	movl	%r12d, %r8d
	movl	%r13d, %r9d
	xorl	%eax, %eax
	pushq	%r10
	pushq	%rbx
	callq	printf
	addq	$16, %rsp
.LBB38_2:
	xorl	%esi, %esi
	movl	$-2147483648, %edi              # imm = 0x80000000
.LBB38_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB38_4 Depth 2
                                        #       Child Loop BB38_5 Depth 3
	movl	%edi, %r8d
	xorl	%r9d, %r9d
	jmp	.LBB38_4
	.p2align	4, 0x90
.LBB38_11:                              #   in Loop: Header=BB38_4 Depth=2
	incl	%r9d
	addl	$2048, %r8d                     # imm = 0x800
	cmpl	$32, %r9d
	je	.LBB38_12
.LBB38_4:                               #   Parent Loop BB38_3 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB38_5 Depth 3
	movl	$8, %r10d
	movl	%r8d, %ecx
	jmp	.LBB38_5
	.p2align	4, 0x90
.LBB38_10:                              #   in Loop: Header=BB38_5 Depth=3
	addl	$256, %ecx                      # imm = 0x100
	decl	%r10d
	je	.LBB38_11
.LBB38_5:                               #   Parent Loop BB38_3 Depth=1
                                        #     Parent Loop BB38_4 Depth=2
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
	je	.LBB38_10
# %bb.6:                                #   in Loop: Header=BB38_5 Depth=3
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
	jne	.LBB38_10
	jmp	.LBB38_7
.LBB38_12:                              #   in Loop: Header=BB38_3 Depth=1
	incl	%esi
	addl	$65536, %edi                    # imm = 0x10000
	cmpl	$8, %esi
	jne	.LBB38_3
	jmp	.LBB38_13
.LBB38_7:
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
	jne	.LBB38_13
# %bb.8:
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
	je	.LBB38_13
# %bb.9:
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
	movl	$.L.str.6, %edi
	movl	%r8d, %edx
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	jmp	printf                          # TAILCALL
.LBB38_13:
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end38:
	.size	metal_porneste, .Lfunc_end38-metal_porneste
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function video_porneste
	.type	video_porneste,@function
video_porneste:                         # @video_porneste
# %bb.0:
	movl	$1, %eax
	cmpq	$0, lfb(%rip)
	je	.LBB39_1
# %bb.18:
	retq
.LBB39_1:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB39_2
# %bb.4:
	testb	$16, 1(%rax)
	je	.LBB39_2
# %bb.5:
	cmpb	$1, 109(%rax)
	jne	.LBB39_2
# %bb.6:
	cmpb	$32, 108(%rax)
	jne	.LBB39_2
# %bb.7:
	movq	88(%rax), %rcx
	testq	%rcx, %rcx
	je	.LBB39_2
# %bb.8:
	movl	100(%rax), %edx
	cmpl	$320, %edx                      # imm = 0x140
	jb	.LBB39_2
# %bb.9:
	movl	104(%rax), %esi
	cmpl	$200, %esi
	jb	.LBB39_2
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
.LBB39_2:
	xorl	%edi, %edi
	movl	$2147483632, %esi               # imm = 0x7FFFFFF0
	movl	$-2147483648, %r8d              # imm = 0x80000000
.LBB39_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB39_12 Depth 2
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB39_12:                              #   Parent Loop BB39_3 Depth=1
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
	je	.LBB39_13
# %bb.11:                               #   in Loop: Header=BB39_12 Depth=2
	addl	$2048, %ecx                     # imm = 0x800
	cmpl	$65536, %ecx                    # imm = 0x10000
	jne	.LBB39_12
# %bb.16:                               #   in Loop: Header=BB39_3 Depth=1
	incl	%edi
	addl	$-65536, %esi                   # imm = 0xFFFF0000
	addl	$65536, %r8d                    # imm = 0x10000
	xorl	%eax, %eax
	cmpl	$256, %edi                      # imm = 0x100
	jne	.LBB39_3
	jmp	.LBB39_17
.LBB39_13:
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
	je	.LBB39_14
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
.LBB39_17:
	popq	%rbp
	retq
.LBB39_14:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end39:
	.size	video_porneste, .Lfunc_end39-video_porneste
                                        # -- End function
	.p2align	4, 0x90                         # -- Begin function fus
	.type	fus,@function
fus:                                    # @fus
# %bb.0:
	cmpb	$1, fus_gata(%rip)
	jne	.LBB40_2
# %bb.1:
	movl	fus_min(%rip), %eax
	jmp	.LBB40_14
.LBB40_2:
	movb	$1, fus_gata(%rip)
	movq	mb_info(%rip), %rcx
	xorl	%eax, %eax
	testq	%rcx, %rcx
	je	.LBB40_14
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$4, (%rcx)
	je	.LBB40_16
# %bb.4:
	movl	16(%rcx), %ecx
	addq	$4, %rcx
	jmp	.LBB40_7
	.p2align	4, 0x90
.LBB40_5:                               #   in Loop: Header=BB40_7 Depth=1
	testl	%eax, %eax
	je	.LBB40_15
.LBB40_6:                               #   in Loop: Header=BB40_7 Depth=1
	incq	%rcx
.LBB40_7:                               # =>This Inner Loop Header: Depth=1
	movzbl	-4(%rcx), %eax
	cmpl	$111, %eax
	jne	.LBB40_5
# %bb.8:                                #   in Loop: Header=BB40_7 Depth=1
	cmpb	$114, -3(%rcx)
	jne	.LBB40_6
# %bb.9:                                #   in Loop: Header=BB40_7 Depth=1
	cmpb	$97, -2(%rcx)
	jne	.LBB40_6
# %bb.10:                               #   in Loop: Header=BB40_7 Depth=1
	cmpb	$61, -1(%rcx)
	jne	.LBB40_6
# %bb.11:
	movzbl	(%rcx), %eax
	cmpl	$43, %eax
	je	.LBB40_17
# %bb.12:
	cmpl	$45, %eax
	jne	.LBB40_18
# %bb.13:
	incq	%rcx
	movl	$-1, %edx
	jmp	.LBB40_19
.LBB40_14:
                                        # kill: def $eax killed $eax killed $rax
	retq
.LBB40_15:
	movl	fus_min(%rip), %eax
.LBB40_16:
	popq	%rbp
                                        # kill: def $eax killed $eax killed $rax
	retq
.LBB40_17:
	incq	%rcx
.LBB40_18:
	movl	$1, %edx
.LBB40_19:
	movzbl	(%rcx), %edi
	leal	-48(%rdi), %esi
	xorl	%eax, %eax
	cmpb	$9, %sil
	ja	.LBB40_23
# %bb.20:
	xorl	%esi, %esi
	.p2align	4, 0x90
.LBB40_21:                              # =>This Inner Loop Header: Depth=1
	leal	(%rsi,%rsi,4), %esi
	addb	$-48, %dil
	movzbl	%dil, %edi
	leal	(%rdi,%rsi,2), %esi
	movzbl	1(%rcx), %edi
	incq	%rcx
	leal	-48(%rdi), %r8d
	cmpb	$10, %r8b
	jb	.LBB40_21
# %bb.22:
	imull	$60, %esi, %esi
	jmp	.LBB40_24
.LBB40_23:
	xorl	%esi, %esi
.LBB40_24:
	cmpb	$58, %dil
	jne	.LBB40_28
# %bb.25:
	movzbl	1(%rcx), %edi
	leal	-48(%rdi), %r8d
	cmpb	$9, %r8b
	ja	.LBB40_28
# %bb.26:
	addq	$2, %rcx
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB40_27:                              # =>This Inner Loop Header: Depth=1
	leal	(%rax,%rax,4), %eax
	addb	$-48, %dil
	movzbl	%dil, %edi
	leal	(%rdi,%rax,2), %eax
	movzbl	(%rcx), %edi
	leal	-48(%rdi), %r8d
	incq	%rcx
	cmpb	$10, %r8b
	jb	.LBB40_27
.LBB40_28:
	addl	%esi, %eax
	imull	%edx, %eax
	movl	%eax, fus_min(%rip)
	popq	%rbp
                                        # kill: def $eax killed $eax killed $rax
	retq
.Lfunc_end40:
	.size	fus, .Lfunc_end40-fus
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function putchar
.LCPI41_0:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
.LCPI41_1:
	.long	1                               # 0x1
	.long	2                               # 0x2
	.zero	4
	.zero	4
.LCPI41_2:
	.long	15789306                        # 0xf0ecfa
	.long	15789306                        # 0xf0ecfa
	.zero	4
	.zero	4
.LCPI41_3:
	.long	1313828                         # 0x140c24
	.long	1313828                         # 0x140c24
	.zero	4
	.zero	4
.LCPI41_4:
	.long	4                               # 0x4
	.long	8                               # 0x8
	.zero	4
	.zero	4
.LCPI41_5:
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
	jne	.LBB41_2
# %bb.1:
	movb	$1, skip_osc(%rip)
.LBB41_45:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB41_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB41_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB41_45
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB41_45
.LBB41_5:
	cmpl	$10, %ebx
	jne	.LBB41_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB41_7:
	movl	%ebx, %edi
	callq	metal_putc
	cmpb	$0, ecran_activ(%rip)
	jne	.LBB41_45
# %bb.8:
	movl	cinit(%rip), %eax
	testl	%eax, %eax
	jne	.LBB41_19
# %bb.9:
	movl	$1, cinit(%rip)
	callq	video_porneste
	testl	%eax, %eax
	je	.LBB41_44
# %bb.10:
	movl	ina(%rip), %eax
	testl	%eax, %eax
	jle	.LBB41_18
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
	movdqa	.LCPI41_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB41_12
	.p2align	4, 0x90
.LBB41_17:                              #   in Loop: Header=BB41_12 Depth=1
	incq	%r10
	addq	%rsi, %r8
	addq	%rsi, %rdx
	cmpq	%rax, %r10
	je	.LBB41_18
.LBB41_12:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB41_15 Depth 2
                                        #     Child Loop BB41_14 Depth 2
	testl	%ecx, %ecx
	jle	.LBB41_17
# %bb.13:                               #   in Loop: Header=BB41_12 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB41_14
	.p2align	4, 0x90
.LBB41_15:                              #   Parent Loop BB41_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r8,%r11)
	movdqu	%xmm0, (%r8,%r11)
	addq	$32, %r11
	cmpq	%r11, %r9
	jne	.LBB41_15
# %bb.16:                               #   in Loop: Header=BB41_12 Depth=1
	movq	%rdi, %r11
	cmpq	%rcx, %rdi
	je	.LBB41_17
	.p2align	4, 0x90
.LBB41_14:                              #   Parent Loop BB41_12 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%rdx,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB41_14
	jmp	.LBB41_17
.LBB41_18:
	movl	cinit(%rip), %eax
.LBB41_19:
	cmpl	$1, %eax
	jne	.LBB41_45
# %bb.20:
	movl	lat(%rip), %eax
	leal	15(%rax), %edx
	testl	%eax, %eax
	cmovnsl	%eax, %edx
	movslq	ina(%rip), %rax
	cmpl	$10, %ebx
	je	.LBB41_23
# %bb.21:
	cmpl	$13, %ebx
	jne	.LBB41_24
# %bb.22:
	movl	$0, cx(%rip)
	jmp	.LBB41_45
.LBB41_23:
	movl	$0, cx(%rip)
	movl	cy(%rip), %ecx
.LBB41_29:
	incl	%ecx
	movl	%ecx, cy(%rip)
	jmp	.LBB41_30
.LBB41_24:
	leal	-32(%rbx), %esi
	movl	cy(%rip), %ecx
	cmpl	$94, %esi
	ja	.LBB41_30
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
	movdqa	.LCPI41_1(%rip), %xmm0          # xmm0 = [1,2,u,u]
	pxor	%xmm1, %xmm1
	movdqa	.LCPI41_2(%rip), %xmm2          # xmm2 = [15789306,15789306,u,u]
	movdqa	.LCPI41_3(%rip), %xmm3          # xmm3 = [1313828,1313828,u,u]
	movdqa	.LCPI41_4(%rip), %xmm4          # xmm4 = [4,8,u,u]
	movdqa	.LCPI41_5(%rip), %xmm5          # xmm5 = [16,32,u,u]
	movl	$1313828, %r11d                 # imm = 0x140C24
	.p2align	4, 0x90
.LBB41_26:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB41_26
# %bb.27:
	leal	1(%rdi), %esi
	movl	%esi, cx(%rip)
	cmpl	%edx, %esi
	jge	.LBB41_28
.LBB41_30:
	imulq	$954437177, %rax, %rdx          # imm = 0x38E38E39
	movq	%rdx, %rsi
	shrq	$63, %rsi
	sarq	$34, %rdx
	addl	%esi, %edx
	cmpl	%edx, %ecx
	jl	.LBB41_45
# %bb.31:
	leal	-2(,%rdx,2), %ecx
	leal	(%rcx,%rcx,8), %r8d
	cmpl	$36, %eax
	jl	.LBB41_35
# %bb.32:
	cmpl	$2, %r8d
	movl	$1, %eax
	cmovgel	%r8d, %eax
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB41_33:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB41_33
# %bb.34:
	movl	ina(%rip), %eax
.LBB41_35:
	decl	%edx
	cmpl	%eax, %r8d
	jge	.LBB41_43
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
	movdqa	.LCPI41_0(%rip), %xmm0          # xmm0 = [1313828,1313828,1313828,1313828]
	jmp	.LBB41_37
	.p2align	4, 0x90
.LBB41_42:                              #   in Loop: Header=BB41_37 Depth=1
	incq	%rdi
	addq	%rsi, %r9
	addq	%rsi, %r10
	cmpq	%rax, %rdi
	je	.LBB41_43
.LBB41_37:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB41_40 Depth 2
                                        #     Child Loop BB41_39 Depth 2
	testl	%ecx, %ecx
	jle	.LBB41_42
# %bb.38:                               #   in Loop: Header=BB41_37 Depth=1
	xorl	%r11d, %r11d
	cmpl	$8, %ecx
	jb	.LBB41_39
	.p2align	4, 0x90
.LBB41_40:                              #   Parent Loop BB41_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	%xmm0, -16(%r9,%r11,4)
	movdqu	%xmm0, (%r9,%r11,4)
	addq	$8, %r11
	cmpq	%r11, %r8
	jne	.LBB41_40
# %bb.41:                               #   in Loop: Header=BB41_37 Depth=1
	movq	%r8, %r11
	cmpq	%rcx, %r8
	je	.LBB41_42
	.p2align	4, 0x90
.LBB41_39:                              #   Parent Loop BB41_37 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$1313828, (%r10,%r11,4)         # imm = 0x140C24
	incq	%r11
	cmpq	%r11, %rcx
	jne	.LBB41_39
	jmp	.LBB41_42
.LBB41_43:
	movl	%edx, cy(%rip)
	jmp	.LBB41_45
.LBB41_44:
	movl	$2, cinit(%rip)
	jmp	.LBB41_45
.LBB41_28:
	movl	$0, cx(%rip)
	jmp	.LBB41_29
.Lfunc_end41:
	.size	putchar, .Lfunc_end41-putchar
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
.Lfunc_end42:
	.size	fflush, .Lfunc_end42-fflush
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
	je	.LBB43_3
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	.p2align	4, 0x90
.LBB43_2:                               # =>This Inner Loop Header: Depth=1
	movsbl	%al, %edi
	callq	putchar
	movzbl	(%rbx), %eax
	incq	%rbx
	testb	%al, %al
	jne	.LBB43_2
.LBB43_3:
	movl	$10, %edi
	callq	putchar
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end43:
	.size	puts, .Lfunc_end43-puts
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
	jmp	.LBB44_5
.LBB44_44:                              #   in Loop: Header=BB44_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
.LBB44_95:                              #   in Loop: Header=BB44_5 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
.LBB44_109:                             #   in Loop: Header=BB44_5 Depth=1
	movl	%r12d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB44_4:                               #   in Loop: Header=BB44_5 Depth=1
	pushq	%r10
	callq	unum
	addq	$32, %rsp
	incq	%r14
	.p2align	4, 0x90
.LBB44_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB44_11 Depth 2
                                        #     Child Loop BB44_21 Depth 2
                                        #     Child Loop BB44_30 Depth 2
                                        #     Child Loop BB44_35 Depth 2
                                        #     Child Loop BB44_73 Depth 2
                                        #     Child Loop BB44_78 Depth 2
                                        #     Child Loop BB44_81 Depth 2
                                        #     Child Loop BB44_85 Depth 2
                                        #     Child Loop BB44_92 Depth 2
                                        #     Child Loop BB44_101 Depth 2
	movzbl	(%r14), %eax
	cmpl	$37, %eax
	je	.LBB44_10
# %bb.6:                                #   in Loop: Header=BB44_5 Depth=1
	testl	%eax, %eax
	je	.LBB44_110
# %bb.7:                                #   in Loop: Header=BB44_5 Depth=1
	movsbl	%al, %edi
.LBB44_8:                               #   in Loop: Header=BB44_5 Depth=1
	callq	putchar
	incl	outn(%rip)
.LBB44_9:                               #   in Loop: Header=BB44_5 Depth=1
	incq	%r14
	jmp	.LBB44_5
	.p2align	4, 0x90
.LBB44_10:                              #   in Loop: Header=BB44_5 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%eax, %eax
	xorl	%r10d, %r10d
	.p2align	4, 0x90
.LBB44_11:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %ecx
	leal	-32(%rcx), %edx
	cmpl	$16, %edx
	ja	.LBB44_19
# %bb.12:                               #   in Loop: Header=BB44_11 Depth=2
	jmpq	*.LJTI44_0(,%rdx,8)
.LBB44_13:                              #   in Loop: Header=BB44_11 Depth=2
	incq	%r14
	jmp	.LBB44_11
.LBB44_14:                              #   in Loop: Header=BB44_11 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB44_11
.LBB44_15:                              #   in Loop: Header=BB44_11 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB44_11
.LBB44_16:                              #   in Loop: Header=BB44_11 Depth=2
	decq	%r14
	movl	$1, %r10d
	addq	$2, %r14
	jmp	.LBB44_11
	.p2align	4, 0x90
.LBB44_17:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB44_22
# %bb.18:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB44_23
	.p2align	4, 0x90
.LBB44_19:                              #   in Loop: Header=BB44_5 Depth=1
	leal	-48(%rcx), %edx
	decq	%r14
	xorl	%r12d, %r12d
	cmpb	$9, %dl
	ja	.LBB44_24
# %bb.20:                               #   in Loop: Header=BB44_5 Depth=1
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB44_21:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r12,%r12,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r12d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB44_21
	jmp	.LBB44_24
.LBB44_22:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_23:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rcx), %ecx
	movl	%ecx, %r12d
	negl	%r12d
	cmovsl	%ecx, %r12d
	testl	%ecx, %ecx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %ecx
.LBB44_24:                              #   in Loop: Header=BB44_5 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %cl
	jne	.LBB44_33
# %bb.25:                               #   in Loop: Header=BB44_5 Depth=1
	movzbl	1(%r14), %ecx
	cmpb	$42, %cl
	jne	.LBB44_28
# %bb.26:                               #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %edx
	cmpq	$40, %rdx
	ja	.LBB44_31
# %bb.27:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB44_32
.LBB44_28:                              #   in Loop: Header=BB44_5 Depth=1
	incq	%r14
	leal	-48(%rcx), %edx
	xorl	%r8d, %r8d
	cmpb	$9, %dl
	ja	.LBB44_33
# %bb.29:                               #   in Loop: Header=BB44_5 Depth=1
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB44_30:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %edx
	addb	$-48, %cl
	movzbl	%cl, %ecx
	leal	(%rcx,%rdx,2), %r8d
	movzbl	1(%r14), %ecx
	incq	%r14
	leal	-48(%rcx), %edx
	cmpb	$10, %dl
	jb	.LBB44_30
	jmp	.LBB44_33
.LBB44_31:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_32:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rcx), %r8d
	addq	$2, %r14
.LBB44_33:                              #   in Loop: Header=BB44_5 Depth=1
	xorl	%ecx, %ecx
	jmp	.LBB44_35
	.p2align	4, 0x90
.LBB44_34:                              #   in Loop: Header=BB44_35 Depth=2
	incq	%r14
.LBB44_35:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %edx
	cmpq	$122, %rdx
	ja	.LBB44_56
# %bb.36:                               #   in Loop: Header=BB44_35 Depth=2
	jmpq	*.LJTI44_1(,%rdx,8)
.LBB44_37:                              #   in Loop: Header=BB44_35 Depth=2
	addb	$-106, %dl
	rorb	%dl
	cmpb	$8, %dl
	ja	.LBB44_34
# %bb.38:                               #   in Loop: Header=BB44_35 Depth=2
	movzbl	%dl, %edx
	btl	%edx, %r15d
	jae	.LBB44_34
# %bb.39:                               #   in Loop: Header=BB44_35 Depth=2
	incl	%ecx
	jmp	.LBB44_34
.LBB44_40:                              #   in Loop: Header=BB44_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB44_50
# %bb.41:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB44_51
.LBB44_42:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB44_66
# %bb.43:                               #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %eax
	jbe	.LBB44_44
# %bb.70:                               #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB44_95
.LBB44_45:                              #   in Loop: Header=BB44_5 Depth=1
	movl	4(%rbx), %edx
	cmpq	$160, %rdx
	ja	.LBB44_52
# %bb.46:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$16, %edx
	movl	%edx, 4(%rbx)
	jmp	.LBB44_53
.LBB44_47:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %edx
	testl	%ecx, %ecx
	je	.LBB44_68
# %bb.48:                               #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB44_49
# %bb.1:                                #   in Loop: Header=BB44_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rdx, %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB44_2
.LBB44_50:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_51:                              #   in Loop: Header=BB44_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB44_5
.LBB44_52:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_53:                              #   in Loop: Header=BB44_5 Depth=1
	movsd	(%rcx), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r12d, %esi
	movl	%r9d, %edx
	movl	%eax, %ecx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB44_5
.LBB44_54:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB44_71
# %bb.55:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB44_72
.LBB44_56:                              #   in Loop: Header=BB44_5 Depth=1
	movl	$37, %edi
	callq	putchar
	incl	outn(%rip)
	movsbl	(%r14), %edi
	jmp	.LBB44_8
.LBB44_57:                              #   in Loop: Header=BB44_5 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB44_5
.LBB44_58:                              #   in Loop: Header=BB44_5 Depth=1
	movl	$37, %edi
	jmp	.LBB44_8
.LBB44_59:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %eax
	testl	%ecx, %ecx
	je	.LBB44_98
# %bb.60:                               #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB44_103
# %bb.61:                               #   in Loop: Header=BB44_5 Depth=1
	movq	16(%rbx), %rcx
	addq	%rax, %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	movq	(%rcx), %rdi
	jmp	.LBB44_108
.LBB44_62:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB44_87
# %bb.63:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB44_88
.LBB44_64:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rbx), %ecx
	cmpq	$40, %rcx
	ja	.LBB44_89
# %bb.65:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rcx, %rax
	addq	16(%rbx), %rax
	addl	$8, %ecx
	movl	%ecx, (%rbx)
	jmp	.LBB44_90
.LBB44_66:                              #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB44_93
# %bb.67:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB44_94
.LBB44_68:                              #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %edx
	ja	.LBB44_96
# %bb.69:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rdx, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %edx
	movl	%edx, (%rbx)
	jmp	.LBB44_97
.LBB44_49:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_2:                               #   in Loop: Header=BB44_5 Depth=1
	movq	(%rcx), %r11
	jmp	.LBB44_3
.LBB44_71:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB44_72:                              #   in Loop: Header=BB44_5 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.7, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4, 0x90
.LBB44_73:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %r15
	incq	%r13
	cmpb	$0, (%rcx,%r15)
	je	.LBB44_75
# %bb.74:                               #   in Loop: Header=BB44_73 Depth=2
	cmpq	%rax, %r15
	jb	.LBB44_73
.LBB44_75:                              #   in Loop: Header=BB44_5 Depth=1
	movq	%rcx, -72(%rbp)                 # 8-byte Spill
	incl	%r12d
	movq	%r12, %rax
	subq	%r13, %rax
	movq	%rax, -56(%rbp)                 # 8-byte Spill
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	testl	%r9d, %r9d
	jne	.LBB44_79
# %bb.76:                               #   in Loop: Header=BB44_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB44_79
# %bb.77:                               #   in Loop: Header=BB44_5 Depth=1
	movl	%r12d, %ebx
	subl	%r15d, %ebx
	.p2align	4, 0x90
.LBB44_78:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB44_78
.LBB44_79:                              #   in Loop: Header=BB44_5 Depth=1
	cmpl	$1, %r13d
	movq	-72(%rbp), %r13                 # 8-byte Reload
	je	.LBB44_82
# %bb.80:                               #   in Loop: Header=BB44_5 Depth=1
	xorl	%ebx, %ebx
	.p2align	4, 0x90
.LBB44_81:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%r13,%rbx), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%rbx
	cmpq	%rbx, %r15
	jne	.LBB44_81
.LBB44_82:                              #   in Loop: Header=BB44_5 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %rbx                 # 8-byte Reload
	movl	$1, %r13d
	je	.LBB44_105
# %bb.83:                               #   in Loop: Header=BB44_5 Depth=1
	cmpl	$0, -56(%rbp)                   # 4-byte Folded Reload
	jle	.LBB44_104
# %bb.84:                               #   in Loop: Header=BB44_5 Depth=1
	subl	%r15d, %r12d
	.p2align	4, 0x90
.LBB44_85:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r12d
	cmpl	$1, %r12d
	ja	.LBB44_85
# %bb.86:                               #   in Loop: Header=BB44_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB44_5
.LBB44_87:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB44_88:                              #   in Loop: Header=BB44_5 Depth=1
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
	jmp	.LBB44_5
.LBB44_89:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
.LBB44_90:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rax), %edi
	testl	%r9d, %r9d
	je	.LBB44_100
# %bb.91:                               #   in Loop: Header=BB44_5 Depth=1
	callq	putchar
	incl	outn(%rip)
	cmpl	$2, %r12d
	jl	.LBB44_9
	.p2align	4, 0x90
.LBB44_92:                              #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB44_92
	jmp	.LBB44_9
.LBB44_93:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB44_94:                              #   in Loop: Header=BB44_5 Depth=1
	movl	(%rcx), %edi
	jmp	.LBB44_95
.LBB44_96:                              #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%rbx)
.LBB44_97:                              #   in Loop: Header=BB44_5 Depth=1
	movslq	(%rcx), %r11
.LBB44_3:                               #   in Loop: Header=BB44_5 Depth=1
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
	jmp	.LBB44_4
.LBB44_98:                              #   in Loop: Header=BB44_5 Depth=1
	cmpl	$40, %eax
	ja	.LBB44_106
# %bb.99:                               #   in Loop: Header=BB44_5 Depth=1
	movq	%rax, %rcx
	addq	16(%rbx), %rcx
	addl	$8, %eax
	movl	%eax, (%rbx)
	jmp	.LBB44_107
.LBB44_100:                             #   in Loop: Header=BB44_5 Depth=1
	movl	%edi, %r13d
	cmpl	$2, %r12d
	jl	.LBB44_102
	.p2align	4, 0x90
.LBB44_101:                             #   Parent Loop BB44_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	decl	%r12d
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	cmpl	$1, %r12d
	ja	.LBB44_101
.LBB44_102:                             #   in Loop: Header=BB44_5 Depth=1
	movl	%r13d, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB44_5
.LBB44_103:                             #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%rbx)
	movq	(%rax), %rdi
	jmp	.LBB44_108
.LBB44_104:                             #   in Loop: Header=BB44_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB44_5
.LBB44_105:                             #   in Loop: Header=BB44_5 Depth=1
	movl	$291, %r15d                     # imm = 0x123
	incq	%r14
	jmp	.LBB44_5
.LBB44_106:                             #   in Loop: Header=BB44_5 Depth=1
	movq	8(%rbx), %rcx
	leaq	8(%rcx), %rax
	movq	%rax, 8(%rbx)
.LBB44_107:                             #   in Loop: Header=BB44_5 Depth=1
	movl	(%rcx), %edi
.LBB44_108:                             #   in Loop: Header=BB44_5 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	jmp	.LBB44_109
.LBB44_110:
	movl	outn(%rip), %eax
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end44:
	.size	vprintf, .Lfunc_end44-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI44_0:
	.quad	.LBB44_13
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_13
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_17
	.quad	.LBB44_15
	.quad	.LBB44_19
	.quad	.LBB44_14
	.quad	.LBB44_19
	.quad	.LBB44_19
	.quad	.LBB44_16
.LJTI44_1:
	.quad	.LBB44_57
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_58
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_40
	.quad	.LBB44_45
	.quad	.LBB44_40
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_37
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_42
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_64
	.quad	.LBB44_47
	.quad	.LBB44_40
	.quad	.LBB44_45
	.quad	.LBB44_40
	.quad	.LBB44_37
	.quad	.LBB44_47
	.quad	.LBB44_37
	.quad	.LBB44_56
	.quad	.LBB44_37
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_62
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_54
	.quad	.LBB44_37
	.quad	.LBB44_59
	.quad	.LBB44_56
	.quad	.LBB44_56
	.quad	.LBB44_42
	.quad	.LBB44_56
	.quad	.LBB44_37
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
	movl	$.L.str.29, %eax
	movl	$.L.str.28, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	jne	.LBB45_3
# %bb.1:
	testl	%r15d, %r15d
	je	.LBB45_3
# %bb.2:
	movb	$48, -96(%rbp)
	movl	$1, %r12d
	jmp	.LBB45_10
.LBB45_3:
	testq	%rdi, %rdi
	je	.LBB45_4
# %bb.5:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB45_6
	.p2align	4, 0x90
.LBB45_8:                               #   in Loop: Header=BB45_6 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB45_9:                               #   in Loop: Header=BB45_6 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -96(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB45_10
.LBB45_6:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB45_8
# %bb.7:                                #   in Loop: Header=BB45_6 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB45_9
.LBB45_4:
	xorl	%r12d, %r12d
.LBB45_10:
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
	jne	.LBB45_15
# %bb.11:
	cmpl	$0, 16(%rbp)
	setne	%al
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	sets	%cl
	testb	%al, %cl
	jne	.LBB45_15
# %bb.12:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	testl	%r14d, %r14d
	jle	.LBB45_15
# %bb.13:
	incl	%r14d
	.p2align	4, 0x90
.LBB45_14:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB45_14
.LBB45_15:
	movl	24(%rbp), %ecx
	orl	%ecx, -52(%rbp)                 # 4-byte Folded Spill
	je	.LBB45_17
# %bb.16:
	xorl	%eax, %eax
	testl	%ecx, %ecx
	setne	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB45_17:
	subl	%r13d, %ebx
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	jne	.LBB45_23
# %bb.18:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jns	.LBB45_23
# %bb.19:
	cmpl	$0, 16(%rbp)
	je	.LBB45_23
# %bb.20:
	testl	%ebx, %ebx
	jle	.LBB45_23
# %bb.21:
	leal	1(%rbx), %r14d
	.p2align	4, 0x90
.LBB45_22:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r14d
	cmpl	$1, %r14d
	ja	.LBB45_22
.LBB45_23:
	subl	%r12d, %r15d
	jle	.LBB45_26
# %bb.24:
	incl	%r15d
	.p2align	4, 0x90
.LBB45_25:                              # =>This Inner Loop Header: Depth=1
	movl	$48, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r15d
	cmpl	$1, %r15d
	ja	.LBB45_25
.LBB45_26:
	testl	%r12d, %r12d
	je	.LBB45_29
# %bb.27:
	movslq	%r12d, %r14
	decq	%r14
	movq	%r14, %r15
	.p2align	4, 0x90
.LBB45_28:                              # =>This Inner Loop Header: Depth=1
	movsbl	-96(%rbp,%r14), %edi
	callq	putchar
	incl	outn(%rip)
	decq	%r15
	testl	%r14d, %r14d
	movq	%r15, %r14
	jne	.LBB45_28
.LBB45_29:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB45_33
# %bb.30:
	testl	%ebx, %ebx
	jle	.LBB45_33
# %bb.31:
	incl	%ebx
	.p2align	4, 0x90
.LBB45_32:                              # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB45_32
.LBB45_33:
	addq	$56, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end45:
	.size	unum, .Lfunc_end45-unum
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI46_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI46_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI46_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI46_1:
	.quad	0x4024000000000000              # double 10
.LCPI46_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI46_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI46_4:
	.quad	0x43e0000000000000              # double 9.2233720368547758E+18
.LCPI46_7:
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
	jp	.LBB46_1
# %bb.5:
	movl	%ecx, %r15d
	movl	%edx, %r14d
	movapd	.LCPI46_0(%rip), %xmm6          # xmm6 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm6
	maxsd	%xmm0, %xmm6
	testl	%edi, %edi
	movl	$6, %esi
	cmovnsl	%edi, %esi
	testl	%r8d, %r8d
	je	.LBB46_6
# %bb.19:
	cmpl	$1, %esi
	adcl	$0, %esi
	xorpd	%xmm1, %xmm1
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm6
	jne	.LBB46_21
	jnp	.LBB46_20
.LBB46_21:
	ucomisd	.LCPI46_1(%rip), %xmm6
	movapd	%xmm6, %xmm1
	jb	.LBB46_24
# %bb.22:
	xorl	%eax, %eax
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm6, %xmm1
	.p2align	4, 0x90
.LBB46_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%eax
	ucomisd	%xmm2, %xmm1
	jae	.LBB46_23
.LBB46_24:
	movsd	.LCPI46_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB46_27
# %bb.25:
	movsd	.LCPI46_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_26:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%eax
	ucomisd	%xmm1, %xmm2
	ja	.LBB46_26
.LBB46_27:
	cmpl	$-4, %eax
	jge	.LBB46_28
	jmp	.LBB46_29
.LBB46_6:
	testl	%esi, %esi
	je	.LBB46_7
# %bb.8:
	movl	%esi, %eax
	andl	$7, %eax
	cmpl	$8, %esi
	jae	.LBB46_103
# %bb.9:
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB46_10
.LBB46_20:
	movapd	%xmm6, %xmm1
	cmpl	$-4, %eax
	jl	.LBB46_29
.LBB46_28:
	cmpl	%esi, %eax
	jge	.LBB46_29
# %bb.65:
	movl	%eax, %edi
	notl	%edi
	addl	%esi, %edi
	testl	%edi, %edi
	jle	.LBB46_66
# %bb.67:
	subl	%eax, %esi
	addl	$-2, %esi
	movl	%edi, %eax
	andl	$7, %eax
	cmpl	$7, %esi
	jae	.LBB46_78
# %bb.68:
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB46_69
.LBB46_29:
	leal	-1(%rsi), %ecx
	cmpl	$2, %esi
	jl	.LBB46_30
# %bb.31:
	leal	-2(%rsi), %edi
	movl	%ecx, %edx
	andl	$7, %edx
	cmpl	$7, %edi
	jae	.LBB46_47
# %bb.32:
	movsd	.LCPI46_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB46_33
.LBB46_30:
	movsd	.LCPI46_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB46_36
.LBB46_7:
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB46_13
.LBB46_103:
	movl	%esi, %ecx
	andl	$-8, %ecx
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_104:                             # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB46_104
.LBB46_10:
	testl	%eax, %eax
	je	.LBB46_13
# %bb.11:
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_12:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB46_12
.LBB46_13:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI46_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI46_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI46_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB46_14:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB46_14
# %bb.15:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB46_105
# %bb.16:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB46_17
.LBB46_105:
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
.LBB46_106:                             # =>This Inner Loop Header: Depth=1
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
	jne	.LBB46_106
# %bb.107:
	cmpq	%rcx, %r12
	jne	.LBB46_17
# %bb.108:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB46_109
.LBB46_17:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4, 0x90
.LBB46_18:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB46_18
.LBB46_109:
	testl	%esi, %esi
	je	.LBB46_115
# %bb.110:
	movb	$46, -144(%rbp,%r12)
	cmpl	$57, %ecx
	ja	.LBB46_111
# %bb.112:
	subsd	%xmm1, %xmm6
	movl	$1, %ecx
	movsd	.LCPI46_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_113:                             # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%esi, %ecx
	jge	.LBB46_115
# %bb.114:                              #   in Loop: Header=BB46_113 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB46_113
	jmp	.LBB46_115
.LBB46_111:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB46_115
.LBB46_66:
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB46_72
.LBB46_78:
	movl	%edi, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI46_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_79:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB46_79
.LBB46_69:
	testl	%eax, %eax
	je	.LBB46_72
# %bb.70:
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_71:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB46_71
.LBB46_72:
	addsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %rax
	movq	%rax, %rdx
	movapd	%xmm6, %xmm1
	subsd	.LCPI46_4(%rip), %xmm1
	sarq	$63, %rdx
	cvttsd2si	%xmm1, %rcx
	andq	%rdx, %rcx
	orq	%rax, %rcx
	movq	%rcx, %xmm2
	punpckldq	.LCPI46_5(%rip), %xmm2  # xmm2 = xmm2[0],mem[0],xmm2[1],mem[1]
	subpd	.LCPI46_6(%rip), %xmm2
	movapd	%xmm2, %xmm1
	unpckhpd	%xmm2, %xmm1                    # xmm1 = xmm1[1],xmm2[1]
	addsd	%xmm2, %xmm1
	xorl	%esi, %esi
	movabsq	$-3689348814741910323, %r9      # imm = 0xCCCCCCCCCCCCCCCD
	.p2align	4, 0x90
.LBB46_73:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB46_73
# %bb.74:
	movslq	%esi, %rcx
	cmpl	$32, %ecx
	jae	.LBB46_80
# %bb.75:
	movl	$2, %r12d
	xorl	%eax, %eax
	jmp	.LBB46_76
.LBB46_80:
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
.LBB46_81:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB46_81
# %bb.82:
	cmpq	%rax, %rsi
	jne	.LBB46_76
# %bb.83:
	movq	%rax, %r12
	orq	$1, %r12
	decq	%rax
	jmp	.LBB46_84
.LBB46_76:
	leaq	-192(%rbp), %rdx
	addq	%rdx, %rcx
	decq	%rcx
	subq	%rax, %r12
	decq	%rax
	addq	%r8, %r12
	.p2align	4, 0x90
.LBB46_77:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx), %edx
	movb	%dl, -143(%rbp,%rax)
	decq	%rcx
	incq	%rax
	cmpq	%rax, %r8
	jne	.LBB46_77
.LBB46_84:
	testl	%edi, %edi
	jle	.LBB46_85
# %bb.86:
	subsd	%xmm1, %xmm6
	xorl	%ecx, %ecx
	movsd	.LCPI46_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_87:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm6
	cvttsd2si	%xmm6, %r8d
	addb	$48, %r8b
	leaq	1(%rcx), %rdx
	movb	%r8b, -80(%rbp,%rcx)
	cmpl	%edx, %edi
	jbe	.LBB46_89
# %bb.88:                               #   in Loop: Header=BB46_87 Depth=1
	cvttpd2dq	%xmm6, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm6
	cmpq	$29, %rcx
	movq	%rdx, %rcx
	jb	.LBB46_87
	jmp	.LBB46_89
.LBB46_85:
	xorl	%edx, %edx
.LBB46_89:
	incq	%rdx
	.p2align	4, 0x90
.LBB46_90:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rcx
	testq	%rcx, %rcx
	jle	.LBB46_102
# %bb.91:                               #   in Loop: Header=BB46_90 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rcx, %rdx
	je	.LBB46_90
# %bb.92:
	movb	$46, -144(%rbp,%rsi)
	testl	%ecx, %ecx
	jle	.LBB46_93
# %bb.94:
	movl	%ecx, %eax
	cmpq	$32, %rax
	jae	.LBB46_96
# %bb.95:
	xorl	%eax, %eax
	jmp	.LBB46_99
.LBB46_102:
	movl	%esi, %r12d
	jmp	.LBB46_115
.LBB46_47:
	movl	%ecx, %edi
	andl	$-8, %edi
	movsd	.LCPI46_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edi
	jne	.LBB46_48
.LBB46_33:
	testl	%edx, %edx
	je	.LBB46_36
# %bb.34:
	movsd	.LCPI46_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4, 0x90
.LBB46_35:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%edx
	jne	.LBB46_35
.LBB46_36:
	addsd	%xmm3, %xmm1
	movsd	.LCPI46_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %eax
	ucomisd	%xmm3, %xmm1
	jb	.LBB46_38
# %bb.37:
	divsd	%xmm3, %xmm1
.LBB46_38:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %edi
	movb	%dil, -144(%rbp)
	cmpl	$2, %esi
	jl	.LBB46_39
# %bb.43:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB46_49
# %bb.44:
	xorl	%ecx, %ecx
	jmp	.LBB46_45
.LBB46_39:
	xorl	%edx, %edx
	jmp	.LBB46_40
.LBB46_49:
	movl	%edx, %esi
	andl	$2147483646, %esi               # imm = 0x7FFFFFFE
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB46_50:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB46_50
.LBB46_45:
	testb	$1, %dl
	je	.LBB46_40
# %bb.46:
	mulsd	.LCPI46_1(%rip), %xmm1
	cvttsd2si	%xmm1, %esi
	addb	$48, %sil
	movb	%sil, -80(%rbp,%rcx)
.LBB46_40:
	incq	%rdx
	.p2align	4, 0x90
.LBB46_41:                              # =>This Inner Loop Header: Depth=1
	leaq	-1(%rdx), %rsi
	testq	%rsi, %rsi
	jle	.LBB46_42
# %bb.51:                               #   in Loop: Header=BB46_41 Depth=1
	cmpb	$48, -82(%rbp,%rdx)
	movq	%rsi, %rdx
	je	.LBB46_41
# %bb.52:
	movb	$46, -143(%rbp)
	testl	%esi, %esi
	jle	.LBB46_53
# %bb.54:
	movl	%esi, %edx
	cmpq	$32, %rdx
	jae	.LBB46_56
# %bb.55:
	movl	$2, %ecx
	xorl	%edx, %edx
	jmp	.LBB46_59
.LBB46_42:
	movl	$1, %ecx
	jmp	.LBB46_62
.LBB46_53:
	movl	$2, %ecx
	jmp	.LBB46_62
.LBB46_93:
	addl	$2, %eax
	movl	%eax, %r12d
	jmp	.LBB46_115
.LBB46_56:
	movl	%esi, %r8d
	movl	%esi, %edi
	andl	$31, %edi
	subq	%rdi, %rdx
	leaq	2(%rdx), %rcx
	subq	%rdi, %r8
	xorl	%r9d, %r9d
	.p2align	4, 0x90
.LBB46_57:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r9), %xmm2
	movapd	-64(%rbp,%r9), %xmm1
	movupd	%xmm2, -142(%rbp,%r9)
	movupd	%xmm1, -126(%rbp,%r9)
	addq	$32, %r9
	cmpq	%r9, %r8
	jne	.LBB46_57
# %bb.58:
	testq	%rdi, %rdi
	je	.LBB46_62
.LBB46_59:
	leaq	(%rdx,%rbp), %rdi
	addq	$-80, %rdi
	movl	%esi, %esi
	subq	%rdx, %rsi
	leaq	(%rcx,%rbp), %r8
	addq	$-144, %r8
	xorl	%edx, %edx
	.p2align	4, 0x90
.LBB46_60:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rdx), %r9d
	movb	%r9b, (%r8,%rdx)
	incq	%rdx
	cmpq	%rdx, %rsi
	jne	.LBB46_60
# %bb.61:
	addq	%rdx, %rcx
.LBB46_62:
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
	jb	.LBB46_64
# %bb.63:
	imulq	$1374389535, %rax, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %ecx
	movb	%dil, -144(%rbp,%rsi)
	movl	%ecx, %esi
.LBB46_64:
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
.LBB46_115:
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
	jne	.LBB46_119
# %bb.116:
	testl	%ebx, %ebx
	jle	.LBB46_119
# %bb.117:
	leal	1(%rbx), %r13d
	.p2align	4, 0x90
.LBB46_118:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%r13d
	cmpl	$1, %r13d
	ja	.LBB46_118
.LBB46_119:
	movapd	-160(%rbp), %xmm1               # 16-byte Reload
	xorpd	%xmm0, %xmm0
	ucomisd	%xmm1, %xmm0
	ja	.LBB46_121
# %bb.120:
	testl	%r15d, %r15d
	je	.LBB46_122
.LBB46_121:
	xorl	%eax, %eax
	ucomisd	%xmm1, %xmm0
	seta	%al
	leal	43(,%rax,2), %edi
	callq	putchar
	incl	outn(%rip)
.LBB46_122:
	testl	%r12d, %r12d
	jle	.LBB46_125
# %bb.123:
	movl	%r12d, %r15d
	xorl	%r12d, %r12d
	.p2align	4, 0x90
.LBB46_124:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r12), %edi
	callq	putchar
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %r15
	jne	.LBB46_124
.LBB46_125:
	testl	%r14d, %r14d
	je	.LBB46_129
# %bb.126:
	testl	%ebx, %ebx
	jle	.LBB46_129
# %bb.127:
	incl	%ebx
	.p2align	4, 0x90
.LBB46_128:                             # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB46_128
.LBB46_129:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB46_96:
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
.LBB46_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rsi
	jne	.LBB46_97
# %bb.98:
	testq	%rdx, %rdx
	je	.LBB46_115
.LBB46_99:
	leaq	(%rax,%rbp), %rdx
	addq	$-80, %rdx
	movl	%ecx, %ecx
	subq	%rax, %rcx
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%eax, %eax
	.p2align	4, 0x90
.LBB46_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rax), %edi
	movb	%dil, (%rsi,%rax)
	incq	%rax
	cmpq	%rax, %rcx
	jne	.LBB46_100
# %bb.101:
	addq	%rax, %r12
	jmp	.LBB46_115
.LBB46_1:
	cmpl	$4, %ebx
	jl	.LBB46_4
# %bb.2:
	addl	$-2, %ebx
.LBB46_3:                               # =>This Inner Loop Header: Depth=1
	movl	$32, %edi
	callq	putchar
	incl	outn(%rip)
	decl	%ebx
	cmpl	$1, %ebx
	ja	.LBB46_3
.LBB46_4:
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$97, %edi
	callq	putchar
	incl	outn(%rip)
	movl	$110, %edi
	callq	putchar
	incl	outn(%rip)
	jmp	.LBB46_129
.Lfunc_end46:
	.size	fnum, .Lfunc_end46-fnum
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tan
.LCPI47_0:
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
	addsd	.LCPI47_0(%rip), %xmm0
	callq	sin
	movsd	-16(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end47:
	.size	tan, .Lfunc_end47-tan
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fabs
.LCPI48_0:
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
	movapd	.LCPI48_0(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm1
	maxsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end48:
	.size	fabs, .Lfunc_end48-fabs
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
.Lfunc_end49:
	.size	sqrt, .Lfunc_end49-sqrt
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function floor
.LCPI50_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI50_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI50_2:
	.quad	0xbff0000000000000              # double -1
	.text
	.globl	floor
	.p2align	4, 0x90
	.type	floor,@function
floor:                                  # @floor
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI50_0(%rip), %xmm0
	jae	.LBB50_3
# %bb.1:
	movsd	.LCPI50_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB50_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI50_2(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB50_3:
	popq	%rbp
	retq
.Lfunc_end50:
	.size	floor, .Lfunc_end50-floor
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function ceil
.LCPI51_0:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI51_1:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI51_2:
	.quad	0xbff0000000000000              # double -1
.LCPI51_3:
	.quad	0x3ff0000000000000              # double 1
	.text
	.globl	ceil
	.p2align	4, 0x90
	.type	ceil,@function
ceil:                                   # @ceil
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	ucomisd	.LCPI51_0(%rip), %xmm0
	movapd	%xmm0, %xmm2
	jae	.LBB51_3
# %bb.1:
	movsd	.LCPI51_1(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	movapd	%xmm0, %xmm2
	jae	.LBB51_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI51_2(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm1, %xmm2
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm3, %xmm2
.LBB51_3:
	movsd	.LCPI51_3(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm2, %xmm1
	cmpltsd	%xmm0, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm2, %xmm1
	orpd	%xmm3, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end51:
	.size	ceil, .Lfunc_end51-ceil
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function sin
.LCPI52_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI52_1:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI52_2:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI52_3:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI52_4:
	.quad	0xbff0000000000000              # double -1
.LCPI52_5:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI52_6:
	.quad	0xc063800000000000              # double -156
.LCPI52_7:
	.quad	0x3ff0000000000000              # double 1
.LCPI52_8:
	.quad	0xc05b800000000000              # double -110
.LCPI52_9:
	.quad	0xc052000000000000              # double -72
.LCPI52_10:
	.quad	0xc045000000000000              # double -42
.LCPI52_11:
	.quad	0xc034000000000000              # double -20
.LCPI52_12:
	.quad	0xc018000000000000              # double -6
.LCPI52_14:
	.quad	0xc060800000000000              # double -132
.LCPI52_15:
	.quad	0xc056800000000000              # double -90
.LCPI52_16:
	.quad	0xc04c000000000000              # double -56
.LCPI52_17:
	.quad	0xc03e000000000000              # double -30
.LCPI52_18:
	.quad	0xc028000000000000              # double -12
.LCPI52_19:
	.quad	0xbfe0000000000000              # double -0.5
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI52_13:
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
	divsd	.LCPI52_0(%rip), %xmm0
	addsd	.LCPI52_1(%rip), %xmm0
	ucomisd	.LCPI52_2(%rip), %xmm0
	jae	.LBB52_3
# %bb.1:
	movsd	.LCPI52_3(%rip), %xmm2          # xmm2 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm2
	jae	.LBB52_3
# %bb.2:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%rax, %xmm2
	movsd	.LCPI52_4(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	cmpltsd	%xmm2, %xmm0
	andpd	%xmm0, %xmm3
	andnpd	%xmm2, %xmm0
	orpd	%xmm3, %xmm0
.LBB52_3:
	cvttsd2si	%xmm0, %rax
	mulsd	.LCPI52_5(%rip), %xmm0
	addsd	%xmm0, %xmm1
	andl	$3, %eax
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	cmpl	$2, %eax
	je	.LBB52_8
# %bb.4:
	cmpl	$1, %eax
	je	.LBB52_7
# %bb.5:
	testl	%eax, %eax
	jne	.LBB52_9
# %bb.6:
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_6(%rip), %xmm3
	movsd	.LCPI52_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI52_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_9(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI52_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_11(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI52_12(%rip), %xmm0
	addsd	%xmm2, %xmm3
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB52_10
.LBB52_7:
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_14(%rip), %xmm2
	movsd	.LCPI52_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_16(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_18(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	mulsd	.LCPI52_19(%rip), %xmm0
	addsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB52_8:
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_6(%rip), %xmm3
	movsd	.LCPI52_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI52_8(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_9(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI52_10(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_11(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	divsd	.LCPI52_12(%rip), %xmm0
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	xorpd	.LCPI52_13(%rip), %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB52_10
.LBB52_9:
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_14(%rip), %xmm2
	movsd	.LCPI52_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_15(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_16(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI52_17(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI52_18(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	mulsd	.LCPI52_19(%rip), %xmm0
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	xorpd	.LCPI52_13(%rip), %xmm0
	movapd	%xmm0, %xmm1
.LBB52_10:
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end52:
	.size	sin, .Lfunc_end52-sin
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function cos
.LCPI53_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	cos
	.p2align	4, 0x90
	.type	cos,@function
cos:                                    # @cos
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	addsd	.LCPI53_0(%rip), %xmm0
	popq	%rbp
	jmp	sin                             # TAILCALL
.Lfunc_end53:
	.size	cos, .Lfunc_end53-cos
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function exp
.LCPI54_0:
	.quad	0x7ff0000000000000              # double +Inf
.LCPI54_1:
	.quad	0x4086280000000000              # double 709
.LCPI54_2:
	.quad	0xc087480000000000              # double -745
.LCPI54_3:
	.quad	0x3fe62e42fefa39ef              # double 0.69314718055994529
.LCPI54_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI54_5:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI54_6:
	.quad	0xc330000000000000              # double -4503599627370496
.LCPI54_7:
	.quad	0xbff0000000000000              # double -1
.LCPI54_8:
	.quad	0xbfe62e42fefa39ef              # double -0.69314718055994529
.LCPI54_9:
	.quad	0x3ff0000000000000              # double 1
.LCPI54_10:
	.quad	0x4008000000000000              # double 3
.LCPI54_11:
	.quad	0x3fd0000000000000              # double 0.25
.LCPI54_12:
	.quad	0x4014000000000000              # double 5
.LCPI54_13:
	.quad	0x4018000000000000              # double 6
.LCPI54_14:
	.quad	0x401c000000000000              # double 7
.LCPI54_15:
	.quad	0x3fc0000000000000              # double 0.125
.LCPI54_16:
	.quad	0x4022000000000000              # double 9
.LCPI54_17:
	.quad	0x4024000000000000              # double 10
.LCPI54_18:
	.quad	0x4026000000000000              # double 11
.LCPI54_19:
	.quad	0x4028000000000000              # double 12
.LCPI54_20:
	.quad	0x402a000000000000              # double 13
.LCPI54_21:
	.quad	0x402c000000000000              # double 14
.LCPI54_22:
	.quad	0x402e000000000000              # double 15
.LCPI54_23:
	.quad	0x3fb0000000000000              # double 0.0625
.LCPI54_24:
	.quad	0x4031000000000000              # double 17
.LCPI54_25:
	.quad	0x4032000000000000              # double 18
.LCPI54_26:
	.quad	0x4033000000000000              # double 19
.LCPI54_27:
	.quad	0xc085e00000000000              # double -700
	.text
	.globl	exp
	.p2align	4, 0x90
	.type	exp,@function
exp:                                    # @exp
# %bb.0:
	ucomisd	.LCPI54_1(%rip), %xmm0
	jbe	.LBB54_2
# %bb.1:
	movsd	.LCPI54_0(%rip), %xmm0          # xmm0 = [+Inf,0.0E+0]
	retq
.LBB54_2:
	movapd	%xmm0, %xmm4
	xorpd	%xmm0, %xmm0
	movsd	.LCPI54_2(%rip), %xmm1          # xmm1 = [-7.45E+2,0.0E+0]
	ucomisd	%xmm4, %xmm1
	ja	.LBB54_10
# %bb.3:
	movapd	%xmm4, %xmm0
	divsd	.LCPI54_3(%rip), %xmm0
	addsd	.LCPI54_4(%rip), %xmm0
	ucomisd	.LCPI54_5(%rip), %xmm0
	jae	.LBB54_6
# %bb.4:
	movsd	.LCPI54_6(%rip), %xmm1          # xmm1 = [-4.503599627370496E+15,0.0E+0]
	ucomisd	%xmm0, %xmm1
	jae	.LBB54_6
# %bb.5:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI54_7(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB54_6:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movsd	.LCPI54_8(%rip), %xmm1          # xmm1 = [-6.9314718055994529E-1,0.0E+0]
	mulsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm4
	movsd	.LCPI54_9(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm4, %xmm1
	movsd	.LCPI54_4(%rip), %xmm2          # xmm2 = [5.0E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI54_11(%rip), %xmm2         # xmm2 = [2.5E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_12(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm4, %xmm2
	divsd	.LCPI54_13(%rip), %xmm2
	addsd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_14(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI54_15(%rip), %xmm2         # xmm2 = [1.25E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_16(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI54_17(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_18(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI54_19(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_20(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI54_21(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_22(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI54_23(%rip), %xmm2         # xmm2 = [6.25E-2,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI54_24(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI54_25(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	divsd	.LCPI54_26(%rip), %xmm4
	mulsd	%xmm2, %xmm4
	addsd	%xmm1, %xmm4
	cvttsd2si	%xmm0, %rbx
	cmpq	$-1023, %rbx                    # imm = 0xFC01
	jg	.LBB54_7
# %bb.8:
	movsd	.LCPI54_27(%rip), %xmm0         # xmm0 = [-7.0E+2,0.0E+0]
	movsd	%xmm4, -16(%rbp)                # 8-byte Spill
	callq	exp
	movsd	-16(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	mulsd	%xmm0, %xmm4
	addq	$2032, %rbx                     # imm = 0x7F0
	jmp	.LBB54_9
.LBB54_7:
	addq	$1023, %rbx                     # imm = 0x3FF
.LBB54_9:
	shlq	$52, %rbx
	movq	%rbx, %xmm0
	mulsd	%xmm4, %xmm0
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB54_10:
	retq
.Lfunc_end54:
	.size	exp, .Lfunc_end54-exp
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function log
.LCPI55_0:
	.quad	0x7ff8000000000000              # double NaN
	.quad	0xfff0000000000000              # double -Inf
.LCPI55_12:
	.quad	0x4031000000000000              # double 17
	.quad	0x4033000000000000              # double 19
.LCPI55_13:
	.quad	0x4035000000000000              # double 21
	.quad	0x4037000000000000              # double 23
.LCPI55_14:
	.quad	0x4039000000000000              # double 25
	.quad	0x403b000000000000              # double 27
.LCPI55_15:
	.quad	0x403d000000000000              # double 29
	.quad	0x403f000000000000              # double 31
.LCPI55_16:
	.quad	0x4040800000000000              # double 33
	.quad	0x4041800000000000              # double 35
.LCPI55_17:
	.quad	0x4042800000000000              # double 37
	.quad	0x4043800000000000              # double 39
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI55_1:
	.quad	0x3ff6a09e65dc27df              # double 1.4142135600000001
.LCPI55_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI55_3:
	.quad	0xbff0000000000000              # double -1
.LCPI55_4:
	.quad	0x3ff0000000000000              # double 1
.LCPI55_5:
	.quad	0x4008000000000000              # double 3
.LCPI55_6:
	.quad	0x4014000000000000              # double 5
.LCPI55_7:
	.quad	0x401c000000000000              # double 7
.LCPI55_8:
	.quad	0x4022000000000000              # double 9
.LCPI55_9:
	.quad	0x4026000000000000              # double 11
.LCPI55_10:
	.quad	0x402a000000000000              # double 13
.LCPI55_11:
	.quad	0x402e000000000000              # double 15
.LCPI55_18:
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
	jae	.LBB55_4
# %bb.1:
	movq	%xmm0, %rax
	movabsq	$4503599627370495, %rcx         # imm = 0xFFFFFFFFFFFFF
	andq	%rax, %rcx
	shrq	$52, %rax
	movabsq	$4607182418800017408, %rdx      # imm = 0x3FF0000000000000
	orq	%rcx, %rdx
	movq	%rdx, %xmm0
	xorl	%ecx, %ecx
	ucomisd	.LCPI55_1(%rip), %xmm0
	seta	%dl
	jbe	.LBB55_3
# %bb.2:
	mulsd	.LCPI55_2(%rip), %xmm0
.LBB55_3:
	movsd	.LCPI55_3(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm0, %xmm2
	addsd	.LCPI55_4(%rip), %xmm0
	divsd	%xmm0, %xmm2
	movapd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm1
	xorpd	%xmm0, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI55_5(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm3, %xmm0
	divsd	.LCPI55_6(%rip), %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm0, %xmm4
	divsd	.LCPI55_7(%rip), %xmm0
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	divsd	.LCPI55_8(%rip), %xmm4
	addsd	%xmm0, %xmm4
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI55_9(%rip), %xmm2
	addsd	%xmm4, %xmm2
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	divsd	.LCPI55_10(%rip), %xmm3
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	divsd	.LCPI55_11(%rip), %xmm4
	addsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	unpcklpd	%xmm2, %xmm0                    # xmm0 = xmm0[0],xmm2[0]
	divpd	.LCPI55_12(%rip), %xmm0
	addsd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	addsd	%xmm4, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	unpcklpd	%xmm3, %xmm2                    # xmm2 = xmm2[0],xmm3[0]
	divpd	.LCPI55_13(%rip), %xmm2
	addsd	%xmm2, %xmm0
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	mulsd	%xmm1, %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	unpcklpd	%xmm4, %xmm3                    # xmm3 = xmm3[0],xmm4[0]
	divpd	.LCPI55_14(%rip), %xmm3
	addsd	%xmm0, %xmm2
	addsd	%xmm3, %xmm2
	unpckhpd	%xmm3, %xmm3                    # xmm3 = xmm3[1,1]
	addsd	%xmm2, %xmm3
	mulsd	%xmm1, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	unpcklpd	%xmm2, %xmm4                    # xmm4 = xmm4[0],xmm2[0]
	divpd	.LCPI55_15(%rip), %xmm4
	addsd	%xmm4, %xmm3
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm3, %xmm4
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	unpcklpd	%xmm0, %xmm2                    # xmm2 = xmm2[0],xmm0[0]
	divpd	.LCPI55_16(%rip), %xmm2
	addsd	%xmm2, %xmm4
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	addsd	%xmm4, %xmm2
	mulsd	%xmm1, %xmm0
	mulsd	%xmm0, %xmm1
	unpcklpd	%xmm1, %xmm0                    # xmm0 = xmm0[0],xmm1[0]
	divpd	.LCPI55_17(%rip), %xmm0
	addsd	%xmm0, %xmm2
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	andl	$2047, %eax                     # imm = 0x7FF
	movb	%dl, %cl
	addl	%ecx, %eax
	addl	$-1023, %eax                    # imm = 0xFC01
	xorps	%xmm1, %xmm1
	cvtsi2sd	%eax, %xmm1
	mulsd	.LCPI55_18(%rip), %xmm1
	addsd	%xmm2, %xmm0
	addsd	%xmm0, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB55_4:
	cmpeqsd	%xmm1, %xmm0
	movq	%xmm0, %rax
	andl	$1, %eax
	movsd	.LCPI55_0(,%rax,8), %xmm0       # xmm0 = mem[0],zero
	popq	%rbp
	retq
.Lfunc_end55:
	.size	log, .Lfunc_end55-log
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function pow
.LCPI56_0:
	.quad	0x3ff0000000000000              # double 1
.LCPI56_1:
	.quad	0x7ff8000000000000              # double NaN
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI56_2:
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
	jne	.LBB56_2
	jp	.LBB56_2
# %bb.1:
	movsd	.LCPI56_0(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	jmp	.LBB56_8
.LBB56_2:
	ucomisd	%xmm0, %xmm2
	jne	.LBB56_3
	jp	.LBB56_3
.LBB56_8:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB56_3:
	ucomisd	%xmm2, %xmm0
	jbe	.LBB56_9
# %bb.4:
	cvttsd2si	%xmm1, %rbx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%rbx, %xmm0
	ucomisd	%xmm1, %xmm0
	jne	.LBB56_5
	jp	.LBB56_5
# %bb.6:
	xorpd	.LCPI56_2(%rip), %xmm2
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	callq	exp
	testb	$1, %bl
	je	.LBB56_8
# %bb.7:
	xorpd	.LCPI56_2(%rip), %xmm0
	jmp	.LBB56_8
.LBB56_9:
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	jmp	exp                             # TAILCALL
.LBB56_5:
	movsd	.LCPI56_1(%rip), %xmm0          # xmm0 = [NaN,0.0E+0]
	jmp	.LBB56_8
.Lfunc_end56:
	.size	pow, .Lfunc_end56-pow
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function atan
.LCPI57_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI57_1:
	.quad	0x3ff0000000000000              # double 1
.LCPI57_2:
	.quad	0x3fd126145e963f45              # double 0.26794919239999998
.LCPI57_3:
	.quad	0x4008000000000000              # double 3
.LCPI57_4:
	.quad	0x4014000000000000              # double 5
.LCPI57_5:
	.quad	0x401c000000000000              # double 7
.LCPI57_6:
	.quad	0xc022000000000000              # double -9
.LCPI57_7:
	.quad	0x4026000000000000              # double 11
.LCPI57_8:
	.quad	0xc01c000000000000              # double -7
.LCPI57_9:
	.quad	0xc014000000000000              # double -5
.LCPI57_10:
	.quad	0xc008000000000000              # double -3
.LCPI57_11:
	.quad	0x3ffbb67ae8584caa              # double 1.7320508075688772
.LCPI57_12:
	.quad	0xbff0000000000000              # double -1
.LCPI57_13:
	.quad	0x3fe0c152382d7365              # double 0.52359877559829882
.LCPI57_14:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	atan
	.p2align	4, 0x90
	.type	atan,@function
atan:                                   # @atan
# %bb.0:
	movapd	%xmm0, %xmm8
	movapd	.LCPI57_0(%rip), %xmm9          # xmm9 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm9
	maxsd	%xmm0, %xmm9
	ucomisd	.LCPI57_1(%rip), %xmm9
	movapd	%xmm9, %xmm1
	jbe	.LBB57_2
# %bb.1:
	movsd	.LCPI57_1(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	divsd	%xmm9, %xmm1
.LBB57_2:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$32, %rsp
	ucomisd	.LCPI57_2(%rip), %xmm1
	jbe	.LBB57_4
# %bb.3:
	movsd	.LCPI57_11(%rip), %xmm2         # xmm2 = [1.7320508075688772E+0,0.0E+0]
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	addsd	.LCPI57_12(%rip), %xmm0
	addsd	%xmm2, %xmm1
	divsd	%xmm1, %xmm0
	movapd	%xmm8, -32(%rbp)                # 16-byte Spill
	movapd	%xmm9, -16(%rbp)                # 16-byte Spill
	callq	atan
	movapd	-16(%rbp), %xmm9                # 16-byte Reload
	movapd	-32(%rbp), %xmm8                # 16-byte Reload
	addsd	.LCPI57_13(%rip), %xmm0
	jmp	.LBB57_5
.LBB57_4:
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	movsd	.LCPI57_3(%rip), %xmm2          # xmm2 = [3.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm2
	movsd	.LCPI57_4(%rip), %xmm3          # xmm3 = [5.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm3
	movsd	.LCPI57_5(%rip), %xmm4          # xmm4 = [7.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm4
	movsd	.LCPI57_6(%rip), %xmm5          # xmm5 = [-9.0E+0,0.0E+0]
	movapd	%xmm0, %xmm6
	mulsd	%xmm5, %xmm6
	divsd	.LCPI57_7(%rip), %xmm6
	movsd	.LCPI57_1(%rip), %xmm7          # xmm7 = [1.0E+0,0.0E+0]
	addsd	%xmm7, %xmm6
	divsd	%xmm5, %xmm4
	mulsd	%xmm6, %xmm4
	divsd	.LCPI57_8(%rip), %xmm3
	addsd	%xmm7, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI57_9(%rip), %xmm2
	addsd	%xmm7, %xmm3
	mulsd	%xmm3, %xmm2
	divsd	.LCPI57_10(%rip), %xmm0
	addsd	%xmm7, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm7, %xmm0
	mulsd	%xmm1, %xmm0
.LBB57_5:
	movsd	.LCPI57_14(%rip), %xmm1         # xmm1 = [1.5707963267948966E+0,0.0E+0]
	subsd	%xmm0, %xmm1
	movsd	.LCPI57_1(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	cmpnltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm3
	andpd	%xmm0, %xmm2
	orpd	%xmm3, %xmm2
	movapd	.LCPI57_0(%rip), %xmm0          # xmm0 = [-0.0E+0,-0.0E+0]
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
.Lfunc_end57:
	.size	atan, .Lfunc_end57-atan
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function atan2
.LCPI58_0:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI58_1:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI58_2:
	.quad	0x400921fb54442d18              # double 3.1415926535897931
.LCPI58_3:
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
	jbe	.LBB58_1
# %bb.7:
	divsd	%xmm1, %xmm3
	movapd	%xmm3, %xmm0
	jmp	atan                            # TAILCALL
.LBB58_1:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	ucomisd	%xmm1, %xmm0
	jbe	.LBB58_5
# %bb.2:
	movapd	%xmm3, %xmm0
	divsd	%xmm1, %xmm0
	movsd	%xmm3, -8(%rbp)                 # 8-byte Spill
	callq	atan
	xorpd	%xmm1, %xmm1
	movsd	-8(%rbp), %xmm2                 # 8-byte Reload
                                        # xmm2 = mem[0],zero
	ucomisd	%xmm1, %xmm2
	jae	.LBB58_3
# %bb.4:
	addsd	.LCPI58_3(%rip), %xmm0
	jmp	.LBB58_6
.LBB58_5:
	xorpd	%xmm1, %xmm1
	movapd	%xmm3, %xmm0
	cmpltsd	%xmm1, %xmm0
	movsd	.LCPI58_0(%rip), %xmm2          # xmm2 = [-1.5707963267948966E+0,0.0E+0]
	andpd	%xmm0, %xmm2
	cmpltsd	%xmm3, %xmm1
	movsd	.LCPI58_1(%rip), %xmm0          # xmm0 = [1.5707963267948966E+0,0.0E+0]
	andpd	%xmm1, %xmm0
	andnpd	%xmm2, %xmm1
	orpd	%xmm1, %xmm0
	jmp	.LBB58_6
.LBB58_3:
	addsd	.LCPI58_2(%rip), %xmm0
.LBB58_6:
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end58:
	.size	atan2, .Lfunc_end58-atan2
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tri3s
.LCPI59_0:
	.quad	0xbe112e0be826d695              # double -1.0000000000000001E-9
.LCPI59_1:
	.quad	0x3e112e0be826d695              # double 1.0000000000000001E-9
.LCPI59_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI59_4:
	.quad	0x3ff0000000000000              # double 1
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI59_3:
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
	ucomisd	.LCPI59_0(%rip), %xmm8
	jbe	.LBB59_2
# %bb.1:
	movsd	.LCPI59_1(%rip), %xmm9          # xmm9 = [1.0000000000000001E-9,0.0E+0]
	ucomisd	%xmm8, %xmm9
	ja	.LBB59_13
.LBB59_2:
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
	jle	.LBB59_3
.LBB59_13:
	popq	%rbx
	popq	%rbp
	retq
.LBB59_3:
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
	movsd	.LCPI59_2(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI59_4(%rip), %xmm6          # xmm6 = [1.0E+0,0.0E+0]
	xorpd	%xmm11, %xmm11
	jmp	.LBB59_4
	.p2align	4, 0x90
.LBB59_12:                              #   in Loop: Header=BB59_4 Depth=1
	incq	%r9
	addq	%rdx, %r11
	addq	%rdx, %r10
	cmpq	%rcx, %r9
	je	.LBB59_13
.LBB59_4:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB59_6 Depth 2
	cmpl	%esi, %eax
	jg	.LBB59_12
# %bb.5:                                #   in Loop: Header=BB59_4 Depth=1
	xorps	%xmm10, %xmm10
	cvtsi2sd	%r9d, %xmm10
	addsd	%xmm1, %xmm10
	movapd	%xmm4, %xmm12
	subsd	%xmm10, %xmm12
	unpcklpd	%xmm10, %xmm10                  # xmm10 = xmm10[0,0]
	movapd	%xmm7, %xmm13
	subpd	%xmm10, %xmm13
	unpcklpd	%xmm13, %xmm12                  # xmm12 = xmm12[0],xmm13[0]
	xorpd	.LCPI59_3(%rip), %xmm12
	movq	%rax, %rbx
	jmp	.LBB59_6
	.p2align	4, 0x90
.LBB59_11:                              #   in Loop: Header=BB59_6 Depth=2
	incq	%rbx
	cmpq	%rbx, %r8
	je	.LBB59_12
.LBB59_6:                               #   Parent Loop BB59_4 Depth=1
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
	ja	.LBB59_11
# %bb.7:                                #   in Loop: Header=BB59_6 Depth=2
	movapd	%xmm14, %xmm15
	unpckhpd	%xmm14, %xmm15                  # xmm15 = xmm15[1],xmm14[1]
	ucomisd	%xmm15, %xmm11
	ja	.LBB59_11
# %bb.8:                                #   in Loop: Header=BB59_6 Depth=2
	movapd	%xmm6, %xmm10
	subsd	%xmm14, %xmm10
	subsd	%xmm15, %xmm10
	ucomisd	%xmm10, %xmm11
	ja	.LBB59_11
# %bb.9:                                #   in Loop: Header=BB59_6 Depth=2
	mulsd	%xmm5, %xmm15
	mulsd	%xmm2, %xmm14
	addsd	%xmm15, %xmm14
	mulsd	%xmm9, %xmm10
	addsd	%xmm14, %xmm10
	cvtsd2ss	%xmm10, %xmm10
	ucomiss	(%r11,%rbx,4), %xmm10
	jbe	.LBB59_11
# %bb.10:                               #   in Loop: Header=BB59_6 Depth=2
	movss	%xmm10, (%r11,%rbx,4)
	movl	%edi, (%r10,%rbx,4)
	jmp	.LBB59_11
.Lfunc_end59:
	.size	tri3s, .Lfunc_end59-tri3s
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

	.type	.L.str.2,@object                # @.str.2
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.2:
	.asciz	"clock.txt"
	.size	.L.str.2, 10

	.type	fis,@object                     # @fis
	.local	fis
	.comm	fis,12288,16
	.type	ceasbuf,@object                 # @ceasbuf
	.local	ceasbuf
	.comm	ceasbuf,64,16
	.type	man,@object                     # @man
	.local	man
	.comm	man,768,16
	.type	.L.str.3,@object                # @.str.3
.L.str.3:
	.asciz	"metal11: ecran %d x %d, rosu la bitul %d, verde %d, albastru %d%s; fus orar %d min\n"
	.size	.L.str.3, 84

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
	.type	.L.str.4,@object                # @.str.4
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.4:
	.asciz	" (schimb rosu cu albastru)"
	.size	.L.str.4, 27

	.type	.L.str.5,@object                # @.str.5
.L.str.5:
	.zero	1
	.size	.L.str.5, 1

	.type	.L.str.6,@object                # @.str.6
.L.str.6:
	.asciz	"metal10: controlerul USB e la %p (peste 4 GB), vazut si la %x\n"
	.size	.L.str.6, 63

	.type	skip_osc,@object                # @skip_osc
	.local	skip_osc
	.comm	skip_osc,1,4
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str.7,@object                # @.str.7
.L.str.7:
	.asciz	"(null)"
	.size	.L.str.7, 7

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
	.type	.L.str.8,@object                # @.str.8
.L.str.8:
	.asciz	"metal9: memorie de la %p, %d MB\n"
	.size	.L.str.8, 33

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

	.type	.L.str.9,@object                # @.str.9
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.9:
	.asciz	"metal11: 8042 config %x -> %x\n"
	.size	.L.str.9, 31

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

	.type	tsc_ms,@object                  # @tsc_ms
	.local	tsc_ms
	.comm	tsc_ms,8,8
	.type	tsc0,@object                    # @tsc0
	.local	tsc0
	.comm	tsc0,8,8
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
	.type	kb_mare,@object                 # @kb_mare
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
	.type	sageata.f,@object               # @sageata.f
	.p2align	4, 0x0
sageata.f:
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
	.quad	.L.str.22
	.quad	.L.str.23
	.quad	.L.str.24
	.quad	.L.str.25
	.quad	.L.str.26
	.quad	0
	.size	sageata.f, 144

	.type	.L.str.10,@object               # @.str.10
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.10:
	.asciz	"X"
	.size	.L.str.10, 2

	.type	.L.str.11,@object               # @.str.11
.L.str.11:
	.asciz	"XX"
	.size	.L.str.11, 3

	.type	.L.str.12,@object               # @.str.12
.L.str.12:
	.asciz	"XOX"
	.size	.L.str.12, 4

	.type	.L.str.13,@object               # @.str.13
.L.str.13:
	.asciz	"XOOX"
	.size	.L.str.13, 5

	.type	.L.str.14,@object               # @.str.14
.L.str.14:
	.asciz	"XOOOX"
	.size	.L.str.14, 6

	.type	.L.str.15,@object               # @.str.15
.L.str.15:
	.asciz	"XOOOOX"
	.size	.L.str.15, 7

	.type	.L.str.16,@object               # @.str.16
.L.str.16:
	.asciz	"XOOOOOX"
	.size	.L.str.16, 8

	.type	.L.str.17,@object               # @.str.17
.L.str.17:
	.asciz	"XOOOOOOX"
	.size	.L.str.17, 9

	.type	.L.str.18,@object               # @.str.18
.L.str.18:
	.asciz	"XOOOOOOOX"
	.size	.L.str.18, 10

	.type	.L.str.19,@object               # @.str.19
.L.str.19:
	.asciz	"XOOOOOOOOX"
	.size	.L.str.19, 11

	.type	.L.str.20,@object               # @.str.20
.L.str.20:
	.asciz	"XOOOOOXXXXX"
	.size	.L.str.20, 12

	.type	.L.str.21,@object               # @.str.21
.L.str.21:
	.asciz	"XOOXOOX"
	.size	.L.str.21, 8

	.type	.L.str.22,@object               # @.str.22
.L.str.22:
	.asciz	"XOX XOOX"
	.size	.L.str.22, 9

	.type	.L.str.23,@object               # @.str.23
.L.str.23:
	.asciz	"XX  XOOX"
	.size	.L.str.23, 9

	.type	.L.str.24,@object               # @.str.24
.L.str.24:
	.asciz	"X    XOOX"
	.size	.L.str.24, 10

	.type	.L.str.25,@object               # @.str.25
.L.str.25:
	.asciz	"     XOOX"
	.size	.L.str.25, 10

	.type	.L.str.26,@object               # @.str.26
.L.str.26:
	.asciz	"      XX"
	.size	.L.str.26, 9

	.type	fis_gata,@object                # @fis_gata
	.local	fis_gata
	.comm	fis_gata,1,4
	.type	.L.str.27,@object               # @.str.27
.L.str.27:
	.asciz	"modul"
	.size	.L.str.27, 6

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

	.type	.L.str.28,@object               # @.str.28
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.28:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.28, 17

	.type	.L.str.29,@object               # @.str.29
.L.str.29:
	.asciz	"0123456789abcdef"
	.size	.L.str.29, 17

	.ident	"Ubuntu clang version 18.1.3 (1ubuntu1)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym nirq
	.addrsig_sym rm
	.addrsig_sym rmw
	.addrsig_sym rmt
	.addrsig_sym rk
	.addrsig_sym rkw
	.addrsig_sym fbhdr
	.addrsig_sym inbuf
	.addrsig_sym ceasbuf
	.addrsig_sym man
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
