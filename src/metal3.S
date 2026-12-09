/* metal3.S (= metal0 + rt3: printf, memorie, Ecran, Math si desenatorul GL; generat din rt3.c, mathm.c, gl.c) - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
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

/* ---- rt3 ---- */
	.file	"rt3all.c"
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
	pushq	%rbp
	movq	%rsp, %rbp
	movq	heap(%rip), %rcx
	movl	$__bss_end+4095, %eax
	andq	$-4096, %rax                    # imm = 0xF000
	testq	%rcx, %rcx
	cmovneq	%rcx, %rax
	addq	$15, %rdi
	andq	$-16, %rdi
	addq	%rax, %rdi
	movq	%rdi, heap(%rip)
	popq	%rbp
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
	movq	%rdi, %rcx
	imulq	%rsi, %rcx
	movq	heap(%rip), %rax
	movl	$__bss_end+4095, %edx
	andq	$-4096, %rdx                    # imm = 0xF000
	testq	%rax, %rax
	cmovneq	%rax, %rdx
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
	movq	heap(%rip), %rcx
	movl	$__bss_end+4095, %eax
	andq	$-4096, %rax                    # imm = 0xF000
	testq	%rcx, %rcx
	cmovneq	%rcx, %rax
	leaq	15(%rsi), %rcx
	andq	$-16, %rcx
	addq	%rax, %rcx
	movq	%rcx, heap(%rip)
	testq	%rdi, %rdi
	je	.LBB4_8
# %bb.1:
	cmpq	$fbhdr+32, %rax
	sete	%dl
	movq	lfb(%rip), %r8
	testq	%r8, %r8
	setne	%r9b
	andb	%dl, %r9b
	movq	%rax, %rdx
	cmpb	$1, %r9b
	jne	.LBB4_7
# %bb.2:
	cmpl	$3361863, (%rdi)                # imm = 0x334C47
	movq	%r8, %rdx
	jne	.LBB4_7
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movq	glpix(%rip), %rsi
	movq	%rax, %rbx
	testq	%rsi, %rsi
	je	.LBB4_5
# %bb.4:
	movq	glz(%rip), %rdx
	jmp	.LBB4_6
.LBB4_7:
	movq	%rsi, %rcx
	movq	%rdi, %rsi
	movq	%rdx, %rdi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
.LBB4_8:
	retq
.LBB4_5:
	leaq	3686400(%rcx), %rdx
	movq	%rcx, glpix(%rip)
	leaq	7372800(%rcx), %rax
	movq	%rax, heap(%rip)
	movq	%rdx, glz(%rip)
	movq	%rcx, %rsi
.LBB4_6:
	movl	$1280, %ecx                     # imm = 0x500
	movl	$720, %r8d                      # imm = 0x2D0
	callq	gl_deseneaza
	movq	lfb(%rip), %rdi
	movq	glpix(%rip), %rsi
	movl	$3686400, %ecx                  # imm = 0x384000
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movq	%rbx, %rax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end4:
	.size	realloc, .Lfunc_end4-realloc
                                        # -- End function
	.globl	memcpy                          # -- Begin function memcpy
	.p2align	4
	.type	memcpy,@function
memcpy:                                 # @memcpy
# %bb.0:
	movq	%rdi, %rax
	cmpq	$fbhdr+32, %rdi
	sete	%dil
	movq	lfb(%rip), %rcx
	testq	%rcx, %rcx
	setne	%r8b
	andb	%dil, %r8b
	cmpb	$1, %r8b
	jne	.LBB5_6
# %bb.1:
	cmpl	$3361863, (%rsi)                # imm = 0x334C47
	movq	%rcx, %rax
	jne	.LBB5_6
# %bb.2:
	movq	glpix(%rip), %rax
	testq	%rax, %rax
	je	.LBB5_4
# %bb.3:
	movq	glz(%rip), %rdx
	jmp	.LBB5_5
.LBB5_6:
	movq	%rax, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	retq
.LBB5_4:
	movq	heap(%rip), %rcx
	movl	$__bss_end+4095, %eax
	andq	$-4096, %rax                    # imm = 0xF000
	testq	%rcx, %rcx
	cmovneq	%rcx, %rax
	leaq	3686400(%rax), %rdx
	movq	%rax, glpix(%rip)
	leaq	7372800(%rax), %rcx
	movq	%rcx, heap(%rip)
	movq	%rdx, glz(%rip)
.LBB5_5:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rsi, %rdi
	movq	%rax, %rsi
	movl	$1280, %ecx                     # imm = 0x500
	movl	$720, %r8d                      # imm = 0x2D0
	callq	gl_deseneaza
	movq	lfb(%rip), %rdi
	movq	glpix(%rip), %rsi
	movl	$3686400, %ecx                  # imm = 0x384000
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movl	$fbhdr+32, %eax
	popq	%rbp
	retq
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
	jb	.LBB11_15
# %bb.3:
	cmpb	$46, -3(%rdi,%rcx)
	jne	.LBB11_15
# %bb.4:
	movzbl	-2(%rdi,%rcx), %eax
	cmpl	$105, %eax
	je	.LBB11_14
# %bb.5:
	cmpl	$102, %eax
	jne	.LBB11_15
# %bb.6:
	cmpb	$98, -1(%rdi,%rcx)
	jne	.LBB11_15
# %bb.7:
	movl	$3, %eax
	cmpq	$0, lfb(%rip)
	jne	.LBB11_16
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
# %bb.17:                               #   in Loop: Header=BB11_9 Depth=1
	incl	%edi
	addl	$-65536, %esi                   # imm = 0xFFFF0000
	addl	$65536, %r8d                    # imm = 0x10000
	movl	$-1, %eax
	cmpl	$256, %edi                      # imm = 0x100
	jne	.LBB11_9
	jmp	.LBB11_16
.LBB11_14:
	movl	$4, %eax
	cmpb	$110, -1(%rdi,%rcx)
	je	.LBB11_16
.LBB11_15:
	movl	$-1, %eax
.LBB11_16:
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
	je	.LBB11_15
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
	pushq	%rax
	movq	$0, -8(%rbp)
	movl	%edi, %eax
	imulq	$50, %rax, %rax
	.p2align	4
.LBB16_2:                               # =>This Inner Loop Header: Depth=1
	movq	-8(%rbp), %rcx
	cmpq	%rax, %rcx
	jae	.LBB16_3
# %bb.1:                                #   in Loop: Header=BB16_2 Depth=1
	incq	-8(%rbp)
	jmp	.LBB16_2
.LBB16_3:
	xorl	%eax, %eax
	addq	$8, %rsp
	popq	%rbp
	retq
.Lfunc_end16:
	.size	usleep, .Lfunc_end16-usleep
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function gl_deseneaza
.LCPI17_0:
	.quad	0x408f400000000000              # double 1000
.LCPI17_2:
	.quad	0x3d719799812dea11              # double 9.9999999999999998E-13
.LCPI17_4:
	.quad	0x3fef5c28f5c28f5c              # double 0.97999999999999998
.LCPI17_5:
	.quad	0x3ff0000000000000              # double 1
.LCPI17_6:
	.quad	0xbff0000000000000              # double -1
.LCPI17_7:
	.quad	0x8000000000000000              # double -0
.LCPI17_8:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI17_9:
	.quad	0x400921fb54442d11              # double 3.14159265358979
.LCPI17_10:
	.quad	0x3fe0c152382d7361              # double 0.52359877559829837
.LCPI17_11:
	.quad	0x4076800000000000              # double 360
.LCPI17_12:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI17_13:
	.quad	0x3fd6666666666666              # double 0.34999999999999998
.LCPI17_14:
	.quad	0x3feee147ae147ae2              # double 0.96500000000000008
.LCPI17_15:
	.quad	0x3fe999999999999a              # double 0.80000000000000004
.LCPI17_16:
	.quad	0x3fdccccccccccccd              # double 0.45000000000000001
.LCPI17_17:
	.quad	0x4008000000000000              # double 3
.LCPI17_20:
	.quad	0x406fe00000000000              # double 255
.LCPI17_22:
	.quad	0xbfa999999999999a              # double -0.050000000000000003
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI17_1:
	.quad	0x408f400000000000              # double 1000
	.quad	0x408f400000000000              # double 1000
.LCPI17_3:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI17_18:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI17_19:
	.quad	0x406fe00000000000              # double 255
	.quad	0x406fe00000000000              # double 255
.LCPI17_21:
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
	movl	8(%rdi), %eax
	movq	%rax, -200(%rbp)                # 8-byte Spill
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
	jle	.LBB17_7
# %bb.1:
	movl	%edi, %eax
	cmpl	$8, %edi
	jae	.LBB17_3
# %bb.2:
	xorl	%ecx, %ecx
	jmp	.LBB17_6
.LBB17_3:
	movl	%eax, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movd	%ebx, %xmm0
	pshufd	$0, %xmm0, %xmm0                # xmm0 = xmm0[0,0,0,0]
	xorl	%edi, %edi
	xorps	%xmm1, %xmm1
	.p2align	4
.LBB17_4:                               # =>This Inner Loop Header: Depth=1
	movdqu	%xmm0, (%rsi,%rdi,4)
	movdqu	%xmm0, 16(%rsi,%rdi,4)
	movups	%xmm1, (%rdx,%rdi,4)
	movups	%xmm1, 16(%rdx,%rdi,4)
	addq	$8, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB17_4
# %bb.5:
	cmpl	%eax, %ecx
	je	.LBB17_7
	.p2align	4
.LBB17_6:                               # =>This Inner Loop Header: Depth=1
	movl	%ebx, (%rsi,%rcx,4)
	movl	$0, (%rdx,%rcx,4)
	incq	%rcx
	cmpq	%rcx, %rax
	jne	.LBB17_6
.LBB17_7:
	xorps	%xmm0, %xmm0
	cvtsi2sdl	20(%r12), %xmm0
	movss	24(%r12), %xmm2                 # xmm2 = mem[0],zero,zero,zero
	movss	36(%r12), %xmm1                 # xmm1 = mem[0],zero,zero,zero
	unpcklps	%xmm2, %xmm1                    # xmm1 = xmm1[0],xmm2[0],xmm1[1],xmm2[1]
	cvtdq2pd	%xmm1, %xmm10
	movapd	.LCPI17_1(%rip), %xmm6          # xmm6 = [1.0E+3,1.0E+3]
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
	movsd	.LCPI17_2(%rip), %xmm9          # xmm9 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm2, %xmm9
	movapd	%xmm3, %xmm4
	divsd	%xmm2, %xmm4
	ja	.LBB17_9
# %bb.8:
	divsd	%xmm2, %xmm10
	divsd	%xmm2, %xmm1
.LBB17_9:
	cmpltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm5
	andnpd	%xmm4, %xmm5
	andpd	%xmm3, %xmm2
	orpd	%xmm5, %xmm2
	movsd	%xmm10, Cf.0(%rip)
	movsd	%xmm1, Cf.1(%rip)
	movlpd	%xmm2, Cf.2(%rip)
	movapd	.LCPI17_3(%rip), %xmm3          # xmm3 = [NaN,NaN]
	andpd	%xmm1, %xmm3
	movsd	.LCPI17_4(%rip), %xmm5          # xmm5 = [9.7999999999999998E-1,0.0E+0]
	ucomisd	%xmm5, %xmm3
	cmpltsd	%xmm3, %xmm5
	movsd	.LCPI17_5(%rip), %xmm8          # xmm8 = [1.0E+0,0.0E+0]
	andnpd	%xmm8, %xmm5
	xorpd	%xmm3, %xmm3
	ja	.LBB17_11
# %bb.10:
	xorpd	%xmm6, %xmm6
	jmp	.LBB17_12
.LBB17_11:
	movsd	.LCPI17_6(%rip), %xmm6          # xmm6 = [-1.0E+0,0.0E+0]
.LBB17_12:
	divsd	.LCPI17_0(%rip), %xmm0
	movapd	%xmm2, %xmm7
	mulsd	%xmm5, %xmm7
	movapd	%xmm1, %xmm4
	mulsd	%xmm6, %xmm4
	subsd	%xmm7, %xmm4
	mulsd	%xmm10, %xmm6
	mulsd	%xmm2, %xmm3
	subsd	%xmm6, %xmm3
	movsd	.LCPI17_7(%rip), %xmm6          # xmm6 = [-0.0E+0,0.0E+0]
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
	ja	.LBB17_14
# %bb.13:
	divsd	%xmm6, %xmm4
	divsd	%xmm6, %xmm3
.LBB17_14:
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
	movq	%rsi, -336(%rbp)                # 8-byte Spill
	jbe	.LBB17_16
# %bb.15:
	movsd	.LCPI17_10(%rip), %xmm0         # xmm0 = [5.2359877559829837E-1,0.0E+0]
	jmp	.LBB17_17
.LBB17_16:
	mulsd	.LCPI17_9(%rip), %xmm0
	divsd	.LCPI17_11(%rip), %xmm0
.LBB17_17:
	movsd	%xmm0, -192(%rbp)               # 8-byte Spill
	callq	sin
	movsd	%xmm0, -96(%rbp)                # 8-byte Spill
	movsd	-192(%rbp), %xmm0               # 8-byte Reload
                                        # xmm0 = mem[0],zero
	addsd	.LCPI17_12(%rip), %xmm0
	callq	sin
	movsd	.LCPI17_13(%rip), %xmm1         # xmm1 = [3.4999999999999998E-1,0.0E+0]
	movsd	.LCPI17_14(%rip), %xmm2         # xmm2 = [9.6500000000000008E-1,0.0E+0]
	#APP
	sqrtsd	%xmm2, %xmm3
	#NO_APP
	movsd	.LCPI17_2(%rip), %xmm2          # xmm2 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm3, %xmm2
	movsd	.LCPI17_15(%rip), %xmm2         # xmm2 = [8.0000000000000004E-1,0.0E+0]
	movl	%ebx, -204(%rbp)                # 4-byte Spill
	ja	.LBB17_19
