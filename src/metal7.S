/* metal7.S (= metal0 + rt7: ca metal6, plus clock.txt din RTC si cubul ridicat pe ecran culcat; generat din rt7.c, mathm.c, gl7.c) - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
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

/* ---- rt7 ---- */
	.file	"rt7all.c"
	.text
	.globl	memset                          # -- Begin function memset
	.p2align	4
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
	.p2align	4
	.type	malloc,@function
malloc:                                 # @malloc
# %bb.0:
	movq	heap(%rip), %rax
	testq	%rax, %rax
	jne	.LBB1_24
# %bb.1:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB1_4
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	testb	$8, (%rax)
	je	.LBB1_3
# %bb.5:
	movl	20(%rax), %r8d
	testq	%r8, %r8
	je	.LBB1_3
# %bb.6:
	movl	24(%rax), %eax
	movl	%r8d, %ecx
	andl	$3, %ecx
	cmpl	$4, %r8d
	jae	.LBB1_9
# %bb.7:
	xorl	%edx, %edx
	xorl	%esi, %esi
	jmp	.LBB1_20
.LBB1_3:
	xorl	%esi, %esi
	jmp	.LBB1_22
.LBB1_4:
	xorl	%esi, %esi
	jmp	.LBB1_23
.LBB1_9:
	andl	$-4, %r8d
	xorl	%edx, %edx
	xorl	%esi, %esi
	jmp	.LBB1_11
	.p2align	4
.LBB1_10:                               #   in Loop: Header=BB1_11 Depth=1
	addq	$4, %rdx
	cmpq	%r8, %rdx
	je	.LBB1_19
.LBB1_11:                               # =>This Inner Loop Header: Depth=1
	leal	(,%rdx,4), %r9d
	andl	$-16, %r9d
	movl	4(%rax,%r9,4), %r10d
	cmpq	%r10, %rsi
	ja	.LBB1_13
# %bb.12:                               #   in Loop: Header=BB1_11 Depth=1
	movq	%r10, %rsi
.LBB1_13:                               #   in Loop: Header=BB1_11 Depth=1
	movl	20(%rax,%r9,4), %r10d
	cmpq	%r10, %rsi
	ja	.LBB1_15
# %bb.14:                               #   in Loop: Header=BB1_11 Depth=1
	movq	%r10, %rsi
.LBB1_15:                               #   in Loop: Header=BB1_11 Depth=1
	movl	36(%rax,%r9,4), %r10d
	cmpq	%r10, %rsi
	ja	.LBB1_17
# %bb.16:                               #   in Loop: Header=BB1_11 Depth=1
	movq	%r10, %rsi
.LBB1_17:                               #   in Loop: Header=BB1_11 Depth=1
	movl	52(%rax,%r9,4), %r9d
	cmpq	%r9, %rsi
	ja	.LBB1_10
# %bb.18:                               #   in Loop: Header=BB1_11 Depth=1
	movq	%r9, %rsi
	jmp	.LBB1_10
.LBB1_19:
	testq	%rcx, %rcx
	je	.LBB1_22
.LBB1_20:
	shlq	$2, %rdx
	.p2align	4
.LBB1_21:                               # =>This Inner Loop Header: Depth=1
	movq	%rsi, %r8
	movl	%edx, %esi
	andl	$-4, %esi
	movl	4(%rax,%rsi,4), %esi
	cmpq	%rsi, %r8
	cmovaq	%r8, %rsi
	addq	$4, %rdx
	decq	%rcx
	jne	.LBB1_21
.LBB1_22:
	popq	%rbp
.LBB1_23:
	movl	$__bss_end, %eax
	cmpq	$__bss_end, %rsi
	cmovaq	%rsi, %rax
	addq	$4095, %rax                     # imm = 0xFFF
	andq	$-4096, %rax                    # imm = 0xF000
.LBB1_24:
	addq	$15, %rdi
	andq	$-16, %rdi
	addq	%rax, %rdi
	movq	%rdi, heap(%rip)
	retq
.Lfunc_end1:
	.size	malloc, .Lfunc_end1-malloc
                                        # -- End function
	.globl	calloc                          # -- Begin function calloc
	.p2align	4
	.type	calloc,@function
calloc:                                 # @calloc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rsi, %rcx
	movq	heap(%rip), %rdx
	testq	%rdx, %rdx
	jne	.LBB2_23
# %bb.1:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB2_4
# %bb.2:
	testb	$8, (%rax)
	je	.LBB2_4
# %bb.5:
	movl	20(%rax), %r9d
	testq	%r9, %r9
	je	.LBB2_4
# %bb.6:
	movl	24(%rax), %eax
	movl	%r9d, %edx
	andl	$3, %edx
	cmpl	$4, %r9d
	jae	.LBB2_9
# %bb.7:
	xorl	%esi, %esi
	xorl	%r8d, %r8d
	jmp	.LBB2_20
.LBB2_4:
	xorl	%r8d, %r8d
.LBB2_22:
	movl	$__bss_end, %edx
	cmpq	$__bss_end, %r8
	cmovaq	%r8, %rdx
	addq	$4095, %rdx                     # imm = 0xFFF
	andq	$-4096, %rdx                    # imm = 0xF000
.LBB2_23:
	imulq	%rdi, %rcx
	leaq	15(%rcx), %rax
	andq	$-16, %rax
	addq	%rdx, %rax
	movq	%rax, heap(%rip)
	xorl	%eax, %eax
	movq	%rdx, %rdi
	#APP
	rep		stosb	%al, %es:(%rdi)
	#NO_APP
	movq	%rdx, %rax
	popq	%rbp
	retq
.LBB2_9:
	andl	$-4, %r9d
	xorl	%esi, %esi
	xorl	%r8d, %r8d
	jmp	.LBB2_11
	.p2align	4
.LBB2_10:                               #   in Loop: Header=BB2_11 Depth=1
	addq	$4, %rsi
	cmpq	%r9, %rsi
	je	.LBB2_19