# %bb.18:
	movapd	%xmm1, %xmm4
	divsd	%xmm3, %xmm4
	movapd	%xmm4, -288(%rbp)               # 16-byte Spill
	movapd	%xmm3, %xmm5
	divsd	%xmm3, %xmm2
	movsd	%xmm2, -168(%rbp)               # 8-byte Spill
	jmp	.LBB17_20
.LBB17_19:
	movsd	%xmm2, -168(%rbp)               # 8-byte Spill
	movapd	%xmm3, %xmm5
	movapd	%xmm1, -288(%rbp)               # 16-byte Spill
.LBB17_20:
	movsd	.LCPI17_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	movq	-200(%rbp), %rsi                # 8-byte Reload
	testl	%esi, %esi
	jle	.LBB17_53
# %bb.21:
	movl	84(%r12), %eax
	movzbl	%al, %ecx
	movzbl	%ah, %edx
	movsd	.LCPI17_0(%rip), %xmm6          # xmm6 = [1.0E+3,0.0E+0]
	xorps	%xmm2, %xmm2
	cvtsi2sdl	56(%r12), %xmm2
	divsd	%xmm6, %xmm2
	xorpd	%xmm3, %xmm3
	movapd	%xmm2, %xmm4
	xorps	%xmm7, %xmm7
	cvtsi2sdl	-68(%rbp), %xmm7        # 4-byte Folded Reload
	cmpnlesd	%xmm3, %xmm4
	andpd	%xmm4, %xmm2
	andnpd	%xmm1, %xmm4
	orpd	%xmm2, %xmm4
	movsd	.LCPI17_16(%rip), %xmm1         # xmm1 = [4.5000000000000001E-1,0.0E+0]
	mulsd	.LCPI17_8(%rip), %xmm7
	movsd	-96(%rbp), %xmm13               # 8-byte Reload
                                        # xmm13 = mem[0],zero
	divsd	%xmm0, %xmm13
	xorps	%xmm8, %xmm8
	cvtsi2sdl	48(%r12), %xmm8
	xorps	%xmm2, %xmm2
	cvtsi2sdl	64(%r12), %xmm2
	cvtsi2sdl	68(%r12), %xmm9
	cvtsi2sdl	72(%r12), %xmm10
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
	cmpltsd	.LCPI17_2(%rip), %xmm3
	movapd	%xmm3, %xmm2
	andnpd	%xmm0, %xmm2
	andpd	%xmm1, %xmm3
	orpd	%xmm2, %xmm3
	movapd	%xmm3, -736(%rbp)               # 16-byte Spill
	shrl	$16, %eax
	movzbl	%al, %eax
	xorps	%xmm1, %xmm1
	cvtsi2sdl	80(%r12), %xmm1
	xorps	%xmm2, %xmm2
	cvtsi2sdl	52(%r12), %xmm2
	divsd	%xmm6, %xmm1
	divsd	%xmm6, %xmm2
	movapd	%xmm5, -720(%rbp)               # 16-byte Spill
	subsd	%xmm5, %xmm12
	movapd	%xmm12, -704(%rbp)              # 16-byte Spill
	xorps	%xmm0, %xmm0
	cvtsi2sd	%ecx, %xmm0
	xorps	%xmm3, %xmm3
	cvtsi2sd	%edx, %xmm3
	mulsd	%xmm11, %xmm1
	movsd	%xmm1, -376(%rbp)               # 8-byte Spill
	unpcklpd	%xmm0, %xmm3                    # xmm3 = xmm3[0],xmm0[0]
	movapd	%xmm3, -688(%rbp)               # 16-byte Spill
	xorpd	%xmm0, %xmm0
	cmpltsd	%xmm2, %xmm0
	movapd	%xmm8, %xmm1
	cmpltsd	%xmm2, %xmm1
	andpd	%xmm0, %xmm1
	movd	%xmm1, %ebx
	movsd	%xmm8, -416(%rbp)               # 8-byte Spill
	subsd	%xmm8, %xmm2
	movsd	%xmm2, -368(%rbp)               # 8-byte Spill
	shrl	$16, %r13d
	xorps	%xmm5, %xmm5
	cvtsi2sdl	-52(%rbp), %xmm5        # 4-byte Folded Reload
	movl	%r14d, %ecx
	movzbl	%ch, %ecx
	mulsd	.LCPI17_8(%rip), %xmm5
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
	movl	$255, %edi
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
	movsd	%xmm7, -440(%rbp)               # 8-byte Spill
	movsd	%xmm5, -296(%rbp)               # 8-byte Spill
	movapd	%xmm6, -480(%rbp)               # 16-byte Spill
	movapd	%xmm8, -464(%rbp)               # 16-byte Spill
	movapd	%xmm9, -192(%rbp)               # 16-byte Spill
	movsd	%xmm14, -136(%rbp)              # 8-byte Spill
	movsd	%xmm15, -128(%rbp)              # 8-byte Spill
	movsd	%xmm10, -48(%rbp)               # 8-byte Spill
	movsd	%xmm13, -424(%rbp)              # 8-byte Spill
	jmp	.LBB17_24
	.p2align	4
.LBB17_22:                              #   in Loop: Header=BB17_24 Depth=1
	movsd	.LCPI17_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	movq	-200(%rbp), %rsi                # 8-byte Reload
	movl	$255, %edi
	xorpd	%xmm4, %xmm4
.LBB17_23:                              #   in Loop: Header=BB17_24 Depth=1
	incq	%r14
	cmpq	%rsi, %r14
	je	.LBB17_53
.LBB17_24:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB17_50 Depth 2
	leaq	(%r14,%r14,4), %rax
	cvtdq2pd	268(%r12,%rax,8), %xmm8
	movapd	.LCPI17_1(%rip), %xmm3          # xmm3 = [1.0E+3,1.0E+3]
	divpd	%xmm3, %xmm8
	xorps	%xmm5, %xmm5
	cvtsi2sdl	276(%r12,%rax,8), %xmm5
	divsd	.LCPI17_0(%rip), %xmm5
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
	movsd	.LCPI17_2(%rip), %xmm3          # xmm3 = [9.9999999999999998E-13,0.0E+0]
	ucomisd	%xmm5, %xmm3
	movapd	%xmm1, %xmm11
	divsd	%xmm5, %xmm11
	ja	.LBB17_26
# %bb.25:                               #   in Loop: Header=BB17_24 Depth=1
	divsd	%xmm5, %xmm14
	divsd	%xmm5, %xmm15
.LBB17_26:                              #   in Loop: Header=BB17_24 Depth=1
	movapd	.LCPI17_18(%rip), %xmm8         # xmm8 = [-0.0E+0,-0.0E+0]
	cmpltsd	%xmm3, %xmm5
	movapd	%xmm5, %xmm12
	andnpd	%xmm11, %xmm12
	andpd	%xmm1, %xmm5
	orpd	%xmm12, %xmm5
	movapd	-112(%rbp), %xmm12              # 16-byte Reload
	addsd	-160(%rbp), %xmm12              # 16-byte Folded Reload
	movapd	%xmm0, -224(%rbp)               # 16-byte Spill
	addsd	%xmm0, %xmm12
	movsd	.LCPI17_17(%rip), %xmm1         # xmm1 = [3.0E+0,0.0E+0]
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
	jbe	.LBB17_28
# %bb.27:                               #   in Loop: Header=BB17_24 Depth=1
	xorpd	%xmm8, %xmm15
	xorpd	%xmm8, %xmm5
.LBB17_28:                              #   in Loop: Header=BB17_24 Depth=1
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
	jbe	.LBB17_30
# %bb.29:                               #   in Loop: Header=BB17_24 Depth=1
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
	divpd	.LCPI17_19(%rip), %xmm3
	cvttpd2dq	%xmm3, %xmm3
	paddd	%xmm3, %xmm1
	mulsd	-360(%rbp), %xmm15              # 8-byte Folded Reload
	mulsd	%xmm5, %xmm15
	divsd	.LCPI17_20(%rip), %xmm15
	cvttsd2si	%xmm15, %ecx
	addl	%ecx, %eax
.LBB17_30:                              #   in Loop: Header=BB17_24 Depth=1
	movsd	-136(%rbp), %xmm14              # 8-byte Reload
                                        # xmm14 = mem[0],zero
	movsd	-128(%rbp), %xmm15              # 8-byte Reload
                                        # xmm15 = mem[0],zero
	movapd	-112(%rbp), %xmm4               # 16-byte Reload
	movdqa	.LCPI17_21(%rip), %xmm0         # xmm0 = [255,255,u,u]
	movdqa	%xmm0, %xmm3
	pcmpgtd	%xmm1, %xmm3
	pand	%xmm3, %xmm1
	pandn	%xmm0, %xmm3
	cmpl	$255, %eax
	cmovgel	%edi, %eax
	por	%xmm1, %xmm3
	pshufd	$85, %xmm3, %xmm1               # xmm1 = xmm3[1,1,1,1]
	pslld	$8, %xmm3
	pslld	$16, %xmm1
	por	%xmm3, %xmm1
	movd	%xmm1, %ecx
	orl	%eax, %ecx
	testb	$1, %bl
	pxor	%xmm1, %xmm1
	je	.LBB17_35
# %bb.31:                               #   in Loop: Header=BB17_24 Depth=1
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
	jae	.LBB17_35
# %bb.32:                               #   in Loop: Header=BB17_24 Depth=1
	movsd	.LCPI17_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	ucomisd	%xmm12, %xmm11
	movl	-204(%rbp), %r13d               # 4-byte Reload
	jae	.LBB17_36
# %bb.33:                               #   in Loop: Header=BB17_24 Depth=1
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
	jmp	.LBB17_36
	.p2align	4
.LBB17_35:                              #   in Loop: Header=BB17_24 Depth=1
	movl	%ecx, %r13d
.LBB17_36:                              #   in Loop: Header=BB17_24 Depth=1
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
	movsd	.LCPI17_22(%rip), %xmm0         # xmm0 = [-5.0000000000000003E-2,0.0E+0]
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
	jae	.LBB17_38
# %bb.37:                               #   in Loop: Header=BB17_24 Depth=1
	xorl	%eax, %eax
	ucomisd	%xmm4, %xmm5
	movl	$0, %r15d
	movapd	-224(%rbp), %xmm0               # 16-byte Reload
	jae	.LBB17_39
	jmp	.LBB17_40
	.p2align	4
.LBB17_38:                              #   in Loop: Header=BB17_24 Depth=1
	movapd	%xmm12, -672(%rbp)
	movsd	%xmm2, -656(%rbp)
	movl	$1, %eax
	ucomisd	%xmm4, %xmm5
	movl	$1, %r15d
	movapd	-224(%rbp), %xmm0               # 16-byte Reload
	jae	.LBB17_40
.LBB17_39:                              #   in Loop: Header=BB17_24 Depth=1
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
.LBB17_40:                              #   in Loop: Header=BB17_24 Depth=1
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
	addsd	.LCPI17_22(%rip), %xmm7
	ucomisd	%xmm4, %xmm5
	movsd	.LCPI17_5(%rip), %xmm12         # xmm12 = [1.0E+0,0.0E+0]
	jae	.LBB17_42
# %bb.41:                               #   in Loop: Header=BB17_24 Depth=1
	ucomisd	%xmm4, %xmm7
	movapd	-480(%rbp), %xmm6               # 16-byte Reload
	movapd	-464(%rbp), %xmm8               # 16-byte Reload
	jae	.LBB17_43
	jmp	.LBB17_44
	.p2align	4
.LBB17_42:                              #   in Loop: Header=BB17_24 Depth=1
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
	jae	.LBB17_44
.LBB17_43:                              #   in Loop: Header=BB17_24 Depth=1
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
.LBB17_44:                              #   in Loop: Header=BB17_24 Depth=1
	ucomisd	%xmm4, %xmm7
	jae	.LBB17_46
# %bb.45:                               #   in Loop: Header=BB17_24 Depth=1
	ucomisd	%xmm4, %xmm11
	movsd	-296(%rbp), %xmm5               # 8-byte Reload
                                        # xmm5 = mem[0],zero
	jae	.LBB17_47
	jmp	.LBB17_48
	.p2align	4
.LBB17_46:                              #   in Loop: Header=BB17_24 Depth=1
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
	jae	.LBB17_48
.LBB17_47:                              #   in Loop: Header=BB17_24 Depth=1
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
.LBB17_48:                              #   in Loop: Header=BB17_24 Depth=1
	cmpl	$3, %r15d
	movsd	-440(%rbp), %xmm3               # 8-byte Reload
                                        # xmm3 = mem[0],zero
	movsd	-424(%rbp), %xmm13              # 8-byte Reload
                                        # xmm13 = mem[0],zero
	jb	.LBB17_23
# %bb.49:                               #   in Loop: Header=BB17_24 Depth=1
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
.LBB17_50:                              #   Parent Loop BB17_24 Depth=1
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
	jne	.LBB17_50
# %bb.51:                               #   in Loop: Header=BB17_24 Depth=1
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
	jne	.LBB17_22
# %bb.52:                               #   in Loop: Header=BB17_24 Depth=1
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
	jmp	.LBB17_22
.LBB17_53:
	cmpl	$0, -304(%rbp)                  # 4-byte Folded Reload
	jle	.LBB17_71
# %bb.54:
	movslq	%esi, %rax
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
	movsd	.LCPI17_20(%rip), %xmm0         # xmm0 = [2.55E+2,0.0E+0]
	xorpd	%xmm1, %xmm1
	xorl	%ecx, %ecx
	jmp	.LBB17_56
	.p2align	4
.LBB17_55:                              #   in Loop: Header=BB17_56 Depth=1
	movq	-168(%rbp), %rcx                # 8-byte Reload
	incq	%rcx
	cmpq	-304(%rbp), %rcx                # 8-byte Folded Reload
	je	.LBB17_71
.LBB17_56:                              # =>This Loop Header: Depth=1
                                        #     Child Loop BB17_62 Depth 2
                                        #       Child Loop BB17_65 Depth 3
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
	je	.LBB17_55
# %bb.57:                               #   in Loop: Header=BB17_56 Depth=1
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
	jge	.LBB17_59
# %bb.58:                               #   in Loop: Header=BB17_56 Depth=1
	movl	%r10d, %ebx
	movl	%r9d, %r14d
	cmpl	-48(%rbp), %ecx                 # 4-byte Folded Reload
	jg	.LBB17_55
	jmp	.LBB17_60
	.p2align	4
.LBB17_59:                              #   in Loop: Header=BB17_56 Depth=1
	movl	%r8d, %ebx
	movl	%edi, %r14d
	movl	%r10d, %r8d
	movl	%r9d, %edi
	cmpl	-48(%rbp), %ecx                 # 4-byte Folded Reload
	jg	.LBB17_55
.LBB17_60:                              #   in Loop: Header=BB17_56 Depth=1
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
	jmp	.LBB17_62
	.p2align	4
.LBB17_61:                              #   in Loop: Header=BB17_62 Depth=2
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
	je	.LBB17_55
.LBB17_62:                              #   Parent Loop BB17_56 Depth=1
                                        # =>  This Loop Header: Depth=2
                                        #       Child Loop BB17_65 Depth 3
	movq	%r13, -96(%rbp)                 # 8-byte Spill
	movq	%rcx, -112(%rbp)                # 8-byte Spill
	movq	%rcx, %rax
	movq	%rdx, -64(%rbp)                 # 8-byte Spill
	movq	%rbx, -160(%rbp)                # 8-byte Spill
	movq	-136(%rbp), %r13                # 8-byte Reload
	movq	-256(%rbp), %rcx                # 8-byte Reload
	cmpl	%ecx, -272(%rbp)                # 4-byte Folded Reload
	jle	.LBB17_65
	jmp	.LBB17_61
	.p2align	4
.LBB17_63:                              #   in Loop: Header=BB17_65 Depth=3
	movl	%r10d, (%r14,%r13,4)
.LBB17_64:                              #   in Loop: Header=BB17_65 Depth=3
	incq	%r13
	addq	%r11, %rbx
	addq	%r8, %rdx
	addq	%rsi, %rax
	cmpq	%r13, %r9
	je	.LBB17_61
.LBB17_65:                              #   Parent Loop BB17_56 Depth=1
                                        #     Parent Loop BB17_62 Depth=2
                                        # =>    This Inner Loop Header: Depth=3
	testq	%rax, %rax
	js	.LBB17_64
# %bb.66:                               #   in Loop: Header=BB17_65 Depth=3
	testq	%rdx, %rdx
	js	.LBB17_64
# %bb.67:                               #   in Loop: Header=BB17_65 Depth=3
	testq	%rbx, %rbx
	js	.LBB17_64
# %bb.68:                               #   in Loop: Header=BB17_65 Depth=3
	movl	%r12d, %r10d
	cmpl	$253, %edi
	ja	.LBB17_63
# %bb.69:                               #   in Loop: Header=BB17_65 Depth=3
	ucomisd	%xmm5, %xmm1
	movl	(%r14,%r13,4), %ecx
	movl	%r12d, %r10d
	cmovael	%ecx, %r10d
	testb	$1, %r15b
	jne	.LBB17_63
# %bb.70:                               #   in Loop: Header=BB17_65 Depth=3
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
	jmp	.LBB17_63
.LBB17_71:
	addq	$712, %rsp                      # imm = 0x2C8
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end17:
	.size	gl_deseneaza, .Lfunc_end17-gl_deseneaza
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
	movq	%rdi, %rax
	cmpq	%rsi, %rdi
	jbe	.LBB18_1
# %bb.8:
	testq	%rdx, %rdx
	je	.LBB18_28
# %bb.9:
	leaq	(%rsi,%rdx), %rcx
	leaq	(%rax,%rdx), %rdi
	cmpq	$8, %rdx
	setb	%r8b
	movq	%rsi, %r9
	subq	%rax, %r9
	cmpq	$32, %r9
	setb	%r9b
	orb	%r8b, %r9b
	je	.LBB18_10
.LBB18_20:
	movq	%rdx, %r8
	jmp	.LBB18_21
.LBB18_1:
	cmpq	$fbhdr+32, %rax
	sete	%dil
	movq	lfb(%rip), %rcx
	testq	%rcx, %rcx
	setne	%r8b
	andb	%dil, %r8b
	cmpb	$1, %r8b
	jne	.LBB18_7
# %bb.2:
	cmpl	$3361863, (%rsi)                # imm = 0x334C47
	movq	%rcx, %rax
	jne	.LBB18_7
# %bb.3:
	movq	glpix(%rip), %rax
	testq	%rax, %rax
	je	.LBB18_5
# %bb.4:
	movq	glz(%rip), %rdx
	jmp	.LBB18_6
.LBB18_7:
	movq	%rax, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	jmp	.LBB18_28
.LBB18_10:
	cmpq	$32, %rdx
	jae	.LBB18_15
# %bb.11:
	xorl	%r9d, %r9d
	jmp	.LBB18_12
.LBB18_15:
	movq	%rdx, %r9
	andq	$-32, %r9
	movq	%r9, %r8
	negq	%r8
	leaq	(%rax,%rdx), %r10
	addq	$-16, %r10
	leaq	(%rsi,%rdx), %r11
	addq	$-16, %r11
	xorl	%ebx, %ebx
	.p2align	4
.LBB18_16:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r11,%rbx), %xmm0
	movups	(%r11,%rbx), %xmm1
	movups	%xmm1, (%r10,%rbx)
	movups	%xmm0, -16(%r10,%rbx)
	addq	$-32, %rbx
	cmpq	%rbx, %r8
	jne	.LBB18_16
# %bb.17:
	cmpq	%r9, %rdx
	je	.LBB18_28
# %bb.18:
	testb	$24, %dl
	je	.LBB18_19
.LBB18_12:
	movq	%rdx, %r10
	andq	$-8, %r10
	movq	%r10, %r11
	negq	%r11
	subq	%r10, %rcx
	subq	%r10, %rdi
	movl	%edx, %r8d
	andl	$7, %r8d
	negq	%r9
	leaq	(%rax,%rdx), %rbx
	addq	$-8, %rbx
	addq	%rdx, %rsi
	addq	$-8, %rsi
	.p2align	4
.LBB18_13:                              # =>This Inner Loop Header: Depth=1
	movq	(%rsi,%r9), %r14
	movq	%r14, (%rbx,%r9)
	addq	$-8, %r9
	cmpq	%r9, %r11
	jne	.LBB18_13
# %bb.14:
	cmpq	%r10, %rdx
	je	.LBB18_28
.LBB18_21:
	leaq	-1(%r8), %rdx
	movq	%r8, %rsi
	andq	$7, %rsi
	je	.LBB18_25
# %bb.22:
	xorl	%r9d, %r9d
	.p2align	4
.LBB18_23:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %r10d
	decq	%rcx
	movb	%r10b, -1(%rdi)
	decq	%rdi
	incq	%r9
	cmpq	%r9, %rsi
	jne	.LBB18_23
# %bb.24:
	subq	%r9, %r8
.LBB18_25:
	cmpq	$7, %rdx
	jb	.LBB18_28
# %bb.26:
	negq	%r8
	xorl	%edx, %edx
	.p2align	4
.LBB18_27:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx,%rdx), %esi
	movb	%sil, -1(%rdi,%rdx)
	movzbl	-2(%rcx,%rdx), %esi
	movb	%sil, -2(%rdi,%rdx)
	movzbl	-3(%rcx,%rdx), %esi
	movb	%sil, -3(%rdi,%rdx)
	movzbl	-4(%rcx,%rdx), %esi
	movb	%sil, -4(%rdi,%rdx)
	movzbl	-5(%rcx,%rdx), %esi
	movb	%sil, -5(%rdi,%rdx)
	movzbl	-6(%rcx,%rdx), %esi
	movb	%sil, -6(%rdi,%rdx)
	movzbl	-7(%rcx,%rdx), %esi
	movb	%sil, -7(%rdi,%rdx)
	movzbl	-8(%rcx,%rdx), %esi
	movb	%sil, -8(%rdi,%rdx)
	addq	$-8, %rdx
	cmpq	%rdx, %r8
	jne	.LBB18_27
	jmp	.LBB18_28
.LBB18_5:
	movq	heap(%rip), %rcx
	movl	$__bss_end+4095, %eax
	andq	$-4096, %rax                    # imm = 0xF000
	testq	%rcx, %rcx
	cmovneq	%rcx, %rax
	leaq	3686400(%rax), %rdx
	movq	%rax, glpix(%rip)
	leaq	7372800(%rax), %rcx
	movq	%rcx, heap(%rip)
	movq	%rdx, glz(%rip)
.LBB18_6:
	movq	%rsi, %rdi
	movq	%rax, %rsi
	movl	$1280, %ecx                     # imm = 0x500
	movl	$720, %r8d                      # imm = 0x2D0
	callq	gl_deseneaza
	movq	lfb(%rip), %rdi
	movq	glpix(%rip), %rsi
	movl	$3686400, %ecx                  # imm = 0x384000
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	movl	$fbhdr+32, %eax
.LBB18_28:
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB18_19:
	subq	%r9, %rcx
	subq	%r9, %rdi
	andl	$31, %edx
	jmp	.LBB18_20
.Lfunc_end18:
	.size	memmove, .Lfunc_end18-memmove
                                        # -- End function
	.globl	fopen                           # -- Begin function fopen
	.p2align	4
	.type	fopen,@function
fopen:                                  # @fopen
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end19:
	.size	fopen, .Lfunc_end19-fopen
                                        # -- End function
	.globl	fclose                          # -- Begin function fclose
	.p2align	4
	.type	fclose,@function
fclose:                                 # @fclose
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end20:
	.size	fclose, .Lfunc_end20-fclose
                                        # -- End function
	.globl	fgetc                           # -- Begin function fgetc
	.p2align	4
	.type	fgetc,@function
fgetc:                                  # @fgetc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end21:
	.size	fgetc, .Lfunc_end21-fgetc
                                        # -- End function
	.globl	fputc                           # -- Begin function fputc
	.p2align	4
	.type	fputc,@function
fputc:                                  # @fputc
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	%edi, %eax
	popq	%rbp
	retq
.Lfunc_end22:
	.size	fputc, .Lfunc_end22-fputc
                                        # -- End function
	.globl	remove                          # -- Begin function remove
	.p2align	4
	.type	remove,@function
remove:                                 # @remove
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movl	$-1, %eax
	popq	%rbp
	retq
.Lfunc_end23:
	.size	remove, .Lfunc_end23-remove
                                        # -- End function
	.globl	clock_gettime                   # -- Begin function clock_gettime
	.p2align	4
	.type	clock_gettime,@function
clock_gettime:                          # @clock_gettime
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	clock_gettime.n(%rip), %rdi
	leaq	1000000(%rdi), %rcx
	movabsq	$1237940039285380275, %rdx      # imm = 0x112E0BE826D694B3
	movq	%rcx, %rax
	imulq	%rdx
	movq	%rcx, clock_gettime.n(%rip)
	movq	%rdx, %rax
	shrq	$63, %rax
	sarq	$26, %rdx
	addq	%rax, %rdx
	movq	%rdx, (%rsi)
	imulq	$1000000000, %rdx, %rax         # imm = 0x3B9ACA00
	negq	%rax
	addq	%rdi, %rax
	addq	$1000000, %rax                  # imm = 0xF4240
	movq	%rax, 8(%rsi)
	xorl	%eax, %eax
	popq	%rbp
	retq
.Lfunc_end24:
	.size	clock_gettime, .Lfunc_end24-clock_gettime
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
.Lfunc_end25:
	.size	socket, .Lfunc_end25-socket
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
.Lfunc_end26:
	.size	setsockopt, .Lfunc_end26-setsockopt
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
.Lfunc_end27:
	.size	bind, .Lfunc_end27-bind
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
.Lfunc_end28:
	.size	listen, .Lfunc_end28-listen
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
.Lfunc_end29:
	.size	accept4, .Lfunc_end29-accept4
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
.Lfunc_end30:
	.size	recv, .Lfunc_end30-recv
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
.Lfunc_end31:
	.size	send, .Lfunc_end31-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4
.LBB32_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB32_1
.Lfunc_end32:
	.size	abort, .Lfunc_end32-abort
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
	jne	.LBB33_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	jmp	.LBB33_8
.LBB33_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB33_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB33_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB33_8
.LBB33_5:
	cmpl	$10, %ebx
	jne	.LBB33_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB33_7:
	movl	%ebx, %edi
	callq	metal_putc
.LBB33_8:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end33:
	.size	putchar, .Lfunc_end33-putchar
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
.Lfunc_end34:
	.size	fflush, .Lfunc_end34-fflush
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
	je	.LBB35_11
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	jmp	.LBB35_2
	.p2align	4
.LBB35_3:                               #   in Loop: Header=BB35_2 Depth=1
	movb	$1, skip_osc(%rip)
.LBB35_10:                              #   in Loop: Header=BB35_2 Depth=1
	movzbl	(%rbx), %r14d
	incq	%rbx
	testb	%r14b, %r14b
	je	.LBB35_11
.LBB35_2:                               # =>This Inner Loop Header: Depth=1
	cmpb	$27, %r14b
	je	.LBB35_3
# %bb.4:                                #   in Loop: Header=BB35_2 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_7
# %bb.5:                                #   in Loop: Header=BB35_2 Depth=1
	cmpb	$7, %r14b
	jne	.LBB35_10
# %bb.6:                                #   in Loop: Header=BB35_2 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB35_10
	.p2align	4
.LBB35_7:                               #   in Loop: Header=BB35_2 Depth=1
	cmpb	$10, %r14b
	jne	.LBB35_9
# %bb.8:                                #   in Loop: Header=BB35_2 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB35_9:                               #   in Loop: Header=BB35_2 Depth=1
	movsbl	%r14b, %edi
	callq	metal_putc
	jmp	.LBB35_10
.LBB35_11:
	cmpb	$0, skip_osc(%rip)
	jne	.LBB35_13