.LBB2_11:                               # =>This Inner Loop Header: Depth=1
	leal	(,%rsi,4), %r10d
	andl	$-16, %r10d
	movl	4(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB2_13
# %bb.12:                               #   in Loop: Header=BB2_11 Depth=1
	movq	%r11, %r8
.LBB2_13:                               #   in Loop: Header=BB2_11 Depth=1
	movl	20(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB2_15
# %bb.14:                               #   in Loop: Header=BB2_11 Depth=1
	movq	%r11, %r8
.LBB2_15:                               #   in Loop: Header=BB2_11 Depth=1
	movl	36(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB2_17
# %bb.16:                               #   in Loop: Header=BB2_11 Depth=1
	movq	%r11, %r8
.LBB2_17:                               #   in Loop: Header=BB2_11 Depth=1
	movl	52(%rax,%r10,4), %r10d
	cmpq	%r10, %r8
	ja	.LBB2_10
# %bb.18:                               #   in Loop: Header=BB2_11 Depth=1
	movq	%r10, %r8
	jmp	.LBB2_10
.LBB2_19:
	testq	%rdx, %rdx
	je	.LBB2_22
.LBB2_20:
	shlq	$2, %rsi
	.p2align	4
.LBB2_21:                               # =>This Inner Loop Header: Depth=1
	movq	%r8, %r9
	movl	%esi, %r8d
	andl	$-4, %r8d
	movl	4(%rax,%r8,4), %r8d
	cmpq	%r8, %r9
	cmovaq	%r9, %r8
	addq	$4, %rsi
	decq	%rdx
	jne	.LBB2_21
	jmp	.LBB2_22
.Lfunc_end2:
	.size	calloc, .Lfunc_end2-calloc
                                        # -- End function
	.globl	free                            # -- Begin function free
	.p2align	4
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
	.p2align	4
	.type	realloc,@function
realloc:                                # @realloc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movq	%rsi, %rdx
	movq	%rdi, %rsi
	movq	heap(%rip), %rbx
	testq	%rbx, %rbx
	jne	.LBB4_23
# %bb.1:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB4_4
# %bb.2:
	testb	$8, (%rax)
	je	.LBB4_4
# %bb.5:
	movl	20(%rax), %r9d
	testq	%r9, %r9
	je	.LBB4_4
# %bb.6:
	movl	24(%rax), %eax
	movl	%r9d, %ecx
	andl	$3, %ecx
	cmpl	$4, %r9d
	jae	.LBB4_9
# %bb.7:
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.LBB4_20
.LBB4_4:
	xorl	%r8d, %r8d
.LBB4_22:
	movl	$__bss_end, %ebx
	cmpq	$__bss_end, %r8
	cmovaq	%r8, %rbx
	addq	$4095, %rbx                     # imm = 0xFFF
	andq	$-4096, %rbx                    # imm = 0xF000
.LBB4_23:
	leaq	15(%rdx), %rax
	andq	$-16, %rax
	addq	%rbx, %rax
	movq	%rax, heap(%rip)
	testq	%rsi, %rsi
	je	.LBB4_25
# %bb.24:
	movq	%rbx, %rdi
	callq	memcpy
.LBB4_25:
	movq	%rbx, %rax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB4_9:
	andl	$-4, %r9d
	xorl	%edi, %edi
	xorl	%r8d, %r8d
	jmp	.LBB4_11
	.p2align	4
.LBB4_10:                               #   in Loop: Header=BB4_11 Depth=1
	addq	$4, %rdi
	cmpq	%r9, %rdi
	je	.LBB4_19
.LBB4_11:                               # =>This Inner Loop Header: Depth=1
	leal	(,%rdi,4), %r10d
	andl	$-16, %r10d
	movl	4(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB4_13
# %bb.12:                               #   in Loop: Header=BB4_11 Depth=1
	movq	%r11, %r8
.LBB4_13:                               #   in Loop: Header=BB4_11 Depth=1
	movl	20(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB4_15
# %bb.14:                               #   in Loop: Header=BB4_11 Depth=1
	movq	%r11, %r8
.LBB4_15:                               #   in Loop: Header=BB4_11 Depth=1
	movl	36(%rax,%r10,4), %r11d
	cmpq	%r11, %r8
	ja	.LBB4_17
# %bb.16:                               #   in Loop: Header=BB4_11 Depth=1
	movq	%r11, %r8
.LBB4_17:                               #   in Loop: Header=BB4_11 Depth=1
	movl	52(%rax,%r10,4), %r10d
	cmpq	%r10, %r8
	ja	.LBB4_10
# %bb.18:                               #   in Loop: Header=BB4_11 Depth=1
	movq	%r10, %r8
	jmp	.LBB4_10
.LBB4_19:
	testq	%rcx, %rcx
	je	.LBB4_22
.LBB4_20:
	shlq	$2, %rdi
	.p2align	4
.LBB4_21:                               # =>This Inner Loop Header: Depth=1
	movq	%r8, %r9
	movl	%edi, %r8d
	andl	$-4, %r8d
	movl	4(%rax,%r8,4), %r8d
	cmpq	%r8, %r9
	cmovaq	%r9, %r8
	addq	$4, %rdi
	decq	%rcx
	jne	.LBB4_21
	jmp	.LBB4_22
.Lfunc_end4:
	.size	realloc, .Lfunc_end4-realloc
                                        # -- End function
	.globl	memcpy                          # -- Begin function memcpy
	.p2align	4
	.type	memcpy,@function
memcpy:                                 # @memcpy
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%rbx
	pushq	%rax
	movq	%rdi, %rbx
	cmpq	$fbhdr+32, %rdi
	sete	%al
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	setne	%cl
	andb	%al, %cl
	cmpb	$1, %cl
	jne	.LBB5_4
# %bb.1:
	cmpl	$3361863, (%rsi)                # imm = 0x334C47
	jne	.LBB5_5
# %bb.2:
	movq	glpix(%rip), %rax
	testq	%rax, %rax
	je	.LBB5_17
# %bb.3:
	movq	glz(%rip), %rdx
	jmp	.LBB5_41
.LBB5_4:
	movq	%rbx, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB5_54
.LBB5_5:
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_54
# %bb.6:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	leaq	(%rcx,%rcx,4), %rdx
	shlq	$10, %rdx
	addq	lfb(%rip), %rdx
	xorl	%esi, %esi
	jmp	.LBB5_8
	.p2align	4
.LBB5_7:                                #   in Loop: Header=BB5_8 Depth=1
	incq	%rsi
	addq	$5120, %rdx                     # imm = 0x1400
	cmpq	$17, %rsi
	je	.LBB5_54
.LBB5_8:                                # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_13 Depth 2
	movq	sageata.f(,%rsi,8), %rdi
	movzbl	(%rdi), %r10d
	testb	%r10b, %r10b
	je	.LBB5_7
# %bb.9:                                #   in Loop: Header=BB5_8 Depth=1
	leaq	(%rsi,%rcx), %r8
	incq	%rdi
	movq	%rax, %r9
	jmp	.LBB5_13
.LBB5_10:                               #   in Loop: Header=BB5_13 Depth=2
	xorl	%r10d, %r10d
.LBB5_11:                               #   in Loop: Header=BB5_13 Depth=2
	movl	%r10d, (%rdx,%r9,4)
.LBB5_12:                               #   in Loop: Header=BB5_13 Depth=2
	movzbl	(%rdi), %r10d
	incq	%rdi
	incq	%r9
	testb	%r10b, %r10b
	je	.LBB5_7
.LBB5_13:                               #   Parent Loop BB5_8 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	$720, %r8                       # imm = 0x2D0
	setl	%r11b
	cmpq	$1280, %r9                      # imm = 0x500
	setl	%r14b
	andb	%r11b, %r14b
	cmpb	$1, %r14b
	jne	.LBB5_12
# %bb.14:                               #   in Loop: Header=BB5_13 Depth=2
	cmpb	$88, %r10b
	je	.LBB5_10
# %bb.15:                               #   in Loop: Header=BB5_13 Depth=2
	movzbl	%r10b, %r10d
	cmpl	$79, %r10d
	jne	.LBB5_12
# %bb.16:                               #   in Loop: Header=BB5_13 Depth=2
	movl	$16777215, %r10d                # imm = 0xFFFFFF
	jmp	.LBB5_11
.LBB5_17:
	movq	heap(%rip), %rax
	testq	%rax, %rax
	jne	.LBB5_40
# %bb.18:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB5_21
# %bb.19:
	testb	$8, (%rax)
	je	.LBB5_21
# %bb.22:
	movl	20(%rax), %r8d
	testq	%r8, %r8
	je	.LBB5_21
# %bb.23:
	movl	24(%rax), %eax
	movl	%r8d, %ecx
	andl	$3, %ecx
	cmpl	$4, %r8d
	jae	.LBB5_26
# %bb.24:
	xorl	%edx, %edx
	xorl	%edi, %edi
	jmp	.LBB5_37
.LBB5_21:
	xorl	%edi, %edi
.LBB5_39:
	movl	$__bss_end, %eax
	cmpq	$__bss_end, %rdi
	cmovaq	%rdi, %rax
	addq	$4095, %rax                     # imm = 0xFFF
	andq	$-4096, %rax                    # imm = 0xF000
.LBB5_40:
	leaq	3686400(%rax), %rdx
	movq	%rax, glpix(%rip)
	leaq	7372800(%rax), %rcx
	movq	%rcx, heap(%rip)
	movq	%rdx, glz(%rip)
.LBB5_41:
	movq	%rsi, %rdi
	movq	%rax, %rsi
	movl	$1280, %ecx                     # imm = 0x500
	movl	$720, %r8d                      # imm = 0x2D0
	callq	gl_deseneaza
	movq	glpix(%rip), %rsi
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB5_53
# %bb.42:
	movslq	mx(%rip), %rax
	movslq	my(%rip), %rcx
	leaq	(%rcx,%rcx,4), %rdx
	shlq	$10, %rdx
	addq	%rsi, %rdx
	xorl	%edi, %edi
	jmp	.LBB5_44
	.p2align	4
.LBB5_43:                               #   in Loop: Header=BB5_44 Depth=1
	incq	%rdi
	addq	$5120, %rdx                     # imm = 0x1400
	cmpq	$17, %rdi
	je	.LBB5_53
.LBB5_44:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB5_49 Depth 2
	movq	sageata.f(,%rdi,8), %r8
	movzbl	(%r8), %r11d
	testb	%r11b, %r11b
	je	.LBB5_43
# %bb.45:                               #   in Loop: Header=BB5_44 Depth=1
	leaq	(%rdi,%rcx), %r9
	incq	%r8
	movq	%rax, %r10
	jmp	.LBB5_49
.LBB5_46:                               #   in Loop: Header=BB5_49 Depth=2
	xorl	%r11d, %r11d
.LBB5_47:                               #   in Loop: Header=BB5_49 Depth=2
	movl	%r11d, (%rdx,%r10,4)
.LBB5_48:                               #   in Loop: Header=BB5_49 Depth=2
	movzbl	(%r8), %r11d
	incq	%r8
	incq	%r10
	testb	%r11b, %r11b
	je	.LBB5_43
.LBB5_49:                               #   Parent Loop BB5_44 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpq	$720, %r9                       # imm = 0x2D0
	setl	%r14b
	cmpq	$1280, %r10                     # imm = 0x500
	setl	%r15b
	andb	%r14b, %r15b
	cmpb	$1, %r15b
	jne	.LBB5_48
# %bb.50:                               #   in Loop: Header=BB5_49 Depth=2
	cmpb	$88, %r11b
	je	.LBB5_46
# %bb.51:                               #   in Loop: Header=BB5_49 Depth=2
	movzbl	%r11b, %r11d
	cmpl	$79, %r11d
	jne	.LBB5_48
# %bb.52:                               #   in Loop: Header=BB5_49 Depth=2
	movl	$16777215, %r11d                # imm = 0xFFFFFF
	jmp	.LBB5_47
.LBB5_53:
	movq	lfb(%rip), %rdi
	movl	$3686400, %ecx                  # imm = 0x384000
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
.LBB5_54:
	movq	%rbx, %rax
	addq	$8, %rsp
	popq	%rbx
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB5_26:
	andl	$-4, %r8d
	xorl	%edx, %edx
	xorl	%edi, %edi
	jmp	.LBB5_28
.LBB5_27:                               #   in Loop: Header=BB5_28 Depth=1
	addq	$4, %rdx
	cmpq	%r8, %rdx
	je	.LBB5_36
.LBB5_28:                               # =>This Inner Loop Header: Depth=1
	leal	(,%rdx,4), %r9d
	andl	$-16, %r9d
	movl	4(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB5_30
# %bb.29:                               #   in Loop: Header=BB5_28 Depth=1
	movq	%r10, %rdi
.LBB5_30:                               #   in Loop: Header=BB5_28 Depth=1
	movl	20(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB5_32
# %bb.31:                               #   in Loop: Header=BB5_28 Depth=1
	movq	%r10, %rdi
.LBB5_32:                               #   in Loop: Header=BB5_28 Depth=1
	movl	36(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB5_34
# %bb.33:                               #   in Loop: Header=BB5_28 Depth=1
	movq	%r10, %rdi
.LBB5_34:                               #   in Loop: Header=BB5_28 Depth=1
	movl	52(%rax,%r9,4), %r9d
	cmpq	%r9, %rdi
	ja	.LBB5_27
# %bb.35:                               #   in Loop: Header=BB5_28 Depth=1
	movq	%r9, %rdi
	jmp	.LBB5_27
.LBB5_36:
	testq	%rcx, %rcx
	je	.LBB5_39
.LBB5_37:
	shlq	$2, %rdx
.LBB5_38:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %r8
	movl	%edx, %edi
	andl	$-4, %edi
	movl	4(%rax,%rdi,4), %edi
	cmpq	%rdi, %r8
	cmovaq	%r8, %rdi
	addq	$4, %rdx
	decq	%rcx
	jne	.LBB5_38
	jmp	.LBB5_39
.Lfunc_end5:
	.size	memcpy, .Lfunc_end5-memcpy
                                        # -- End function
	.globl	strlen                          # -- Begin function strlen
	.p2align	4
	.type	strlen,@function
strlen:                                 # @strlen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	.p2align	4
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
	.p2align	4
	.type	strcpy,@function
strcpy:                                 # @strcpy
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdi, %rax
	xorl	%ecx, %ecx
	.p2align	4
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
	.p2align	4
	.type	strcat,@function
strcat:                                 # @strcat
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdi, %rax
	movq	%rdi, %rcx
	.p2align	4
.LBB8_1:                                # =>This Inner Loop Header: Depth=1
	cmpb	$0, (%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB8_1
# %bb.2:
	xorl	%edx, %edx
	.p2align	4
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
	.p2align	4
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
	.p2align	4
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
	.p2align	4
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
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function open
.LCPI11_0:
	.long	1280                            # 0x500
	.long	720                             # 0x2d0
	.long	0                               # 0x0
	.long	1                               # 0x1
	.text
	.globl	open
	.p2align	4
	.type	open,@function
open:                                   # @open
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rcx
	.p2align	4
.LBB11_1:                               # =>This Inner Loop Header: Depth=1
	cmpb	$0, 1(%rdi,%rcx)
	leaq	1(%rcx), %rcx
	jne	.LBB11_1
# %bb.2:
	cmpq	$4, %rcx
	jb	.LBB11_44
# %bb.3:
	cmpb	$46, -3(%rdi,%rcx)
	jne	.LBB11_44
# %bb.4:
	movzbl	-2(%rdi,%rcx), %eax
	cmpl	$105, %eax
	je	.LBB11_43
# %bb.5:
	cmpl	$102, %eax
	jne	.LBB11_44
# %bb.6:
	cmpb	$98, -1(%rdi,%rcx)
	jne	.LBB11_44
# %bb.7:
	movl	$3, %eax
	cmpq	$0, lfb(%rip)
	jne	.LBB11_45
# %bb.8:
	xorl	%edi, %edi
	movl	$2147483632, %esi               # imm = 0x7FFFFFF0
	movl	$-2147483648, %r8d              # imm = 0x80000000
.LBB11_9:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB11_11 Depth 2
	xorl	%ecx, %ecx
	.p2align	4
.LBB11_11:                              #   Parent Loop BB11_9 Depth=1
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
	je	.LBB11_12
# %bb.10:                               #   in Loop: Header=BB11_11 Depth=2
	addl	$2048, %ecx                     # imm = 0x800
	cmpl	$65536, %ecx                    # imm = 0x10000
	jne	.LBB11_11
# %bb.46:                               #   in Loop: Header=BB11_9 Depth=1
	incl	%edi
	addl	$-65536, %esi                   # imm = 0xFFFF0000
	addl	$65536, %r8d                    # imm = 0x10000
	movl	$-1, %eax
	cmpl	$256, %edi                      # imm = 0x100
	jne	.LBB11_9
	jmp	.LBB11_45
.LBB11_43:
	movl	$4, %eax
	cmpb	$110, -1(%rdi,%rcx)
	je	.LBB11_45
.LBB11_44:
	movl	$-1, %eax
.LBB11_45:
	popq	%rbp
	retq
.LBB11_12:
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
	je	.LBB11_44
# %bb.13:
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
	movw	$1280, %ax                      # imm = 0x500
	movw	$463, %dx                       # imm = 0x1CF
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$2, %ax
	movw	$462, %dx                       # imm = 0x1CE
	#APP
	outw	%ax, %dx
	#NO_APP
	movw	$720, %ax                       # imm = 0x2D0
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
	cmpb	$0, ps2_gata(%rip)
	jne	.LBB11_38
# %bb.14:
	movb	$1, ps2_gata(%rip)
	movl	$99999, %ecx                    # imm = 0x1869F
.LBB11_15:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_17
# %bb.16:                               #   in Loop: Header=BB11_15 Depth=1
	testb	%dl, %dl
	je	.LBB11_15
.LBB11_17:
	movb	$-88, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
.LBB11_18:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_20
# %bb.19:                               #   in Loop: Header=BB11_18 Depth=1
	testb	%dl, %dl
	je	.LBB11_18
.LBB11_20:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
.LBB11_21:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_23
# %bb.22:                               #   in Loop: Header=BB11_21 Depth=1
	testb	%dl, %dl
	je	.LBB11_21
.LBB11_23:
	movb	$-10, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB11_25:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB11_26
# %bb.24:                               #   in Loop: Header=BB11_25 Depth=1
	decl	%ecx
	jne	.LBB11_25
	jmp	.LBB11_27
.LBB11_26:
	#APP
	inb	$96, %al
	#NO_APP
.LBB11_27:
	movl	$99999, %ecx                    # imm = 0x1869F
.LBB11_28:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_30
# %bb.29:                               #   in Loop: Header=BB11_28 Depth=1
	testb	%dl, %dl
	je	.LBB11_28
.LBB11_30:
	movb	$-44, %al
	#APP
	outb	%al, $100
	#NO_APP
	movl	$99999, %ecx                    # imm = 0x1869F
.LBB11_31:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	subl	$1, %ecx
	setb	%dl
	testb	$2, %al
	je	.LBB11_33
# %bb.32:                               #   in Loop: Header=BB11_31 Depth=1
	testb	%dl, %dl
	je	.LBB11_31
.LBB11_33:
	movb	$-12, %al
	#APP
	outb	%al, $96
	#NO_APP
	movl	$100000, %ecx                   # imm = 0x186A0
.LBB11_35:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	jne	.LBB11_36
# %bb.34:                               #   in Loop: Header=BB11_35 Depth=1
	decl	%ecx
	jne	.LBB11_35
	jmp	.LBB11_37
.LBB11_36:
	#APP
	inb	$96, %al
	#NO_APP
.LBB11_37:
	movl	mx(%rip), %eax
	movl	%eax, inbuf+4(%rip)
	movl	my(%rip), %eax
	movl	%eax, inbuf+8(%rip)
.LBB11_38:
	cmpq	$0, tsc_ms(%rip)
	jne	.LBB11_42
# %bb.39:
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	incb	%al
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
	movl	%edx, %ecx
	movl	%eax, %edx
.LBB11_40:                              # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB11_40
# %bb.41:
	negl	%ecx
	shlq	$32, %rcx
	movl	%edx, %esi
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
.LBB11_42:
	movaps	.LCPI11_0(%rip), %xmm0          # xmm0 = [1280,720,0,1]
	movups	%xmm0, fbhdr+4(%rip)
	movl	$0, fbhdr+20(%rip)
	movl	$3, %eax
	popq	%rbp
	retq
.Lfunc_end11:
	.size	open, .Lfunc_end11-open
                                        # -- End function
	.globl	lseek                           # -- Begin function lseek
	.p2align	4
	.type	lseek,@function
lseek:                                  # @lseek
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%ecx, %ecx
	cmpl	$4, %edi
	setne	%cl
	negq	%rcx
	orq	$4096, %rcx                     # imm = 0x1000
	cmpl	$3, %edi
	movl	$3686432, %eax                  # imm = 0x384020
	cmovneq	%rcx, %rax
	popq	%rbp
	retq
.Lfunc_end12:
	.size	lseek, .Lfunc_end12-lseek
                                        # -- End function
	.globl	mmap                            # -- Begin function mmap
	.p2align	4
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
	.p2align	4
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
	.p2align	4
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
	.p2align	4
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
	incb	%al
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
	movl	%edx, %ecx
	movl	%eax, %edx
	.p2align	4
.LBB16_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB16_2
# %bb.3:
	negl	%ecx
	shlq	$32, %rcx
	movl	%edx, %esi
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
	.p2align	4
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
	incb	%al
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
	movl	%edx, %ecx
	movl	%eax, %edx
	.p2align	4
.LBB16_10:                              #   Parent Loop BB16_8 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB16_10
# %bb.11:                               #   in Loop: Header=BB16_8 Depth=1
	negl	%ecx
	shlq	$32, %rcx
	movl	%edx, %esi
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
	.p2align	4                               # -- Begin function intrare
	.type	intrare,@function
intrare:                                # @intrare
# %bb.0:
	cmpb	$1, ps2_gata(%rip)
	jne	.LBB17_43
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$64, %edx
	movl	$kb_mic, %esi
	jmp	.LBB17_2
	.p2align	4
.LBB17_5:                               #   in Loop: Header=BB17_2 Depth=1
	movb	$1, kb_e0(%rip)
.LBB17_41:                              #   in Loop: Header=BB17_2 Depth=1
	decl	%edx
	je	.LBB17_42
.LBB17_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$100, %al
	#NO_APP
	testb	$1, %al
	je	.LBB17_42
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
	js	.LBB17_41
# %bb.11:                               #   in Loop: Header=BB17_2 Depth=1
	leal	-28(%rcx), %eax
	cmpl	$55, %eax
	ja	.LBB17_41
# %bb.12:                               #   in Loop: Header=BB17_2 Depth=1
	jmpq	*.LJTI17_0(,%rax,8)
.LBB17_15:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1019, inbuf+60(%rip)           # imm = 0x3FB
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
	.p2align	4
.LBB17_27:                              #   in Loop: Header=BB17_2 Depth=1
	movslq	mn(%rip), %rcx
	testq	%rcx, %rcx
	sete	%dil
	testb	$8, %al
	sete	%r8b
	testb	%r8b, %dil
	jne	.LBB17_41
# %bb.28:                               #   in Loop: Header=BB17_2 Depth=1
	movzbl	%al, %eax
	leal	1(%rcx), %edi
	movl	%edi, mn(%rip)
	movl	%eax, mpkt(,%rcx,4)
	cmpl	$3, %edi
	jne	.LBB17_41
# %bb.29:                               #   in Loop: Header=BB17_2 Depth=1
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
	js	.LBB17_30
# %bb.31:                               #   in Loop: Header=BB17_2 Depth=1
	testl	%edi, %edi
	js	.LBB17_32
.LBB17_33:                              #   in Loop: Header=BB17_2 Depth=1
	cmpl	$1280, %ecx                     # imm = 0x500
	jae	.LBB17_34
.LBB17_35:                              #   in Loop: Header=BB17_2 Depth=1
	cmpl	$720, %edi                      # imm = 0x2D0
	jae	.LBB17_36
.LBB17_37:                              #   in Loop: Header=BB17_2 Depth=1
	andl	$1, %eax
	jne	.LBB17_38
	jmp	.LBB17_40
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
	jmp	.LBB17_41
.LBB17_30:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$0, mx(%rip)
	xorl	%ecx, %ecx
	testl	%edi, %edi
	jns	.LBB17_33
.LBB17_32:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$0, my(%rip)
	xorl	%edi, %edi
	cmpl	$1280, %ecx                     # imm = 0x500
	jb	.LBB17_35
.LBB17_34:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1279, mx(%rip)                 # imm = 0x4FF
	movl	$1279, %ecx                     # imm = 0x4FF
	cmpl	$720, %edi                      # imm = 0x2D0
	jb	.LBB17_37
.LBB17_36:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$719, my(%rip)                  # imm = 0x2CF
	movl	$719, %edi                      # imm = 0x2CF
	andl	$1, %eax
	je	.LBB17_40
.LBB17_38:                              #   in Loop: Header=BB17_2 Depth=1
	cmpl	$0, mjos(%rip)
	jne	.LBB17_40
# %bb.39:                               #   in Loop: Header=BB17_2 Depth=1
	incl	inbuf+12(%rip)
.LBB17_40:                              #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, mjos(%rip)
	movl	%eax, inbuf(%rip)
	movl	%ecx, inbuf+4(%rip)
	movl	%edi, inbuf+8(%rip)
	jmp	.LBB17_41
.LBB17_17:                              #   in Loop: Header=BB17_2 Depth=1
	testb	%al, %al
	js	.LBB17_41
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
	jmp	.LBB17_41
.LBB17_22:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1067, inbuf+60(%rip)           # imm = 0x42B
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_23:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1066, inbuf+60(%rip)           # imm = 0x42A
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_13:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1021, inbuf+60(%rip)           # imm = 0x3FD
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_14:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1022, inbuf+60(%rip)           # imm = 0x3FE
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_16:                              #   in Loop: Header=BB17_2 Depth=1
	movl	$1020, inbuf+60(%rip)           # imm = 0x3FC
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_24:                              #   in Loop: Header=BB17_2 Depth=1
	cmpl	$57, %ecx
	ja	.LBB17_41
# %bb.25:                               #   in Loop: Header=BB17_2 Depth=1
	cmpl	$0, kb_shift(%rip)
	movl	$kb_mare, %eax
	cmoveq	%rsi, %rax
	movzbl	(%rax,%rcx), %eax
	leal	-32(%rax), %ecx
	cmpb	$94, %cl
	ja	.LBB17_41
# %bb.26:                               #   in Loop: Header=BB17_2 Depth=1
	movl	%eax, inbuf+60(%rip)
	incl	inbuf+64(%rip)
	jmp	.LBB17_41
.LBB17_42:
	popq	%rbp
.LBB17_43:
	retq
.Lfunc_end17:
	.size	intrare, .Lfunc_end17-intrare
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI17_0:
	.quad	.LBB17_23
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_15
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_13
	.quad	.LBB17_41
	.quad	.LBB17_14
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_16
	.quad	.LBB17_41
	.quad	.LBB17_41
	.quad	.LBB17_22
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function gl_deseneaza
.LCPI18_0:
	.quad	0x408f400000000000              # double 1000
.LCPI18_2:
	.quad	0x3d719799812dea11              # double 9.9999999999999998E-13
.LCPI18_4:
	.quad	0x3fef5c28f5c28f5c              # double 0.97999999999999998
.LCPI18_5:
	.quad	0x3ff0000000000000              # double 1
.LCPI18_6:
	.quad	0xbff0000000000000              # double -1
.LCPI18_7:
	.quad	0x8000000000000000              # double -0
.LCPI18_8:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI18_9:
	.quad	0x400921fb54442d11              # double 3.14159265358979
.LCPI18_10:
	.quad	0x3fe0c152382d7361              # double 0.52359877559829837
.LCPI18_11:
	.quad	0x4076800000000000              # double 360
.LCPI18_12:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI18_13:
	.quad	0x3fd6666666666666              # double 0.34999999999999998
.LCPI18_14:
	.quad	0x3feee147ae147ae2              # double 0.96500000000000008
.LCPI18_15:
	.quad	0x3fe999999999999a              # double 0.80000000000000004
.LCPI18_16:
	.quad	0x3fdccccccccccccd              # double 0.45000000000000001
.LCPI18_17:
	.quad	0x4008000000000000              # double 3
.LCPI18_20:
	.quad	0x406fe00000000000              # double 255
.LCPI18_22:
	.quad	0xbfa999999999999a              # double -0.050000000000000003
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI18_1:
	.quad	0x408f400000000000              # double 1000
	.quad	0x408f400000000000              # double 1000
.LCPI18_3:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI18_18:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI18_19:
	.quad	0x406fe00000000000              # double 255
	.quad	0x406fe00000000000              # double 255
.LCPI18_21:
	.long	255                             # 0xff
	.long	255                             # 0xff
	.zero	4
	.zero	4
	.text
	.globl	gl_deseneaza
	.p2align	4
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
	subq	$712, %rsp                      # imm = 0x2C8
	movq	%rdi, %r12
	movl	%ecx, GW(%rip)
	movl	%r8d, GH(%rip)
	movq	%rsi, GP(%rip)
	movq	%rdx, GZ(%rip)
	movl	8(%rdi), %r9d
	movl	12(%rdi), %eax
	movq	%rax, -304(%rbp)                # 8-byte Spill
	movl	16(%rdi), %eax
	movzbl	%al, %r13d
	shll	$16, %r13d
	movl	%eax, %ebx
	andl	$65280, %ebx                    # imm = 0xFF00
	orl	%r13d, %ebx
	movl	%eax, %r14d
	shrl	$16, %eax
	movzbl	%al, %r15d
	orl	%r15d, %ebx
	movl	%r8d, -68(%rbp)                 # 4-byte Spill
	movl	%r8d, %edi
	movl	%ecx, -52(%rbp)                 # 4-byte Spill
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
	movd	%ebx, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	xorl	%edi, %edi
	xorps	%xmm1, %xmm1
	.p2align	4
.LBB18_4:                               # =>This Inner Loop Header: Depth=1
	movdqu	%xmm0, (%rsi,%rdi,4)
	movdqu	%xmm0, 16(%rsi,%rdi,4)
	movups	%xmm1, (%rdx,%rdi,4)
	movups	%xmm1, 16(%rdx,%rdi,4)
	addq	$8, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB18_4
# %bb.5:
	cmpl	%eax, %ecx
	je	.LBB18_7
	.p2align	4
.LBB18_6:                               # =>This Inner Loop Header: Depth=1
	movl	%ebx, (%rsi,%rcx,4)
	movl	$0, (%rdx,%rcx,4)
	incq	%rcx
	cmpq	%rcx, %rax
	jne	.LBB18_6
.LBB18_7:
	xorps	%xmm0, %xmm0
	cvtsi2sdl	20(%r12), %xmm0
	movss	24(%r12), %xmm2                 # xmm2 = mem[0],zero,zero,zero
	movss	36(%r12), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm2, %xmm1                    # xmm1 = xmm1[0],xmm2[0],xmm1[1],xmm2[1]
	cvtdq2pd	%xmm1, %xmm10
	movapd	.LCPI18_1(%rip), %xmm6          # xmm6 = [1.0E+3,1.0E+3]
	divpd	%xmm6, %xmm10
	movapd	%xmm10, %xmm2
	unpckhpd	%xmm10, %xmm2                   # xmm2 = xmm2[1],xmm10[1]
	movss	28(%r12), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	movss	32(%r12), %xmm3                 # xmm3 = mem[0],zero,zero,zero
	movhpd	%xmm10, Cpos.0(%rip)
	movss	40(%r12), %xmm4                 # xmm4 = mem[0],zero,zero,zero
	unpcklps	%xmm1, %xmm4                    # xmm4 = xmm4[0],xmm1[0],xmm4[1],xmm1[1]
	cvtdq2pd	%xmm4, %xmm1
	divpd	%xmm6, %xmm1
	movapd	%xmm1, %xmm4
	unpckhpd	%xmm1, %xmm4                    # xmm4 = xmm4[1],xmm1[1]
	movhpd	%xmm1, Cpos.1(%rip)
	movss	44(%r12), %xmm5                 # xmm5 = mem[0],zero,zero,zero
	unpcklps	%xmm3, %xmm5                    # xmm5 = xmm5[0],xmm3[0],xmm5[1],xmm3[1]
	cvtdq2pd	%xmm5, %xmm3
	divpd	%xmm6, %xmm3
	movapd	%xmm3, %xmm5
	unpckhpd	%xmm3, %xmm5                    # xmm5 = xmm5[1],xmm3[1]
	movhpd	%xmm3, Cpos.2(%rip)
	subsd	%xmm2, %xmm10
	subsd	%xmm4, %xmm1
	subsd	%xmm5, %xmm3
	movapd	%xmm1, %xmm2
	mulsd	%xmm1, %xmm2
	movapd	%xmm10, %xmm4
	mulsd	%xmm10, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm3, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm4, %xmm2
	#APP
	sqrtsd	%xmm2, %xmm2
	#NO_APP
	movsd	.LCPI18_2(%rip), %xmm9          # xmm9 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm2, %xmm9
	movapd	%xmm3, %xmm4
	divsd	%xmm2, %xmm4
	ja	.LBB18_9
# %bb.8:
	divsd	%xmm2, %xmm10
	divsd	%xmm2, %xmm1
.LBB18_9:
	cmpltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm5
	andnpd	%xmm4, %xmm5
	andpd	%xmm3, %xmm2
	orpd	%xmm5, %xmm2
	movsd	%xmm10, Cf.0(%rip)
	movsd	%xmm1, Cf.1(%rip)
	movlpd	%xmm2, Cf.2(%rip)
	movapd	.LCPI18_3(%rip), %xmm3          # xmm3 = [NaN,NaN]
	andpd	%xmm1, %xmm3
	movsd	.LCPI18_4(%rip), %xmm5          # xmm5 = [9.7999999999999998E-1,0.0E+0]
	ucomisd	%xmm5, %xmm3
	cmpltsd	%xmm3, %xmm5
	movsd	.LCPI18_5(%rip), %xmm8          # xmm8 = [1.0E+0,0.0E+0]
	andnpd	%xmm8, %xmm5
	xorpd	%xmm3, %xmm3
	ja	.LBB18_11
# %bb.10:
	xorpd	%xmm6, %xmm6
	jmp	.LBB18_12
.LBB18_11:
	movsd	.LCPI18_6(%rip), %xmm6          # xmm6 = [-1.0E+0,0.0E+0]
.LBB18_12:
	divsd	.LCPI18_0(%rip), %xmm0
	movapd	%xmm2, %xmm7
	mulsd	%xmm5, %xmm7
	movapd	%xmm1, %xmm4
	mulsd	%xmm6, %xmm4
	subsd	%xmm7, %xmm4
	mulsd	%xmm10, %xmm6
	mulsd	%xmm2, %xmm3
	subsd	%xmm6, %xmm3
	movsd	.LCPI18_7(%rip), %xmm6          # xmm6 = [-0.0E+0,0.0E+0]
	mulsd	%xmm1, %xmm6
	mulsd	%xmm10, %xmm5
	addsd	%xmm6, %xmm5
	movapd	%xmm3, %xmm6
	mulsd	%xmm3, %xmm6
	movapd	%xmm4, %xmm7
	mulsd	%xmm4, %xmm7
	addsd	%xmm6, %xmm7
	movapd	%xmm5, %xmm6
	mulsd	%xmm5, %xmm6
	addsd	%xmm7, %xmm6
	#APP
	sqrtsd	%xmm6, %xmm6
	#NO_APP
	ucomisd	%xmm6, %xmm9
	ja	.LBB18_14
# %bb.13:
	divsd	%xmm6, %xmm4
	divsd	%xmm6, %xmm3
.LBB18_14:
	ucomisd	%xmm0, %xmm8
	movapd	%xmm5, %xmm7
	divsd	%xmm6, %xmm7
	cmpltsd	%xmm9, %xmm6
	movapd	%xmm6, %xmm8
	andnpd	%xmm7, %xmm8
	andpd	%xmm5, %xmm6
	orpd	%xmm8, %xmm6
	movsd	%xmm4, Cr.0(%rip)
	movsd	%xmm3, Cr.1(%rip)
	movlpd	%xmm6, Cr.2(%rip)
	movapd	%xmm6, %xmm5
	mulsd	%xmm1, %xmm5
	movapd	%xmm3, %xmm7
	mulsd	%xmm2, %xmm7
	subsd	%xmm5, %xmm7
	mulsd	%xmm4, %xmm2
	mulsd	%xmm10, %xmm6
	subsd	%xmm2, %xmm6
	mulsd	%xmm10, %xmm3
	mulsd	%xmm1, %xmm4
	subsd	%xmm3, %xmm4
	movsd	%xmm7, Cu.0(%rip)
	movsd	%xmm6, Cu.1(%rip)
	movsd	%xmm4, Cu.2(%rip)
	movq	%r9, -200(%rbp)                 # 8-byte Spill
	movq	%rsi, -336(%rbp)                # 8-byte Spill
	jbe	.LBB18_16
# %bb.15:
	movsd	.LCPI18_10(%rip), %xmm0         # xmm0 = [5.2359877559829837E-1,0.0E+0]
	jmp	.LBB18_17
.LBB18_16:
	mulsd	.LCPI18_9(%rip), %xmm0
	divsd	.LCPI18_11(%rip), %xmm0
.LBB18_17:
	movsd	%xmm0, -192(%rbp)               # 8-byte Spill
	callq	sin
	movsd	%xmm0, -96(%rbp)                # 8-byte Spill
	movsd	-192(%rbp), %xmm0               # 8-byte Reload
                                        # xmm0 = mem[0],zero
	addsd	.LCPI18_12(%rip), %xmm0
	callq	sin
	movsd	.LCPI18_13(%rip), %xmm1         # xmm1 = [3.4999999999999998E-1,0.0E+0]
	movsd	.LCPI18_14(%rip), %xmm2         # xmm2 = [9.6500000000000008E-1,0.0E+0]
	#APP
	sqrtsd	%xmm2, %xmm3
	#NO_APP
	movsd	.LCPI18_2(%rip), %xmm2          # xmm2 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm3, %xmm2
	movsd	.LCPI18_15(%rip), %xmm2         # xmm2 = [8.0000000000000004E-1,0.0E+0]
	movl	%ebx, -204(%rbp)                # 4-byte Spill
	ja	.LBB18_19
# %bb.18:
	movapd	%xmm1, %xmm4
	divsd	%xmm3, %xmm4
	movapd	%xmm4, -288(%rbp)               # 16-byte Spill
	movapd	%xmm3, %xmm5
	divsd	%xmm3, %xmm2
	movsd	%xmm2, -168(%rbp)               # 8-byte Spill
	jmp	.LBB18_20
.LBB18_19:
	movsd	%xmm2, -168(%rbp)               # 8-byte Spill
	movapd	%xmm3, %xmm5
	movapd	%xmm1, -288(%rbp)               # 16-byte Spill
.LBB18_20:
	movsd	.LCPI18_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	movq	-200(%rbp), %r9                 # 8-byte Reload
	testl	%r9d, %r9d
	jle	.LBB18_53
# %bb.21:
	movl	84(%r12), %eax
	movzbl	%al, %ecx
	movzbl	%ah, %edx
	movsd	.LCPI18_0(%rip), %xmm6          # xmm6 = [1.0E+3,0.0E+0]
	xorps	%xmm2, %xmm2
	cvtsi2sdl	56(%r12), %xmm2
	divsd	%xmm6, %xmm2
	xorpd	%xmm3, %xmm3
	movapd	%xmm2, %xmm4
	cmpnlesd	%xmm3, %xmm4
	movl	-68(%rbp), %edi                 # 4-byte Reload
	xorps	%xmm7, %xmm7
	cvtsi2sd	%edi, %xmm7
	andpd	%xmm4, %xmm2
	andnpd	%xmm1, %xmm4
	orpd	%xmm2, %xmm4
	movsd	.LCPI18_16(%rip), %xmm1         # xmm1 = [4.5000000000000001E-1,0.0E+0]
	mulsd	.LCPI18_8(%rip), %xmm7
	xorps	%xmm8, %xmm8
	cvtsi2sdl	48(%r12), %xmm8
	xorps	%xmm2, %xmm2
	cvtsi2sdl	64(%r12), %xmm2
	cvtsi2sdl	68(%r12), %xmm9
	cvtsi2sdl	72(%r12), %xmm10
	movsd	-96(%rbp), %xmm13               # 8-byte Reload
                                        # xmm13 = mem[0],zero
	divsd	%xmm0, %xmm13
	cvtsi2sdl	76(%r12), %xmm11
	movapd	%xmm1, %xmm0
	movapd	%xmm5, %xmm3
	divsd	%xmm5, %xmm0
	movapd	%xmm7, %xmm5
	divsd	%xmm13, %xmm5
	movsd	%xmm5, -384(%rbp)               # 8-byte Spill
	divsd	%xmm6, %xmm8
	movapd	%xmm12, %xmm5
	minsd	%xmm4, %xmm5
	divsd	%xmm6, %xmm2
	movsd	%xmm2, -408(%rbp)               # 8-byte Spill
	divsd	%xmm6, %xmm9
	movsd	%xmm9, -400(%rbp)               # 8-byte Spill
	divsd	%xmm6, %xmm10
	movsd	%xmm10, -392(%rbp)              # 8-byte Spill
	divsd	%xmm6, %xmm11
	movsd	%xmm11, -432(%rbp)              # 8-byte Spill
	cmpltsd	.LCPI18_2(%rip), %xmm3
	movapd	%xmm3, %xmm2
	andnpd	%xmm0, %xmm2
	andpd	%xmm1, %xmm3
	xorl	%esi, %esi
	movl	-52(%rbp), %r8d                 # 4-byte Reload
	cmpl	%edi, %r8d
	setg	%sil
	shll	$6, %esi
	xorps	%xmm0, %xmm0
	cvtsi2sd	%esi, %xmm0
	orpd	%xmm2, %xmm3
	movapd	%xmm3, -736(%rbp)               # 16-byte Spill
	shrl	$16, %eax
	xorps	%xmm1, %xmm1
	cvtsi2sdl	80(%r12), %xmm1
	movzbl	%al, %eax
	divsd	%xmm6, %xmm1
	xorps	%xmm3, %xmm3
	cvtsi2sdl	52(%r12), %xmm3
	divsd	%xmm6, %xmm3
	movapd	%xmm5, -720(%rbp)               # 16-byte Spill
	subsd	%xmm5, %xmm12
	movapd	%xmm12, -704(%rbp)              # 16-byte Spill
	mulsd	%xmm11, %xmm1
	movsd	%xmm1, -376(%rbp)               # 8-byte Spill
	xorps	%xmm1, %xmm1
	cvtsi2sd	%ecx, %xmm1
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	unpcklpd	%xmm1, %xmm2                    # xmm2 = xmm2[0],xmm1[0]
	movapd	%xmm2, -688(%rbp)               # 16-byte Spill
	xorpd	%xmm1, %xmm1
	cmpltsd	%xmm3, %xmm1
	movapd	%xmm8, %xmm2
	cmpltsd	%xmm3, %xmm2
	andpd	%xmm1, %xmm2
	movd	%xmm2, %ebx
	movsd	%xmm8, -416(%rbp)               # 8-byte Spill
	subsd	%xmm8, %xmm3
	movsd	%xmm3, -368(%rbp)               # 8-byte Spill
	movapd	%xmm7, %xmm3
	shrl	$16, %r13d
	movl	%r14d, %ecx
	movzbl	%ch, %ecx
	xorps	%xmm5, %xmm5
	cvtsi2sd	%r8d, %xmm5
	mulsd	.LCPI18_8(%rip), %xmm5
	subsd	%xmm0, %xmm3
	movsd	Cf.2(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	Cr.2(%rip), %xmm6               # xmm6 = mem[0],zero
	movapd	%xmm0, -272(%rbp)               # 16-byte Spill
	unpcklpd	%xmm0, %xmm6                    # xmm6 = xmm6[0],xmm0[0]
	movsd	Cf.0(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	Cr.0(%rip), %xmm8               # xmm8 = mem[0],zero
	movapd	%xmm0, -256(%rbp)               # 16-byte Spill
	unpcklpd	%xmm0, %xmm8                    # xmm8 = xmm8[0],xmm0[0]
	movsd	Cf.1(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	Cr.1(%rip), %xmm9               # xmm9 = mem[0],zero
	movapd	%xmm0, -240(%rbp)               # 16-byte Spill
	unpcklpd	%xmm0, %xmm9                    # xmm9 = xmm9[0],xmm0[0]
	xorl	%r14d, %r14d
	xorps	%xmm0, %xmm0
	cvtsi2sd	%eax, %xmm0
	movsd	%xmm0, -360(%rbp)               # 8-byte Spill
	movl	$255, %esi
	xorps	%xmm0, %xmm0
	cvtsi2sd	%r13d, %xmm0
	movsd	%xmm0, -328(%rbp)               # 8-byte Spill
	xorpd	%xmm4, %xmm4
	xorps	%xmm0, %xmm0
	cvtsi2sd	%ecx, %xmm0
	movsd	%xmm0, -320(%rbp)               # 8-byte Spill
	xorps	%xmm0, %xmm0
	cvtsi2sd	%r15d, %xmm0
	movsd	%xmm0, -312(%rbp)               # 8-byte Spill
	movsd	Cpos.0(%rip), %xmm14            # xmm14 = mem[0],zero
	movsd	Cpos.1(%rip), %xmm15            # xmm15 = mem[0],zero
	movsd	Cpos.2(%rip), %xmm10            # xmm10 = mem[0],zero
	movsd	Cu.0(%rip), %xmm13              # xmm13 = mem[0],zero
	movsd	Cu.1(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	%xmm0, -352(%rbp)               # 8-byte Spill
	movsd	Cu.2(%rip), %xmm0               # xmm0 = mem[0],zero
	movsd	%xmm0, -344(%rbp)               # 8-byte Spill
	movsd	%xmm3, -440(%rbp)               # 8-byte Spill
	movsd	%xmm5, -296(%rbp)               # 8-byte Spill
	movapd	%xmm6, -480(%rbp)               # 16-byte Spill
	movapd	%xmm8, -464(%rbp)               # 16-byte Spill
	movapd	%xmm9, -192(%rbp)               # 16-byte Spill
	movsd	%xmm14, -136(%rbp)              # 8-byte Spill
	movsd	%xmm15, -128(%rbp)              # 8-byte Spill
	movsd	%xmm10, -48(%rbp)               # 8-byte Spill
	movsd	%xmm13, -424(%rbp)              # 8-byte Spill
	jmp	.LBB18_24
	.p2align	4
.LBB18_22:                              #   in Loop: Header=BB18_24 Depth=1
	movsd	.LCPI18_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	movq	-200(%rbp), %r9                 # 8-byte Reload
	movl	$255, %esi
	xorpd	%xmm4, %xmm4
.LBB18_23:                              #   in Loop: Header=BB18_24 Depth=1
	incq	%r14
	cmpq	%r9, %r14
	je	.LBB18_53
.LBB18_24:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB18_50 Depth 2
	leaq	(%r14,%r14,4), %rax
	cvtdq2pd	268(%r12,%rax,8), %xmm8
	movapd	.LCPI18_1(%rip), %xmm3          # xmm3 = [1.0E+3,1.0E+3]
	divpd	%xmm3, %xmm8
	xorps	%xmm5, %xmm5
	cvtsi2sdl	276(%r12,%rax,8), %xmm5
	divsd	.LCPI18_0(%rip), %xmm5
	cvtdq2pd	256(%r12,%rax,8), %xmm6
	divpd	%xmm3, %xmm6
	cvtdq2pd	280(%r12,%rax,8), %xmm0
	divpd	%xmm3, %xmm0
	movss	264(%r12,%rax,8), %xmm1         # xmm1 = mem[0],zero,zero,zero
	movss	288(%r12,%rax,8), %xmm2         # xmm2 = mem[0],zero,zero,zero
	unpcklps	%xmm1, %xmm2                    # xmm2 = xmm2[0],xmm1[0],xmm2[1],xmm1[1]
	cvtdq2pd	%xmm2, %xmm10
	divpd	%xmm3, %xmm10
	movapd	%xmm10, %xmm2
	unpckhpd	%xmm10, %xmm2                   # xmm2 = xmm2[1],xmm10[1]
	movapd	%xmm6, %xmm9
	unpckhpd	%xmm6, %xmm9                    # xmm9 = xmm9[1],xmm6[1]
	movapd	%xmm8, %xmm7
	subpd	%xmm6, %xmm7
	movsd	%xmm5, -64(%rbp)                # 8-byte Spill
	movapd	%xmm5, %xmm15
	subsd	%xmm2, %xmm15
	movapd	%xmm0, %xmm5
	movapd	%xmm6, -112(%rbp)               # 16-byte Spill
	subsd	%xmm6, %xmm5
	movapd	%xmm0, %xmm6
	unpckhpd	%xmm0, %xmm6                    # xmm6 = xmm6[1],xmm0[1]
	movapd	%xmm6, %xmm1
	subsd	%xmm9, %xmm1
	movapd	%xmm10, -96(%rbp)               # 16-byte Spill
	subsd	%xmm2, %xmm10
	movapd	%xmm15, %xmm11
	mulsd	%xmm1, %xmm11
	movapd	%xmm7, %xmm12
	unpckhpd	%xmm7, %xmm12                   # xmm12 = xmm12[1],xmm7[1]
	movapd	%xmm12, %xmm14
	mulsd	%xmm10, %xmm14
	subsd	%xmm11, %xmm14
	mulsd	%xmm7, %xmm10
	movsd	%xmm15, -120(%rbp)              # 8-byte Spill
	mulsd	%xmm5, %xmm15
	subsd	%xmm10, %xmm15
	movapd	%xmm8, -160(%rbp)               # 16-byte Spill
	movapd	%xmm8, %xmm10
	unpckhpd	%xmm8, %xmm10                   # xmm10 = xmm10[1],xmm8[1]
	mulsd	%xmm5, %xmm12
	mulsd	%xmm7, %xmm1
	subsd	%xmm12, %xmm1
	movapd	%xmm15, %xmm5
	mulsd	%xmm15, %xmm5
	movapd	%xmm14, %xmm11
	mulsd	%xmm14, %xmm11
	addsd	%xmm5, %xmm11
	movapd	%xmm1, %xmm5
	mulsd	%xmm1, %xmm5
	addsd	%xmm11, %xmm5
	#APP
	sqrtsd	%xmm5, %xmm5
	#NO_APP
	movsd	.LCPI18_2(%rip), %xmm3          # xmm3 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm5, %xmm3
	movapd	%xmm1, %xmm11
	divsd	%xmm5, %xmm11
	ja	.LBB18_26
# %bb.25:                               #   in Loop: Header=BB18_24 Depth=1
	divsd	%xmm5, %xmm14
	divsd	%xmm5, %xmm15
.LBB18_26:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	.LCPI18_18(%rip), %xmm8         # xmm8 = [-0.0E+0,-0.0E+0]
	cmpltsd	%xmm3, %xmm5
	movapd	%xmm5, %xmm12
	andnpd	%xmm11, %xmm12
	andpd	%xmm1, %xmm5
	orpd	%xmm12, %xmm5
	movapd	-112(%rbp), %xmm12              # 16-byte Reload
	addsd	-160(%rbp), %xmm12              # 16-byte Folded Reload
	movapd	%xmm0, -224(%rbp)               # 16-byte Spill
	addsd	%xmm0, %xmm12
	movsd	.LCPI18_17(%rip), %xmm1         # xmm1 = [3.0E+0,0.0E+0]
	divsd	%xmm1, %xmm12
	movapd	%xmm9, %xmm13
	addsd	%xmm10, %xmm13
	addsd	%xmm6, %xmm13
	divsd	%xmm1, %xmm13
	movapd	%xmm2, %xmm11
	addsd	-64(%rbp), %xmm11               # 8-byte Folded Reload
	addsd	-96(%rbp), %xmm11               # 16-byte Folded Reload
	divsd	%xmm1, %xmm11
	movsd	-136(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	subsd	%xmm12, %xmm3
	movsd	-128(%rbp), %xmm1               # 8-byte Reload
                                        # xmm1 = mem[0],zero
	subsd	%xmm13, %xmm1
	mulsd	%xmm15, %xmm1
	mulsd	%xmm14, %xmm3
	addsd	%xmm1, %xmm3
	movsd	-48(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	subsd	%xmm11, %xmm1
	mulsd	%xmm5, %xmm1
	addsd	%xmm3, %xmm1
	ucomisd	%xmm1, %xmm4
	jbe	.LBB18_28
# %bb.27:                               #   in Loop: Header=BB18_24 Depth=1
	xorpd	%xmm8, %xmm15
	xorpd	%xmm8, %xmm5
.LBB18_28:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm8, %xmm0
	movl	292(%r12,%rax,8), %eax
	movzbl	%al, %edx
	movzbl	%ah, %ecx
	shrl	$16, %eax
	movsd	-432(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	xorpd	%xmm8, %xmm8
	ucomisd	%xmm8, %xmm4
	mulsd	-168(%rbp), %xmm15              # 8-byte Folded Reload
	movapd	%xmm14, %xmm3
	xorpd	%xmm0, %xmm3
	cmpltsd	%xmm8, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm14, %xmm1
	orpd	%xmm3, %xmm1
	mulsd	-288(%rbp), %xmm1               # 16-byte Folded Reload
	addsd	%xmm15, %xmm1
	mulsd	-736(%rbp), %xmm5               # 16-byte Folded Reload
	addsd	%xmm1, %xmm5
	xorpd	%xmm3, %xmm3
	maxsd	%xmm5, %xmm3
	mulsd	-704(%rbp), %xmm3               # 16-byte Folded Reload
	addsd	-720(%rbp), %xmm3               # 16-byte Folded Reload
	movzbl	%al, %eax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%edx, %xmm1
	xorps	%xmm14, %xmm14
	cvtsi2sd	%ecx, %xmm14
	unpcklpd	%xmm1, %xmm14                   # xmm14 = xmm14[0],xmm1[0]
	movapd	%xmm3, %xmm1
	unpcklpd	%xmm3, %xmm1                    # xmm1 = xmm1[0],xmm3[0]
	mulpd	%xmm14, %xmm1
	cvttpd2dq	%xmm1, %xmm1
	xorps	%xmm5, %xmm5
	cvtsi2sd	%eax, %xmm5
	mulsd	%xmm5, %xmm3
	cvttsd2si	%xmm3, %eax
	jbe	.LBB18_30
# %bb.29:                               #   in Loop: Header=BB18_24 Depth=1
	movsd	-408(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	subsd	%xmm12, %xmm3
	movsd	-400(%rbp), %xmm15              # 8-byte Reload
                                        # xmm15 = mem[0],zero
	subsd	%xmm13, %xmm15
	mulsd	%xmm15, %xmm15
	mulsd	%xmm3, %xmm3
	addsd	%xmm15, %xmm3
	movsd	-392(%rbp), %xmm15              # 8-byte Reload
                                        # xmm15 = mem[0],zero
	subsd	%xmm11, %xmm15
	mulsd	%xmm15, %xmm15
	addsd	%xmm3, %xmm15
	#APP
	sqrtsd	%xmm15, %xmm3
	#NO_APP
	addsd	%xmm4, %xmm3
	movsd	-376(%rbp), %xmm15              # 8-byte Reload
                                        # xmm15 = mem[0],zero
	divsd	%xmm3, %xmm15
	movapd	%xmm15, %xmm3
	unpcklpd	%xmm15, %xmm3                   # xmm3 = xmm3[0],xmm15[0]
	mulpd	-688(%rbp), %xmm3               # 16-byte Folded Reload
	mulpd	%xmm14, %xmm3
	divpd	.LCPI18_19(%rip), %xmm3
	cvttpd2dq	%xmm3, %xmm3
	paddd	%xmm3, %xmm1
	mulsd	-360(%rbp), %xmm15              # 8-byte Folded Reload
	mulsd	%xmm5, %xmm15
	divsd	.LCPI18_20(%rip), %xmm15
	cvttsd2si	%xmm15, %ecx
	addl	%ecx, %eax
.LBB18_30:                              #   in Loop: Header=BB18_24 Depth=1
	movsd	-136(%rbp), %xmm14              # 8-byte Reload
                                        # xmm14 = mem[0],zero
	movsd	-128(%rbp), %xmm15              # 8-byte Reload
                                        # xmm15 = mem[0],zero
	movapd	-112(%rbp), %xmm4               # 16-byte Reload
	movdqa	.LCPI18_21(%rip), %xmm0         # xmm0 = [255,255,u,u]
	movdqa	%xmm0, %xmm3
	pcmpgtd	%xmm1, %xmm3
	pand	%xmm3, %xmm1
	pandn	%xmm0, %xmm3
	cmpl	$255, %eax
	cmovgel	%esi, %eax
	por	%xmm1, %xmm3
	pshufd	$85, %xmm3, %xmm1               # xmm1 = xmm3[1,1,1,1]
	pslld	$8, %xmm3
	pslld	$16, %xmm1
	por	%xmm3, %xmm1
	movd	%xmm1, %ecx
	orl	%eax, %ecx
	testb	$1, %bl
	pxor	%xmm1, %xmm1
	je	.LBB18_35
# %bb.31:                               #   in Loop: Header=BB18_24 Depth=1
	subsd	%xmm14, %xmm12
	subsd	%xmm15, %xmm13
	subsd	-48(%rbp), %xmm11               # 8-byte Folded Reload
	mulsd	-240(%rbp), %xmm13              # 16-byte Folded Reload
	mulsd	-256(%rbp), %xmm12              # 16-byte Folded Reload
	addsd	%xmm13, %xmm12
	mulsd	-272(%rbp), %xmm11              # 16-byte Folded Reload
	addsd	%xmm12, %xmm11
	subsd	-416(%rbp), %xmm11              # 8-byte Folded Reload
	divsd	-368(%rbp), %xmm11              # 8-byte Folded Reload
	ucomisd	%xmm11, %xmm1
	jae	.LBB18_35
# %bb.32:                               #   in Loop: Header=BB18_24 Depth=1
	movsd	.LCPI18_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	ucomisd	%xmm12, %xmm11
	movl	-204(%rbp), %r13d               # 4-byte Reload
	jae	.LBB18_36
# %bb.33:                               #   in Loop: Header=BB18_24 Depth=1
	movl	%ecx, %edx
	shrl	$16, %edx
	movzbl	%dl, %edx
	xorps	%xmm1, %xmm1
	cvtsi2sd	%edx, %xmm1
	movapd	%xmm12, %xmm3
	subsd	%xmm11, %xmm3
	movapd	%xmm11, %xmm5
	mulsd	-328(%rbp), %xmm5               # 8-byte Folded Reload
	mulsd	%xmm3, %xmm1
	addsd	%xmm5, %xmm1
	cvttsd2si	%xmm1, %edx
	movzbl	%ch, %ecx
	xorps	%xmm1, %xmm1
	cvtsi2sd	%ecx, %xmm1
	movapd	%xmm11, %xmm5
	mulsd	-320(%rbp), %xmm5               # 8-byte Folded Reload
	mulsd	%xmm3, %xmm1
	addsd	%xmm5, %xmm1
	cvttsd2si	%xmm1, %r13d
	movzbl	%al, %eax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%eax, %xmm1
	mulsd	-312(%rbp), %xmm11              # 8-byte Folded Reload
	mulsd	%xmm3, %xmm1
	addsd	%xmm11, %xmm1
	cvttsd2si	%xmm1, %eax
	shll	$16, %edx
	shll	$8, %r13d
	orl	%eax, %r13d
	orl	%edx, %r13d
	jmp	.LBB18_36
	.p2align	4
.LBB18_35:                              #   in Loop: Header=BB18_24 Depth=1
	movl	%ecx, %r13d
.LBB18_36:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm4, %xmm1
	subsd	%xmm14, %xmm1
	subsd	%xmm15, %xmm9
	movapd	%xmm2, %xmm11
	movsd	-48(%rbp), %xmm8                # 8-byte Reload
                                        # xmm8 = mem[0],zero
	subsd	%xmm8, %xmm11
	movapd	-240(%rbp), %xmm13              # 16-byte Reload
	mulsd	%xmm13, %xmm9
	movapd	%xmm4, %xmm12
	movapd	-256(%rbp), %xmm4               # 16-byte Reload
	mulsd	%xmm4, %xmm1
	addsd	%xmm9, %xmm1
	movapd	-272(%rbp), %xmm3               # 16-byte Reload
	mulsd	%xmm3, %xmm11
	addsd	%xmm1, %xmm11
	movsd	.LCPI18_22(%rip), %xmm0         # xmm0 = [-5.0000000000000003E-2,0.0E+0]
	addsd	%xmm0, %xmm11
	movapd	-160(%rbp), %xmm1               # 16-byte Reload
	subsd	%xmm14, %xmm1
	subsd	%xmm15, %xmm10
	movsd	-64(%rbp), %xmm5                # 8-byte Reload
                                        # xmm5 = mem[0],zero
	subsd	%xmm8, %xmm5
	mulsd	%xmm13, %xmm10
	mulsd	%xmm4, %xmm1
	addsd	%xmm10, %xmm1
	mulsd	%xmm3, %xmm5
	addsd	%xmm1, %xmm5
	addsd	%xmm0, %xmm5
	xorpd	%xmm4, %xmm4
	ucomisd	%xmm4, %xmm11
	jae	.LBB18_38
# %bb.37:                               #   in Loop: Header=BB18_24 Depth=1
	xorl	%eax, %eax
	ucomisd	%xmm4, %xmm5
	movl	$0, %r15d
	movapd	-224(%rbp), %xmm0               # 16-byte Reload
	jae	.LBB18_39
	jmp	.LBB18_40
	.p2align	4
.LBB18_38:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm12, -672(%rbp)
	movsd	%xmm2, -656(%rbp)
	movl	$1, %eax
	ucomisd	%xmm4, %xmm5
	movl	$1, %r15d
	movapd	-224(%rbp), %xmm0               # 16-byte Reload
	jae	.LBB18_40
.LBB18_39:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm11, %xmm1
	subsd	%xmm5, %xmm1
	movapd	%xmm11, %xmm3
	divsd	%xmm1, %xmm3
	movl	%eax, %ecx
	incl	%eax
	leaq	(%rcx,%rcx,2), %rcx
	movsd	-120(%rbp), %xmm1               # 8-byte Reload
                                        # xmm1 = mem[0],zero
	mulsd	%xmm3, %xmm1
	addsd	%xmm2, %xmm1
	unpcklpd	%xmm3, %xmm3                    # xmm3 = xmm3[0,0]
	mulpd	%xmm3, %xmm7
	addpd	-112(%rbp), %xmm7               # 16-byte Folded Reload
	movupd	%xmm7, -672(%rbp,%rcx,8)
	movsd	%xmm1, -656(%rbp,%rcx,8)
	movl	%eax, %r15d
.LBB18_40:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm0, %xmm1
	subsd	%xmm14, %xmm1
	subsd	%xmm15, %xmm6
	movapd	-96(%rbp), %xmm7                # 16-byte Reload
	movsd	-48(%rbp), %xmm10               # 8-byte Reload
                                        # xmm10 = mem[0],zero
	subsd	%xmm10, %xmm7
	mulsd	-240(%rbp), %xmm6               # 16-byte Folded Reload
	mulsd	-256(%rbp), %xmm1               # 16-byte Folded Reload
	addsd	%xmm6, %xmm1
	mulsd	-272(%rbp), %xmm7               # 16-byte Folded Reload
	addsd	%xmm1, %xmm7
	addsd	.LCPI18_22(%rip), %xmm7
	ucomisd	%xmm4, %xmm5
	movsd	.LCPI18_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	jae	.LBB18_42
# %bb.41:                               #   in Loop: Header=BB18_24 Depth=1
	ucomisd	%xmm4, %xmm7
	movapd	-480(%rbp), %xmm6               # 16-byte Reload
	movapd	-464(%rbp), %xmm8               # 16-byte Reload
	jae	.LBB18_43
	jmp	.LBB18_44
	.p2align	4
.LBB18_42:                              #   in Loop: Header=BB18_24 Depth=1
	movl	%r15d, %eax
	incl	%r15d
	leaq	(%rax,%rax,2), %rax
	movaps	-160(%rbp), %xmm1               # 16-byte Reload
	movups	%xmm1, -672(%rbp,%rax,8)
	movsd	-64(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	movsd	%xmm1, -656(%rbp,%rax,8)
	ucomisd	%xmm4, %xmm7
	movapd	-480(%rbp), %xmm6               # 16-byte Reload
	movapd	-464(%rbp), %xmm8               # 16-byte Reload
	jae	.LBB18_44
.LBB18_43:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm5, %xmm1
	subsd	%xmm7, %xmm1
	divsd	%xmm1, %xmm5
	movl	%r15d, %eax
	incl	%r15d
	leaq	(%rax,%rax,2), %rax
	movapd	-96(%rbp), %xmm1                # 16-byte Reload
	movsd	-64(%rbp), %xmm3                # 8-byte Reload
                                        # xmm3 = mem[0],zero
	subsd	%xmm3, %xmm1
	mulsd	%xmm5, %xmm1
	addsd	%xmm3, %xmm1
	movapd	%xmm0, %xmm3
	movapd	%xmm15, %xmm9
	movapd	%xmm14, %xmm15
	movapd	-160(%rbp), %xmm14              # 16-byte Reload
	subpd	%xmm14, %xmm3
	unpcklpd	%xmm5, %xmm5                    # xmm5 = xmm5[0,0]
	mulpd	%xmm3, %xmm5
	addpd	%xmm14, %xmm5
	movapd	%xmm15, %xmm14
	movapd	%xmm9, %xmm15
	movupd	%xmm5, -672(%rbp,%rax,8)
	movsd	%xmm1, -656(%rbp,%rax,8)
.LBB18_44:                              #   in Loop: Header=BB18_24 Depth=1
	ucomisd	%xmm4, %xmm7
	jae	.LBB18_46
# %bb.45:                               #   in Loop: Header=BB18_24 Depth=1
	ucomisd	%xmm4, %xmm11
	movsd	-296(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	jae	.LBB18_47
	jmp	.LBB18_48
	.p2align	4
.LBB18_46:                              #   in Loop: Header=BB18_24 Depth=1
	movl	%r15d, %eax
	leal	1(%r15), %ecx
	ucomisd	%xmm4, %xmm11
	leaq	(%rax,%rax,2), %rax
	movupd	%xmm0, -672(%rbp,%rax,8)
	movapd	-96(%rbp), %xmm1                # 16-byte Reload
	movsd	%xmm1, -656(%rbp,%rax,8)
	movl	%ecx, %r15d
	movsd	-296(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	jae	.LBB18_48
.LBB18_47:                              #   in Loop: Header=BB18_24 Depth=1
	movapd	%xmm7, %xmm1
	subsd	%xmm11, %xmm1
	divsd	%xmm1, %xmm7
	movl	%r15d, %eax
	incl	%r15d
	leaq	(%rax,%rax,2), %rax
	movapd	-112(%rbp), %xmm3               # 16-byte Reload
	subpd	%xmm0, %xmm3
	movapd	-96(%rbp), %xmm1                # 16-byte Reload
	subsd	%xmm1, %xmm2
	mulsd	%xmm7, %xmm2
	addsd	%xmm1, %xmm2
	unpcklpd	%xmm7, %xmm7                    # xmm7 = xmm7[0,0]
	mulpd	%xmm3, %xmm7
	addpd	%xmm0, %xmm7
	movupd	%xmm7, -672(%rbp,%rax,8)
	movsd	%xmm2, -656(%rbp,%rax,8)
.LBB18_48:                              #   in Loop: Header=BB18_24 Depth=1
	cmpl	$3, %r15d
	movsd	-440(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	movsd	-424(%rbp), %xmm13              # 8-byte Reload
                                        # xmm13 = mem[0],zero
	jb	.LBB18_23
# %bb.49:                               #   in Loop: Header=BB18_24 Depth=1
	movl	%r15d, %eax
	leaq	-656(%rbp), %rcx
	xorl	%edx, %edx
	movsd	-384(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	movapd	%xmm15, %xmm9
	movapd	%xmm14, %xmm15
	movapd	%xmm12, %xmm14
	movsd	-344(%rbp), %xmm12              # 8-byte Reload
                                        # xmm12 = mem[0],zero
	movapd	%xmm10, %xmm7
	movapd	%xmm8, %xmm10
	movapd	%xmm6, %xmm8
	movsd	-352(%rbp), %xmm6               # 8-byte Reload
                                        # xmm6 = mem[0],zero
	.p2align	4
.LBB18_50:                              #   Parent Loop BB18_24 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsd	-16(%rcx), %xmm0                # xmm0 = mem[0],zero
	movsd	-8(%rcx), %xmm2                 # xmm2 = mem[0],zero
	subsd	%xmm15, %xmm0
	subsd	%xmm9, %xmm2
	movapd	%xmm6, %xmm1
	mulsd	%xmm2, %xmm1
	movapd	%xmm5, %xmm11
	movapd	%xmm3, %xmm5
	movapd	%xmm0, %xmm3
	mulsd	%xmm13, %xmm3
	addsd	%xmm1, %xmm3
	movsd	(%rcx), %xmm1                   # xmm1 = mem[0],zero
	subsd	%xmm7, %xmm1
	unpcklpd	%xmm2, %xmm2                    # xmm2 = xmm2[0,0]
	mulpd	-192(%rbp), %xmm2               # 16-byte Folded Reload
	unpcklpd	%xmm0, %xmm0                    # xmm0 = xmm0[0,0]
	mulpd	%xmm10, %xmm0
	addpd	%xmm2, %xmm0
	movapd	%xmm1, %xmm2
	mulsd	%xmm12, %xmm2
	addsd	%xmm3, %xmm2
	movapd	%xmm5, %xmm3
	movapd	%xmm11, %xmm5
	unpcklpd	%xmm1, %xmm1                    # xmm1 = xmm1[0,0]
	mulpd	%xmm8, %xmm1
	addpd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	unpckhpd	%xmm1, %xmm0                    # xmm0 = xmm0[1],xmm1[1]
	divsd	%xmm0, %xmm1
	mulsd	%xmm4, %xmm1
	addsd	%xmm11, %xmm1
	movsd	%xmm1, -576(%rbp,%rdx,8)
	divsd	%xmm0, %xmm2
	movapd	%xmm3, %xmm1
	mulsd	%xmm4, %xmm2
	subsd	%xmm2, %xmm1
	movapd	%xmm14, %xmm2
	divsd	%xmm0, %xmm2
	movsd	%xmm1, -544(%rbp,%rdx,8)
	movsd	%xmm2, -512(%rbp,%rdx,8)
	incq	%rdx
	addq	$24, %rcx
	cmpq	%rdx, %rax
	jne	.LBB18_50
# %bb.51:                               #   in Loop: Header=BB18_24 Depth=1
	movsd	-576(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	-568(%rbp), %xmm3               # xmm3 = mem[0],zero
	movsd	-544(%rbp), %xmm1               # xmm1 = mem[0],zero
	movsd	-536(%rbp), %xmm4               # xmm4 = mem[0],zero
	movsd	-512(%rbp), %xmm2               # xmm2 = mem[0],zero
	movsd	-504(%rbp), %xmm5               # xmm5 = mem[0],zero
	movsd	-560(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-528(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-496(%rbp), %xmm8               # xmm8 = mem[0],zero
	movsd	%xmm8, -120(%rbp)               # 8-byte Spill
	movsd	%xmm8, (%rsp)
	movsd	%xmm0, -96(%rbp)                # 8-byte Spill
	movsd	%xmm1, -112(%rbp)               # 8-byte Spill
	movsd	%xmm2, -160(%rbp)               # 8-byte Spill
	movsd	%xmm6, -64(%rbp)                # 8-byte Spill
	movsd	%xmm7, -224(%rbp)               # 8-byte Spill
	movl	%r13d, %edi
	callq	tri3s
	cmpl	$4, %r15d
	jne	.LBB18_22
# %bb.52:                               #   in Loop: Header=BB18_24 Depth=1
	movsd	-552(%rbp), %xmm6               # xmm6 = mem[0],zero
	movsd	-520(%rbp), %xmm7               # xmm7 = mem[0],zero
	movsd	-488(%rbp), %xmm0               # xmm0 = mem[0],zero
	movsd	%xmm0, (%rsp)
	movsd	-96(%rbp), %xmm0                # 8-byte Reload
                                        # xmm0 = mem[0],zero
	movsd	-112(%rbp), %xmm1               # 8-byte Reload
                                        # xmm1 = mem[0],zero
	movsd	-160(%rbp), %xmm2               # 8-byte Reload
                                        # xmm2 = mem[0],zero
	movsd	-64(%rbp), %xmm3                # 8-byte Reload
                                        # xmm3 = mem[0],zero
	movsd	-224(%rbp), %xmm4               # 8-byte Reload
                                        # xmm4 = mem[0],zero
	movsd	-120(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	movl	%r13d, %edi
	callq	tri3s
	jmp	.LBB18_22
.LBB18_53:
	cmpl	$0, -304(%rbp)                  # 4-byte Folded Reload
	jle	.LBB18_71
# %bb.54:
	movslq	%r9d, %rax
	leaq	(%rax,%rax,4), %rax
	leaq	(%r12,%rax,8), %rax
	addq	$256, %rax                      # imm = 0x100
	movq	%rax, -288(%rbp)                # 8-byte Spill
	decl	-68(%rbp)                       # 4-byte Folded Spill
	movl	-52(%rbp), %eax                 # 4-byte Reload
	movslq	%eax, %rcx
	decl	%eax
	movl	%eax, -52(%rbp)                 # 4-byte Spill
	shlq	$2, %rcx
	movq	%rcx, -240(%rbp)                # 8-byte Spill
	movsd	.LCPI18_20(%rip), %xmm0         # xmm0 = [2.55E+2,0.0E+0]
	xorpd	%xmm1, %xmm1
	xorl	%ecx, %ecx
	jmp	.LBB18_56
	.p2align	4
.LBB18_55:                              #   in Loop: Header=BB18_56 Depth=1
	movq	-168(%rbp), %rcx                # 8-byte Reload
	incq	%rcx
	cmpq	-304(%rbp), %rcx                # 8-byte Folded Reload
	je	.LBB18_71
.LBB18_56:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB18_62 Depth 2
                                        #       Child Loop BB18_65 Depth 3
	leaq	(%rcx,%rcx,8), %rax
	leaq	(%rax,%rax,2), %rsi
	movq	%rcx, -168(%rbp)                # 8-byte Spill
	addq	%rcx, %rsi
	movq	-288(%rbp), %rcx                # 8-byte Reload
	movl	(%rcx,%rsi), %eax
	movl	4(%rcx,%rsi), %r11d
	movl	8(%rcx,%rsi), %r9d
	movl	12(%rcx,%rsi), %r10d
	movl	16(%rcx,%rsi), %edi
	movl	20(%rcx,%rsi), %r8d
	movl	%r9d, %ecx
	subl	%eax, %ecx
	movslq	%ecx, %rcx
	movl	%r8d, %edx
	subl	%r11d, %edx
	movslq	%edx, %rdx
	imulq	%rcx, %rdx
	movl	%r10d, %ecx
	subl	%r11d, %ecx
	movslq	%ecx, %rcx
	movl	%edi, %ebx
	subl	%eax, %ebx
	movslq	%ebx, %rbx
	imulq	%rcx, %rbx
	cmpq	%rbx, %rdx
	je	.LBB18_55
# %bb.57:                               #   in Loop: Header=BB18_56 Depth=1
	cmpl	%r9d, %eax
	movl	%r9d, %r15d
	cmovll	%eax, %r15d
	movl	%r9d, %r12d
	cmovgl	%eax, %r12d
	cmpl	%edi, %r15d
	cmovgel	%edi, %r15d
	cmpl	%edi, %r12d
	cmovlel	%edi, %r12d
	cmpl	%r10d, %r11d
	movl	%r10d, %ecx
	cmovll	%r11d, %ecx
	movl	%r10d, %r13d
	cmovgl	%r11d, %r13d
	cmpl	%r8d, %ecx
	cmovgel	%r8d, %ecx
	cmpl	%r8d, %r13d
	cmovlel	%r8d, %r13d
	testl	%r15d, %r15d
	movl	$0, %r14d
	cmovlel	%r14d, %r15d
	movl	%r15d, -272(%rbp)               # 4-byte Spill
	testl	%ecx, %ecx
	cmovlel	%r14d, %ecx
	movl	-52(%rbp), %r14d                # 4-byte Reload
	cmpl	%r14d, %r12d
	cmovgel	%r14d, %r12d
	movq	%r12, -256(%rbp)                # 8-byte Spill
	movl	-68(%rbp), %r14d                # 4-byte Reload
	cmpl	%r14d, %r13d
	cmovgel	%r14d, %r13d
	movq	%r13, -48(%rbp)                 # 8-byte Spill
	cmpq	%rbx, %rdx
	jge	.LBB18_59
# %bb.58:                               #   in Loop: Header=BB18_56 Depth=1
	movl	%r10d, %ebx
	movl	%r9d, %r14d
	cmpl	-48(%rbp), %ecx                 # 4-byte Folded Reload
	jg	.LBB18_55
	jmp	.LBB18_60
	.p2align	4
.LBB18_59:                              #   in Loop: Header=BB18_56 Depth=1
	movl	%r8d, %ebx
	movl	%edi, %r14d
	movl	%r10d, %r8d
	movl	%r9d, %edi
	cmpl	-48(%rbp), %ecx                 # 4-byte Folded Reload
	jg	.LBB18_55
.LBB18_60:                              #   in Loop: Header=BB18_56 Depth=1
	movq	-288(%rbp), %r9                 # 8-byte Reload
	movl	24(%r9,%rsi), %edx
	movl	%edx, -96(%rbp)                 # 4-byte Spill
	movzbl	%dh, %esi
	cvtsi2sd	%esi, %xmm2
	movzbl	%dl, %r9d
	shll	$16, %r9d
	movl	%edx, %esi
	movl	%edx, %r12d
	andl	$65280, %r12d                   # imm = 0xFF00
	orl	%r9d, %r12d
	shrl	$16, %esi
	movzbl	%sil, %r10d
	orl	%r10d, %r12d
	addl	%r11d, %r11d
	movslq	%r11d, %rdx
	movq	%rdx, -192(%rbp)                # 8-byte Spill
	addl	%r14d, %r14d
	addl	%ebx, %ebx
	movslq	%ebx, %r11
	movl	%ebx, %esi
	movl	%edx, %ebx
	subl	%r11d, %ebx
	movslq	%ebx, %rbx
	shrl	$16, %r9d
	cvtsi2sd	%r9d, %xmm3
	cvtsi2sd	%r10d, %xmm4
	movl	-272(%rbp), %r9d                # 4-byte Reload
	movq	%r9, -136(%rbp)                 # 8-byte Spill
	addq	%r9, %r9
	notq	%r9
	movslq	%r14d, %r15
	leaq	(%r9,%r15), %r10
	imulq	%rbx, %r10
	addl	%edi, %edi
	addl	%eax, %eax
	movl	%edi, %edx
	subl	%eax, %edx
	movl	%edx, -112(%rbp)                # 4-byte Spill
	cltq
	movq	%rax, -160(%rbp)                # 8-byte Spill
	movl	%eax, %ebx
	subl	%r14d, %ebx
	movslq	%ebx, %rbx
	movl	%ecx, %r13d
	leaq	1(,%r13,2), %rax
	movq	%rax, %rdx
	subq	%r11, %rdx
	imulq	%rbx, %rdx
	addq	%r10, %rdx
	addl	%r8d, %r8d
	subl	%edi, %r14d
	movslq	%r8d, %rbx
	subl	%ebx, %esi
	movslq	%esi, %r10
	movl	%r8d, %esi
	movslq	%edi, %r8
	leaq	(%r9,%r8), %rdi
	imulq	%r10, %rdi
	movslq	%r14d, %rcx
	movq	%rax, %r10
	subq	%rbx, %r10
	imulq	%rcx, %r10
	addq	%rdi, %r10
	movq	-192(%rbp), %rdi                # 8-byte Reload
	subl	%edi, %esi
	movq	-160(%rbp), %r14                # 8-byte Reload
	addq	%r14, %r9
	movslq	%esi, %rcx
	imulq	%rcx, %r9
	subq	%rdi, %rax
	movslq	-112(%rbp), %rcx                # 4-byte Folded Reload
	imulq	%rcx, %rax
	movq	%rax, %rcx
	addq	%r9, %rcx
	leaq	(%r14,%r14), %rax
	addq	%r15, %r15
	movq	%rax, %rsi
	subq	%r15, %rsi
	movq	%rsi, -120(%rbp)                # 8-byte Spill
	addq	%r8, %r8
	subq	%r8, %r15
	movq	%r15, -128(%rbp)                # 8-byte Spill
	subq	%rax, %r8
	movq	%r8, -224(%rbp)                 # 8-byte Spill
	leaq	(%rdi,%rdi), %rsi
	addq	%r11, %r11
	addq	%rbx, %rbx
	movq	%rbx, %r8
	subq	%r11, %r8
	subq	%rsi, %r11
	subq	%rbx, %rsi
	movq	%rdx, %rbx
	movq	%r10, %rdx
	movl	-96(%rbp), %edi                 # 4-byte Reload
	shrl	$24, %edi
	cvtsi2sd	%edi, %xmm5
	decl	%edi
	divsd	%xmm0, %xmm5
	movapd	%xmm12, %xmm6
	subsd	%xmm5, %xmm6
	mulsd	%xmm5, %xmm3
	mulsd	%xmm5, %xmm2
	mulsd	%xmm5, %xmm4
	movq	-48(%rbp), %rax                 # 8-byte Reload
	incl	%eax
	movq	%rax, -48(%rbp)                 # 8-byte Spill
	movapd	%xmm12, %xmm7
	cmplesd	%xmm5, %xmm7
	movapd	%xmm5, %xmm8
	cmplesd	%xmm1, %xmm8
	orpd	%xmm7, %xmm8
	movq	-240(%rbp), %r14                # 8-byte Reload
	imulq	%r13, %r14
	addq	-336(%rbp), %r14                # 8-byte Folded Reload
	movq	-256(%rbp), %rax                # 8-byte Reload
	leal	1(%rax), %r9d
	movd	%xmm8, %r15d
	movq	%r11, -192(%rbp)                # 8-byte Spill
	jmp	.LBB18_62
	.p2align	4
.LBB18_61:                              #   in Loop: Header=BB18_62 Depth=2
	movq	-96(%rbp), %r13                 # 8-byte Reload
	incq	%r13
	addq	-240(%rbp), %r14                # 8-byte Folded Reload
	movq	-160(%rbp), %rbx                # 8-byte Reload
	addq	-120(%rbp), %rbx                # 8-byte Folded Reload
	movq	-64(%rbp), %rdx                 # 8-byte Reload
	addq	-128(%rbp), %rdx                # 8-byte Folded Reload
	movq	-112(%rbp), %rcx                # 8-byte Reload
	addq	-224(%rbp), %rcx                # 8-byte Folded Reload
	cmpq	-48(%rbp), %r13                 # 8-byte Folded Reload
	je	.LBB18_55
.LBB18_62:                              #   Parent Loop BB18_56 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB18_65 Depth 3
	movq	%r13, -96(%rbp)                 # 8-byte Spill
	movq	%rcx, -112(%rbp)                # 8-byte Spill
	movq	%rcx, %rax
	movq	%rdx, -64(%rbp)                 # 8-byte Spill
	movq	%rbx, -160(%rbp)                # 8-byte Spill
	movq	-136(%rbp), %r13                # 8-byte Reload
	movq	-256(%rbp), %rcx                # 8-byte Reload
	cmpl	%ecx, -272(%rbp)                # 4-byte Folded Reload
	jle	.LBB18_65
	jmp	.LBB18_61
	.p2align	4
.LBB18_63:                              #   in Loop: Header=BB18_65 Depth=3
	movl	%r10d, (%r14,%r13,4)
.LBB18_64:                              #   in Loop: Header=BB18_65 Depth=3
	incq	%r13
	addq	%r11, %rbx
	addq	%r8, %rdx
	addq	%rsi, %rax
	cmpq	%r13, %r9
	je	.LBB18_61
.LBB18_65:                              #   Parent Loop BB18_56 Depth=1
                                        #     Parent Loop BB18_62 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	testq	%rax, %rax
	js	.LBB18_64
# %bb.66:                               #   in Loop: Header=BB18_65 Depth=3
	testq	%rdx, %rdx
	js	.LBB18_64
# %bb.67:                               #   in Loop: Header=BB18_65 Depth=3
	testq	%rbx, %rbx
	js	.LBB18_64
# %bb.68:                               #   in Loop: Header=BB18_65 Depth=3
	movl	%r12d, %r10d
	cmpl	$253, %edi
	ja	.LBB18_63
# %bb.69:                               #   in Loop: Header=BB18_65 Depth=3
	ucomisd	%xmm5, %xmm1
	movl	(%r14,%r13,4), %ecx
	movl	%r12d, %r10d
	cmovael	%ecx, %r10d
	testb	$1, %r15b
	jne	.LBB18_63
# %bb.70:                               #   in Loop: Header=BB18_65 Depth=3
	movl	%ecx, %r10d
	shrl	$16, %r10d
	movzbl	%r10b, %r10d
	xorps	%xmm7, %xmm7
	cvtsi2sd	%r10d, %xmm7
	mulsd	%xmm6, %xmm7
	addsd	%xmm3, %xmm7
	movl	%r15d, %r11d
	movl	%r12d, %r15d
	cvttsd2si	%xmm7, %r12d
	movl	%edi, %r10d
	movzbl	%ch, %edi
	xorps	%xmm7, %xmm7
	cvtsi2sd	%edi, %xmm7
	movl	%r10d, %edi
	mulsd	%xmm6, %xmm7
	addsd	%xmm2, %xmm7
	cvttsd2si	%xmm7, %r10d
	movzbl	%cl, %ecx
	xorps	%xmm7, %xmm7
	cvtsi2sd	%ecx, %xmm7
	mulsd	%xmm6, %xmm7
	addsd	%xmm4, %xmm7
	cvttsd2si	%xmm7, %ecx
	shll	$16, %r12d
	shll	$8, %r10d
	orl	%ecx, %r10d
	orl	%r12d, %r10d
	movl	%r15d, %r12d
	movl	%r11d, %r15d
	movq	-192(%rbp), %r11                # 8-byte Reload
	jmp	.LBB18_63
.LBB18_71:
	addq	$712, %rsp                      # imm = 0x2C8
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
	.p2align	4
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
# %bb.2:
	testq	%rdx, %rdx
	je	.LBB19_22
# %bb.3:
	leaq	(%rsi,%rdx), %rax
	leaq	(%rbx,%rdx), %rcx
	cmpq	$8, %rdx
	setb	%dil
	movq	%rsi, %r8
	subq	%rbx, %r8
	cmpq	$32, %r8
	setb	%r8b
	orb	%dil, %r8b
	je	.LBB19_4
.LBB19_14:
	movq	%rdx, %rdi
	jmp	.LBB19_15
.LBB19_1:
	movq	%rbx, %rdi
	callq	memcpy
.LBB19_22:
	movq	%rbx, %rax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB19_4:
	cmpq	$32, %rdx
	jae	.LBB19_9
# %bb.5:
	xorl	%r8d, %r8d
	jmp	.LBB19_6
.LBB19_9:
	movq	%rdx, %r8
	andq	$-32, %r8
	movq	%r8, %rdi
	negq	%rdi
	leaq	(%rbx,%rdx), %r9
	addq	$-16, %r9
	leaq	(%rsi,%rdx), %r10
	addq	$-16, %r10
	xorl	%r11d, %r11d
	.p2align	4
.LBB19_10:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r10,%r11), %xmm0
	movups	(%r10,%r11), %xmm1
	movups	%xmm1, (%r9,%r11)
	movups	%xmm0, -16(%r9,%r11)
	addq	$-32, %r11
	cmpq	%r11, %rdi
	jne	.LBB19_10
# %bb.11:
	cmpq	%r8, %rdx
	je	.LBB19_22
# %bb.12:
	testb	$24, %dl
	je	.LBB19_13
.LBB19_6:
	movq	%rdx, %r9
	andq	$-8, %r9
	movq	%r9, %r10
	negq	%r10
	subq	%r9, %rax
	subq	%r9, %rcx
	movl	%edx, %edi
	andl	$7, %edi
	negq	%r8
	leaq	(%rbx,%rdx), %r11
	addq	$-8, %r11
	addq	%rdx, %rsi
	addq	$-8, %rsi
	.p2align	4
.LBB19_7:                               # =>This Inner Loop Header: Depth=1
	movq	(%rsi,%r8), %r14
	movq	%r14, (%r11,%r8)
	addq	$-8, %r8
	cmpq	%r8, %r10
	jne	.LBB19_7
# %bb.8:
	cmpq	%r9, %rdx
	je	.LBB19_22
.LBB19_15:
	leaq	-1(%rdi), %rdx
	movq	%rdi, %rsi
	andq	$7, %rsi
	je	.LBB19_19
# %bb.16:
	xorl	%r8d, %r8d
	.p2align	4
.LBB19_17:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %r9d
	decq	%rax
	movb	%r9b, -1(%rcx)
	decq	%rcx
	incq	%r8
	cmpq	%r8, %rsi
	jne	.LBB19_17
# %bb.18:
	subq	%r8, %rdi
.LBB19_19:
	cmpq	$7, %rdx
	jb	.LBB19_22
# %bb.20:
	negq	%rdi
	xorl	%edx, %edx
	.p2align	4
.LBB19_21:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax,%rdx), %esi
	movb	%sil, -1(%rcx,%rdx)
	movzbl	-2(%rax,%rdx), %esi
	movb	%sil, -2(%rcx,%rdx)
	movzbl	-3(%rax,%rdx), %esi
	movb	%sil, -3(%rcx,%rdx)
	movzbl	-4(%rax,%rdx), %esi
	movb	%sil, -4(%rcx,%rdx)
	movzbl	-5(%rax,%rdx), %esi
	movb	%sil, -5(%rcx,%rdx)
	movzbl	-6(%rax,%rdx), %esi
	movb	%sil, -6(%rcx,%rdx)
	movzbl	-7(%rax,%rdx), %esi
	movb	%sil, -7(%rcx,%rdx)
	movzbl	-8(%rax,%rdx), %esi
	movb	%sil, -8(%rcx,%rdx)
	addq	$-8, %rdx
	cmpq	%rdx, %rdi
	jne	.LBB19_21
	jmp	.LBB19_22
.LBB19_13:
	subq	%r8, %rax
	subq	%r8, %rcx
	andl	$31, %edx
	jmp	.LBB19_14
.Lfunc_end19:
	.size	memmove, .Lfunc_end19-memmove
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fopen
.LCPI20_0:
	.short	15                              # 0xf
	.short	15                              # 0xf
	.zero	2
	.zero	2
	.zero	2
	.zero	2
	.zero	2
	.zero	2
.LCPI20_1:
	.short	10                              # 0xa
	.short	10                              # 0xa
	.zero	2
	.zero	2
	.zero	2
	.zero	2
	.zero	2
	.zero	2
	.text
	.globl	fopen
	.p2align	4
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
	cmpb	$0, fis_gata(%rip)
	jne	.LBB20_16
# %bb.1:
	movb	$1, fis_gata(%rip)
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB20_16
# %bb.2:
	testb	$8, (%rax)
	je	.LBB20_16
# %bb.3:
	movl	20(%rax), %edx
	testl	%edx, %edx
	je	.LBB20_16
# %bb.4:
	movl	24(%rax), %eax
	cmpl	$128, %edx
	movl	$128, %ecx
	cmovbl	%edx, %ecx
	movl	$fis, %edx
	xorl	%r8d, %r8d
	jmp	.LBB20_6
	.p2align	4
.LBB20_5:                               #   in Loop: Header=BB20_6 Depth=1
	movq	%r8, %r10
	shlq	$5, %r10
	leaq	(%r10,%r10,2), %r11
	movb	$0, fis(%rsi,%r11)
	movl	(%rax,%r9), %esi
	movq	%rsi, fis+64(%r10,%r10,2)
	movl	4(%rax,%r9), %r9d
	subl	%esi, %r9d
	movq	%r9, fis+72(%r10,%r10,2)
	movq	$0, fis+80(%r10,%r10,2)
	movl	$1, fis+88(%r10,%r10,2)
	incq	%r8
	addq	$96, %rdx
	cmpq	%rcx, %r8
	je	.LBB20_16
.LBB20_6:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_9 Depth 2
                                        #     Child Loop BB20_13 Depth 2
	movq	%r8, %r9
	shlq	$4, %r9
	movl	8(%rax,%r9), %r10d
	testq	%r10, %r10
	je	.LBB20_11
# %bb.7:                                #   in Loop: Header=BB20_6 Depth=1
	movq	%r10, %rsi
	jmp	.LBB20_9
	.p2align	4
.LBB20_8:                               #   in Loop: Header=BB20_9 Depth=2
	movq	%rsi, %r10
.LBB20_9:                               #   Parent Loop BB20_6 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	incq	%rsi
	movzbl	-1(%rsi), %r11d
	cmpl	$47, %r11d
	je	.LBB20_8
# %bb.10:                               #   in Loop: Header=BB20_9 Depth=2
	testl	%r11d, %r11d
	jne	.LBB20_9
	jmp	.LBB20_12
	.p2align	4
.LBB20_11:                              #   in Loop: Header=BB20_6 Depth=1
	movl	$.L.str.20, %r10d
.LBB20_12:                              #   in Loop: Header=BB20_6 Depth=1
	movzbl	(%r10), %r11d
	xorl	%esi, %esi
	testb	%r11b, %r11b
	je	.LBB20_5
	.p2align	4
.LBB20_13:                              #   Parent Loop BB20_6 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpb	$32, %r11b
	je	.LBB20_5
# %bb.14:                               #   in Loop: Header=BB20_13 Depth=2
	cmpq	$62, %rsi
	ja	.LBB20_5
# %bb.15:                               #   in Loop: Header=BB20_13 Depth=2
	movb	%r11b, (%rdx,%rsi)
	movzbl	1(%r10,%rsi), %r11d
	incq	%rsi
	testb	%r11b, %r11b
	jne	.LBB20_13
	jmp	.LBB20_5
.LBB20_16:
	cmpb	$114, (%r15)
	jne	.LBB20_75
# %bb.17:
	leaq	1(%rdi), %rcx
	movq	%rdi, %rax
	jmp	.LBB20_20
	.p2align	4
.LBB20_18:                              #   in Loop: Header=BB20_20 Depth=1
	movq	%rcx, %rax
.LBB20_19:                              #   in Loop: Header=BB20_20 Depth=1
	incq	%rcx
.LBB20_20:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB20_18
# %bb.21:                               #   in Loop: Header=BB20_20 Depth=1
	testl	%edx, %edx
	jne	.LBB20_19
# %bb.22:
	xorl	%ecx, %ecx
	.p2align	4
.LBB20_23:                              # =>This Inner Loop Header: Depth=1
	movzbl	.L.str.1(%rcx), %edx
	movzbl	(%rax,%rcx), %esi
	testb	$-33, %dl
	je	.LBB20_26
# %bb.24:                               #   in Loop: Header=BB20_23 Depth=1
	cmpb	%sil, %dl
	jne	.LBB20_27
# %bb.25:                               #   in Loop: Header=BB20_23 Depth=1
	incq	%rcx
	jmp	.LBB20_23
.LBB20_26:
	testb	%sil, %sil
	jne	.LBB20_75
	jmp	.LBB20_28
.LBB20_27:
	orb	%sil, %dl
	jne	.LBB20_75
.LBB20_28:
	movl	$99999, %ecx                    # imm = 0x1869F
	.p2align	4
.LBB20_29:                              # =>This Inner Loop Header: Depth=1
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
	jns	.LBB20_31
# %bb.30:                               #   in Loop: Header=BB20_29 Depth=1
	testb	%dl, %dl
	je	.LBB20_29
.LBB20_31:
	xorl	%eax, %eax
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movl	%eax, %ecx
	movb	$2, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%cl, %ecx
	shll	$16, %ecx
	movzbl	%al, %eax
	orl	%ecx, %eax
	movd	%eax, %xmm0
	movb	$4, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %edx
	movb	$7, %al
	#APP
	outb	%al, $112
	#NO_APP
	#APP
	inb	$113, %al
	#NO_APP
	movzbl	%al, %ecx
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
	jne	.LBB20_33
# %bb.32:
	movdqa	.LCPI20_0(%rip), %xmm1          # xmm1 = [15,15,u,u,u,u,u,u]
	pand	%xmm0, %xmm1
	psrlw	$4, %xmm0
	pmullw	.LCPI20_1(%rip), %xmm0          # [10,10,u,u,u,u,u,u]
	paddw	%xmm1, %xmm0
	movl	%edx, %esi
	andl	$15, %esi
	movl	%edx, %r10d
	shrl	$4, %r10d
	andl	$7, %r10d
	leal	(%r10,%r10,4), %r10d
	leal	(%rsi,%r10,2), %esi
	andl	$-128, %edx
	orl	%esi, %edx
	movl	%ecx, %esi
	andl	$15, %esi
	shrl	$4, %ecx
	leal	(%rcx,%rcx,4), %ecx
	leal	(%rsi,%rcx,2), %ecx
	movl	%r8d, %esi
	andl	$15, %esi
	shrl	$4, %r8d
	leal	(%r8,%r8,4), %r8d
	leal	(%rsi,%r8,2), %r8d
	movl	%r9d, %esi
	andl	$15, %esi
	shrl	$4, %r9d
	leal	(%r9,%r9,4), %r9d
	leal	(%rsi,%r9,2), %r9d
.LBB20_33:
	testb	$2, %al
	movq	%r15, -88(%rbp)                 # 8-byte Spill
	jne	.LBB20_36
# %bb.34:
	movl	%edx, %eax
	andl	$-128, %eax
	je	.LBB20_36
# %bb.35:
	andb	$127, %dl
	addb	$12, %dl
	movzbl	%dl, %eax
	imull	$171, %eax, %edx
	shrl	$9, %edx
	andl	$-8, %edx
	leal	(%rdx,%rdx,2), %edx
	subb	%dl, %al
	movzbl	%al, %edx
	jmp	.LBB20_37
.LBB20_36:
	andl	$127, %edx
.LBB20_37:
	addl	$2000, %r9d                     # imm = 0x7D0
	cmpl	$3, %r8d
	movl	%r9d, %eax
	sbbl	$0, %eax
	movl	%eax, %esi
	shrl	$2, %esi
	movzwl	%ax, %r11d
	movl	%r11d, %r10d
	shrl	$2, %r10d
	imull	$5243, %r10d, %r10d             # imm = 0x147B
	shrl	$17, %r10d
	shrl	$4, %r11d
	imull	$2622, %r11d, %r11d             # imm = 0xA3E
	shrl	$16, %r11d
	leal	-1(%r8), %ebx
	imull	$10923, %ebx, %ebx              # imm = 0x2AAB
	movl	%ebx, %r14d
	shrl	$31, %r14d
	shrl	$17, %ebx
	addl	%r14d, %ebx
	shll	$2, %ebx
	leal	(%rbx,%rbx,2), %ebx
	negl	%ebx
	addl	%r8d, %ebx
	decl	%ebx
	movswq	%bx, %rbx
	addl	%ecx, %eax
	addl	%esi, %eax
	subl	%r10d, %eax
	addl	%r11d, %eax
	addl	ceas_text.t(,%rbx,4), %eax
	movslq	%eax, %rsi
	imulq	$-1840700269, %rsi, %rax        # imm = 0x92492493
	shrq	$32, %rax
	addl	%esi, %eax
	movl	%eax, %r10d
	shrl	$31, %r10d
	sarl	$2, %eax
	addl	%r10d, %eax
	leal	(,%rax,8), %r10d
	subl	%r10d, %eax
	addl	%esi, %eax
	xorl	%esi, %esi
	testl	%eax, %eax
	setg	%sil
	negl	%esi
	orl	$6, %esi
	addl	%eax, %esi
	movl	%r9d, -80(%rbp)
	movl	%r8d, -76(%rbp)
	movl	%ecx, -72(%rbp)
	movl	%edx, -68(%rbp)
	pshuflw	$96, %xmm0, %xmm0               # xmm0 = xmm0[0,0,2,1,4,5,6,7]
	psrad	$16, %xmm0
	movq	%xmm0, -64(%rbp)
	movl	%esi, -56(%rbp)
	xorl	%ecx, %ecx
	leaq	-101(%rbp), %rdx
	movl	$10, %r8d
	pxor	%xmm0, %xmm0
	xorl	%r9d, %r9d
	jmp	.LBB20_40
	.p2align	4
.LBB20_38:                              #   in Loop: Header=BB20_40 Depth=1
	decq	%r12
	movq	%r12, %rcx
.LBB20_39:                              #   in Loop: Header=BB20_40 Depth=1
	addq	%r11, %rbx
	cmpq	$6, %r9
	movl	$32, %eax
	cmovel	%r8d, %eax
	addl	$2, %ecx
	movslq	%ebx, %rsi
	movb	%al, ceasbuf(%rsi)
	incq	%r9
	cmpq	$7, %r9
	je	.LBB20_49
.LBB20_40:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_41 Depth 2
                                        #     Child Loop BB20_44 Depth 2
                                        #     Child Loop BB20_48 Depth 2
	movl	-80(%rbp,%r9,4), %eax
	movl	$1, %esi
	xorl	%r11d, %r11d
	.p2align	4
.LBB20_41:                              #   Parent Loop BB20_40 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r11, %r10
	movq	%rsi, %r15
	movslq	%eax, %rbx
	imulq	$1717986919, %rbx, %rax         # imm = 0x66666667
	movq	%rax, %rsi
	shrq	$63, %rsi
	sarq	$34, %rax
	addl	%esi, %eax
	leal	(%rax,%rax), %esi
	leal	(%rsi,%rsi,4), %esi
	movl	%ebx, %r14d
	subl	%esi, %r14d
	addb	$48, %r14b
	incq	%r11
	movb	%r14b, -100(%rbp,%r10)
	addl	$9, %ebx
	leaq	1(%r15), %rsi
	cmpl	$18, %ebx
	ja	.LBB20_41
# %bb.42:                               #   in Loop: Header=BB20_40 Depth=1
	movslq	%r11d, %r14
	movslq	%ecx, %rcx
	leaq	-1(%r11), %rax
	movl	%ecx, %ebx
	cmpq	$31, %rax
	jb	.LBB20_47
# %bb.43:                               #   in Loop: Header=BB20_40 Depth=1
	movq	%r11, %r13
	andq	$-32, %r13
	leaq	(%rcx,%r13), %r12
	subq	%r13, %r14
	leaq	ceasbuf+16(%rcx), %rcx
	movslq	%r11d, %rax
	leaq	-116(%rbp), %rsi
	addq	%rsi, %rax
	andq	$-32, %r15
	negq	%r15
	xorl	%esi, %esi
	.p2align	4
.LBB20_44:                              #   Parent Loop BB20_40 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movdqu	-16(%rax,%rsi), %xmm1
	movdqu	(%rax,%rsi), %xmm2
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
	movdqu	%xmm2, -16(%rcx)
	movdqu	%xmm1, (%rcx)
	addq	$32, %rcx
	addq	$-32, %rsi
	cmpq	%rsi, %r15
	jne	.LBB20_44
# %bb.45:                               #   in Loop: Header=BB20_40 Depth=1
	cmpq	%r13, %r11
	je	.LBB20_38
# %bb.46:                               #   in Loop: Header=BB20_40 Depth=1
	movq	%r12, %rcx
.LBB20_47:                              #   in Loop: Header=BB20_40 Depth=1
	addq	%rdx, %r14
	decq	%rcx
	addq	%rbx, %r10
	.p2align	4
.LBB20_48:                              #   Parent Loop BB20_40 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %eax
	movb	%al, ceasbuf+1(%rcx)
	incq	%rcx
	decq	%r14
	cmpl	%ecx, %r10d
	jne	.LBB20_48
	jmp	.LBB20_39
.LBB20_49:
	movl	$.L.str.1, %eax
	movl	$.L.str.1+1, %edx
	movq	-88(%rbp), %r15                 # 8-byte Reload
	jmp	.LBB20_52
	.p2align	4
.LBB20_50:                              #   in Loop: Header=BB20_52 Depth=1
	movq	%rdx, %rax
.LBB20_51:                              #   in Loop: Header=BB20_52 Depth=1
	incq	%rdx
.LBB20_52:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rdx), %esi
	cmpl	$47, %esi
	je	.LBB20_50
# %bb.53:                               #   in Loop: Header=BB20_52 Depth=1
	testl	%esi, %esi
	jne	.LBB20_51
# %bb.54:
	movl	$fis, %r8d
	xorl	%edx, %edx
	jmp	.LBB20_57
	.p2align	4
.LBB20_55:                              #   in Loop: Header=BB20_57 Depth=1
	testb	%r10b, %r10b
	je	.LBB20_63
.LBB20_56:                              #   in Loop: Header=BB20_57 Depth=1
	incq	%rdx
	addq	$96, %r8
	cmpq	$128, %rdx
	je	.LBB20_64
.LBB20_57:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_59 Depth 2
	leaq	(%rdx,%rdx,2), %rsi
	shlq	$5, %rsi
	cmpl	$0, fis+88(%rsi)
	je	.LBB20_56
# %bb.58:                               #   in Loop: Header=BB20_57 Depth=1
	xorl	%esi, %esi
	.p2align	4
.LBB20_59:                              #   Parent Loop BB20_57 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r8,%rsi), %r9d
	movzbl	(%rax,%rsi), %r10d
	testb	$-33, %r9b
	je	.LBB20_55
# %bb.60:                               #   in Loop: Header=BB20_59 Depth=2
	cmpb	%r10b, %r9b
	jne	.LBB20_62
# %bb.61:                               #   in Loop: Header=BB20_59 Depth=2
	incq	%rsi
	jmp	.LBB20_59
	.p2align	4
.LBB20_62:                              #   in Loop: Header=BB20_57 Depth=1
	orb	%r10b, %r9b
	jne	.LBB20_56
.LBB20_63:
	movl	%edx, %eax
	jmp	.LBB20_74
.LBB20_64:
	movl	$fis+88, %esi
	xorl	%eax, %eax
	xorl	%edx, %edx
	.p2align	4
.LBB20_65:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rsi)
	je	.LBB20_73
# %bb.66:                               #   in Loop: Header=BB20_65 Depth=1
	cmpl	$0, 96(%rsi)
	je	.LBB20_70
# %bb.67:                               #   in Loop: Header=BB20_65 Depth=1
	cmpl	$0, 192(%rsi)
	je	.LBB20_71
# %bb.68:                               #   in Loop: Header=BB20_65 Depth=1
	cmpl	$0, 288(%rsi)
	je	.LBB20_72
# %bb.69:                               #   in Loop: Header=BB20_65 Depth=1
	addq	$4, %rdx
	addq	$384, %rsi                      # imm = 0x180
	cmpq	$128, %rdx
	jne	.LBB20_65
	jmp	.LBB20_158
.LBB20_70:
	incq	%rdx
	jmp	.LBB20_73
.LBB20_71:
	addq	$2, %rdx
	jmp	.LBB20_73
.LBB20_72:
	addq	$3, %rdx
.LBB20_73:
	movl	%edx, %eax
	movq	%rax, %rdx
	shlq	$5, %rdx
	movabsq	$8679613420614413411, %rsi      # imm = 0x78742E6B636F6C63
	movq	%rsi, fis(%rdx,%rdx,2)
	movw	$116, fis+8(%rdx,%rdx,2)
	movl	$1, fis+88(%rdx,%rdx,2)
.LBB20_74:
	shlq	$5, %rax
	movq	$ceasbuf, fis+64(%rax,%rax,2)
	movslq	%ecx, %rcx
	movq	%rcx, fis+72(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
.LBB20_75:
	leaq	1(%rdi), %rcx
	movq	%rdi, %rax
	jmp	.LBB20_78
	.p2align	4
.LBB20_76:                              #   in Loop: Header=BB20_78 Depth=1
	movq	%rcx, %rax
.LBB20_77:                              #   in Loop: Header=BB20_78 Depth=1
	incq	%rcx
.LBB20_78:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %edx
	cmpl	$47, %edx
	je	.LBB20_76
# %bb.79:                               #   in Loop: Header=BB20_78 Depth=1
	testl	%edx, %edx
	jne	.LBB20_77
# %bb.80:
	movl	$fis, %ecx
	xorl	%r14d, %r14d
	jmp	.LBB20_83
	.p2align	4
.LBB20_81:                              #   in Loop: Header=BB20_83 Depth=1
	testb	%r8b, %r8b
	je	.LBB20_90
.LBB20_82:                              #   in Loop: Header=BB20_83 Depth=1
	incq	%r14
	addq	$96, %rcx
	cmpq	$128, %r14
	je	.LBB20_89
.LBB20_83:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB20_85 Depth 2
	leaq	(%r14,%r14,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB20_82
# %bb.84:                               #   in Loop: Header=BB20_83 Depth=1
	xorl	%edx, %edx
	.p2align	4
.LBB20_85:                              #   Parent Loop BB20_83 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %esi
	movzbl	(%rax,%rdx), %r8d
	testb	$-33, %sil
	je	.LBB20_81
# %bb.86:                               #   in Loop: Header=BB20_85 Depth=2
	cmpb	%r8b, %sil
	jne	.LBB20_88
# %bb.87:                               #   in Loop: Header=BB20_85 Depth=2
	incq	%rdx
	jmp	.LBB20_85
	.p2align	4
.LBB20_88:                              #   in Loop: Header=BB20_83 Depth=1
	orb	%r8b, %sil
	jne	.LBB20_82
	jmp	.LBB20_90
.LBB20_89:
	movl	$-1, %r14d
.LBB20_90:
	movzbl	(%r15), %eax
	cmpl	$119, %eax
	je	.LBB20_92
# %bb.91:
	cmpl	$97, %eax
	jne	.LBB20_99
.LBB20_92:
	testl	%r14d, %r14d
	jns	.LBB20_115
# %bb.93:
	movl	$fis+88, %ecx
	xorl	%eax, %eax
	xorl	%r14d, %r14d
	.p2align	4
.LBB20_94:                              # =>This Inner Loop Header: Depth=1
	cmpl	$0, (%rcx)
	je	.LBB20_104
# %bb.95:                               #   in Loop: Header=BB20_94 Depth=1
	cmpl	$0, 96(%rcx)
	je	.LBB20_101
# %bb.96:                               #   in Loop: Header=BB20_94 Depth=1
	cmpl	$0, 192(%rcx)
	je	.LBB20_102
# %bb.97:                               #   in Loop: Header=BB20_94 Depth=1
	cmpl	$0, 288(%rcx)
	je	.LBB20_103
# %bb.98:                               #   in Loop: Header=BB20_94 Depth=1
	addq	$4, %r14
	addq	$384, %rcx                      # imm = 0x180
	cmpq	$128, %r14
	jne	.LBB20_94
	jmp	.LBB20_158
.LBB20_99:
	testl	%r14d, %r14d
	jns	.LBB20_144
# %bb.100:
	xorl	%eax, %eax
	jmp	.LBB20_158
.LBB20_101:
	incq	%r14
	jmp	.LBB20_104
.LBB20_102:
	addq	$2, %r14
	jmp	.LBB20_104
.LBB20_103:
	addq	$3, %r14
.LBB20_104:
	leaq	1(%rdi), %rax
	jmp	.LBB20_107
	.p2align	4
.LBB20_105:                             #   in Loop: Header=BB20_107 Depth=1
	movq	%rax, %rdi
.LBB20_106:                             #   in Loop: Header=BB20_107 Depth=1
	incq	%rax
.LBB20_107:                             # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB20_105
# %bb.108:                              #   in Loop: Header=BB20_107 Depth=1
	testl	%ecx, %ecx
	jne	.LBB20_106
# %bb.109:
	movzbl	(%rdi), %ecx
	movl	%r14d, %eax
	testb	%cl, %cl
	je	.LBB20_113
# %bb.110:
	leaq	(%rax,%rax,2), %rdx
	shlq	$5, %rdx
	leaq	fis(%rdx), %rsi
	xorl	%r8d, %r8d
	.p2align	4
.LBB20_111:                             # =>This Inner Loop Header: Depth=1
	movb	%cl, (%rsi,%r8)
	leaq	1(%r8), %rdx
	movzbl	1(%rdi,%r8), %ecx
	testb	%cl, %cl
	je	.LBB20_114
# %bb.112:                              #   in Loop: Header=BB20_111 Depth=1
	cmpq	$62, %r8
	movq	%rdx, %r8
	jb	.LBB20_111
	jmp	.LBB20_114
.LBB20_113:
	xorl	%edx, %edx
.LBB20_114:
	shlq	$5, %rax
	leaq	(%rax,%rax,2), %rcx
	movb	$0, fis(%rdx,%rcx)
	movl	$1, fis+88(%rax,%rax,2)
	pxor	%xmm0, %xmm0
	movdqa	%xmm0, fis+64(%rax,%rax,2)
	movq	$0, fis+80(%rax,%rax,2)
	movzbl	(%r15), %eax
.LBB20_115:
	movl	%r14d, %ecx
	cmpb	$119, %al
	jne	.LBB20_117
# %bb.116:
	leaq	(%rcx,%rcx,2), %rax
	shlq	$5, %rax
	movq	$0, fis+72(%rax)
.LBB20_117:
	shlq	$5, %rcx
	cmpq	$0, fis+80(%rcx,%rcx,2)
	jne	.LBB20_144
# %bb.118:
	leaq	(%rcx,%rcx,2), %r12
	addq	$fis, %r12
	movq	72(%r12), %rdx
	movq	heap(%rip), %rbx
	testq	%rbx, %rbx
	jne	.LBB20_141
# %bb.119:
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB20_122
# %bb.120:
	testb	$8, (%rax)
	je	.LBB20_122
# %bb.123:
	movl	20(%rax), %r8d
	testq	%r8, %r8
	je	.LBB20_122
# %bb.124:
	movl	24(%rax), %eax
	movl	%r8d, %ecx
	andl	$3, %ecx
	cmpl	$4, %r8d
	jae	.LBB20_127
# %bb.125:
	xorl	%esi, %esi
	xorl	%edi, %edi
	jmp	.LBB20_138
.LBB20_122:
	xorl	%edi, %edi
.LBB20_140:
	movl	$__bss_end, %ebx
	cmpq	$__bss_end, %rdi
	cmovaq	%rdi, %rbx
	addq	$4095, %rbx                     # imm = 0xFFF
	andq	$-4096, %rbx                    # imm = 0xF000
.LBB20_141:
	leaq	4096(%rdx), %r13
	leaq	4111(%rdx), %rax
	andq	$-16, %rax
	addq	%rbx, %rax
	movq	%rax, heap(%rip)
	testq	%rdx, %rdx
	je	.LBB20_143
# %bb.142:
	movq	64(%r12), %rsi
	movq	%rbx, %rdi
	callq	memcpy
.LBB20_143:
	movq	%rbx, 64(%r12)
	movq	%r13, 80(%r12)
.LBB20_144:
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	.p2align	4
.LBB20_145:                             # =>This Inner Loop Header: Depth=1
	cmpl	$0, man(%rcx)
	je	.LBB20_150
# %bb.146:                              #   in Loop: Header=BB20_145 Depth=1
	cmpl	$0, man+24(%rcx)
	je	.LBB20_151
# %bb.147:                              #   in Loop: Header=BB20_145 Depth=1
	cmpl	$0, man+48(%rcx)
	je	.LBB20_152
# %bb.148:                              #   in Loop: Header=BB20_145 Depth=1
	cmpl	$0, man+72(%rcx)
	je	.LBB20_153
# %bb.149:                              #   in Loop: Header=BB20_145 Depth=1
	addq	$96, %rcx
	cmpq	$768, %rcx                      # imm = 0x300
	jne	.LBB20_145
	jmp	.LBB20_158
.LBB20_150:
	leaq	man(%rcx), %rax
	jmp	.LBB20_154
.LBB20_151:
	leaq	man+24(%rcx), %rax
	jmp	.LBB20_154
.LBB20_152:
	leaq	man+48(%rcx), %rax
	jmp	.LBB20_154
.LBB20_153:
	leaq	man+72(%rcx), %rax
.LBB20_154:
	leal	1(%r14), %ecx
	movl	%ecx, (%rax)
	cmpb	$97, (%r15)
	jne	.LBB20_156
# %bb.155:
	movslq	%r14d, %rcx
	leaq	(%rcx,%rcx,2), %rcx
	shlq	$5, %rcx
	movq	fis+72(%rcx), %rcx
	jmp	.LBB20_157
.LBB20_156:
	xorl	%ecx, %ecx
.LBB20_157:
	movq	%rcx, 8(%rax)
	xorl	%ecx, %ecx
	cmpb	$114, (%r15)
	setne	%cl
	movl	%ecx, 16(%rax)
.LBB20_158:
	addq	$72, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB20_127:
	andl	$-4, %r8d
	xorl	%esi, %esi
	xorl	%edi, %edi
	jmp	.LBB20_129
	.p2align	4
.LBB20_128:                             #   in Loop: Header=BB20_129 Depth=1
	addq	$4, %rsi
	cmpq	%r8, %rsi
	je	.LBB20_137
.LBB20_129:                             # =>This Inner Loop Header: Depth=1
	leal	(,%rsi,4), %r9d
	andl	$-16, %r9d
	movl	4(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB20_131
# %bb.130:                              #   in Loop: Header=BB20_129 Depth=1
	movq	%r10, %rdi
.LBB20_131:                             #   in Loop: Header=BB20_129 Depth=1
	movl	20(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB20_133
# %bb.132:                              #   in Loop: Header=BB20_129 Depth=1
	movq	%r10, %rdi
.LBB20_133:                             #   in Loop: Header=BB20_129 Depth=1
	movl	36(%rax,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB20_135
# %bb.134:                              #   in Loop: Header=BB20_129 Depth=1
	movq	%r10, %rdi
.LBB20_135:                             #   in Loop: Header=BB20_129 Depth=1
	movl	52(%rax,%r9,4), %r9d
	cmpq	%r9, %rdi
	ja	.LBB20_128
# %bb.136:                              #   in Loop: Header=BB20_129 Depth=1
	movq	%r9, %rdi
	jmp	.LBB20_128
.LBB20_137:
	testq	%rcx, %rcx
	je	.LBB20_140
.LBB20_138:
	shlq	$2, %rsi
	.p2align	4
.LBB20_139:                             # =>This Inner Loop Header: Depth=1
	movq	%rdi, %r8
	movl	%esi, %edi
	andl	$-4, %edi
	movl	4(%rax,%rdi,4), %edi
	cmpq	%rdi, %r8
	cmovaq	%r8, %rdi
	addq	$4, %rsi
	decq	%rcx
	jne	.LBB20_139
	jmp	.LBB20_140
.Lfunc_end20:
	.size	fopen, .Lfunc_end20-fopen
                                        # -- End function
	.globl	fclose                          # -- Begin function fclose
	.p2align	4
	.type	fclose,@function
fclose:                                 # @fclose
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	testq	%rdi, %rdi
	je	.LBB21_2
# %bb.1:
	movl	$0, (%rdi)
.LBB21_2:
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end21:
	.size	fclose, .Lfunc_end21-fclose
                                        # -- End function
	.globl	fgetc                           # -- Begin function fgetc
	.p2align	4
	.type	fgetc,@function
fgetc:                                  # @fgetc
# %bb.0:
	movl	$-1, %eax
	testq	%rdi, %rdi
	je	.LBB22_4
# %bb.1:
	movslq	(%rdi), %rcx
	testq	%rcx, %rcx
	je	.LBB22_4
# %bb.2:
	shlq	$5, %rcx
	movq	8(%rdi), %rdx
	cmpq	fis-24(%rcx,%rcx,2), %rdx
	jae	.LBB22_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	leaq	(%rcx,%rcx,2), %rax
	addq	$fis, %rax
	movq	-32(%rax), %rax
	leaq	1(%rdx), %rcx
	movq	%rcx, 8(%rdi)
	movzbl	(%rax,%rdx), %eax
	popq	%rbp
.LBB22_4:
	retq
.Lfunc_end22:
	.size	fgetc, .Lfunc_end22-fgetc
                                        # -- End function
	.globl	fputc                           # -- Begin function fputc
	.p2align	4
	.type	fputc,@function
fputc:                                  # @fputc
# %bb.0:
	movl	$-1, %eax
	testq	%rsi, %rsi
	je	.LBB23_32
# %bb.1:
	movslq	(%rsi), %rdx
	testq	%rdx, %rdx
	je	.LBB23_32
# %bb.2:
	cmpl	$0, 16(%rsi)
	je	.LBB23_32
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r15
	pushq	%r14
	pushq	%r13
	pushq	%r12
	pushq	%rbx
	pushq	%rax
	shlq	$5, %rdx
	leaq	(%rdx,%rdx,2), %r14
	addq	$fis, %r14
	movq	8(%rsi), %rcx
	movq	fis-16(%rdx,%rdx,2), %rax
	cmpq	%rax, %rcx
	jae	.LBB23_5
# %bb.4:
	movq	-32(%r14), %rbx
	jmp	.LBB23_29
.LBB23_5:
	movq	%rsi, %r12
	movl	%edi, %r15d
	leaq	4096(,%rax,2), %r13
	addq	%rax, %rax
	movq	heap(%rip), %rbx
	testq	%rbx, %rbx
	jne	.LBB23_28
# %bb.6:
	movq	mb_info(%rip), %rcx
	testq	%rcx, %rcx
	je	.LBB23_9
# %bb.7:
	testb	$8, (%rcx)
	je	.LBB23_9
# %bb.10:
	movl	20(%rcx), %r8d
	testq	%r8, %r8
	je	.LBB23_9
# %bb.11:
	movl	24(%rcx), %ecx
	movl	%r8d, %edx
	andl	$3, %edx
	cmpl	$4, %r8d
	jae	.LBB23_14
# %bb.12:
	xorl	%esi, %esi
	xorl	%edi, %edi
	jmp	.LBB23_25
.LBB23_9:
	xorl	%edi, %edi
.LBB23_27:
	movl	$__bss_end, %ebx
	cmpq	$__bss_end, %rdi
	cmovaq	%rdi, %rbx
	addq	$4095, %rbx                     # imm = 0xFFF
	andq	$-4096, %rbx                    # imm = 0xF000
.LBB23_28:
	addq	$4111, %rax                     # imm = 0x100F
	andq	$-16, %rax
	addq	%rbx, %rax
	movq	%rax, heap(%rip)
	movq	-32(%r14), %rsi
	movq	-24(%r14), %rdx
	movq	%rbx, %rdi
	callq	memcpy
	movq	%rbx, -32(%r14)
	movq	%r13, -16(%r14)
	movq	%r12, %rsi
	movq	8(%r12), %rcx
	movl	%r15d, %edi
.LBB23_29:
	leaq	1(%rcx), %rax
	movq	%rax, 8(%rsi)
	movb	%dil, (%rbx,%rcx)
	movq	8(%rsi), %rax
	cmpq	-24(%r14), %rax
	jbe	.LBB23_31
# %bb.30:
	movq	%rax, -24(%r14)
.LBB23_31:
	movl	%edi, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
.LBB23_32:
	retq
.LBB23_14:
	andl	$-4, %r8d
	xorl	%esi, %esi
	xorl	%edi, %edi
	jmp	.LBB23_16
.LBB23_15:                              #   in Loop: Header=BB23_16 Depth=1
	addq	$4, %rsi
	cmpq	%r8, %rsi
	je	.LBB23_24
.LBB23_16:                              # =>This Inner Loop Header: Depth=1
	leal	(,%rsi,4), %r9d
	andl	$-16, %r9d
	movl	4(%rcx,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB23_18
# %bb.17:                               #   in Loop: Header=BB23_16 Depth=1
	movq	%r10, %rdi
.LBB23_18:                              #   in Loop: Header=BB23_16 Depth=1
	movl	20(%rcx,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB23_20
# %bb.19:                               #   in Loop: Header=BB23_16 Depth=1
	movq	%r10, %rdi
.LBB23_20:                              #   in Loop: Header=BB23_16 Depth=1
	movl	36(%rcx,%r9,4), %r10d
	cmpq	%r10, %rdi
	ja	.LBB23_22
# %bb.21:                               #   in Loop: Header=BB23_16 Depth=1
	movq	%r10, %rdi
.LBB23_22:                              #   in Loop: Header=BB23_16 Depth=1
	movl	52(%rcx,%r9,4), %r9d
	cmpq	%r9, %rdi
	ja	.LBB23_15
# %bb.23:                               #   in Loop: Header=BB23_16 Depth=1
	movq	%r9, %rdi
	jmp	.LBB23_15
.LBB23_24:
	testq	%rdx, %rdx
	je	.LBB23_27
.LBB23_25:
	shlq	$2, %rsi
	.p2align	4
.LBB23_26:                              # =>This Inner Loop Header: Depth=1
	movq	%rdi, %r8
	movl	%esi, %edi
	andl	$-4, %edi
	movl	4(%rcx,%rdi,4), %edi
	cmpq	%rdi, %r8
	cmovaq	%r8, %rdi
	addq	$4, %rsi
	decq	%rdx
	jne	.LBB23_26
	jmp	.LBB23_27
.Lfunc_end23:
	.size	fputc, .Lfunc_end23-fputc
                                        # -- End function
	.globl	remove                          # -- Begin function remove
	.p2align	4
	.type	remove,@function
remove:                                 # @remove
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	cmpb	$0, fis_gata(%rip)
	jne	.LBB24_13
# %bb.1:
	movb	$1, fis_gata(%rip)
	movq	mb_info(%rip), %rax
	testq	%rax, %rax
	je	.LBB24_13
# %bb.2:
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
	.p2align	4
.LBB24_12:                              #   in Loop: Header=BB24_5 Depth=1
	movq	%rsi, %r9
	shlq	$5, %r9
	leaq	(%r9,%r9,2), %r11
	movb	$0, fis(%r10,%r11)
	movl	(%rax,%r8), %r10d
	movq	%r10, fis+64(%r9,%r9,2)
	movl	4(%rax,%r8), %r8d
	subl	%r10d, %r8d
	movq	%r8, fis+72(%r9,%r9,2)
	movq	$0, fis+80(%r9,%r9,2)
	movl	$1, fis+88(%r9,%r9,2)
	incq	%rsi
	addq	$96, %rdx
	cmpq	%rcx, %rsi
	je	.LBB24_13
.LBB24_5:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB24_23 Depth 2
                                        #     Child Loop BB24_9 Depth 2
	movq	%rsi, %r8
	shlq	$4, %r8
	movl	8(%rax,%r8), %r9d
	testq	%r9, %r9
	je	.LBB24_6
# %bb.22:                               #   in Loop: Header=BB24_5 Depth=1
	movq	%r9, %r10
	jmp	.LBB24_23
	.p2align	4
.LBB24_25:                              #   in Loop: Header=BB24_23 Depth=2
	movq	%r10, %r9
.LBB24_23:                              #   Parent Loop BB24_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	incq	%r10
	movzbl	-1(%r10), %r11d
	cmpl	$47, %r11d
	je	.LBB24_25
# %bb.24:                               #   in Loop: Header=BB24_23 Depth=2
	testl	%r11d, %r11d
	jne	.LBB24_23
	jmp	.LBB24_7
	.p2align	4
.LBB24_6:                               #   in Loop: Header=BB24_5 Depth=1
	movl	$.L.str.20, %r9d
.LBB24_7:                               #   in Loop: Header=BB24_5 Depth=1
	movzbl	(%r9), %r11d
	xorl	%r10d, %r10d
	testb	%r11b, %r11b
	je	.LBB24_12
	.p2align	4
.LBB24_9:                               #   Parent Loop BB24_5 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	cmpb	$32, %r11b
	je	.LBB24_12
# %bb.10:                               #   in Loop: Header=BB24_9 Depth=2
	cmpq	$62, %r10
	ja	.LBB24_12
# %bb.11:                               #   in Loop: Header=BB24_9 Depth=2
	movb	%r11b, (%rdx,%r10)
	movzbl	1(%r9,%r10), %r11d
	incq	%r10
	testb	%r11b, %r11b
	jne	.LBB24_9
	jmp	.LBB24_12
.LBB24_13:
	leaq	1(%rdi), %rax
	jmp	.LBB24_14
	.p2align	4
.LBB24_26:                              #   in Loop: Header=BB24_14 Depth=1
	movq	%rax, %rdi
.LBB24_27:                              #   in Loop: Header=BB24_14 Depth=1
	incq	%rax
.LBB24_14:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rax), %ecx
	cmpl	$47, %ecx
	je	.LBB24_26
# %bb.15:                               #   in Loop: Header=BB24_14 Depth=1
	testl	%ecx, %ecx
	jne	.LBB24_27
# %bb.16:
	movl	$fis, %ecx
	xorl	%eax, %eax
	jmp	.LBB24_17
	.p2align	4
.LBB24_28:                              #   in Loop: Header=BB24_17 Depth=1
	testb	%r8b, %r8b
	je	.LBB24_32
.LBB24_29:                              #   in Loop: Header=BB24_17 Depth=1
	incq	%rax
	addq	$96, %rcx
	cmpq	$128, %rax
	je	.LBB24_30
.LBB24_17:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB24_19 Depth 2
	leaq	(%rax,%rax,2), %rdx
	shlq	$5, %rdx
	cmpl	$0, fis+88(%rdx)
	je	.LBB24_29
# %bb.18:                               #   in Loop: Header=BB24_17 Depth=1
	xorl	%edx, %edx
	.p2align	4
.LBB24_19:                              #   Parent Loop BB24_17 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%rcx,%rdx), %esi
	movzbl	(%rdi,%rdx), %r8d
	testb	$-33, %sil
	je	.LBB24_28
# %bb.20:                               #   in Loop: Header=BB24_19 Depth=2
	cmpb	%r8b, %sil
	jne	.LBB24_31
# %bb.21:                               #   in Loop: Header=BB24_19 Depth=2
	incq	%rdx
	jmp	.LBB24_19
	.p2align	4
.LBB24_31:                              #   in Loop: Header=BB24_17 Depth=1
	orb	%r8b, %sil
	jne	.LBB24_29
.LBB24_32:
	movl	%eax, %eax
	leaq	(%rax,%rax,2), %rax
	shlq	$5, %rax
	movl	$0, fis+88(%rax)
	xorl	%eax, %eax
	popq	%rbp
	retq
.LBB24_30:
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end24:
	.size	remove, .Lfunc_end24-remove
                                        # -- End function
	.globl	clock_gettime                   # -- Begin function clock_gettime
	.p2align	4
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
	jne	.LBB25_4
# %bb.1:
	#APP
	inb	$97, %al
	#NO_APP
	andb	$-4, %al
	incb	%al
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
	movl	%edx, %ecx
	movl	%eax, %edx
	.p2align	4
.LBB25_2:                               # =>This Inner Loop Header: Depth=1
	#APP
	inb	$97, %al
	#NO_APP
	testb	$32, %al
	je	.LBB25_2
# %bb.3:
	negl	%ecx
	shlq	$32, %rcx
	movl	%edx, %esi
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
.LBB25_4:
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
	je	.LBB25_5
# %bb.6:
	xorl	%edx, %edx
	divq	%rcx
	movq	%rax, %rcx
	jmp	.LBB25_7
.LBB25_5:
                                        # kill: def $eax killed $eax killed $rax
	xorl	%edx, %edx
	divl	%ecx
	movl	%eax, %ecx
.LBB25_7:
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
.Lfunc_end25:
	.size	clock_gettime, .Lfunc_end25-clock_gettime
                                        # -- End function
	.globl	socket                          # -- Begin function socket
	.p2align	4
	.type	socket,@function
socket:                                 # @socket
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end26:
	.size	socket, .Lfunc_end26-socket
                                        # -- End function
	.globl	setsockopt                      # -- Begin function setsockopt
	.p2align	4
	.type	setsockopt,@function
setsockopt:                             # @setsockopt
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end27:
	.size	setsockopt, .Lfunc_end27-setsockopt
                                        # -- End function
	.globl	bind                            # -- Begin function bind
	.p2align	4
	.type	bind,@function
bind:                                   # @bind
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end28:
	.size	bind, .Lfunc_end28-bind
                                        # -- End function
	.globl	listen                          # -- Begin function listen
	.p2align	4
	.type	listen,@function
listen:                                 # @listen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end29:
	.size	listen, .Lfunc_end29-listen
                                        # -- End function
	.globl	accept4                         # -- Begin function accept4
	.p2align	4
	.type	accept4,@function
accept4:                                # @accept4
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end30:
	.size	accept4, .Lfunc_end30-accept4
                                        # -- End function
	.globl	recv                            # -- Begin function recv
	.p2align	4
	.type	recv,@function
recv:                                   # @recv
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end31:
	.size	recv, .Lfunc_end31-recv
                                        # -- End function
	.globl	send                            # -- Begin function send
	.p2align	4
	.type	send,@function
send:                                   # @send
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	$-1, %rax
	popq	%rbp
	retq
.Lfunc_end32:
	.size	send, .Lfunc_end32-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4
.LBB33_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB33_1
.Lfunc_end33:
	.size	abort, .Lfunc_end33-abort
                                        # -- End function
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
	cmpl	$27, %edi
	jne	.LBB34_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	jmp	.LBB34_8
.LBB34_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB34_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB34_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB34_8
.LBB34_5:
	cmpl	$10, %ebx
	jne	.LBB34_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB34_7:
	movl	%ebx, %edi
	callq	metal_putc
.LBB34_8:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end34:
	.size	putchar, .Lfunc_end34-putchar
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
.Lfunc_end35:
	.size	fflush, .Lfunc_end35-fflush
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
	je	.LBB36_11
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	jmp	.LBB36_2
	.p2align	4
.LBB36_3:                               #   in Loop: Header=BB36_2 Depth=1
	movb	$1, skip_osc(%rip)
.LBB36_10:                              #   in Loop: Header=BB36_2 Depth=1
	movzbl	(%rbx), %r14d
	incq	%rbx
	testb	%r14b, %r14b
	je	.LBB36_11
.LBB36_2:                               # =>This Inner Loop Header: Depth=1
	cmpb	$27, %r14b
	je	.LBB36_3
# %bb.4:                                #   in Loop: Header=BB36_2 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_7
# %bb.5:                                #   in Loop: Header=BB36_2 Depth=1
	cmpb	$7, %r14b
	jne	.LBB36_10
# %bb.6:                                #   in Loop: Header=BB36_2 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB36_10
	.p2align	4
.LBB36_7:                               #   in Loop: Header=BB36_2 Depth=1
	cmpb	$10, %r14b
	jne	.LBB36_9
# %bb.8:                                #   in Loop: Header=BB36_2 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB36_9:                               #   in Loop: Header=BB36_2 Depth=1
	movsbl	%r14b, %edi
	callq	metal_putc
	jmp	.LBB36_10
.LBB36_11:
	cmpb	$0, skip_osc(%rip)
	jne	.LBB36_13
# %bb.12:
	movl	$13, %edi
	callq	metal_putc
	movl	$10, %edi
	callq	metal_putc
.LBB36_13:
	xorl	%eax, %eax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end36:
	.size	puts, .Lfunc_end36-puts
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
	subq	$24, %rsp
	movq	%rsi, %r12
	movq	%rdi, %r14
	movl	$0, outn(%rip)
	movl	$1, %r13d
	movq	%rsi, -64(%rbp)                 # 8-byte Spill
	jmp	.LBB37_1
	.p2align	4
.LBB37_4:                               #   in Loop: Header=BB37_1 Depth=1
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
.LBB37_1:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB37_13 Depth 2
                                        #     Child Loop BB37_17 Depth 2
                                        #     Child Loop BB37_30 Depth 2
                                        #     Child Loop BB37_36 Depth 2
                                        #     Child Loop BB37_115 Depth 2
                                        #     Child Loop BB37_120 Depth 2
                                        #     Child Loop BB37_125 Depth 2
                                        #     Child Loop BB37_138 Depth 2
                                        #     Child Loop BB37_108 Depth 2
                                        #     Child Loop BB37_86 Depth 2
	movzbl	(%r14), %ebx
	cmpl	$37, %ebx
	je	.LBB37_12
# %bb.2:                                #   in Loop: Header=BB37_1 Depth=1
	testl	%ebx, %ebx
	je	.LBB37_165
# %bb.3:                                #   in Loop: Header=BB37_1 Depth=1
	cmpb	$27, %bl
	je	.LBB37_4
# %bb.5:                                #   in Loop: Header=BB37_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_8
# %bb.6:                                #   in Loop: Header=BB37_1 Depth=1
	cmpb	$7, %bl
	jne	.LBB37_11
# %bb.7:                                #   in Loop: Header=BB37_1 Depth=1
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB37_1
	.p2align	4
.LBB37_12:                              #   in Loop: Header=BB37_1 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	movl	$291, %edi                      # imm = 0x123
	.p2align	4
.LBB37_13:                              #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %edx
	leal	-32(%rdx), %esi
	cmpl	$16, %esi
	ja	.LBB37_15
# %bb.14:                               #   in Loop: Header=BB37_13 Depth=2
	jmpq	*.LJTI37_0(,%rsi,8)
.LBB37_21:                              #   in Loop: Header=BB37_13 Depth=2
	incq	%r14
	jmp	.LBB37_13
.LBB37_20:                              #   in Loop: Header=BB37_13 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB37_13
.LBB37_18:                              #   in Loop: Header=BB37_13 Depth=2
	decq	%r14
	movl	$1, %ecx
	addq	$2, %r14
	jmp	.LBB37_13
.LBB37_19:                              #   in Loop: Header=BB37_13 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB37_13
	.p2align	4
.LBB37_22:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB37_24
# %bb.23:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB37_25
	.p2align	4
.LBB37_15:                              #   in Loop: Header=BB37_1 Depth=1
	leal	-48(%rdx), %esi
	decq	%r14
	xorl	%r15d, %r15d
	cmpb	$9, %sil
	ja	.LBB37_26
# %bb.16:                               #   in Loop: Header=BB37_1 Depth=1
	xorl	%r15d, %r15d
	.p2align	4
.LBB37_17:                              #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r15,%r15,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r15d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB37_17
	jmp	.LBB37_26
.LBB37_24:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB37_25:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%rdx), %edx
	movl	%edx, %r15d
	negl	%r15d
	cmovsl	%edx, %r15d
	testl	%edx, %edx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %edx
.LBB37_26:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %dl
	jne	.LBB37_35
# %bb.27:                               #   in Loop: Header=BB37_1 Depth=1
	movzbl	1(%r14), %edx
	cmpb	$42, %dl
	jne	.LBB37_28
# %bb.31:                               #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB37_33
# %bb.32:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB37_34
.LBB37_28:                              #   in Loop: Header=BB37_1 Depth=1
	incq	%r14
	leal	-48(%rdx), %esi
	xorl	%r8d, %r8d
	cmpb	$9, %sil
	ja	.LBB37_35
# %bb.29:                               #   in Loop: Header=BB37_1 Depth=1
	xorl	%r8d, %r8d
	.p2align	4
.LBB37_30:                              #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r8d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB37_30
	jmp	.LBB37_35
.LBB37_8:                               #   in Loop: Header=BB37_1 Depth=1
	cmpb	$10, %bl
	jne	.LBB37_10
# %bb.9:                                #   in Loop: Header=BB37_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB37_10:                              #   in Loop: Header=BB37_1 Depth=1
	movsbl	%bl, %edi
	callq	metal_putc
.LBB37_11:                              #   in Loop: Header=BB37_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB37_1
.LBB37_33:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB37_34:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%rdx), %r8d
	addq	$2, %r14
.LBB37_35:                              #   in Loop: Header=BB37_1 Depth=1
	xorl	%edx, %edx
	jmp	.LBB37_36
	.p2align	4
.LBB37_41:                              #   in Loop: Header=BB37_36 Depth=2
	incq	%r14
.LBB37_36:                              #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %esi
	cmpq	$122, %rsi
	ja	.LBB37_153
# %bb.37:                               #   in Loop: Header=BB37_36 Depth=2
	jmpq	*.LJTI37_1(,%rsi,8)
.LBB37_38:                              #   in Loop: Header=BB37_36 Depth=2
	addb	$-106, %sil
	rorb	%sil
	cmpb	$8, %sil
	ja	.LBB37_41
# %bb.39:                               #   in Loop: Header=BB37_36 Depth=2
	movzbl	%sil, %esi
	btl	%esi, %edi
	jae	.LBB37_41
# %bb.40:                               #   in Loop: Header=BB37_36 Depth=2
	incl	%edx
	jmp	.LBB37_41
.LBB37_145:                             #   in Loop: Header=BB37_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB37_147
# %bb.146:                              #   in Loop: Header=BB37_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB37_148
.LBB37_63:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB37_67
# %bb.64:                               #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB37_66
# %bb.65:                               #   in Loop: Header=BB37_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB37_71
.LBB37_141:                             #   in Loop: Header=BB37_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB37_143
# %bb.142:                              #   in Loop: Header=BB37_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB37_144
.LBB37_42:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %esi
	movq	%rcx, %r10
	testl	%edx, %edx
	je	.LBB37_46
# %bb.43:                               #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB37_45
# %bb.44:                               #   in Loop: Header=BB37_1 Depth=1
	movq	16(%r12), %rcx
	addq	%rsi, %rcx
	addl	$8, %esi
	movl	%esi, (%r12)
	movq	(%rcx), %r11
	jmp	.LBB37_50
.LBB37_147:                             #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB37_148:                             #   in Loop: Header=BB37_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB37_1
.LBB37_143:                             #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB37_144:                             #   in Loop: Header=BB37_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB37_1
.LBB37_111:                             #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	ja	.LBB37_113
# %bb.112:                              #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB37_114
.LBB37_153:                             #   in Loop: Header=BB37_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB37_155
# %bb.154:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB37_155:                             #   in Loop: Header=BB37_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	movsbl	(%r14), %r15d
	cmpl	$27, %r15d
	jne	.LBB37_157
# %bb.156:                              #   in Loop: Header=BB37_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB37_163
.LBB37_152:                             #   in Loop: Header=BB37_1 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB37_1
.LBB37_149:                             #   in Loop: Header=BB37_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB37_151
# %bb.150:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB37_151:                             #   in Loop: Header=BB37_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB37_1
.LBB37_51:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB37_55
# %bb.52:                               #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB37_54
# %bb.53:                               #   in Loop: Header=BB37_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB37_59
.LBB37_72:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB37_74
# %bb.73:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB37_75
.LBB37_80:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB37_82
# %bb.81:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB37_83
.LBB37_67:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB37_69
# %bb.68:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB37_70
.LBB37_46:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB37_48
# %bb.47:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rsi, %rcx
	addq	16(%r12), %rcx
	leal	8(%rsi), %edx
	movl	%edx, (%r12)
	jmp	.LBB37_49
.LBB37_66:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB37_71
.LBB37_45:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %r11
	jmp	.LBB37_50
.LBB37_113:                             #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB37_114:                             #   in Loop: Header=BB37_1 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.2, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4
.LBB37_115:                             #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %rbx
	incq	%r13
	cmpb	$0, (%rcx,%rbx)
	je	.LBB37_117
# %bb.116:                              #   in Loop: Header=BB37_115 Depth=2
	cmpq	%rax, %rbx
	jb	.LBB37_115
.LBB37_117:                             #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, -56(%rbp)                 # 8-byte Spill
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB37_118
.LBB37_123:                             #   in Loop: Header=BB37_1 Depth=1
	cmpq	$1, %r13
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jne	.LBB37_124
.LBB37_127:                             #   in Loop: Header=BB37_1 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %r12                 # 8-byte Reload
	je	.LBB37_128
# %bb.136:                              #   in Loop: Header=BB37_1 Depth=1
	incl	%r15d
	movl	%r15d, %eax
	leaq	1(%rbx), %rcx
	subl	%ecx, %eax
	testl	%eax, %eax
	movl	$1, %r13d
	jle	.LBB37_164
# %bb.137:                              #   in Loop: Header=BB37_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	subl	%ebx, %r15d
	jmp	.LBB37_138
	.p2align	4
.LBB37_140:                             #   in Loop: Header=BB37_138 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$1, %r15d
	jbe	.LBB37_164
.LBB37_138:                             #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB37_140
# %bb.139:                              #   in Loop: Header=BB37_138 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB37_140
.LBB37_124:                             #   in Loop: Header=BB37_1 Depth=1
	xorl	%r12d, %r12d
	jmp	.LBB37_125
	.p2align	4
.LBB37_126:                             #   in Loop: Header=BB37_125 Depth=2
	movb	$1, skip_osc(%rip)
.LBB37_135:                             #   in Loop: Header=BB37_125 Depth=2
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %rbx
	je	.LBB37_127
.LBB37_125:                             #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%rax,%r12), %r13d
	cmpl	$27, %r13d
	je	.LBB37_126
# %bb.129:                              #   in Loop: Header=BB37_125 Depth=2
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_132
# %bb.130:                              #   in Loop: Header=BB37_125 Depth=2
	cmpb	$7, %r13b
	jne	.LBB37_135
# %bb.131:                              #   in Loop: Header=BB37_125 Depth=2
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_135
	.p2align	4
.LBB37_132:                             #   in Loop: Header=BB37_125 Depth=2
	cmpb	$10, %r13b
	jne	.LBB37_134
# %bb.133:                              #   in Loop: Header=BB37_125 Depth=2
	movl	$13, %edi
	callq	metal_putc
.LBB37_134:                             #   in Loop: Header=BB37_125 Depth=2
	movl	%r13d, %edi
	callq	metal_putc
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jmp	.LBB37_135
.LBB37_157:                             #   in Loop: Header=BB37_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_160
# %bb.158:                              #   in Loop: Header=BB37_1 Depth=1
	cmpb	$7, %r15b
	jne	.LBB37_163
# %bb.159:                              #   in Loop: Header=BB37_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_163
.LBB37_74:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB37_75:                              #   in Loop: Header=BB37_1 Depth=1
	movq	(%rax), %r15
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_77
# %bb.76:                               #   in Loop: Header=BB37_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	jmp	.LBB37_79
.LBB37_77:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpb	$0, skip_osc(%rip)
	jne	.LBB37_79
# %bb.78:                               #   in Loop: Header=BB37_1 Depth=1
	movl	$120, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB37_79:                              #   in Loop: Header=BB37_1 Depth=1
	incl	%eax
	movl	%eax, outn(%rip)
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
	jmp	.LBB37_62
.LBB37_82:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB37_83:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%rax), %r13d
	testl	%r9d, %r9d
	je	.LBB37_84
# %bb.98:                               #   in Loop: Header=BB37_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB37_100
# %bb.99:                               #   in Loop: Header=BB37_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB37_106
.LBB37_69:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB37_70:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%rdx), %edi
.LBB37_71:                              #   in Loop: Header=BB37_1 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
	jmp	.LBB37_60
.LBB37_48:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
.LBB37_49:                              #   in Loop: Header=BB37_1 Depth=1
	movslq	(%rcx), %r11
.LBB37_50:                              #   in Loop: Header=BB37_1 Depth=1
	movq	%r11, %rdi
	negq	%rdi
	cmovsq	%r11, %rdi
	shrq	$63, %r11
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
	movl	%r15d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	%r10
	pushq	%r11
	jmp	.LBB37_61
.LBB37_118:                             #   in Loop: Header=BB37_1 Depth=1
	leal	1(%r15), %r12d
	movl	%r12d, %eax
	subl	%r13d, %eax
	testl	%eax, %eax
	jle	.LBB37_123
# %bb.119:                              #   in Loop: Header=BB37_1 Depth=1
	movzbl	skip_osc(%rip), %eax
	subl	%ebx, %r12d
	jmp	.LBB37_120
	.p2align	4
.LBB37_122:                             #   in Loop: Header=BB37_120 Depth=2
	incl	outn(%rip)
	decl	%r12d
	movl	%ecx, %eax
	cmpl	$1, %r12d
	jbe	.LBB37_123
.LBB37_120:                             #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB37_122
# %bb.121:                              #   in Loop: Header=BB37_120 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB37_122
.LBB37_128:                             #   in Loop: Header=BB37_1 Depth=1
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB37_1
.LBB37_55:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB37_57
# %bb.56:                               #   in Loop: Header=BB37_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB37_58
.LBB37_84:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$2, %r15d
	jl	.LBB37_89
# %bb.85:                               #   in Loop: Header=BB37_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	incl	%r15d
	jmp	.LBB37_86
	.p2align	4
.LBB37_88:                              #   in Loop: Header=BB37_86 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$2, %r15d
	jbe	.LBB37_89
.LBB37_86:                              #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB37_88
# %bb.87:                               #   in Loop: Header=BB37_86 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB37_88
.LBB37_89:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB37_91
# %bb.90:                               #   in Loop: Header=BB37_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB37_97
.LBB37_54:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB37_59
.LBB37_100:                             #   in Loop: Header=BB37_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_103
# %bb.101:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB37_106
# %bb.102:                              #   in Loop: Header=BB37_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_106
.LBB37_160:                             #   in Loop: Header=BB37_1 Depth=1
	cmpb	$10, %r15b
	jne	.LBB37_162
# %bb.161:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB37_162:                             #   in Loop: Header=BB37_1 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB37_163:                             #   in Loop: Header=BB37_1 Depth=1
	incl	%eax
	movl	%eax, outn(%rip)
	jmp	.LBB37_164
.LBB37_57:                              #   in Loop: Header=BB37_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB37_58:                              #   in Loop: Header=BB37_1 Depth=1
	movl	(%rdx), %edi
.LBB37_59:                              #   in Loop: Header=BB37_1 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
.LBB37_60:                              #   in Loop: Header=BB37_1 Depth=1
	movl	%r15d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB37_61:                              #   in Loop: Header=BB37_1 Depth=1
	pushq	%rax
.LBB37_62:                              #   in Loop: Header=BB37_1 Depth=1
	callq	unum
	addq	$32, %rsp
	incq	%r14
	jmp	.LBB37_1
.LBB37_91:                              #   in Loop: Header=BB37_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_94
# %bb.92:                               #   in Loop: Header=BB37_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB37_97
# %bb.93:                               #   in Loop: Header=BB37_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_97
.LBB37_103:                             #   in Loop: Header=BB37_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB37_105
# %bb.104:                              #   in Loop: Header=BB37_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB37_105:                             #   in Loop: Header=BB37_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB37_106:                             #   in Loop: Header=BB37_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpl	$2, %r15d
	movl	$1, %r13d
	jl	.LBB37_164
# %bb.107:                              #   in Loop: Header=BB37_1 Depth=1
	movzbl	skip_osc(%rip), %edx
	incl	%r15d
	jmp	.LBB37_108
	.p2align	4
.LBB37_110:                             #   in Loop: Header=BB37_108 Depth=2
	incl	%eax
	movl	%eax, outn(%rip)
	decl	%r15d
	movl	%ecx, %edx
	cmpl	$2, %r15d
	jbe	.LBB37_164
.LBB37_108:                             #   Parent Loop BB37_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %dl
	jne	.LBB37_110
# %bb.109:                              #   in Loop: Header=BB37_108 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	movl	outn(%rip), %eax
	jmp	.LBB37_110
.LBB37_164:                             #   in Loop: Header=BB37_1 Depth=1
	incq	%r14
	jmp	.LBB37_1
.LBB37_94:                              #   in Loop: Header=BB37_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB37_96
# %bb.95:                               #   in Loop: Header=BB37_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB37_96:                              #   in Loop: Header=BB37_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB37_97:                              #   in Loop: Header=BB37_1 Depth=1
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB37_1
.LBB37_165:
	movl	outn(%rip), %eax
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end37:
	.size	vprintf, .Lfunc_end37-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI37_0:
	.quad	.LBB37_21
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_21
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_22
	.quad	.LBB37_18
	.quad	.LBB37_15
	.quad	.LBB37_20
	.quad	.LBB37_15
	.quad	.LBB37_15
	.quad	.LBB37_19
.LJTI37_1:
	.quad	.LBB37_152
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_149
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_145
	.quad	.LBB37_141
	.quad	.LBB37_145
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_38
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_63
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_80
	.quad	.LBB37_42
	.quad	.LBB37_145
	.quad	.LBB37_141
	.quad	.LBB37_145
	.quad	.LBB37_38
	.quad	.LBB37_42
	.quad	.LBB37_38
	.quad	.LBB37_153
	.quad	.LBB37_38
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_72
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_111
	.quad	.LBB37_38
	.quad	.LBB37_51
	.quad	.LBB37_153
	.quad	.LBB37_153
	.quad	.LBB37_63
	.quad	.LBB37_153
	.quad	.LBB37_38
                                        # -- End function
	.text
	.p2align	4                               # -- Begin function oc
	.type	oc,@function
oc:                                     # @oc
# %bb.0:
	cmpl	$27, %edi
	jne	.LBB38_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB38_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB38_5
# %bb.3:
	cmpl	$7, %edi
	jne	.LBB38_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB38_5:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	cmpl	$10, %edi
	jne	.LBB38_7
# %bb.6:
	movl	%edi, %ebx
	movl	$13, %edi
	callq	metal_putc
	movl	%ebx, %edi
.LBB38_7:
	callq	metal_putc
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB38_8:
	incl	outn(%rip)
	retq
.Lfunc_end38:
	.size	oc, .Lfunc_end38-oc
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
	subq	$40, %rsp
	movl	%r9d, -48(%rbp)                 # 4-byte Spill
	movl	%r8d, %r14d
	movl	%ecx, %r13d
	movl	32(%rbp), %r8d
	testl	%edx, %edx
	movl	$.L.str.22, %eax
	movl	$.L.str.21, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	setne	%al
	testl	%r14d, %r14d
	sete	%dl
	orb	%al, %dl
	jne	.LBB39_2
# %bb.1:
	movb	$48, -80(%rbp)
	movl	$1, %r12d
	jmp	.LBB39_9
.LBB39_2:
	testq	%rdi, %rdi
	je	.LBB39_3
# %bb.4:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB39_5
	.p2align	4
.LBB39_7:                               #   in Loop: Header=BB39_5 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB39_8:                               #   in Loop: Header=BB39_5 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -80(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB39_9
.LBB39_5:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB39_7
# %bb.6:                                #   in Loop: Header=BB39_5 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB39_8
.LBB39_3:
	xorl	%r12d, %r12d
.LBB39_9:
	cmpl	%r14d, %r12d
	movl	%r14d, %r15d
	cmovgl	%r12d, %r15d
	movl	%r8d, %eax
	orl	24(%rbp), %eax
	addl	%r15d, %eax
	movl	%eax, -44(%rbp)                 # 4-byte Spill
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB39_16
# %bb.10:
	cmpl	$0, 16(%rbp)
	setne	%al
	testl	%r14d, %r14d
	sets	%cl
	testb	%al, %cl
	jne	.LBB39_16
# %bb.11:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB39_16
# %bb.12:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB39_13
	.p2align	4
.LBB39_15:                              #   in Loop: Header=BB39_13 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB39_16
.LBB39_13:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_15
# %bb.14:                               #   in Loop: Header=BB39_13 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_15
.LBB39_16:
	cmpl	$0, 24(%rbp)
	je	.LBB39_18
# %bb.17:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB39_22
.LBB39_21:
	callq	metal_putc
.LBB39_22:
	incl	outn(%rip)
.LBB39_23:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB39_31
# %bb.24:
	testl	%r14d, %r14d
	jns	.LBB39_31
# %bb.25:
	cmpl	$0, 16(%rbp)
	je	.LBB39_31
# %bb.26:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB39_31
# %bb.27:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB39_28
	.p2align	4
.LBB39_30:                              #   in Loop: Header=BB39_28 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB39_31
.LBB39_28:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_30
# %bb.29:                               #   in Loop: Header=BB39_28 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_30
.LBB39_31:
	subl	%r12d, %r15d
	jle	.LBB39_36
# %bb.32:
	movzbl	skip_osc(%rip), %eax
	incl	%r15d
	jmp	.LBB39_33
	.p2align	4
.LBB39_35:                              #   in Loop: Header=BB39_33 Depth=1
	incl	outn(%rip)
	decl	%r15d
	movl	%ecx, %eax
	cmpl	$1, %r15d
	jbe	.LBB39_36
.LBB39_33:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_35
# %bb.34:                               #   in Loop: Header=BB39_33 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_35
.LBB39_36:
	testl	%r12d, %r12d
	je	.LBB39_47
# %bb.37:
	movslq	%r12d, %r14
	jmp	.LBB39_38
	.p2align	4
.LBB39_39:                              #   in Loop: Header=BB39_38 Depth=1
	movb	$1, skip_osc(%rip)
.LBB39_46:                              #   in Loop: Header=BB39_38 Depth=1
	decq	%r14
	incl	outn(%rip)
	testq	%r14, %r14
	je	.LBB39_47
.LBB39_38:                              # =>This Inner Loop Header: Depth=1
	movsbl	-81(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB39_39
# %bb.40:                               #   in Loop: Header=BB39_38 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB39_43
# %bb.41:                               #   in Loop: Header=BB39_38 Depth=1
	cmpb	$7, %r15b
	jne	.LBB39_46
# %bb.42:                               #   in Loop: Header=BB39_38 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB39_46
	.p2align	4
.LBB39_43:                              #   in Loop: Header=BB39_38 Depth=1
	cmpb	$10, %r15b
	jne	.LBB39_45
# %bb.44:                               #   in Loop: Header=BB39_38 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB39_45:                              #   in Loop: Header=BB39_38 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB39_46
.LBB39_47:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	je	.LBB39_53
# %bb.48:
	subl	-44(%rbp), %r13d                # 4-byte Folded Reload
	jle	.LBB39_53
# %bb.49:
	movzbl	skip_osc(%rip), %eax
	incl	%r13d
	jmp	.LBB39_50
	.p2align	4
.LBB39_52:                              #   in Loop: Header=BB39_50 Depth=1
	incl	outn(%rip)
	decl	%r13d
	movl	%ecx, %eax
	cmpl	$1, %r13d
	jbe	.LBB39_53
.LBB39_50:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_52
# %bb.51:                               #   in Loop: Header=BB39_50 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_52
.LBB39_53:
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB39_18:
	cmpl	$0, 32(%rbp)
	je	.LBB39_23
# %bb.19:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB39_21
	jmp	.LBB39_22
.Lfunc_end39:
	.size	unum, .Lfunc_end39-unum
                                        # -- End function
	.p2align	4                               # -- Begin function pad
	.type	pad,@function
pad:                                    # @pad
# %bb.0:
	testl	%edi, %edi
	jle	.LBB40_6
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movl	%esi, %ebx
	movl	%edi, %r14d
	movzbl	skip_osc(%rip), %ecx
	incl	%r14d
	jmp	.LBB40_2
	.p2align	4
.LBB40_4:                               #   in Loop: Header=BB40_2 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%eax, %ecx
	cmpl	$1, %r14d
	jbe	.LBB40_5
.LBB40_2:                               # =>This Inner Loop Header: Depth=1
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB40_4
# %bb.3:                                #   in Loop: Header=BB40_2 Depth=1
	movl	%ebx, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB40_4
.LBB40_5:
	popq	%rbx
	popq	%r14
	popq	%rbp
.LBB40_6:
	retq
.Lfunc_end40:
	.size	pad, .Lfunc_end40-pad
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI41_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI41_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI41_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI41_1:
	.quad	0x4024000000000000              # double 10
.LCPI41_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI41_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI41_4:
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
	jp	.LBB41_135
# %bb.1:
	movl	%ecx, %r15d
	movl	%edx, %r11d
	movapd	.LCPI41_0(%rip), %xmm5          # xmm5 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm5
	maxsd	%xmm0, %xmm5
	testl	%edi, %edi
	movl	$6, %r9d
	cmovnsl	%edi, %r9d
	testl	%r8d, %r8d
	je	.LBB41_9
# %bb.2:
	cmpl	$1, %r9d
	movl	%r9d, %edi
	adcl	$0, %edi
	xorpd	%xmm1, %xmm1
	xorl	%esi, %esi
	ucomisd	%xmm1, %xmm0
	jne	.LBB41_3
	jnp	.LBB41_12
.LBB41_3:
	ucomisd	.LCPI41_1(%rip), %xmm5
	movapd	%xmm5, %xmm1
	jb	.LBB41_6
# %bb.4:
	xorl	%esi, %esi
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm5, %xmm1
	.p2align	4
.LBB41_5:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%esi
	ucomisd	%xmm2, %xmm1
	jae	.LBB41_5
.LBB41_6:
	movsd	.LCPI41_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB41_13
# %bb.7:
	movsd	.LCPI41_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_8:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%esi
	ucomisd	%xmm1, %xmm2
	ja	.LBB41_8
	jmp	.LBB41_13
.LBB41_9:
	testl	%r9d, %r9d
	je	.LBB41_21
# %bb.10:
	movl	%r9d, %eax
	andl	$7, %eax
	cmpl	$8, %r9d
	jae	.LBB41_22
# %bb.11:
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB41_25
.LBB41_12:
	movapd	%xmm5, %xmm1
.LBB41_13:
	cmpl	$-4, %esi
	setge	%al
	cmpl	%edi, %esi
	setl	%cl
	testb	%cl, %al
	je	.LBB41_17
# %bb.14:
	movl	%esi, %r8d
	notl	%r8d
	addl	%edi, %r8d
	testl	%r8d, %r8d
	jle	.LBB41_42
# %bb.15:
	movl	%edi, %ecx
	subl	%esi, %ecx
	addl	$-2, %ecx
	movl	%r8d, %eax
	andl	$7, %eax
	cmpl	$7, %ecx
	jae	.LBB41_44
# %bb.16:
	movl	%r11d, %r13d
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB41_47
.LBB41_17:
	leal	-1(%rdi), %ecx
	cmpl	$2, %r9d
	jb	.LBB41_20
# %bb.18:
	leal	-2(%rdi), %edx
	movl	%ecx, %eax
	andl	$7, %eax
	cmpl	$7, %edx
	jae	.LBB41_71
# %bb.19:
	movsd	.LCPI41_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB41_74
.LBB41_20:
	movsd	.LCPI41_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB41_76
.LBB41_21:
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB41_27
.LBB41_22:
	movl	%r9d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB41_23
# %bb.24:
	testl	%eax, %eax
	je	.LBB41_27
.LBB41_25:
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_26:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB41_26
.LBB41_27:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI41_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %rsi
	andq	%rcx, %rsi
	orq	%rax, %rsi
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rsi, %rcx
	.p2align	4
.LBB41_28:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB41_28
# %bb.29:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB41_31
# %bb.30:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB41_35
.LBB41_31:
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
.LBB41_32:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB41_32
# %bb.33:
	cmpq	%rcx, %r12
	jne	.LBB41_35
# %bb.34:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB41_37
.LBB41_35:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4
.LBB41_36:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB41_36
.LBB41_37:
	testl	%r9d, %r9d
	je	.LBB41_105
# %bb.38:
	movb	$46, -144(%rbp,%r12)
	cmpq	$57, %rcx
	ja	.LBB41_43
# %bb.39:
	movq	%rsi, %xmm1
	punpckldq	.LCPI41_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI41_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	movl	$1, %ecx
	movsd	.LCPI41_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_40:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%r9d, %ecx
	jae	.LBB41_105
# %bb.41:                               #   in Loop: Header=BB41_40 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB41_40
	jmp	.LBB41_105
.LBB41_42:
	movl	%r11d, %r13d
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB41_49
.LBB41_43:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB41_105
.LBB41_44:
	movl	%r8d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI41_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_45:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB41_45
# %bb.46:
	movl	%r11d, %r13d
	testl	%eax, %eax
	je	.LBB41_49
.LBB41_47:
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB41_48
.LBB41_49:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI41_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %r10
	andq	%rcx, %r10
	orq	%rax, %r10
	xorl	%r9d, %r9d
	movabsq	$-3689348814741910323, %r11     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%r10, %rcx
	.p2align	4
.LBB41_50:                              # =>This Inner Loop Header: Depth=1
	movq	%rcx, %rax
	mulq	%r11
	shrq	$3, %rdx
	leal	(%rdx,%rdx), %eax
	leal	(%rax,%rax,4), %eax
	movl	%ecx, %r14d
	subl	%eax, %r14d
	orb	$48, %r14b
	movb	%r14b, -192(%rbp,%r9)
	incq	%r9
	cmpq	$9, %rcx
	movq	%rdx, %rcx
	ja	.LBB41_50
# %bb.51:
	movslq	%r9d, %rcx
	cmpl	$32, %ecx
	jae	.LBB41_53
# %bb.52:
	movl	$2, %eax
	xorl	%r12d, %r12d
	jmp	.LBB41_57
.LBB41_53:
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
.LBB41_54:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB41_54
# %bb.55:
	cmpq	%r12, %r9
	jne	.LBB41_57
# %bb.56:
	orq	$1, %r12
	jmp	.LBB41_60
.LBB41_57:
	leaq	-192(%rbp), %rdx
	addq	%rcx, %rdx
	decq	%rdx
	leaq	(%r12,%rbp), %r11
	addq	$-144, %r11
	subq	%r9, %r12
	xorl	%ecx, %ecx
	.p2align	4
.LBB41_58:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rcx), %r14d
	movb	%r14b, (%r11)
	decq	%rcx
	incq	%r11
	cmpq	%rcx, %r12
	jne	.LBB41_58
# %bb.59:
	notq	%rcx
	addq	%rax, %rcx
	movq	%rcx, %r12
.LBB41_60:
	movl	%r13d, %r11d
	testl	%r8d, %r8d
	jle	.LBB41_68
# %bb.61:
	movq	%r10, %xmm1
	punpckldq	.LCPI41_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI41_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	xorl	%ecx, %ecx
	movsd	.LCPI41_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_62:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	leaq	1(%rcx), %rax
	movb	%dl, -80(%rbp,%rcx)
	cmpl	%eax, %r8d
	jbe	.LBB41_64
# %bb.63:                               #   in Loop: Header=BB41_62 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	cmpq	$29, %rcx
	movq	%rax, %rcx
	jb	.LBB41_62
.LBB41_64:
	subl	%esi, %edi
	addl	$-2, %edi
	cmpl	$29, %edi
	movl	$29, %ecx
	cmovbl	%edi, %ecx
	incl	%ecx
	.p2align	4
.LBB41_65:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rax)
	jne	.LBB41_69
# %bb.66:                               #   in Loop: Header=BB41_65 Depth=1
	decq	%rax
	decl	%ecx
	leal	1(%rax), %edx
	cmpl	$1, %edx
	jg	.LBB41_65
.LBB41_68:
	movl	%r9d, %r12d
	jmp	.LBB41_105
.LBB41_69:
	movb	$46, -144(%rbp,%r9)
	cmpl	$32, %ecx
	jae	.LBB41_88
# %bb.70:
	xorl	%edx, %edx
	jmp	.LBB41_91
.LBB41_71:
	movl	%ecx, %edx
	andl	$-8, %edx
	movsd	.LCPI41_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_72:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edx
	jne	.LBB41_72
# %bb.73:
	testl	%eax, %eax
	je	.LBB41_76
.LBB41_74:
	movsd	.LCPI41_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB41_75:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%eax
	jne	.LBB41_75
.LBB41_76:
	addsd	%xmm3, %xmm1
	movsd	.LCPI41_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %esi
	ucomisd	%xmm3, %xmm1
	jb	.LBB41_78
# %bb.77:
	divsd	%xmm3, %xmm1
.LBB41_78:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %eax
	movb	%al, -144(%rbp)
	movl	$1, %eax
	cmpl	$2, %r9d
	jb	.LBB41_102
# %bb.79:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB41_81
# %bb.80:
	xorl	%r8d, %r8d
	jmp	.LBB41_84
.LBB41_81:
	movl	%edx, %r9d
	andl	$2147483646, %r9d               # imm = 0x7FFFFFFE
	xorl	%r8d, %r8d
	.p2align	4
.LBB41_82:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB41_82
# %bb.83:
	testb	$1, %dl
	je	.LBB41_85
.LBB41_84:
	mulsd	.LCPI41_1(%rip), %xmm1
	cvttsd2si	%xmm1, %r9d
	addb	$48, %r9b
	movb	%r9b, -80(%rbp,%r8)
.LBB41_85:
	testl	%ecx, %ecx
	je	.LBB41_102
	.p2align	4
.LBB41_86:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rdx)
	jne	.LBB41_94
# %bb.87:                               #   in Loop: Header=BB41_86 Depth=1
	decq	%rdx
	decl	%edi
	cmpl	$1, %edi
	jg	.LBB41_86
	jmp	.LBB41_102
.LBB41_88:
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
.LBB41_89:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rcx
	jne	.LBB41_89
# %bb.90:
	cmpl	%esi, %edx
	je	.LBB41_105
.LBB41_91:
	leaq	(%rdx,%rbp), %rcx
	addq	$-80, %rcx
	subq	%rdx, %rax
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%edx, %edx
	.p2align	4
.LBB41_92:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx,%rdx), %edi
	movb	%dil, (%rsi,%rdx)
	incq	%rdx
	cmpq	%rdx, %rax
	jne	.LBB41_92
# %bb.93:
	addq	%rdx, %r12
	jmp	.LBB41_105
.LBB41_94:
	movb	$46, -143(%rbp)
	cmpl	$32, %edx
	jae	.LBB41_96
# %bb.95:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB41_99
.LBB41_96:
	movl	%edx, %ecx
	andl	$2147483616, %ecx               # imm = 0x7FFFFFE0
	leaq	2(%rcx), %rax
	xorl	%edi, %edi
	.p2align	4
.LBB41_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%rdi), %xmm2
	movapd	-64(%rbp,%rdi), %xmm1
	movupd	%xmm2, -142(%rbp,%rdi)
	movupd	%xmm1, -126(%rbp,%rdi)
	addq	$32, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB41_97
# %bb.98:
	cmpq	%rcx, %rdx
	je	.LBB41_102
.LBB41_99:
	leaq	(%rcx,%rbp), %rdi
	addq	$-80, %rdi
	subq	%rcx, %rdx
	leaq	(%rax,%rbp), %r8
	addq	$-144, %r8
	xorl	%ecx, %ecx
	.p2align	4
.LBB41_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rcx), %r9d
	movb	%r9b, (%r8,%rcx)
	incq	%rcx
	cmpq	%rcx, %rdx
	jne	.LBB41_100
# %bb.101:
	addq	%rcx, %rax
.LBB41_102:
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
	jb	.LBB41_104
# %bb.103:
	imulq	$1374389535, %rsi, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %eax
	movb	%dil, -144(%rbp,%rdx)
	movl	%eax, %edx
.LBB41_104:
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
.LBB41_105:
	xorpd	%xmm1, %xmm1
	ucomisd	%xmm0, %xmm1
	seta	%al
	testl	%r15d, %r15d
	setne	%cl
	orb	%al, %cl
	movzbl	%cl, %r13d
	addl	%r12d, %r13d
	movl	%r11d, -44(%rbp)                # 4-byte Spill
	testl	%r11d, %r11d
	je	.LBB41_130
.LBB41_106:
	xorpd	%xmm1, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	.LBB41_128
# %bb.107:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB41_109
.LBB41_108:
	callq	metal_putc
.LBB41_109:
	incl	outn(%rip)
.LBB41_110:
	testl	%r12d, %r12d
	jle	.LBB41_121
# %bb.111:
	movl	%r12d, %r12d
	xorl	%r14d, %r14d
	jmp	.LBB41_114
	.p2align	4
.LBB41_112:                             #   in Loop: Header=BB41_114 Depth=1
	movb	$1, skip_osc(%rip)
.LBB41_113:                             #   in Loop: Header=BB41_114 Depth=1
	incl	outn(%rip)
	incq	%r14
	cmpq	%r14, %r12
	je	.LBB41_121
.LBB41_114:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB41_112
# %bb.115:                              #   in Loop: Header=BB41_114 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB41_118
# %bb.116:                              #   in Loop: Header=BB41_114 Depth=1
	cmpb	$7, %r15b
	jne	.LBB41_113
# %bb.117:                              #   in Loop: Header=BB41_114 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB41_113
	.p2align	4
.LBB41_118:                             #   in Loop: Header=BB41_114 Depth=1
	cmpb	$10, %r15b
	jne	.LBB41_120
# %bb.119:                              #   in Loop: Header=BB41_114 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB41_120:                             #   in Loop: Header=BB41_114 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB41_113
.LBB41_121:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB41_127
# %bb.122:
	subl	%r13d, %ebx
	jle	.LBB41_127
# %bb.123:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB41_125
	.p2align	4
.LBB41_124:                             #   in Loop: Header=BB41_125 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB41_127
.LBB41_125:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB41_124
# %bb.126:                              #   in Loop: Header=BB41_125 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB41_124
.LBB41_127:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB41_128:
	testl	%r15d, %r15d
	je	.LBB41_110
# %bb.129:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB41_108
	jmp	.LBB41_109
.LBB41_130:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	jle	.LBB41_106
# %bb.131:
	movzbl	skip_osc(%rip), %eax
	incl	%r14d
	movapd	%xmm0, -160(%rbp)               # 16-byte Spill
	jmp	.LBB41_133
	.p2align	4
.LBB41_132:                             #   in Loop: Header=BB41_133 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%ecx, %eax
	cmpl	$1, %r14d
	jbe	.LBB41_106
.LBB41_133:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB41_132
# %bb.134:                              #   in Loop: Header=BB41_133 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movapd	-160(%rbp), %xmm0               # 16-byte Reload
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB41_132
.LBB41_135:
	addl	$-3, %ebx
	movl	%ebx, %edi
	movl	$32, %esi
	callq	pad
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
.Lfunc_end41:
	.size	fnum, .Lfunc_end41-fnum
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
	je	.LBB42_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB42_2:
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
.Lfunc_end42:
	.size	printf, .Lfunc_end42-printf
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fabs
.LCPI43_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.globl	fabs
	.p2align	4
	.type	fabs,@function
fabs:                                   # @fabs
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI43_0(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm1
	maxsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end43:
	.size	fabs, .Lfunc_end43-fabs
                                        # -- End function
	.globl	sqrt                            # -- Begin function sqrt
	.p2align	4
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
.Lfunc_end44:
	.size	sqrt, .Lfunc_end44-sqrt
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function floor
.LCPI45_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI45_1:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI45_2:
	.quad	0xbff0000000000000              # double -1
	.text
	.globl	floor
	.p2align	4
	.type	floor,@function
floor:                                  # @floor
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI45_0(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI45_1(%rip), %xmm1
	jae	.LBB45_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI45_2(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB45_2:
	popq	%rbp
	retq
.Lfunc_end45:
	.size	floor, .Lfunc_end45-floor
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function ceil
.LCPI46_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI46_1:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI46_2:
	.quad	0xbff0000000000000              # double -1
.LCPI46_3:
	.quad	0x3ff0000000000000              # double 1
	.text
	.globl	ceil
	.p2align	4
	.type	ceil,@function
ceil:                                   # @ceil
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI46_0(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI46_1(%rip), %xmm1
	movapd	%xmm0, %xmm2
	jae	.LBB46_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI46_2(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm1, %xmm2
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm3, %xmm2
.LBB46_2:
	movsd	.LCPI46_3(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm2, %xmm1
	cmpltsd	%xmm0, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm2, %xmm1
	orpd	%xmm3, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end46:
	.size	ceil, .Lfunc_end46-ceil
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function sin
.LCPI47_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI47_1:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI47_3:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI47_4:
	.quad	0xbff0000000000000              # double -1
.LCPI47_5:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI47_6:
	.quad	0xc060800000000000              # double -132
.LCPI47_7:
	.quad	0x3ff0000000000000              # double 1
.LCPI47_8:
	.quad	0xc056800000000000              # double -90
.LCPI47_9:
	.quad	0xc04c000000000000              # double -56
.LCPI47_10:
	.quad	0xc03e000000000000              # double -30
.LCPI47_11:
	.quad	0xc028000000000000              # double -12
.LCPI47_12:
	.quad	0xbfe0000000000000              # double -0.5
.LCPI47_14:
	.quad	0xc063800000000000              # double -156
.LCPI47_15:
	.quad	0xc05b800000000000              # double -110
.LCPI47_16:
	.quad	0xc052000000000000              # double -72
.LCPI47_17:
	.quad	0xc045000000000000              # double -42
.LCPI47_18:
	.quad	0xc034000000000000              # double -20
.LCPI47_19:
	.quad	0xc018000000000000              # double -6
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI47_2:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI47_13:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.text
	.globl	sin
	.p2align	4
	.type	sin,@function
sin:                                    # @sin
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	%xmm0, %xmm1
	divsd	.LCPI47_0(%rip), %xmm0
	addsd	.LCPI47_1(%rip), %xmm0
	movapd	.LCPI47_2(%rip), %xmm2          # xmm2 = [NaN,NaN]
	andpd	%xmm0, %xmm2
	ucomisd	.LCPI47_3(%rip), %xmm2
	jae	.LBB47_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%rax, %xmm2
	movsd	.LCPI47_4(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	cmpltsd	%xmm2, %xmm0
	andpd	%xmm0, %xmm3
	andnpd	%xmm2, %xmm0
	orpd	%xmm3, %xmm0
.LBB47_2:
	cvttsd2si	%xmm0, %rax
	mulsd	.LCPI47_5(%rip), %xmm0
	addsd	%xmm0, %xmm1
	andl	$3, %eax
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	jmpq	*.LJTI47_0(,%rax,8)
.LBB47_3:
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_14(%rip), %xmm3
	movsd	.LCPI47_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI47_15(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_16(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI47_17(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_18(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI47_19(%rip), %xmm0
	addsd	%xmm2, %xmm3
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB47_7
.LBB47_5:
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_14(%rip), %xmm3
	movsd	.LCPI47_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI47_15(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_16(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI47_17(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_18(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	divsd	.LCPI47_19(%rip), %xmm0
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	xorpd	.LCPI47_13(%rip), %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB47_7
.LBB47_6:
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_6(%rip), %xmm2
	movsd	.LCPI47_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_8(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_9(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_11(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	mulsd	.LCPI47_12(%rip), %xmm0
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	xorpd	.LCPI47_13(%rip), %xmm0
	movapd	%xmm0, %xmm1
.LBB47_7:
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB47_4:
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_6(%rip), %xmm2
	movsd	.LCPI47_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_8(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_9(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI47_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI47_11(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	mulsd	.LCPI47_12(%rip), %xmm0
	addsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end47:
	.size	sin, .Lfunc_end47-sin
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI47_0:
	.quad	.LBB47_3
	.quad	.LBB47_4
	.quad	.LBB47_5
	.quad	.LBB47_6
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function cos
.LCPI48_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	cos
	.p2align	4
	.type	cos,@function
cos:                                    # @cos
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	addsd	.LCPI48_0(%rip), %xmm0
	popq	%rbp
	jmp	sin                             # TAILCALL
.Lfunc_end48:
	.size	cos, .Lfunc_end48-cos
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tan
.LCPI49_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	tan
	.p2align	4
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
	addsd	.LCPI49_0(%rip), %xmm0
	callq	sin
	movsd	-16(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end49:
	.size	tan, .Lfunc_end49-tan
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
.LCPI50_6:
	.quad	0x4330000000000000              # double 4503599627370496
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
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI50_5:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.text
	.globl	exp
	.p2align	4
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
	ja	.LBB50_8
# %bb.3:
	movapd	%xmm4, %xmm0
	divsd	.LCPI50_3(%rip), %xmm0
	addsd	.LCPI50_4(%rip), %xmm0
	movapd	.LCPI50_5(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI50_6(%rip), %xmm1
	jae	.LBB50_5
# %bb.4:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI50_7(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB50_5:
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
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_13(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_14(%rip), %xmm3
	addsd	%xmm2, %xmm1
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
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_18(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_19(%rip), %xmm2
	addsd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_20(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI50_21(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_22(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI50_23(%rip), %xmm2         # xmm2 = [6.25E-2,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI50_24(%rip), %xmm3
	addsd	%xmm2, %xmm1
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
	movq	%rbx, %rax
	subq	$-1023, %rax                    # imm = 0xFC01
	jg	.LBB50_7
# %bb.6:
	movsd	.LCPI50_27(%rip), %xmm0         # xmm0 = [-7.0E+2,0.0E+0]
	movsd	%xmm4, -16(%rbp)                # 8-byte Spill
	callq	exp
	movsd	-16(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	mulsd	%xmm0, %xmm4
	addq	$2032, %rbx                     # imm = 0x7F0
	movq	%rbx, %rax
.LBB50_7:
	shlq	$52, %rax
	movq	%rax, %xmm0
	mulsd	%xmm4, %xmm0
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB50_8:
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
	.p2align	4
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
	addsd	%xmm2, %xmm3
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	divsd	.LCPI51_7(%rip), %xmm0
	movapd	%xmm1, %xmm4
	mulsd	%xmm2, %xmm4
	divsd	.LCPI51_8(%rip), %xmm2
	addsd	%xmm3, %xmm0
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	divsd	.LCPI51_9(%rip), %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	divsd	.LCPI51_10(%rip), %xmm0
	addsd	%xmm4, %xmm0
	movapd	%xmm1, %xmm4
	mulsd	%xmm2, %xmm4
	divsd	.LCPI51_11(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	unpcklpd	%xmm0, %xmm4                    # xmm4 = xmm4[0],xmm0[0]
	divpd	.LCPI51_12(%rip), %xmm4
	addsd	%xmm4, %xmm2
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm2, %xmm4
	mulsd	%xmm1, %xmm0
	movapd	%xmm1, %xmm3
	mulsd	%xmm0, %xmm3
	unpcklpd	%xmm3, %xmm0                    # xmm0 = xmm0[0],xmm3[0]
	divpd	.LCPI51_13(%rip), %xmm0
	addsd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	addsd	%xmm4, %xmm0
	mulsd	%xmm1, %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	unpcklpd	%xmm4, %xmm3                    # xmm3 = xmm3[0],xmm4[0]
	divpd	.LCPI51_14(%rip), %xmm3
	addsd	%xmm3, %xmm0
	unpckhpd	%xmm3, %xmm3                    # xmm3 = xmm3[1,1]
	mulsd	%xmm1, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	unpcklpd	%xmm2, %xmm4                    # xmm4 = xmm4[0],xmm2[0]
	divpd	.LCPI51_15(%rip), %xmm4
	addsd	%xmm0, %xmm3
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
	shrq	$52, %rax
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
	.p2align	4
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
	ucomisd	%xmm0, %xmm1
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
	.p2align	4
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
	ucomisd	.LCPI53_2(%rip), %xmm1
	jbe	.LBB53_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$32, %rsp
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
	addq	$32, %rsp
	popq	%rbp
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
	.p2align	4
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
	ucomisd	%xmm1, %xmm0
	jbe	.LBB54_5
# %bb.2:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$16, %rsp
	movapd	%xmm3, %xmm0
	divsd	%xmm1, %xmm0
	movsd	%xmm3, -8(%rbp)                 # 8-byte Spill
	callq	atan
	xorpd	%xmm1, %xmm1
	movsd	-8(%rbp), %xmm2                 # 8-byte Reload
                                        # xmm2 = mem[0],zero
	ucomisd	%xmm1, %xmm2
	leaq	16(%rsp), %rsp
	popq	%rbp
	jae	.LBB54_3
# %bb.4:
	addsd	.LCPI54_3(%rip), %xmm0
	retq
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
	retq
.LBB54_3:
	addsd	.LCPI54_2(%rip), %xmm0
	retq
.Lfunc_end54:
	.size	atan2, .Lfunc_end54-atan2
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function tri3s
.LCPI55_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI55_2:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI55_3:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI55_1:
	.quad	0x3e112e0be826d695              # double 1.0000000000000001E-9
.LCPI55_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI55_5:
	.quad	0x3ff0000000000000              # double 1
	.text
	.p2align	4
	.type	tri3s,@function
tri3s:                                  # @tri3s
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	subq	$24, %rsp
	movapd	%xmm5, %xmm9
	movapd	%xmm3, %xmm5
	subsd	%xmm0, %xmm5
	movapd	%xmm7, %xmm8
	subsd	%xmm1, %xmm8
	mulsd	%xmm5, %xmm8
	movapd	%xmm4, -32(%rbp)                # 16-byte Spill
	movapd	%xmm4, %xmm5
	subsd	%xmm1, %xmm5
	movapd	%xmm6, %xmm10
	subsd	%xmm0, %xmm10
	mulsd	%xmm5, %xmm10
	subsd	%xmm10, %xmm8
	movapd	.LCPI55_0(%rip), %xmm4          # xmm4 = [NaN,NaN]
	andpd	%xmm8, %xmm4
	movsd	.LCPI55_1(%rip), %xmm10         # xmm10 = [1.0000000000000001E-9,0.0E+0]
	ucomisd	%xmm4, %xmm10
	ja	.LBB55_12
# %bb.1:
	movapd	%xmm1, %xmm5
	movapd	-32(%rbp), %xmm4                # 16-byte Reload
	minsd	%xmm4, %xmm5
	minsd	%xmm7, %xmm5
	movapd	%xmm1, %xmm10
	maxsd	%xmm4, %xmm10
	maxsd	%xmm7, %xmm10
	cvttsd2si	%xmm5, %r9d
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
	jle	.LBB55_2
.LBB55_12:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB55_2:
	movsd	16(%rbp), %xmm4                 # xmm4 = mem[0],zero
	movapd	%xmm0, %xmm10
	maxsd	%xmm3, %xmm10
	maxsd	%xmm6, %xmm10
	movapd	%xmm0, %xmm11
	minsd	%xmm3, %xmm11
	minsd	%xmm6, %xmm11
	movslq	GW(%rip), %rdx
	leal	-1(%rdx), %r8d
	cvttsd2si	%xmm10, %r10d
	leal	1(%r10), %esi
	cmpl	%r10d, %r8d
	cmovlel	%r8d, %esi
	cvttsd2si	%xmm11, %r8d
	testl	%r8d, %r8d
	cmovgl	%r8d, %eax
	leal	1(%rsi), %r8d
	movl	%r9d, %r9d
	incl	%ecx
	movapd	-32(%rbp), %xmm5                # 16-byte Reload
	unpcklpd	%xmm7, %xmm5                    # xmm5 = xmm5[0],xmm7[0]
	movapd	%xmm5, -32(%rbp)                # 16-byte Spill
	unpcklpd	%xmm1, %xmm7                    # xmm7 = xmm7[0],xmm1[0]
	unpcklpd	%xmm6, %xmm3                    # xmm3 = xmm3[0],xmm6[0]
	unpcklpd	%xmm0, %xmm6                    # xmm6 = xmm6[0],xmm0[0]
	unpcklpd	%xmm8, %xmm8                    # xmm8 = xmm8[0,0]
	movq	%rdx, %r10
	imulq	%r9, %r10
	shlq	$2, %r10
	movq	GZ(%rip), %r11
	addq	%r10, %r11
	shlq	$2, %rdx
	addq	GP(%rip), %r10
	movsd	.LCPI55_4(%rip), %xmm10         # xmm10 = [5.0E-1,0.0E+0]
	movsd	.LCPI55_5(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	xorpd	%xmm12, %xmm12
	jmp	.LBB55_3
	.p2align	4
.LBB55_11:                              #   in Loop: Header=BB55_3 Depth=1
	incq	%r9
	addq	%rdx, %r11
	addq	%rdx, %r10
	cmpq	%rcx, %r9
	je	.LBB55_12
.LBB55_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB55_5 Depth 2
	cmpl	%esi, %eax
	jg	.LBB55_11
# %bb.4:                                #   in Loop: Header=BB55_3 Depth=1
	movq	%r9, %xmm1
	punpckldq	.LCPI55_2(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI55_3(%rip), %xmm1
	movapd	%xmm1, %xmm11
	unpckhpd	%xmm1, %xmm11                   # xmm11 = xmm11[1],xmm1[1]
	addsd	%xmm1, %xmm11
	addsd	%xmm10, %xmm11
	unpcklpd	%xmm11, %xmm11                  # xmm11 = xmm11[0,0]
	movapd	-32(%rbp), %xmm13               # 16-byte Reload
	subpd	%xmm11, %xmm13
	movapd	%xmm7, %xmm14
	subpd	%xmm11, %xmm14
	movq	%rax, %rbx
	jmp	.LBB55_5
	.p2align	4
.LBB55_10:                              #   in Loop: Header=BB55_5 Depth=2
	incq	%rbx
	cmpq	%rbx, %r8
	je	.LBB55_11
.LBB55_5:                               #   Parent Loop BB55_3 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	xorps	%xmm1, %xmm1
	cvtsi2sd	%ebx, %xmm1
	addsd	%xmm10, %xmm1
	unpcklpd	%xmm1, %xmm1                    # xmm1 = xmm1[0,0]
	movapd	%xmm3, %xmm15
	subpd	%xmm1, %xmm15
	mulpd	%xmm14, %xmm15
	movapd	%xmm6, %xmm11
	subpd	%xmm1, %xmm11
	mulpd	%xmm13, %xmm11
	subpd	%xmm11, %xmm15
	divpd	%xmm8, %xmm15
	ucomisd	%xmm15, %xmm12
	ja	.LBB55_10
# %bb.6:                                #   in Loop: Header=BB55_5 Depth=2
	movapd	%xmm15, %xmm1
	unpckhpd	%xmm15, %xmm1                   # xmm1 = xmm1[1],xmm15[1]
	ucomisd	%xmm1, %xmm12
	ja	.LBB55_10
# %bb.7:                                #   in Loop: Header=BB55_5 Depth=2
	movapd	%xmm0, %xmm11
	subsd	%xmm15, %xmm11
	subsd	%xmm1, %xmm11
	ucomisd	%xmm11, %xmm12
	ja	.LBB55_10
# %bb.8:                                #   in Loop: Header=BB55_5 Depth=2
	movapd	%xmm9, %xmm5
	mulsd	%xmm1, %xmm5
	mulsd	%xmm2, %xmm15
	addsd	%xmm5, %xmm15
	mulsd	%xmm4, %xmm11
	addsd	%xmm15, %xmm11
	xorps	%xmm1, %xmm1
	cvtsd2ss	%xmm11, %xmm1
	ucomiss	(%r11,%rbx,4), %xmm1
	jbe	.LBB55_10
# %bb.9:                                #   in Loop: Header=BB55_5 Depth=2
	movss	%xmm1, (%r11,%rbx,4)
	movl	%edi, (%r10,%rbx,4)
	jmp	.LBB55_10
.Lfunc_end55:
	.size	tri3s, .Lfunc_end55-tri3s
                                        # -- End function
	.type	heap,@object                    # @heap
	.local	heap
	.comm	heap,8,8
	.type	.L.str,@object                  # @.str
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str:
	.asciz	"/metal/ecran"
	.size	.L.str, 13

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
	.type	skip_osc,@object                # @skip_osc
	.local	skip_osc
	.comm	skip_osc,1,4
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str.2,@object                # @.str.2
.L.str.2:
	.asciz	"(null)"
	.size	.L.str.2, 7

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
	.quad	.L.str.3
	.quad	.L.str.4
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
	.quad	0
	.size	sageata.f, 144

	.type	.L.str.3,@object                # @.str.3
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.3:
	.asciz	"X"
	.size	.L.str.3, 2

	.type	.L.str.4,@object                # @.str.4
.L.str.4:
	.asciz	"XX"
	.size	.L.str.4, 3

	.type	.L.str.5,@object                # @.str.5
.L.str.5:
	.asciz	"XOX"
	.size	.L.str.5, 4

	.type	.L.str.6,@object                # @.str.6
.L.str.6:
	.asciz	"XOOX"
	.size	.L.str.6, 5

	.type	.L.str.7,@object                # @.str.7
.L.str.7:
	.asciz	"XOOOX"
	.size	.L.str.7, 6

	.type	.L.str.8,@object                # @.str.8
.L.str.8:
	.asciz	"XOOOOX"
	.size	.L.str.8, 7

	.type	.L.str.9,@object                # @.str.9
.L.str.9:
	.asciz	"XOOOOOX"
	.size	.L.str.9, 8

	.type	.L.str.10,@object               # @.str.10
.L.str.10:
	.asciz	"XOOOOOOX"
	.size	.L.str.10, 9

	.type	.L.str.11,@object               # @.str.11
.L.str.11:
	.asciz	"XOOOOOOOX"
	.size	.L.str.11, 10

	.type	.L.str.12,@object               # @.str.12
.L.str.12:
	.asciz	"XOOOOOOOOX"
	.size	.L.str.12, 11

	.type	.L.str.13,@object               # @.str.13
.L.str.13:
	.asciz	"XOOOOOXXXXX"
	.size	.L.str.13, 12

	.type	.L.str.14,@object               # @.str.14
.L.str.14:
	.asciz	"XOOXOOX"
	.size	.L.str.14, 8

	.type	.L.str.15,@object               # @.str.15
.L.str.15:
	.asciz	"XOX XOOX"
	.size	.L.str.15, 9

	.type	.L.str.16,@object               # @.str.16
.L.str.16:
	.asciz	"XX  XOOX"
	.size	.L.str.16, 9

	.type	.L.str.17,@object               # @.str.17
.L.str.17:
	.asciz	"X    XOOX"
	.size	.L.str.17, 10

	.type	.L.str.18,@object               # @.str.18
.L.str.18:
	.asciz	"     XOOX"
	.size	.L.str.18, 10

	.type	.L.str.19,@object               # @.str.19
.L.str.19:
	.asciz	"      XX"
	.size	.L.str.19, 9

	.type	fis_gata,@object                # @fis_gata
	.local	fis_gata
	.comm	fis_gata,1,4
	.type	.L.str.20,@object               # @.str.20
.L.str.20:
	.asciz	"modul"
	.size	.L.str.20, 6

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

	.type	.L.str.21,@object               # @.str.21
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.21:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.21, 17

	.type	.L.str.22,@object               # @.str.22
.L.str.22:
	.asciz	"0123456789abcdef"
	.size	.L.str.22, 17

	.ident	"clang version 22.1.8"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __bss_end
	.addrsig_sym fbhdr
	.addrsig_sym inbuf
	.addrsig_sym ceasbuf
	.addrsig_sym man