# %bb.12:
	movl	$13, %edi
	callq	metal_putc
	movl	$10, %edi
	callq	metal_putc
.LBB35_13:
	xorl	%eax, %eax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end35:
	.size	puts, .Lfunc_end35-puts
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
	jmp	.LBB36_1
	.p2align	4
.LBB36_4:                               #   in Loop: Header=BB36_1 Depth=1
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
.LBB36_1:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB36_13 Depth 2
                                        #     Child Loop BB36_17 Depth 2
                                        #     Child Loop BB36_30 Depth 2
                                        #     Child Loop BB36_36 Depth 2
                                        #     Child Loop BB36_115 Depth 2
                                        #     Child Loop BB36_120 Depth 2
                                        #     Child Loop BB36_125 Depth 2
                                        #     Child Loop BB36_138 Depth 2
                                        #     Child Loop BB36_108 Depth 2
                                        #     Child Loop BB36_86 Depth 2
	movzbl	(%r14), %ebx
	cmpl	$37, %ebx
	je	.LBB36_12
# %bb.2:                                #   in Loop: Header=BB36_1 Depth=1
	testl	%ebx, %ebx
	je	.LBB36_165
# %bb.3:                                #   in Loop: Header=BB36_1 Depth=1
	cmpb	$27, %bl
	je	.LBB36_4
# %bb.5:                                #   in Loop: Header=BB36_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_8
# %bb.6:                                #   in Loop: Header=BB36_1 Depth=1
	cmpb	$7, %bl
	jne	.LBB36_11
# %bb.7:                                #   in Loop: Header=BB36_1 Depth=1
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB36_1
	.p2align	4
.LBB36_12:                              #   in Loop: Header=BB36_1 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	movl	$291, %edi                      # imm = 0x123
	.p2align	4
.LBB36_13:                              #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %edx
	leal	-32(%rdx), %esi
	cmpl	$16, %esi
	ja	.LBB36_15
# %bb.14:                               #   in Loop: Header=BB36_13 Depth=2
	jmpq	*.LJTI36_0(,%rsi,8)
.LBB36_21:                              #   in Loop: Header=BB36_13 Depth=2
	incq	%r14
	jmp	.LBB36_13
.LBB36_20:                              #   in Loop: Header=BB36_13 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB36_13
.LBB36_18:                              #   in Loop: Header=BB36_13 Depth=2
	decq	%r14
	movl	$1, %ecx
	addq	$2, %r14
	jmp	.LBB36_13
.LBB36_19:                              #   in Loop: Header=BB36_13 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB36_13
	.p2align	4
.LBB36_22:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB36_24
# %bb.23:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB36_25
	.p2align	4
.LBB36_15:                              #   in Loop: Header=BB36_1 Depth=1
	leal	-48(%rdx), %esi
	decq	%r14
	xorl	%r15d, %r15d
	cmpb	$9, %sil
	ja	.LBB36_26
# %bb.16:                               #   in Loop: Header=BB36_1 Depth=1
	xorl	%r15d, %r15d
	.p2align	4
.LBB36_17:                              #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r15,%r15,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r15d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB36_17
	jmp	.LBB36_26
.LBB36_24:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB36_25:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%rdx), %edx
	movl	%edx, %r15d
	negl	%r15d
	cmovsl	%edx, %r15d
	testl	%edx, %edx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %edx
.LBB36_26:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %dl
	jne	.LBB36_35
# %bb.27:                               #   in Loop: Header=BB36_1 Depth=1
	movzbl	1(%r14), %edx
	cmpb	$42, %dl
	jne	.LBB36_28
# %bb.31:                               #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB36_33
# %bb.32:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB36_34
.LBB36_28:                              #   in Loop: Header=BB36_1 Depth=1
	incq	%r14
	leal	-48(%rdx), %esi
	xorl	%r8d, %r8d
	cmpb	$9, %sil
	ja	.LBB36_35
# %bb.29:                               #   in Loop: Header=BB36_1 Depth=1
	xorl	%r8d, %r8d
	.p2align	4
.LBB36_30:                              #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r8d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB36_30
	jmp	.LBB36_35
.LBB36_8:                               #   in Loop: Header=BB36_1 Depth=1
	cmpb	$10, %bl
	jne	.LBB36_10
# %bb.9:                                #   in Loop: Header=BB36_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB36_10:                              #   in Loop: Header=BB36_1 Depth=1
	movsbl	%bl, %edi
	callq	metal_putc
.LBB36_11:                              #   in Loop: Header=BB36_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB36_1
.LBB36_33:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB36_34:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%rdx), %r8d
	addq	$2, %r14
.LBB36_35:                              #   in Loop: Header=BB36_1 Depth=1
	xorl	%edx, %edx
	jmp	.LBB36_36
	.p2align	4
.LBB36_41:                              #   in Loop: Header=BB36_36 Depth=2
	incq	%r14
.LBB36_36:                              #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %esi
	cmpq	$122, %rsi
	ja	.LBB36_153
# %bb.37:                               #   in Loop: Header=BB36_36 Depth=2
	jmpq	*.LJTI36_1(,%rsi,8)
.LBB36_38:                              #   in Loop: Header=BB36_36 Depth=2
	addb	$-106, %sil
	rorb	%sil
	cmpb	$8, %sil
	ja	.LBB36_41
# %bb.39:                               #   in Loop: Header=BB36_36 Depth=2
	movzbl	%sil, %esi
	btl	%esi, %edi
	jae	.LBB36_41
# %bb.40:                               #   in Loop: Header=BB36_36 Depth=2
	incl	%edx
	jmp	.LBB36_41
.LBB36_145:                             #   in Loop: Header=BB36_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB36_147
# %bb.146:                              #   in Loop: Header=BB36_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB36_148
.LBB36_63:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB36_67
# %bb.64:                               #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB36_66
# %bb.65:                               #   in Loop: Header=BB36_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB36_71
.LBB36_141:                             #   in Loop: Header=BB36_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB36_143
# %bb.142:                              #   in Loop: Header=BB36_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB36_144
.LBB36_42:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %esi
	movq	%rcx, %r10
	testl	%edx, %edx
	je	.LBB36_46
# %bb.43:                               #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB36_45
# %bb.44:                               #   in Loop: Header=BB36_1 Depth=1
	movq	16(%r12), %rcx
	addq	%rsi, %rcx
	addl	$8, %esi
	movl	%esi, (%r12)
	movq	(%rcx), %r11
	jmp	.LBB36_50
.LBB36_147:                             #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB36_148:                             #   in Loop: Header=BB36_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB36_1
.LBB36_143:                             #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB36_144:                             #   in Loop: Header=BB36_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB36_1
.LBB36_111:                             #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	ja	.LBB36_113
# %bb.112:                              #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB36_114
.LBB36_153:                             #   in Loop: Header=BB36_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB36_155
# %bb.154:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB36_155:                             #   in Loop: Header=BB36_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	movsbl	(%r14), %r15d
	cmpl	$27, %r15d
	jne	.LBB36_157
# %bb.156:                              #   in Loop: Header=BB36_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB36_163
.LBB36_152:                             #   in Loop: Header=BB36_1 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB36_1
.LBB36_149:                             #   in Loop: Header=BB36_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB36_151
# %bb.150:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB36_151:                             #   in Loop: Header=BB36_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB36_1
.LBB36_51:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB36_55
# %bb.52:                               #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB36_54
# %bb.53:                               #   in Loop: Header=BB36_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB36_59
.LBB36_72:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB36_74
# %bb.73:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB36_75
.LBB36_80:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB36_82
# %bb.81:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB36_83
.LBB36_67:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB36_69
# %bb.68:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB36_70
.LBB36_46:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB36_48
# %bb.47:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rsi, %rcx
	addq	16(%r12), %rcx
	leal	8(%rsi), %edx
	movl	%edx, (%r12)
	jmp	.LBB36_49
.LBB36_66:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB36_71
.LBB36_45:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %r11
	jmp	.LBB36_50
.LBB36_113:                             #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB36_114:                             #   in Loop: Header=BB36_1 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.1, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4
.LBB36_115:                             #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %rbx
	incq	%r13
	cmpb	$0, (%rcx,%rbx)
	je	.LBB36_117
# %bb.116:                              #   in Loop: Header=BB36_115 Depth=2
	cmpq	%rax, %rbx
	jb	.LBB36_115
.LBB36_117:                             #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, -56(%rbp)                 # 8-byte Spill
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB36_118
.LBB36_123:                             #   in Loop: Header=BB36_1 Depth=1
	cmpq	$1, %r13
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jne	.LBB36_124
.LBB36_127:                             #   in Loop: Header=BB36_1 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %r12                 # 8-byte Reload
	je	.LBB36_128
# %bb.136:                              #   in Loop: Header=BB36_1 Depth=1
	incl	%r15d
	movl	%r15d, %eax
	leaq	1(%rbx), %rcx
	subl	%ecx, %eax
	testl	%eax, %eax
	movl	$1, %r13d
	jle	.LBB36_164
# %bb.137:                              #   in Loop: Header=BB36_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	subl	%ebx, %r15d
	jmp	.LBB36_138
	.p2align	4
.LBB36_140:                             #   in Loop: Header=BB36_138 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$1, %r15d
	jbe	.LBB36_164
.LBB36_138:                             #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB36_140
# %bb.139:                              #   in Loop: Header=BB36_138 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB36_140
.LBB36_124:                             #   in Loop: Header=BB36_1 Depth=1
	xorl	%r12d, %r12d
	jmp	.LBB36_125
	.p2align	4
.LBB36_126:                             #   in Loop: Header=BB36_125 Depth=2
	movb	$1, skip_osc(%rip)
.LBB36_135:                             #   in Loop: Header=BB36_125 Depth=2
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %rbx
	je	.LBB36_127
.LBB36_125:                             #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%rax,%r12), %r13d
	cmpl	$27, %r13d
	je	.LBB36_126
# %bb.129:                              #   in Loop: Header=BB36_125 Depth=2
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_132
# %bb.130:                              #   in Loop: Header=BB36_125 Depth=2
	cmpb	$7, %r13b
	jne	.LBB36_135
# %bb.131:                              #   in Loop: Header=BB36_125 Depth=2
	movb	$0, skip_osc(%rip)
	jmp	.LBB36_135
	.p2align	4
.LBB36_132:                             #   in Loop: Header=BB36_125 Depth=2
	cmpb	$10, %r13b
	jne	.LBB36_134
# %bb.133:                              #   in Loop: Header=BB36_125 Depth=2
	movl	$13, %edi
	callq	metal_putc
.LBB36_134:                             #   in Loop: Header=BB36_125 Depth=2
	movl	%r13d, %edi
	callq	metal_putc
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jmp	.LBB36_135
.LBB36_157:                             #   in Loop: Header=BB36_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_160
# %bb.158:                              #   in Loop: Header=BB36_1 Depth=1
	cmpb	$7, %r15b
	jne	.LBB36_163
# %bb.159:                              #   in Loop: Header=BB36_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB36_163
.LBB36_74:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB36_75:                              #   in Loop: Header=BB36_1 Depth=1
	movq	(%rax), %r15
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_77
# %bb.76:                               #   in Loop: Header=BB36_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	jmp	.LBB36_79
.LBB36_77:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpb	$0, skip_osc(%rip)
	jne	.LBB36_79
# %bb.78:                               #   in Loop: Header=BB36_1 Depth=1
	movl	$120, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB36_79:                              #   in Loop: Header=BB36_1 Depth=1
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
	jmp	.LBB36_62
.LBB36_82:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB36_83:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%rax), %r13d
	testl	%r9d, %r9d
	je	.LBB36_84
# %bb.98:                               #   in Loop: Header=BB36_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB36_100
# %bb.99:                               #   in Loop: Header=BB36_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB36_106
.LBB36_69:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB36_70:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%rdx), %edi
.LBB36_71:                              #   in Loop: Header=BB36_1 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
	jmp	.LBB36_60
.LBB36_48:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
.LBB36_49:                              #   in Loop: Header=BB36_1 Depth=1
	movslq	(%rcx), %r11
.LBB36_50:                              #   in Loop: Header=BB36_1 Depth=1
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
	jmp	.LBB36_61
.LBB36_118:                             #   in Loop: Header=BB36_1 Depth=1
	leal	1(%r15), %r12d
	movl	%r12d, %eax
	subl	%r13d, %eax
	testl	%eax, %eax
	jle	.LBB36_123
# %bb.119:                              #   in Loop: Header=BB36_1 Depth=1
	movzbl	skip_osc(%rip), %eax
	subl	%ebx, %r12d
	jmp	.LBB36_120
	.p2align	4
.LBB36_122:                             #   in Loop: Header=BB36_120 Depth=2
	incl	outn(%rip)
	decl	%r12d
	movl	%ecx, %eax
	cmpl	$1, %r12d
	jbe	.LBB36_123
.LBB36_120:                             #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB36_122
# %bb.121:                              #   in Loop: Header=BB36_120 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB36_122
.LBB36_128:                             #   in Loop: Header=BB36_1 Depth=1
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB36_1
.LBB36_55:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB36_57
# %bb.56:                               #   in Loop: Header=BB36_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB36_58
.LBB36_84:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$2, %r15d
	jl	.LBB36_89
# %bb.85:                               #   in Loop: Header=BB36_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	incl	%r15d
	jmp	.LBB36_86
	.p2align	4
.LBB36_88:                              #   in Loop: Header=BB36_86 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$2, %r15d
	jbe	.LBB36_89
.LBB36_86:                              #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB36_88
# %bb.87:                               #   in Loop: Header=BB36_86 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB36_88
.LBB36_89:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB36_91
# %bb.90:                               #   in Loop: Header=BB36_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB36_97
.LBB36_54:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB36_59
.LBB36_100:                             #   in Loop: Header=BB36_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_103
# %bb.101:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB36_106
# %bb.102:                              #   in Loop: Header=BB36_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB36_106
.LBB36_160:                             #   in Loop: Header=BB36_1 Depth=1
	cmpb	$10, %r15b
	jne	.LBB36_162
# %bb.161:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB36_162:                             #   in Loop: Header=BB36_1 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB36_163:                             #   in Loop: Header=BB36_1 Depth=1
	incl	%eax
	movl	%eax, outn(%rip)
	jmp	.LBB36_164
.LBB36_57:                              #   in Loop: Header=BB36_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB36_58:                              #   in Loop: Header=BB36_1 Depth=1
	movl	(%rdx), %edi
.LBB36_59:                              #   in Loop: Header=BB36_1 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
.LBB36_60:                              #   in Loop: Header=BB36_1 Depth=1
	movl	%r15d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB36_61:                              #   in Loop: Header=BB36_1 Depth=1
	pushq	%rax
.LBB36_62:                              #   in Loop: Header=BB36_1 Depth=1
	callq	unum
	addq	$32, %rsp
	incq	%r14
	jmp	.LBB36_1
.LBB36_91:                              #   in Loop: Header=BB36_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_94
# %bb.92:                               #   in Loop: Header=BB36_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB36_97
# %bb.93:                               #   in Loop: Header=BB36_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB36_97
.LBB36_103:                             #   in Loop: Header=BB36_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB36_105
# %bb.104:                              #   in Loop: Header=BB36_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB36_105:                             #   in Loop: Header=BB36_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB36_106:                             #   in Loop: Header=BB36_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpl	$2, %r15d
	movl	$1, %r13d
	jl	.LBB36_164
# %bb.107:                              #   in Loop: Header=BB36_1 Depth=1
	movzbl	skip_osc(%rip), %edx
	incl	%r15d
	jmp	.LBB36_108
	.p2align	4
.LBB36_110:                             #   in Loop: Header=BB36_108 Depth=2
	incl	%eax
	movl	%eax, outn(%rip)
	decl	%r15d
	movl	%ecx, %edx
	cmpl	$2, %r15d
	jbe	.LBB36_164
.LBB36_108:                             #   Parent Loop BB36_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %dl
	jne	.LBB36_110
# %bb.109:                              #   in Loop: Header=BB36_108 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	movl	outn(%rip), %eax
	jmp	.LBB36_110
.LBB36_164:                             #   in Loop: Header=BB36_1 Depth=1
	incq	%r14
	jmp	.LBB36_1
.LBB36_94:                              #   in Loop: Header=BB36_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB36_96
# %bb.95:                               #   in Loop: Header=BB36_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB36_96:                              #   in Loop: Header=BB36_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB36_97:                              #   in Loop: Header=BB36_1 Depth=1
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB36_1
.LBB36_165:
	movl	outn(%rip), %eax
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end36:
	.size	vprintf, .Lfunc_end36-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI36_0:
	.quad	.LBB36_21
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_21
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_22
	.quad	.LBB36_18
	.quad	.LBB36_15
	.quad	.LBB36_20
	.quad	.LBB36_15
	.quad	.LBB36_15
	.quad	.LBB36_19
.LJTI36_1:
	.quad	.LBB36_152
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_149
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_145
	.quad	.LBB36_141
	.quad	.LBB36_145
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_38
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_63
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_80
	.quad	.LBB36_42
	.quad	.LBB36_145
	.quad	.LBB36_141
	.quad	.LBB36_145
	.quad	.LBB36_38
	.quad	.LBB36_42
	.quad	.LBB36_38
	.quad	.LBB36_153
	.quad	.LBB36_38
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_72
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_111
	.quad	.LBB36_38
	.quad	.LBB36_51
	.quad	.LBB36_153
	.quad	.LBB36_153
	.quad	.LBB36_63
	.quad	.LBB36_153
	.quad	.LBB36_38
                                        # -- End function
	.text
	.p2align	4                               # -- Begin function oc
	.type	oc,@function
oc:                                     # @oc
# %bb.0:
	cmpl	$27, %edi
	jne	.LBB37_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB37_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_5
# %bb.3:
	cmpl	$7, %edi
	jne	.LBB37_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB37_5:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	cmpl	$10, %edi
	jne	.LBB37_7
# %bb.6:
	movl	%edi, %ebx
	movl	$13, %edi
	callq	metal_putc
	movl	%ebx, %edi
.LBB37_7:
	callq	metal_putc
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB37_8:
	incl	outn(%rip)
	retq
.Lfunc_end37:
	.size	oc, .Lfunc_end37-oc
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
	movl	$.L.str.3, %eax
	movl	$.L.str.2, %ecx
	cmoveq	%rax, %rcx
	testq	%rdi, %rdi
	setne	%al
	testl	%r14d, %r14d
	sete	%dl
	orb	%al, %dl
	jne	.LBB38_2
# %bb.1:
	movb	$48, -80(%rbp)
	movl	$1, %r12d
	jmp	.LBB38_9
.LBB38_2:
	testq	%rdi, %rdi
	je	.LBB38_3
# %bb.4:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB38_5
	.p2align	4
.LBB38_7:                               #   in Loop: Header=BB38_5 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB38_8:                               #   in Loop: Header=BB38_5 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -80(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB38_9
.LBB38_5:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB38_7
# %bb.6:                                #   in Loop: Header=BB38_5 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB38_8
.LBB38_3:
	xorl	%r12d, %r12d
.LBB38_9:
	cmpl	%r14d, %r12d
	movl	%r14d, %r15d
	cmovgl	%r12d, %r15d
	movl	%r8d, %eax
	orl	24(%rbp), %eax
	addl	%r15d, %eax
	movl	%eax, -44(%rbp)                 # 4-byte Spill
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB38_16
# %bb.10:
	cmpl	$0, 16(%rbp)
	setne	%al
	testl	%r14d, %r14d
	sets	%cl
	testb	%al, %cl
	jne	.LBB38_16
# %bb.11:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB38_16
# %bb.12:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB38_13
	.p2align	4
.LBB38_15:                              #   in Loop: Header=BB38_13 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB38_16
.LBB38_13:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB38_15
# %bb.14:                               #   in Loop: Header=BB38_13 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB38_15
.LBB38_16:
	cmpl	$0, 24(%rbp)
	je	.LBB38_18
# %bb.17:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB38_22
.LBB38_21:
	callq	metal_putc
.LBB38_22:
	incl	outn(%rip)
.LBB38_23:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB38_31
# %bb.24:
	testl	%r14d, %r14d
	jns	.LBB38_31
# %bb.25:
	cmpl	$0, 16(%rbp)
	je	.LBB38_31
# %bb.26:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB38_31
# %bb.27:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB38_28
	.p2align	4
.LBB38_30:                              #   in Loop: Header=BB38_28 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB38_31
.LBB38_28:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB38_30
# %bb.29:                               #   in Loop: Header=BB38_28 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB38_30
.LBB38_31:
	subl	%r12d, %r15d
	jle	.LBB38_36
# %bb.32:
	movzbl	skip_osc(%rip), %eax
	incl	%r15d
	jmp	.LBB38_33
	.p2align	4
.LBB38_35:                              #   in Loop: Header=BB38_33 Depth=1
	incl	outn(%rip)
	decl	%r15d
	movl	%ecx, %eax
	cmpl	$1, %r15d
	jbe	.LBB38_36
.LBB38_33:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB38_35
# %bb.34:                               #   in Loop: Header=BB38_33 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB38_35
.LBB38_36:
	testl	%r12d, %r12d
	je	.LBB38_47
# %bb.37:
	movslq	%r12d, %r14
	jmp	.LBB38_38
	.p2align	4
.LBB38_39:                              #   in Loop: Header=BB38_38 Depth=1
	movb	$1, skip_osc(%rip)
.LBB38_46:                              #   in Loop: Header=BB38_38 Depth=1
	decq	%r14
	incl	outn(%rip)
	testq	%r14, %r14
	je	.LBB38_47
.LBB38_38:                              # =>This Inner Loop Header: Depth=1
	movsbl	-81(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB38_39
# %bb.40:                               #   in Loop: Header=BB38_38 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB38_43
# %bb.41:                               #   in Loop: Header=BB38_38 Depth=1
	cmpb	$7, %r15b
	jne	.LBB38_46
# %bb.42:                               #   in Loop: Header=BB38_38 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB38_46
	.p2align	4
.LBB38_43:                              #   in Loop: Header=BB38_38 Depth=1
	cmpb	$10, %r15b
	jne	.LBB38_45
# %bb.44:                               #   in Loop: Header=BB38_38 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB38_45:                              #   in Loop: Header=BB38_38 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB38_46
.LBB38_47:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	je	.LBB38_53
# %bb.48:
	subl	-44(%rbp), %r13d                # 4-byte Folded Reload
	jle	.LBB38_53
# %bb.49:
	movzbl	skip_osc(%rip), %eax
	incl	%r13d
	jmp	.LBB38_50
	.p2align	4
.LBB38_52:                              #   in Loop: Header=BB38_50 Depth=1
	incl	outn(%rip)
	decl	%r13d
	movl	%ecx, %eax
	cmpl	$1, %r13d
	jbe	.LBB38_53
.LBB38_50:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB38_52
# %bb.51:                               #   in Loop: Header=BB38_50 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB38_52
.LBB38_53:
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB38_18:
	cmpl	$0, 32(%rbp)
	je	.LBB38_23
# %bb.19:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB38_21
	jmp	.LBB38_22
.Lfunc_end38:
	.size	unum, .Lfunc_end38-unum
                                        # -- End function
	.p2align	4                               # -- Begin function pad
	.type	pad,@function
pad:                                    # @pad
# %bb.0:
	testl	%edi, %edi
	jle	.LBB39_6
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movl	%esi, %ebx
	movl	%edi, %r14d
	movzbl	skip_osc(%rip), %ecx
	incl	%r14d
	jmp	.LBB39_2
	.p2align	4
.LBB39_4:                               #   in Loop: Header=BB39_2 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%eax, %ecx
	cmpl	$1, %r14d
	jbe	.LBB39_5
.LBB39_2:                               # =>This Inner Loop Header: Depth=1
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB39_4
# %bb.3:                                #   in Loop: Header=BB39_2 Depth=1
	movl	%ebx, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB39_4
.LBB39_5:
	popq	%rbx
	popq	%r14
	popq	%rbp
.LBB39_6:
	retq
.Lfunc_end39:
	.size	pad, .Lfunc_end39-pad
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI40_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI40_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI40_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI40_1:
	.quad	0x4024000000000000              # double 10
.LCPI40_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI40_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI40_4:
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
	jp	.LBB40_135
# %bb.1:
	movl	%ecx, %r15d
	movl	%edx, %r11d
	movapd	.LCPI40_0(%rip), %xmm5          # xmm5 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm5
	maxsd	%xmm0, %xmm5
	testl	%edi, %edi
	movl	$6, %r9d
	cmovnsl	%edi, %r9d
	testl	%r8d, %r8d
	je	.LBB40_9
# %bb.2:
	cmpl	$1, %r9d
	movl	%r9d, %edi
	adcl	$0, %edi
	xorpd	%xmm1, %xmm1
	xorl	%esi, %esi
	ucomisd	%xmm1, %xmm0
	jne	.LBB40_3
	jnp	.LBB40_12
.LBB40_3:
	ucomisd	.LCPI40_1(%rip), %xmm5
	movapd	%xmm5, %xmm1
	jb	.LBB40_6
# %bb.4:
	xorl	%esi, %esi
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm5, %xmm1
	.p2align	4
.LBB40_5:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%esi
	ucomisd	%xmm2, %xmm1
	jae	.LBB40_5
.LBB40_6:
	movsd	.LCPI40_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB40_13
# %bb.7:
	movsd	.LCPI40_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_8:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%esi
	ucomisd	%xmm1, %xmm2
	ja	.LBB40_8
	jmp	.LBB40_13
.LBB40_9:
	testl	%r9d, %r9d
	je	.LBB40_21
# %bb.10:
	movl	%r9d, %eax
	andl	$7, %eax
	cmpl	$8, %r9d
	jae	.LBB40_22
# %bb.11:
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB40_25
.LBB40_12:
	movapd	%xmm5, %xmm1
.LBB40_13:
	cmpl	$-4, %esi
	setge	%al
	cmpl	%edi, %esi
	setl	%cl
	testb	%cl, %al
	je	.LBB40_17
# %bb.14:
	movl	%esi, %r8d
	notl	%r8d
	addl	%edi, %r8d
	testl	%r8d, %r8d
	jle	.LBB40_42
# %bb.15:
	movl	%edi, %ecx
	subl	%esi, %ecx
	addl	$-2, %ecx
	movl	%r8d, %eax
	andl	$7, %eax
	cmpl	$7, %ecx
	jae	.LBB40_44
# %bb.16:
	movl	%r11d, %r13d
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB40_47
.LBB40_17:
	leal	-1(%rdi), %ecx
	cmpl	$2, %r9d
	jb	.LBB40_20
# %bb.18:
	leal	-2(%rdi), %edx
	movl	%ecx, %eax
	andl	$7, %eax
	cmpl	$7, %edx
	jae	.LBB40_71
# %bb.19:
	movsd	.LCPI40_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB40_74
.LBB40_20:
	movsd	.LCPI40_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB40_76
.LBB40_21:
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB40_27
.LBB40_22:
	movl	%r9d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB40_23
# %bb.24:
	testl	%eax, %eax
	je	.LBB40_27
.LBB40_25:
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_26:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB40_26
.LBB40_27:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI40_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %rsi
	andq	%rcx, %rsi
	orq	%rax, %rsi
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rsi, %rcx
	.p2align	4
.LBB40_28:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB40_28
# %bb.29:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB40_31
# %bb.30:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB40_35
.LBB40_31:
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
.LBB40_32:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB40_32
# %bb.33:
	cmpq	%rcx, %r12
	jne	.LBB40_35
# %bb.34:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB40_37
.LBB40_35:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4
.LBB40_36:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB40_36
.LBB40_37:
	testl	%r9d, %r9d
	je	.LBB40_105
# %bb.38:
	movb	$46, -144(%rbp,%r12)
	cmpq	$57, %rcx
	ja	.LBB40_43
# %bb.39:
	movq	%rsi, %xmm1
	punpckldq	.LCPI40_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI40_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	movl	$1, %ecx
	movsd	.LCPI40_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_40:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%r9d, %ecx
	jae	.LBB40_105
# %bb.41:                               #   in Loop: Header=BB40_40 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB40_40
	jmp	.LBB40_105
.LBB40_42:
	movl	%r11d, %r13d
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB40_49
.LBB40_43:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB40_105
.LBB40_44:
	movl	%r8d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI40_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_45:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB40_45
# %bb.46:
	movl	%r11d, %r13d
	testl	%eax, %eax
	je	.LBB40_49
.LBB40_47:
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB40_48
.LBB40_49:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI40_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %r10
	andq	%rcx, %r10
	orq	%rax, %r10
	xorl	%r9d, %r9d
	movabsq	$-3689348814741910323, %r11     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%r10, %rcx
	.p2align	4
.LBB40_50:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB40_50
# %bb.51:
	movslq	%r9d, %rcx
	cmpl	$32, %ecx
	jae	.LBB40_53
# %bb.52:
	movl	$2, %eax
	xorl	%r12d, %r12d
	jmp	.LBB40_57
.LBB40_53:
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
.LBB40_54:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB40_54
# %bb.55:
	cmpq	%r12, %r9
	jne	.LBB40_57
# %bb.56:
	orq	$1, %r12
	jmp	.LBB40_60
.LBB40_57:
	leaq	-192(%rbp), %rdx
	addq	%rcx, %rdx
	decq	%rdx
	leaq	(%r12,%rbp), %r11
	addq	$-144, %r11
	subq	%r9, %r12
	xorl	%ecx, %ecx
	.p2align	4
.LBB40_58:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rcx), %r14d
	movb	%r14b, (%r11)
	decq	%rcx
	incq	%r11
	cmpq	%rcx, %r12
	jne	.LBB40_58
# %bb.59:
	notq	%rcx
	addq	%rax, %rcx
	movq	%rcx, %r12
.LBB40_60:
	movl	%r13d, %r11d
	testl	%r8d, %r8d
	jle	.LBB40_68
# %bb.61:
	movq	%r10, %xmm1
	punpckldq	.LCPI40_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI40_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	xorl	%ecx, %ecx
	movsd	.LCPI40_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_62:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	leaq	1(%rcx), %rax
	movb	%dl, -80(%rbp,%rcx)
	cmpl	%eax, %r8d
	jbe	.LBB40_64
# %bb.63:                               #   in Loop: Header=BB40_62 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	cmpq	$29, %rcx
	movq	%rax, %rcx
	jb	.LBB40_62
.LBB40_64:
	subl	%esi, %edi
	addl	$-2, %edi
	cmpl	$29, %edi
	movl	$29, %ecx
	cmovbl	%edi, %ecx
	incl	%ecx
	.p2align	4
.LBB40_65:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rax)
	jne	.LBB40_69
# %bb.66:                               #   in Loop: Header=BB40_65 Depth=1
	decq	%rax
	decl	%ecx
	leal	1(%rax), %edx
	cmpl	$1, %edx
	jg	.LBB40_65
.LBB40_68:
	movl	%r9d, %r12d
	jmp	.LBB40_105
.LBB40_69:
	movb	$46, -144(%rbp,%r9)
	cmpl	$32, %ecx
	jae	.LBB40_88
# %bb.70:
	xorl	%edx, %edx
	jmp	.LBB40_91
.LBB40_71:
	movl	%ecx, %edx
	andl	$-8, %edx
	movsd	.LCPI40_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_72:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edx
	jne	.LBB40_72
# %bb.73:
	testl	%eax, %eax
	je	.LBB40_76
.LBB40_74:
	movsd	.LCPI40_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB40_75:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%eax
	jne	.LBB40_75
.LBB40_76:
	addsd	%xmm3, %xmm1
	movsd	.LCPI40_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %esi
	ucomisd	%xmm3, %xmm1
	jb	.LBB40_78
# %bb.77:
	divsd	%xmm3, %xmm1
.LBB40_78:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %eax
	movb	%al, -144(%rbp)
	movl	$1, %eax
	cmpl	$2, %r9d
	jb	.LBB40_102
# %bb.79:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB40_81
# %bb.80:
	xorl	%r8d, %r8d
	jmp	.LBB40_84
.LBB40_81:
	movl	%edx, %r9d
	andl	$2147483646, %r9d               # imm = 0x7FFFFFFE
	xorl	%r8d, %r8d
	.p2align	4
.LBB40_82:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB40_82
# %bb.83:
	testb	$1, %dl
	je	.LBB40_85
.LBB40_84:
	mulsd	.LCPI40_1(%rip), %xmm1
	cvttsd2si	%xmm1, %r9d
	addb	$48, %r9b
	movb	%r9b, -80(%rbp,%r8)
.LBB40_85:
	testl	%ecx, %ecx
	je	.LBB40_102
	.p2align	4
.LBB40_86:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rdx)
	jne	.LBB40_94
# %bb.87:                               #   in Loop: Header=BB40_86 Depth=1
	decq	%rdx
	decl	%edi
	cmpl	$1, %edi
	jg	.LBB40_86
	jmp	.LBB40_102
.LBB40_88:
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
.LBB40_89:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rcx
	jne	.LBB40_89
# %bb.90:
	cmpl	%esi, %edx
	je	.LBB40_105
.LBB40_91:
	leaq	(%rdx,%rbp), %rcx
	addq	$-80, %rcx
	subq	%rdx, %rax
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%edx, %edx
	.p2align	4
.LBB40_92:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx,%rdx), %edi
	movb	%dil, (%rsi,%rdx)
	incq	%rdx
	cmpq	%rdx, %rax
	jne	.LBB40_92
# %bb.93:
	addq	%rdx, %r12
	jmp	.LBB40_105
.LBB40_94:
	movb	$46, -143(%rbp)
	cmpl	$32, %edx
	jae	.LBB40_96
# %bb.95:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB40_99
.LBB40_96:
	movl	%edx, %ecx
	andl	$2147483616, %ecx               # imm = 0x7FFFFFE0
	leaq	2(%rcx), %rax
	xorl	%edi, %edi
	.p2align	4
.LBB40_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%rdi), %xmm2
	movapd	-64(%rbp,%rdi), %xmm1
	movupd	%xmm2, -142(%rbp,%rdi)
	movupd	%xmm1, -126(%rbp,%rdi)
	addq	$32, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB40_97
# %bb.98:
	cmpq	%rcx, %rdx
	je	.LBB40_102
.LBB40_99:
	leaq	(%rcx,%rbp), %rdi
	addq	$-80, %rdi
	subq	%rcx, %rdx
	leaq	(%rax,%rbp), %r8
	addq	$-144, %r8
	xorl	%ecx, %ecx
	.p2align	4
.LBB40_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rcx), %r9d
	movb	%r9b, (%r8,%rcx)
	incq	%rcx
	cmpq	%rcx, %rdx
	jne	.LBB40_100
# %bb.101:
	addq	%rcx, %rax
.LBB40_102:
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
	jb	.LBB40_104
# %bb.103:
	imulq	$1374389535, %rsi, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %eax
	movb	%dil, -144(%rbp,%rdx)
	movl	%eax, %edx
.LBB40_104:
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
.LBB40_105:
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
	je	.LBB40_130
.LBB40_106:
	xorpd	%xmm1, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	.LBB40_128
# %bb.107:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB40_109
.LBB40_108:
	callq	metal_putc
.LBB40_109:
	incl	outn(%rip)
.LBB40_110:
	testl	%r12d, %r12d
	jle	.LBB40_121
# %bb.111:
	movl	%r12d, %r12d
	xorl	%r14d, %r14d
	jmp	.LBB40_114
	.p2align	4
.LBB40_112:                             #   in Loop: Header=BB40_114 Depth=1
	movb	$1, skip_osc(%rip)
.LBB40_113:                             #   in Loop: Header=BB40_114 Depth=1
	incl	outn(%rip)
	incq	%r14
	cmpq	%r14, %r12
	je	.LBB40_121
.LBB40_114:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB40_112
# %bb.115:                              #   in Loop: Header=BB40_114 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB40_118
# %bb.116:                              #   in Loop: Header=BB40_114 Depth=1
	cmpb	$7, %r15b
	jne	.LBB40_113
# %bb.117:                              #   in Loop: Header=BB40_114 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB40_113
	.p2align	4
.LBB40_118:                             #   in Loop: Header=BB40_114 Depth=1
	cmpb	$10, %r15b
	jne	.LBB40_120
# %bb.119:                              #   in Loop: Header=BB40_114 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB40_120:                             #   in Loop: Header=BB40_114 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB40_113
.LBB40_121:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB40_127
# %bb.122:
	subl	%r13d, %ebx
	jle	.LBB40_127
# %bb.123:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB40_125
	.p2align	4
.LBB40_124:                             #   in Loop: Header=BB40_125 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB40_127
.LBB40_125:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB40_124
# %bb.126:                              #   in Loop: Header=BB40_125 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB40_124
.LBB40_127:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB40_128:
	testl	%r15d, %r15d
	je	.LBB40_110
# %bb.129:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB40_108
	jmp	.LBB40_109
.LBB40_130:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	jle	.LBB40_106
# %bb.131:
	movzbl	skip_osc(%rip), %eax
	incl	%r14d
	movapd	%xmm0, -160(%rbp)               # 16-byte Spill
	jmp	.LBB40_133
	.p2align	4
.LBB40_132:                             #   in Loop: Header=BB40_133 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%ecx, %eax
	cmpl	$1, %r14d
	jbe	.LBB40_106
.LBB40_133:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB40_132
# %bb.134:                              #   in Loop: Header=BB40_133 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movapd	-160(%rbp), %xmm0               # 16-byte Reload
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB40_132
.LBB40_135:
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
.Lfunc_end40:
	.size	fnum, .Lfunc_end40-fnum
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
	je	.LBB41_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB41_2:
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
.Lfunc_end41:
	.size	printf, .Lfunc_end41-printf
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fabs
.LCPI42_0:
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
	movapd	.LCPI42_0(%rip), %xmm1          # xmm1 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm1
	maxsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end42:
	.size	fabs, .Lfunc_end42-fabs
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
.Lfunc_end43:
	.size	sqrt, .Lfunc_end43-sqrt
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function floor
.LCPI44_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI44_1:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI44_2:
	.quad	0xbff0000000000000              # double -1
	.text
	.globl	floor
	.p2align	4
	.type	floor,@function
floor:                                  # @floor
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI44_0(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI44_1(%rip), %xmm1
	jae	.LBB44_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI44_2(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB44_2:
	popq	%rbp
	retq
.Lfunc_end44:
	.size	floor, .Lfunc_end44-floor
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function ceil
.LCPI45_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI45_1:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI45_2:
	.quad	0xbff0000000000000              # double -1
.LCPI45_3:
	.quad	0x3ff0000000000000              # double 1
	.text
	.globl	ceil
	.p2align	4
	.type	ceil,@function
ceil:                                   # @ceil
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	movapd	.LCPI45_0(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI45_1(%rip), %xmm1
	movapd	%xmm0, %xmm2
	jae	.LBB45_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI45_2(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	cmpltsd	%xmm1, %xmm2
	andpd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm2
	orpd	%xmm3, %xmm2
.LBB45_2:
	movsd	.LCPI45_3(%rip), %xmm3          # xmm3 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm2, %xmm1
	cmpltsd	%xmm0, %xmm1
	andpd	%xmm1, %xmm3
	andnpd	%xmm2, %xmm1
	orpd	%xmm3, %xmm1
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end45:
	.size	ceil, .Lfunc_end45-ceil
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function sin
.LCPI46_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI46_1:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI46_3:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI46_4:
	.quad	0xbff0000000000000              # double -1
.LCPI46_5:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI46_6:
	.quad	0xc060800000000000              # double -132
.LCPI46_7:
	.quad	0x3ff0000000000000              # double 1
.LCPI46_8:
	.quad	0xc056800000000000              # double -90
.LCPI46_9:
	.quad	0xc04c000000000000              # double -56
.LCPI46_10:
	.quad	0xc03e000000000000              # double -30
.LCPI46_11:
	.quad	0xc028000000000000              # double -12
.LCPI46_12:
	.quad	0xbfe0000000000000              # double -0.5
.LCPI46_14:
	.quad	0xc063800000000000              # double -156
.LCPI46_15:
	.quad	0xc05b800000000000              # double -110
.LCPI46_16:
	.quad	0xc052000000000000              # double -72
.LCPI46_17:
	.quad	0xc045000000000000              # double -42
.LCPI46_18:
	.quad	0xc034000000000000              # double -20
.LCPI46_19:
	.quad	0xc018000000000000              # double -6
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI46_2:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI46_13:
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
	divsd	.LCPI46_0(%rip), %xmm0
	addsd	.LCPI46_1(%rip), %xmm0
	movapd	.LCPI46_2(%rip), %xmm2          # xmm2 = [NaN,NaN]
	andpd	%xmm0, %xmm2
	ucomisd	.LCPI46_3(%rip), %xmm2
	jae	.LBB46_2
# %bb.1:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm2, %xmm2
	cvtsi2sd	%rax, %xmm2
	movsd	.LCPI46_4(%rip), %xmm3          # xmm3 = [-1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	cmpltsd	%xmm2, %xmm0
	andpd	%xmm0, %xmm3
	andnpd	%xmm2, %xmm0
	orpd	%xmm3, %xmm0
.LBB46_2:
	cvttsd2si	%xmm0, %rax
	mulsd	.LCPI46_5(%rip), %xmm0
	addsd	%xmm0, %xmm1
	andl	$3, %eax
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	jmpq	*.LJTI46_0(,%rax,8)
.LBB46_3:
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_14(%rip), %xmm3
	movsd	.LCPI46_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI46_15(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_16(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI46_17(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_18(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI46_19(%rip), %xmm0
	addsd	%xmm2, %xmm3
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB46_7
.LBB46_5:
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_14(%rip), %xmm3
	movsd	.LCPI46_7(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI46_15(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_16(%rip), %xmm3
	addsd	%xmm2, %xmm4
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm4
	divsd	.LCPI46_17(%rip), %xmm4
	mulsd	%xmm3, %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_18(%rip), %xmm3
	mulsd	%xmm4, %xmm3
	addsd	%xmm2, %xmm3
	divsd	.LCPI46_19(%rip), %xmm0
	mulsd	%xmm3, %xmm0
	addsd	%xmm2, %xmm0
	xorpd	.LCPI46_13(%rip), %xmm0
	mulsd	%xmm0, %xmm1
	jmp	.LBB46_7
.LBB46_6:
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_6(%rip), %xmm2
	movsd	.LCPI46_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_8(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_9(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_11(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	mulsd	.LCPI46_12(%rip), %xmm0
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	xorpd	.LCPI46_13(%rip), %xmm0
	movapd	%xmm0, %xmm1
.LBB46_7:
	movapd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB46_4:
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_6(%rip), %xmm2
	movsd	.LCPI46_7(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_8(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm1, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_9(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm1, %xmm2
	movapd	%xmm0, %xmm3
	divsd	.LCPI46_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm0, %xmm2
	divsd	.LCPI46_11(%rip), %xmm2
	addsd	%xmm1, %xmm3
	mulsd	%xmm3, %xmm2
	mulsd	.LCPI46_12(%rip), %xmm0
	addsd	%xmm1, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.Lfunc_end46:
	.size	sin, .Lfunc_end46-sin
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI46_0:
	.quad	.LBB46_3
	.quad	.LBB46_4
	.quad	.LBB46_5
	.quad	.LBB46_6
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function cos
.LCPI47_0:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	cos
	.p2align	4
	.type	cos,@function
cos:                                    # @cos
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	addsd	.LCPI47_0(%rip), %xmm0
	popq	%rbp
	jmp	sin                             # TAILCALL
.Lfunc_end47:
	.size	cos, .Lfunc_end47-cos
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function tan
.LCPI48_0:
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
	addsd	.LCPI48_0(%rip), %xmm0
	callq	sin
	movsd	-16(%rbp), %xmm1                # 8-byte Reload
                                        # xmm1 = mem[0],zero
	divsd	%xmm0, %xmm1
	movapd	%xmm1, %xmm0
	addq	$16, %rsp
	popq	%rbp
	retq
.Lfunc_end48:
	.size	tan, .Lfunc_end48-tan
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function exp
.LCPI49_0:
	.quad	0x7ff0000000000000              # double +Inf
.LCPI49_1:
	.quad	0x4086280000000000              # double 709
.LCPI49_2:
	.quad	0xc087480000000000              # double -745
.LCPI49_3:
	.quad	0x3fe62e42fefa39ef              # double 0.69314718055994529
.LCPI49_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI49_6:
	.quad	0x4330000000000000              # double 4503599627370496
.LCPI49_7:
	.quad	0xbff0000000000000              # double -1
.LCPI49_8:
	.quad	0xbfe62e42fefa39ef              # double -0.69314718055994529
.LCPI49_9:
	.quad	0x3ff0000000000000              # double 1
.LCPI49_10:
	.quad	0x4008000000000000              # double 3
.LCPI49_11:
	.quad	0x3fd0000000000000              # double 0.25
.LCPI49_12:
	.quad	0x4014000000000000              # double 5
.LCPI49_13:
	.quad	0x4018000000000000              # double 6
.LCPI49_14:
	.quad	0x401c000000000000              # double 7
.LCPI49_15:
	.quad	0x3fc0000000000000              # double 0.125
.LCPI49_16:
	.quad	0x4022000000000000              # double 9
.LCPI49_17:
	.quad	0x4024000000000000              # double 10
.LCPI49_18:
	.quad	0x4026000000000000              # double 11
.LCPI49_19:
	.quad	0x4028000000000000              # double 12
.LCPI49_20:
	.quad	0x402a000000000000              # double 13
.LCPI49_21:
	.quad	0x402c000000000000              # double 14
.LCPI49_22:
	.quad	0x402e000000000000              # double 15
.LCPI49_23:
	.quad	0x3fb0000000000000              # double 0.0625
.LCPI49_24:
	.quad	0x4031000000000000              # double 17
.LCPI49_25:
	.quad	0x4032000000000000              # double 18
.LCPI49_26:
	.quad	0x4033000000000000              # double 19
.LCPI49_27:
	.quad	0xc085e00000000000              # double -700
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI49_5:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
	.text
	.globl	exp
	.p2align	4
	.type	exp,@function
exp:                                    # @exp
# %bb.0:
	ucomisd	.LCPI49_1(%rip), %xmm0
	jbe	.LBB49_2
# %bb.1:
	movsd	.LCPI49_0(%rip), %xmm0          # xmm0 = [+Inf,0.0E+0]
	retq
.LBB49_2:
	movapd	%xmm0, %xmm4
	xorpd	%xmm0, %xmm0
	movsd	.LCPI49_2(%rip), %xmm1          # xmm1 = [-7.45E+2,0.0E+0]
	ucomisd	%xmm4, %xmm1
	ja	.LBB49_8
# %bb.3:
	movapd	%xmm4, %xmm0
	divsd	.LCPI49_3(%rip), %xmm0
	addsd	.LCPI49_4(%rip), %xmm0
	movapd	.LCPI49_5(%rip), %xmm1          # xmm1 = [NaN,NaN]
	andpd	%xmm0, %xmm1
	ucomisd	.LCPI49_6(%rip), %xmm1
	jae	.LBB49_5
# %bb.4:
	cvttsd2si	%xmm0, %rax
	xorps	%xmm1, %xmm1
	cvtsi2sd	%rax, %xmm1
	movsd	.LCPI49_7(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm1, %xmm2
	cmpltsd	%xmm1, %xmm0
	andpd	%xmm0, %xmm2
	andnpd	%xmm1, %xmm0
	orpd	%xmm2, %xmm0
.LBB49_5:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	movsd	.LCPI49_8(%rip), %xmm1          # xmm1 = [-6.9314718055994529E-1,0.0E+0]
	mulsd	%xmm0, %xmm1
	addsd	%xmm1, %xmm4
	movsd	.LCPI49_9(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	addsd	%xmm4, %xmm1
	movsd	.LCPI49_4(%rip), %xmm2          # xmm2 = [5.0E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm4, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_10(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI49_11(%rip), %xmm2         # xmm2 = [2.5E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_12(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI49_13(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_14(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI49_15(%rip), %xmm2         # xmm2 = [1.25E-1,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_16(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI49_17(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_18(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	movapd	%xmm4, %xmm2
	divsd	.LCPI49_19(%rip), %xmm2
	addsd	%xmm3, %xmm1
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_20(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI49_21(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_22(%rip), %xmm3
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movsd	.LCPI49_23(%rip), %xmm2         # xmm2 = [6.25E-2,0.0E+0]
	mulsd	%xmm4, %xmm2
	mulsd	%xmm3, %xmm2
	movapd	%xmm4, %xmm3
	divsd	.LCPI49_24(%rip), %xmm3
	addsd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm3
	addsd	%xmm3, %xmm1
	movapd	%xmm4, %xmm2
	divsd	.LCPI49_25(%rip), %xmm2
	mulsd	%xmm3, %xmm2
	addsd	%xmm2, %xmm1
	divsd	.LCPI49_26(%rip), %xmm4
	mulsd	%xmm2, %xmm4
	addsd	%xmm1, %xmm4
	cvttsd2si	%xmm0, %rbx
	movq	%rbx, %rax
	subq	$-1023, %rax                    # imm = 0xFC01
	jg	.LBB49_7
# %bb.6:
	movsd	.LCPI49_27(%rip), %xmm0         # xmm0 = [-7.0E+2,0.0E+0]
	movsd	%xmm4, -16(%rbp)                # 8-byte Spill
	callq	exp
	movsd	-16(%rbp), %xmm4                # 8-byte Reload
                                        # xmm4 = mem[0],zero
	mulsd	%xmm0, %xmm4
	addq	$2032, %rbx                     # imm = 0x7F0
	movq	%rbx, %rax
.LBB49_7:
	shlq	$52, %rax
	movq	%rax, %xmm0
	mulsd	%xmm4, %xmm0
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB49_8:
	retq
.Lfunc_end49:
	.size	exp, .Lfunc_end49-exp
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function log
.LCPI50_0:
	.quad	0x7ff8000000000000              # double NaN
	.quad	0xfff0000000000000              # double -Inf
.LCPI50_12:
	.quad	0x4031000000000000              # double 17
	.quad	0x4033000000000000              # double 19
.LCPI50_13:
	.quad	0x4035000000000000              # double 21
	.quad	0x4037000000000000              # double 23
.LCPI50_14:
	.quad	0x4039000000000000              # double 25
	.quad	0x403b000000000000              # double 27
.LCPI50_15:
	.quad	0x403d000000000000              # double 29
	.quad	0x403f000000000000              # double 31
.LCPI50_16:
	.quad	0x4040800000000000              # double 33
	.quad	0x4041800000000000              # double 35
.LCPI50_17:
	.quad	0x4042800000000000              # double 37
	.quad	0x4043800000000000              # double 39
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI50_1:
	.quad	0x3ff6a09e65dc27df              # double 1.4142135600000001
.LCPI50_2:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI50_3:
	.quad	0xbff0000000000000              # double -1
.LCPI50_4:
	.quad	0x3ff0000000000000              # double 1
.LCPI50_5:
	.quad	0x4008000000000000              # double 3
.LCPI50_6:
	.quad	0x4014000000000000              # double 5
.LCPI50_7:
	.quad	0x401c000000000000              # double 7
.LCPI50_8:
	.quad	0x4022000000000000              # double 9
.LCPI50_9:
	.quad	0x4026000000000000              # double 11
.LCPI50_10:
	.quad	0x402a000000000000              # double 13
.LCPI50_11:
	.quad	0x402e000000000000              # double 15
.LCPI50_18:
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
	jae	.LBB50_4
# %bb.1:
	movq	%xmm0, %rax
	movabsq	$4503599627370495, %rcx         # imm = 0xFFFFFFFFFFFFF
	andq	%rax, %rcx
	movabsq	$4607182418800017408, %rdx      # imm = 0x3FF0000000000000
	orq	%rcx, %rdx
	movq	%rdx, %xmm0
	xorl	%ecx, %ecx
	ucomisd	.LCPI50_1(%rip), %xmm0
	seta	%dl
	jbe	.LBB50_3
# %bb.2:
	mulsd	.LCPI50_2(%rip), %xmm0
.LBB50_3:
	movsd	.LCPI50_3(%rip), %xmm2          # xmm2 = [-1.0E+0,0.0E+0]
	addsd	%xmm0, %xmm2
	addsd	.LCPI50_4(%rip), %xmm0
	divsd	%xmm0, %xmm2
	movapd	%xmm2, %xmm1
	mulsd	%xmm2, %xmm1
	xorpd	%xmm0, %xmm0
	addsd	%xmm2, %xmm0
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm3
	mulsd	%xmm2, %xmm3
	divsd	.LCPI50_5(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm3, %xmm0
	divsd	.LCPI50_6(%rip), %xmm3
	addsd	%xmm2, %xmm3
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	divsd	.LCPI50_7(%rip), %xmm0
	movapd	%xmm1, %xmm4
	mulsd	%xmm2, %xmm4
	divsd	.LCPI50_8(%rip), %xmm2
	addsd	%xmm3, %xmm0
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	divsd	.LCPI50_9(%rip), %xmm4
	addsd	%xmm2, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm0, %xmm2
	divsd	.LCPI50_10(%rip), %xmm0
	addsd	%xmm4, %xmm0
	movapd	%xmm1, %xmm4
	mulsd	%xmm2, %xmm4
	divsd	.LCPI50_11(%rip), %xmm2
	addsd	%xmm0, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm4, %xmm0
	unpcklpd	%xmm0, %xmm4                    # xmm4 = xmm4[0],xmm0[0]
	divpd	.LCPI50_12(%rip), %xmm4
	addsd	%xmm4, %xmm2
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm2, %xmm4
	mulsd	%xmm1, %xmm0
	movapd	%xmm1, %xmm3
	mulsd	%xmm0, %xmm3
	unpcklpd	%xmm3, %xmm0                    # xmm0 = xmm0[0],xmm3[0]
	divpd	.LCPI50_13(%rip), %xmm0
	addsd	%xmm0, %xmm4
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	addsd	%xmm4, %xmm0
	mulsd	%xmm1, %xmm3
	movapd	%xmm1, %xmm4
	mulsd	%xmm3, %xmm4
	unpcklpd	%xmm4, %xmm3                    # xmm3 = xmm3[0],xmm4[0]
	divpd	.LCPI50_14(%rip), %xmm3
	addsd	%xmm3, %xmm0
	unpckhpd	%xmm3, %xmm3                    # xmm3 = xmm3[1,1]
	mulsd	%xmm1, %xmm4
	movapd	%xmm1, %xmm2
	mulsd	%xmm4, %xmm2
	unpcklpd	%xmm2, %xmm4                    # xmm4 = xmm4[0],xmm2[0]
	divpd	.LCPI50_15(%rip), %xmm4
	addsd	%xmm0, %xmm3
	addsd	%xmm4, %xmm3
	unpckhpd	%xmm4, %xmm4                    # xmm4 = xmm4[1,1]
	addsd	%xmm3, %xmm4
	mulsd	%xmm1, %xmm2
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	unpcklpd	%xmm0, %xmm2                    # xmm2 = xmm2[0],xmm0[0]
	divpd	.LCPI50_16(%rip), %xmm2
	addsd	%xmm2, %xmm4
	unpckhpd	%xmm2, %xmm2                    # xmm2 = xmm2[1,1]
	addsd	%xmm4, %xmm2
	mulsd	%xmm1, %xmm0
	mulsd	%xmm0, %xmm1
	unpcklpd	%xmm1, %xmm0                    # xmm0 = xmm0[0],xmm1[0]
	divpd	.LCPI50_17(%rip), %xmm0
	addsd	%xmm0, %xmm2
	unpckhpd	%xmm0, %xmm0                    # xmm0 = xmm0[1,1]
	shrq	$52, %rax
	andl	$2047, %eax                     # imm = 0x7FF
	movb	%dl, %cl
	addl	%ecx, %eax
	addl	$-1023, %eax                    # imm = 0xFC01
	xorps	%xmm1, %xmm1
	cvtsi2sd	%eax, %xmm1
	mulsd	.LCPI50_18(%rip), %xmm1
	addsd	%xmm2, %xmm0
	addsd	%xmm0, %xmm0
	addsd	%xmm1, %xmm0
	popq	%rbp
	retq
.LBB50_4:
	cmpeqsd	%xmm1, %xmm0
	movq	%xmm0, %rax
	andl	$1, %eax
	movsd	.LCPI50_0(,%rax,8), %xmm0       # xmm0 = mem[0],zero
	popq	%rbp
	retq
.Lfunc_end50:
	.size	log, .Lfunc_end50-log
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function pow
.LCPI51_0:
	.quad	0x3ff0000000000000              # double 1
.LCPI51_1:
	.quad	0x7ff8000000000000              # double NaN
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0
.LCPI51_2:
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
	jne	.LBB51_2
	jp	.LBB51_2
# %bb.1:
	movsd	.LCPI51_0(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	jmp	.LBB51_8
.LBB51_2:
	ucomisd	%xmm0, %xmm2
	jne	.LBB51_3
	jp	.LBB51_3
.LBB51_8:
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB51_3:
	ucomisd	%xmm2, %xmm0
	jbe	.LBB51_9
# %bb.4:
	cvttsd2si	%xmm1, %rbx
	xorps	%xmm0, %xmm0
	cvtsi2sd	%rbx, %xmm0
	ucomisd	%xmm0, %xmm1
	jne	.LBB51_5
	jp	.LBB51_5
# %bb.6:
	xorpd	.LCPI51_2(%rip), %xmm2
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	callq	exp
	testb	$1, %bl
	je	.LBB51_8
# %bb.7:
	xorpd	.LCPI51_2(%rip), %xmm0
	jmp	.LBB51_8
.LBB51_9:
	movapd	%xmm2, %xmm0
	movsd	%xmm1, -16(%rbp)                # 8-byte Spill
	callq	log
	mulsd	-16(%rbp), %xmm0                # 8-byte Folded Reload
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	jmp	exp                             # TAILCALL
.LBB51_5:
	movsd	.LCPI51_1(%rip), %xmm0          # xmm0 = [NaN,0.0E+0]
	jmp	.LBB51_8
.Lfunc_end51:
	.size	pow, .Lfunc_end51-pow
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function atan
.LCPI52_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI52_1:
	.quad	0x3ff0000000000000              # double 1
.LCPI52_2:
	.quad	0x3fd126145e963f45              # double 0.26794919239999998
.LCPI52_3:
	.quad	0x4008000000000000              # double 3
.LCPI52_4:
	.quad	0x4014000000000000              # double 5
.LCPI52_5:
	.quad	0x401c000000000000              # double 7
.LCPI52_6:
	.quad	0xc022000000000000              # double -9
.LCPI52_7:
	.quad	0x4026000000000000              # double 11
.LCPI52_8:
	.quad	0xc01c000000000000              # double -7
.LCPI52_9:
	.quad	0xc014000000000000              # double -5
.LCPI52_10:
	.quad	0xc008000000000000              # double -3
.LCPI52_11:
	.quad	0x3ffbb67ae8584caa              # double 1.7320508075688772
.LCPI52_12:
	.quad	0xbff0000000000000              # double -1
.LCPI52_13:
	.quad	0x3fe0c152382d7365              # double 0.52359877559829882
.LCPI52_14:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
	.text
	.globl	atan
	.p2align	4
	.type	atan,@function
atan:                                   # @atan
# %bb.0:
	movapd	%xmm0, %xmm8
	movapd	.LCPI52_0(%rip), %xmm9          # xmm9 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm9
	maxsd	%xmm0, %xmm9
	ucomisd	.LCPI52_1(%rip), %xmm9
	movapd	%xmm9, %xmm1
	jbe	.LBB52_2
# %bb.1:
	movsd	.LCPI52_1(%rip), %xmm1          # xmm1 = [1.0E+0,0.0E+0]
	divsd	%xmm9, %xmm1
.LBB52_2:
	ucomisd	.LCPI52_2(%rip), %xmm1
	jbe	.LBB52_4
# %bb.3:
	pushq	%rbp
	movq	%rsp, %rbp
	subq	$32, %rsp
	movsd	.LCPI52_11(%rip), %xmm2         # xmm2 = [1.7320508075688772E+0,0.0E+0]
	movapd	%xmm1, %xmm0
	mulsd	%xmm2, %xmm0
	addsd	.LCPI52_12(%rip), %xmm0
	addsd	%xmm2, %xmm1
	divsd	%xmm1, %xmm0
	movapd	%xmm8, -32(%rbp)                # 16-byte Spill
	movapd	%xmm9, -16(%rbp)                # 16-byte Spill
	callq	atan
	movapd	-16(%rbp), %xmm9                # 16-byte Reload
	movapd	-32(%rbp), %xmm8                # 16-byte Reload
	addsd	.LCPI52_13(%rip), %xmm0
	addq	$32, %rsp
	popq	%rbp
	jmp	.LBB52_5
.LBB52_4:
	movapd	%xmm1, %xmm0
	mulsd	%xmm1, %xmm0
	movsd	.LCPI52_3(%rip), %xmm2          # xmm2 = [3.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm2
	movsd	.LCPI52_4(%rip), %xmm3          # xmm3 = [5.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm3
	movsd	.LCPI52_5(%rip), %xmm4          # xmm4 = [7.0E+0,0.0E+0]
	mulsd	%xmm0, %xmm4
	movsd	.LCPI52_6(%rip), %xmm5          # xmm5 = [-9.0E+0,0.0E+0]
	movapd	%xmm0, %xmm6
	mulsd	%xmm5, %xmm6
	divsd	.LCPI52_7(%rip), %xmm6
	movsd	.LCPI52_1(%rip), %xmm7          # xmm7 = [1.0E+0,0.0E+0]
	addsd	%xmm7, %xmm6
	divsd	%xmm5, %xmm4
	mulsd	%xmm6, %xmm4
	divsd	.LCPI52_8(%rip), %xmm3
	addsd	%xmm7, %xmm4
	mulsd	%xmm4, %xmm3
	divsd	.LCPI52_9(%rip), %xmm2
	addsd	%xmm7, %xmm3
	mulsd	%xmm3, %xmm2
	divsd	.LCPI52_10(%rip), %xmm0
	addsd	%xmm7, %xmm2
	mulsd	%xmm2, %xmm0
	addsd	%xmm7, %xmm0
	mulsd	%xmm1, %xmm0
.LBB52_5:
	movsd	.LCPI52_14(%rip), %xmm1         # xmm1 = [1.5707963267948966E+0,0.0E+0]
	subsd	%xmm0, %xmm1
	movsd	.LCPI52_1(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	cmpnltsd	%xmm9, %xmm2
	movapd	%xmm2, %xmm3
	andnpd	%xmm1, %xmm3
	andpd	%xmm0, %xmm2
	orpd	%xmm3, %xmm2
	movapd	.LCPI52_0(%rip), %xmm0          # xmm0 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm2, %xmm0
	xorpd	%xmm1, %xmm1
	cmpnltsd	%xmm1, %xmm8
	andpd	%xmm8, %xmm2
	andnpd	%xmm0, %xmm8
	orpd	%xmm2, %xmm8
	movapd	%xmm8, %xmm0
	retq
.Lfunc_end52:
	.size	atan, .Lfunc_end52-atan
                                        # -- End function
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0                          # -- Begin function atan2
.LCPI53_0:
	.quad	0xbff921fb54442d18              # double -1.5707963267948966
.LCPI53_1:
	.quad	0x3ff921fb54442d18              # double 1.5707963267948966
.LCPI53_2:
	.quad	0x400921fb54442d18              # double 3.1415926535897931
.LCPI53_3:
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
	jbe	.LBB53_1
# %bb.7:
	divsd	%xmm1, %xmm3
	movapd	%xmm3, %xmm0
	jmp	atan                            # TAILCALL
.LBB53_1:
	ucomisd	%xmm1, %xmm0
	jbe	.LBB53_5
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
	jae	.LBB53_3
# %bb.4:
	addsd	.LCPI53_3(%rip), %xmm0
	retq
.LBB53_5:
	xorpd	%xmm1, %xmm1
	movapd	%xmm3, %xmm0
	cmpltsd	%xmm1, %xmm0
	movsd	.LCPI53_0(%rip), %xmm2          # xmm2 = [-1.5707963267948966E+0,0.0E+0]
	andpd	%xmm0, %xmm2
	cmpltsd	%xmm3, %xmm1
	movsd	.LCPI53_1(%rip), %xmm0          # xmm0 = [1.5707963267948966E+0,0.0E+0]
	andpd	%xmm1, %xmm0
	andnpd	%xmm2, %xmm1
	orpd	%xmm1, %xmm0
	retq
.LBB53_3:
	addsd	.LCPI53_2(%rip), %xmm0
	retq
.Lfunc_end53:
	.size	atan2, .Lfunc_end53-atan2
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function tri3s
.LCPI54_0:
	.quad	0x7fffffffffffffff              # double NaN
	.quad	0x7fffffffffffffff              # double NaN
.LCPI54_2:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI54_3:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI54_1:
	.quad	0x3e112e0be826d695              # double 1.0000000000000001E-9
.LCPI54_4:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI54_5:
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
	movapd	.LCPI54_0(%rip), %xmm4          # xmm4 = [NaN,NaN]
	andpd	%xmm8, %xmm4
	movsd	.LCPI54_1(%rip), %xmm10         # xmm10 = [1.0000000000000001E-9,0.0E+0]
	ucomisd	%xmm4, %xmm10
	ja	.LBB54_12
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
	jle	.LBB54_2
.LBB54_12:
	addq	$24, %rsp
	popq	%rbx
	popq	%rbp
	retq
.LBB54_2:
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
	movsd	.LCPI54_4(%rip), %xmm10         # xmm10 = [5.0E-1,0.0E+0]
	movsd	.LCPI54_5(%rip), %xmm0          # xmm0 = [1.0E+0,0.0E+0]
	xorpd	%xmm12, %xmm12
	jmp	.LBB54_3
	.p2align	4
.LBB54_11:                              #   in Loop: Header=BB54_3 Depth=1
	incq	%r9
	addq	%rdx, %r11
	addq	%rdx, %r10
	cmpq	%rcx, %r9
	je	.LBB54_12
.LBB54_3:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB54_5 Depth 2
	cmpl	%esi, %eax
	jg	.LBB54_11
# %bb.4:                                #   in Loop: Header=BB54_3 Depth=1
	movq	%r9, %xmm1
	punpckldq	.LCPI54_2(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI54_3(%rip), %xmm1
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
	jmp	.LBB54_5
	.p2align	4
.LBB54_10:                              #   in Loop: Header=BB54_5 Depth=2
	incq	%rbx
	cmpq	%rbx, %r8
	je	.LBB54_11
.LBB54_5:                               #   Parent Loop BB54_3 Depth=1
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
	ja	.LBB54_10
# %bb.6:                                #   in Loop: Header=BB54_5 Depth=2
	movapd	%xmm15, %xmm1
	unpckhpd	%xmm15, %xmm1                   # xmm1 = xmm1[1],xmm15[1]
	ucomisd	%xmm1, %xmm12
	ja	.LBB54_10
# %bb.7:                                #   in Loop: Header=BB54_5 Depth=2
	movapd	%xmm0, %xmm11
	subsd	%xmm15, %xmm11
	subsd	%xmm1, %xmm11
	ucomisd	%xmm11, %xmm12
	ja	.LBB54_10
# %bb.8:                                #   in Loop: Header=BB54_5 Depth=2
	movapd	%xmm9, %xmm5
	mulsd	%xmm1, %xmm5
	mulsd	%xmm2, %xmm15
	addsd	%xmm5, %xmm15
	mulsd	%xmm4, %xmm11
	addsd	%xmm15, %xmm11
	xorps	%xmm1, %xmm1
	cvtsd2ss	%xmm11, %xmm1
	ucomiss	(%r11,%rbx,4), %xmm1
	jbe	.LBB54_10
# %bb.9:                                #   in Loop: Header=BB54_5 Depth=2
	movss	%xmm1, (%r11,%rbx,4)
	movl	%edi, (%r10,%rbx,4)
	jmp	.LBB54_10
.Lfunc_end54:
	.size	tri3s, .Lfunc_end54-tri3s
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

	.type	clock_gettime.n,@object         # @clock_gettime.n
	.local	clock_gettime.n
	.comm	clock_gettime.n,8,8
	.type	skip_osc,@object                # @skip_osc
	.local	skip_osc
	.comm	skip_osc,1,4
	.type	outn,@object                    # @outn
	.local	outn
	.comm	outn,4,4
	.type	.L.str.1,@object                # @.str.1
	.section	.rodata.str1.1,"aMS",@progbits,1
.L.str.1:
	.asciz	"(null)"
	.size	.L.str.1, 7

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
	.type	.L.str.2,@object                # @.str.2
.L.str.2:
	.asciz	"0123456789ABCDEF"
	.size	.L.str.2, 17

	.type	.L.str.3,@object                # @.str.3
.L.str.3:
	.asciz	"0123456789abcdef"
	.size	.L.str.3, 17

	.ident	"clang version 22.1.8"
	.section	".note.GNU-stack","",@progbits
	.addrsig
	.addrsig_sym __bss_end
	.addrsig_sym fbhdr
	.addrsig_sym inbuf
