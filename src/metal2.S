/* metal2.S (= metal0 + rt2: printf, memorie, Ecran pe placa video; generat din rt2.c) - Pixipogo Metal: oul (pornirea). Multiboot 1, apoi modul lung (64 de biti), SSE pornit,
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

/* ---- rt2 ---- */
	.file	"rt2.c"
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
	movq	%rsi, %rcx
	movq	heap(%rip), %rdx
	movl	$__bss_end+4095, %eax
	andq	$-4096, %rax                    # imm = 0xF000
	testq	%rdx, %rdx
	cmovneq	%rdx, %rax
	leaq	15(%rsi), %rdx
	andq	$-16, %rdx
	addq	%rax, %rdx
	movq	%rdx, heap(%rip)
	testq	%rdi, %rdi
	je	.LBB4_2
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	movq	%rdi, %rsi
	movq	lfb(%rip), %rdi
	testq	%rdi, %rdi
	cmoveq	%rax, %rdi
	cmpq	$fbhdr+32, %rax
	cmovneq	%rax, %rdi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
	popq	%rbp
.LBB4_2:
	retq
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
	movq	%rdx, %rcx
	movq	lfb(%rip), %rax
	testq	%rax, %rax
	cmoveq	%rdi, %rax
	cmpq	$fbhdr+32, %rdi
	cmovneq	%rdi, %rax
	movq	%rax, %rdi
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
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
	jbe	.LBB17_1
# %bb.2:
	testq	%rdx, %rdx
	je	.LBB17_22
# %bb.3:
	leaq	(%rsi,%rdx), %rcx
	leaq	(%rax,%rdx), %rdi
	cmpq	$8, %rdx
	setb	%r8b
	movq	%rsi, %r9
	subq	%rax, %r9
	cmpq	$32, %r9
	setb	%r9b
	orb	%r8b, %r9b
	je	.LBB17_4
.LBB17_14:
	movq	%rdx, %r8
	jmp	.LBB17_15
.LBB17_1:
	movq	lfb(%rip), %rcx
	testq	%rcx, %rcx
	cmoveq	%rax, %rcx
	cmpq	$fbhdr+32, %rax
	cmoveq	%rcx, %rax
	movq	%rax, %rdi
	movq	%rdx, %rcx
	#APP
	rep		movsb	(%rsi), %es:(%rdi)
	#NO_APP
.LBB17_22:
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.LBB17_4:
	cmpq	$32, %rdx
	jae	.LBB17_9
# %bb.5:
	xorl	%r9d, %r9d
	jmp	.LBB17_6
.LBB17_9:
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
.LBB17_10:                              # =>This Inner Loop Header: Depth=1
	movups	-16(%r11,%rbx), %xmm0
	movups	(%r11,%rbx), %xmm1
	movups	%xmm1, (%r10,%rbx)
	movups	%xmm0, -16(%r10,%rbx)
	addq	$-32, %rbx
	cmpq	%rbx, %r8
	jne	.LBB17_10
# %bb.11:
	cmpq	%r9, %rdx
	je	.LBB17_22
# %bb.12:
	testb	$24, %dl
	je	.LBB17_13
.LBB17_6:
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
.LBB17_7:                               # =>This Inner Loop Header: Depth=1
	movq	(%rsi,%r9), %r14
	movq	%r14, (%rbx,%r9)
	addq	$-8, %r9
	cmpq	%r9, %r11
	jne	.LBB17_7
# %bb.8:
	cmpq	%r10, %rdx
	je	.LBB17_22
.LBB17_15:
	leaq	-1(%r8), %rdx
	movq	%r8, %rsi
	andq	$7, %rsi
	je	.LBB17_19
# %bb.16:
	xorl	%r9d, %r9d
	.p2align	4
.LBB17_17:                              # =>This Inner Loop Header: Depth=1
	movzbl	-1(%rcx), %r10d
	decq	%rcx
	movb	%r10b, -1(%rdi)
	decq	%rdi
	incq	%r9
	cmpq	%r9, %rsi
	jne	.LBB17_17
# %bb.18:
	subq	%r9, %r8
.LBB17_19:
	cmpq	$7, %rdx
	jb	.LBB17_22
# %bb.20:
	negq	%r8
	xorl	%edx, %edx
	.p2align	4
.LBB17_21:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB17_21
	jmp	.LBB17_22
.LBB17_13:
	subq	%r9, %rcx
	subq	%r9, %rdi
	andl	$31, %edx
	jmp	.LBB17_14
.Lfunc_end17:
	.size	memmove, .Lfunc_end17-memmove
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
.Lfunc_end18:
	.size	fopen, .Lfunc_end18-fopen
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
.Lfunc_end19:
	.size	fclose, .Lfunc_end19-fclose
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
.Lfunc_end20:
	.size	fgetc, .Lfunc_end20-fgetc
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
.Lfunc_end21:
	.size	fputc, .Lfunc_end21-fputc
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
.Lfunc_end22:
	.size	remove, .Lfunc_end22-remove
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
.Lfunc_end23:
	.size	clock_gettime, .Lfunc_end23-clock_gettime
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
.Lfunc_end24:
	.size	socket, .Lfunc_end24-socket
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
.Lfunc_end25:
	.size	setsockopt, .Lfunc_end25-setsockopt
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
.Lfunc_end26:
	.size	bind, .Lfunc_end26-bind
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
.Lfunc_end27:
	.size	listen, .Lfunc_end27-listen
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
.Lfunc_end28:
	.size	accept4, .Lfunc_end28-accept4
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
.Lfunc_end29:
	.size	recv, .Lfunc_end29-recv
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
.Lfunc_end30:
	.size	send, .Lfunc_end30-send
                                        # -- End function
	.globl	abort                           # -- Begin function abort
	.p2align	4
	.type	abort,@function
abort:                                  # @abort
# %bb.0:
	pushq	%rbp
	movq	%rsp, %rbp
	.p2align	4
.LBB31_1:                               # =>This Inner Loop Header: Depth=1
	#APP
	cli
	hlt
	#NO_APP
	jmp	.LBB31_1
.Lfunc_end31:
	.size	abort, .Lfunc_end31-abort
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
	jne	.LBB32_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	jmp	.LBB32_8
.LBB32_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB32_5
# %bb.3:
	cmpl	$7, %ebx
	jne	.LBB32_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	jmp	.LBB32_8
.LBB32_5:
	cmpl	$10, %ebx
	jne	.LBB32_7
# %bb.6:
	movl	$13, %edi
	callq	metal_putc
.LBB32_7:
	movl	%ebx, %edi
	callq	metal_putc
.LBB32_8:
	movl	%ebx, %eax
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
	retq
.Lfunc_end32:
	.size	putchar, .Lfunc_end32-putchar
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
.Lfunc_end33:
	.size	fflush, .Lfunc_end33-fflush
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
	je	.LBB34_11
# %bb.1:
	movq	%rdi, %rbx
	incq	%rbx
	jmp	.LBB34_2
	.p2align	4
.LBB34_3:                               #   in Loop: Header=BB34_2 Depth=1
	movb	$1, skip_osc(%rip)
.LBB34_10:                              #   in Loop: Header=BB34_2 Depth=1
	movzbl	(%rbx), %r14d
	incq	%rbx
	testb	%r14b, %r14b
	je	.LBB34_11
.LBB34_2:                               # =>This Inner Loop Header: Depth=1
	cmpb	$27, %r14b
	je	.LBB34_3
# %bb.4:                                #   in Loop: Header=BB34_2 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB34_7
# %bb.5:                                #   in Loop: Header=BB34_2 Depth=1
	cmpb	$7, %r14b
	jne	.LBB34_10
# %bb.6:                                #   in Loop: Header=BB34_2 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB34_10
	.p2align	4
.LBB34_7:                               #   in Loop: Header=BB34_2 Depth=1
	cmpb	$10, %r14b
	jne	.LBB34_9
# %bb.8:                                #   in Loop: Header=BB34_2 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB34_9:                               #   in Loop: Header=BB34_2 Depth=1
	movsbl	%r14b, %edi
	callq	metal_putc
	jmp	.LBB34_10
.LBB34_11:
	cmpb	$0, skip_osc(%rip)
	jne	.LBB34_13
# %bb.12:
	movl	$13, %edi
	callq	metal_putc
	movl	$10, %edi
	callq	metal_putc
.LBB34_13:
	xorl	%eax, %eax
	popq	%rbx
	popq	%r14
	popq	%rbp
	retq
.Lfunc_end34:
	.size	puts, .Lfunc_end34-puts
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
	jmp	.LBB35_1
	.p2align	4
.LBB35_4:                               #   in Loop: Header=BB35_1 Depth=1
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
.LBB35_1:                               # =>This Loop Header: Depth=1
                                        #     Child Loop BB35_13 Depth 2
                                        #     Child Loop BB35_17 Depth 2
                                        #     Child Loop BB35_30 Depth 2
                                        #     Child Loop BB35_36 Depth 2
                                        #     Child Loop BB35_115 Depth 2
                                        #     Child Loop BB35_120 Depth 2
                                        #     Child Loop BB35_125 Depth 2
                                        #     Child Loop BB35_138 Depth 2
                                        #     Child Loop BB35_108 Depth 2
                                        #     Child Loop BB35_86 Depth 2
	movzbl	(%r14), %ebx
	cmpl	$37, %ebx
	je	.LBB35_12
# %bb.2:                                #   in Loop: Header=BB35_1 Depth=1
	testl	%ebx, %ebx
	je	.LBB35_165
# %bb.3:                                #   in Loop: Header=BB35_1 Depth=1
	cmpb	$27, %bl
	je	.LBB35_4
# %bb.5:                                #   in Loop: Header=BB35_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_8
# %bb.6:                                #   in Loop: Header=BB35_1 Depth=1
	cmpb	$7, %bl
	jne	.LBB35_11
# %bb.7:                                #   in Loop: Header=BB35_1 Depth=1
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB35_1
	.p2align	4
.LBB35_12:                              #   in Loop: Header=BB35_1 Depth=1
	xorl	%r9d, %r9d
	addq	$2, %r14
	xorl	%ecx, %ecx
	xorl	%eax, %eax
	movl	$291, %edi                      # imm = 0x123
	.p2align	4
.LBB35_13:                              #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	-1(%r14), %edx
	leal	-32(%rdx), %esi
	cmpl	$16, %esi
	ja	.LBB35_15
# %bb.14:                               #   in Loop: Header=BB35_13 Depth=2
	jmpq	*.LJTI35_0(,%rsi,8)
.LBB35_21:                              #   in Loop: Header=BB35_13 Depth=2
	incq	%r14
	jmp	.LBB35_13
.LBB35_20:                              #   in Loop: Header=BB35_13 Depth=2
	decq	%r14
	movl	$1, %r9d
	addq	$2, %r14
	jmp	.LBB35_13
.LBB35_18:                              #   in Loop: Header=BB35_13 Depth=2
	decq	%r14
	movl	$1, %ecx
	addq	$2, %r14
	jmp	.LBB35_13
.LBB35_19:                              #   in Loop: Header=BB35_13 Depth=2
	decq	%r14
	movl	$1, %eax
	addq	$2, %r14
	jmp	.LBB35_13
	.p2align	4
.LBB35_22:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB35_24
# %bb.23:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB35_25
	.p2align	4
.LBB35_15:                              #   in Loop: Header=BB35_1 Depth=1
	leal	-48(%rdx), %esi
	decq	%r14
	xorl	%r15d, %r15d
	cmpb	$9, %sil
	ja	.LBB35_26
# %bb.16:                               #   in Loop: Header=BB35_1 Depth=1
	xorl	%r15d, %r15d
	.p2align	4
.LBB35_17:                              #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r15,%r15,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r15d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB35_17
	jmp	.LBB35_26
.LBB35_24:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB35_25:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%rdx), %edx
	movl	%edx, %r15d
	negl	%r15d
	cmovsl	%edx, %r15d
	testl	%edx, %edx
	cmovsl	%r13d, %r9d
	movzbl	(%r14), %edx
.LBB35_26:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$-1, %r8d
	cmpb	$46, %dl
	jne	.LBB35_35
# %bb.27:                               #   in Loop: Header=BB35_1 Depth=1
	movzbl	1(%r14), %edx
	cmpb	$42, %dl
	jne	.LBB35_28
# %bb.31:                               #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %esi
	cmpq	$40, %rsi
	ja	.LBB35_33
# %bb.32:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rsi, %rdx
	addq	16(%r12), %rdx
	addl	$8, %esi
	movl	%esi, (%r12)
	jmp	.LBB35_34
.LBB35_28:                              #   in Loop: Header=BB35_1 Depth=1
	incq	%r14
	leal	-48(%rdx), %esi
	xorl	%r8d, %r8d
	cmpb	$9, %sil
	ja	.LBB35_35
# %bb.29:                               #   in Loop: Header=BB35_1 Depth=1
	xorl	%r8d, %r8d
	.p2align	4
.LBB35_30:                              #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	leal	(%r8,%r8,4), %esi
	addb	$-48, %dl
	movzbl	%dl, %edx
	leal	(%rdx,%rsi,2), %r8d
	movzbl	1(%r14), %edx
	incq	%r14
	leal	-48(%rdx), %esi
	cmpb	$10, %sil
	jb	.LBB35_30
	jmp	.LBB35_35
.LBB35_8:                               #   in Loop: Header=BB35_1 Depth=1
	cmpb	$10, %bl
	jne	.LBB35_10
# %bb.9:                                #   in Loop: Header=BB35_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB35_10:                              #   in Loop: Header=BB35_1 Depth=1
	movsbl	%bl, %edi
	callq	metal_putc
.LBB35_11:                              #   in Loop: Header=BB35_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB35_1
.LBB35_33:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rsi
	movq	%rsi, 8(%r12)
.LBB35_34:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%rdx), %r8d
	addq	$2, %r14
.LBB35_35:                              #   in Loop: Header=BB35_1 Depth=1
	xorl	%edx, %edx
	jmp	.LBB35_36
	.p2align	4
.LBB35_41:                              #   in Loop: Header=BB35_36 Depth=2
	incq	%r14
.LBB35_36:                              #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movzbl	(%r14), %esi
	cmpq	$122, %rsi
	ja	.LBB35_153
# %bb.37:                               #   in Loop: Header=BB35_36 Depth=2
	jmpq	*.LJTI35_1(,%rsi,8)
.LBB35_38:                              #   in Loop: Header=BB35_36 Depth=2
	addb	$-106, %sil
	rorb	%sil
	cmpb	$8, %sil
	ja	.LBB35_41
# %bb.39:                               #   in Loop: Header=BB35_36 Depth=2
	movzbl	%sil, %esi
	btl	%esi, %edi
	jae	.LBB35_41
# %bb.40:                               #   in Loop: Header=BB35_36 Depth=2
	incl	%edx
	jmp	.LBB35_41
.LBB35_145:                             #   in Loop: Header=BB35_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB35_147
# %bb.146:                              #   in Loop: Header=BB35_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB35_148
.LBB35_63:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB35_67
# %bb.64:                               #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB35_66
# %bb.65:                               #   in Loop: Header=BB35_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB35_71
.LBB35_141:                             #   in Loop: Header=BB35_1 Depth=1
	movl	4(%r12), %edx
	cmpq	$160, %rdx
	ja	.LBB35_143
# %bb.142:                              #   in Loop: Header=BB35_1 Depth=1
	movq	%rdx, %rax
	addq	16(%r12), %rax
	addl	$16, %edx
	movl	%edx, 4(%r12)
	jmp	.LBB35_144
.LBB35_42:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %esi
	movq	%rcx, %r10
	testl	%edx, %edx
	je	.LBB35_46
# %bb.43:                               #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB35_45
# %bb.44:                               #   in Loop: Header=BB35_1 Depth=1
	movq	16(%r12), %rcx
	addq	%rsi, %rcx
	addl	$8, %esi
	movl	%esi, (%r12)
	movq	(%rcx), %r11
	jmp	.LBB35_50
.LBB35_147:                             #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB35_148:                             #   in Loop: Header=BB35_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	movl	$1, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB35_1
.LBB35_143:                             #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rdx
	movq	%rdx, 8(%r12)
.LBB35_144:                             #   in Loop: Header=BB35_1 Depth=1
	movsd	(%rax), %xmm0                   # xmm0 = mem[0],zero
	movl	%r8d, %edi
	movl	%r15d, %esi
	movl	%r9d, %edx
                                        # kill: def $ecx killed $ecx killed $rcx
	xorl	%r8d, %r8d
	callq	fnum
	incq	%r14
	jmp	.LBB35_1
.LBB35_111:                             #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	movl	%r9d, -44(%rbp)                 # 4-byte Spill
	ja	.LBB35_113
# %bb.112:                              #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB35_114
.LBB35_153:                             #   in Loop: Header=BB35_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB35_155
# %bb.154:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB35_155:                             #   in Loop: Header=BB35_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	movsbl	(%r14), %r15d
	cmpl	$27, %r15d
	jne	.LBB35_157
# %bb.156:                              #   in Loop: Header=BB35_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB35_163
.LBB35_152:                             #   in Loop: Header=BB35_1 Depth=1
	decq	%r14
	incq	%r14
	jmp	.LBB35_1
.LBB35_149:                             #   in Loop: Header=BB35_1 Depth=1
	cmpb	$0, skip_osc(%rip)
	jne	.LBB35_151
# %bb.150:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$37, %edi
	callq	metal_putc
.LBB35_151:                             #   in Loop: Header=BB35_1 Depth=1
	incl	outn(%rip)
	incq	%r14
	jmp	.LBB35_1
.LBB35_51:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %ecx
	testl	%edx, %edx
	je	.LBB35_55
# %bb.52:                               #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB35_54
# %bb.53:                               #   in Loop: Header=BB35_1 Depth=1
	movq	16(%r12), %rdx
	addq	%rcx, %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	movq	(%rdx), %rdi
	jmp	.LBB35_59
.LBB35_72:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB35_74
# %bb.73:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB35_75
.LBB35_80:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%r12), %ecx
	cmpq	$40, %rcx
	ja	.LBB35_82
# %bb.81:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, %rax
	addq	16(%r12), %rax
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB35_83
.LBB35_67:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB35_69
# %bb.68:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB35_70
.LBB35_46:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %esi
	ja	.LBB35_48
# %bb.47:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rsi, %rcx
	addq	16(%r12), %rcx
	leal	8(%rsi), %edx
	movl	%edx, (%r12)
	jmp	.LBB35_49
.LBB35_66:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB35_71
.LBB35_45:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %r11
	jmp	.LBB35_50
.LBB35_113:                             #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB35_114:                             #   in Loop: Header=BB35_1 Depth=1
	movq	(%rax), %rcx
	testq	%rcx, %rcx
	movl	$.L.str.1, %eax
	cmoveq	%rax, %rcx
	movl	%r8d, %eax
	xorl	%r13d, %r13d
	.p2align	4
.LBB35_115:                             #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movq	%r13, %rbx
	incq	%r13
	cmpb	$0, (%rcx,%rbx)
	je	.LBB35_117
# %bb.116:                              #   in Loop: Header=BB35_115 Depth=2
	cmpq	%rax, %rbx
	jb	.LBB35_115
.LBB35_117:                             #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, -56(%rbp)                 # 8-byte Spill
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB35_118
.LBB35_123:                             #   in Loop: Header=BB35_1 Depth=1
	cmpq	$1, %r13
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jne	.LBB35_124
.LBB35_127:                             #   in Loop: Header=BB35_1 Depth=1
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	movq	-64(%rbp), %r12                 # 8-byte Reload
	je	.LBB35_128
# %bb.136:                              #   in Loop: Header=BB35_1 Depth=1
	incl	%r15d
	movl	%r15d, %eax
	leaq	1(%rbx), %rcx
	subl	%ecx, %eax
	testl	%eax, %eax
	movl	$1, %r13d
	jle	.LBB35_164
# %bb.137:                              #   in Loop: Header=BB35_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	subl	%ebx, %r15d
	jmp	.LBB35_138
	.p2align	4
.LBB35_140:                             #   in Loop: Header=BB35_138 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$1, %r15d
	jbe	.LBB35_164
.LBB35_138:                             #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB35_140
# %bb.139:                              #   in Loop: Header=BB35_138 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB35_140
.LBB35_124:                             #   in Loop: Header=BB35_1 Depth=1
	xorl	%r12d, %r12d
	jmp	.LBB35_125
	.p2align	4
.LBB35_126:                             #   in Loop: Header=BB35_125 Depth=2
	movb	$1, skip_osc(%rip)
.LBB35_135:                             #   in Loop: Header=BB35_125 Depth=2
	incl	outn(%rip)
	incq	%r12
	cmpq	%r12, %rbx
	je	.LBB35_127
.LBB35_125:                             #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movsbl	(%rax,%r12), %r13d
	cmpl	$27, %r13d
	je	.LBB35_126
# %bb.129:                              #   in Loop: Header=BB35_125 Depth=2
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_132
# %bb.130:                              #   in Loop: Header=BB35_125 Depth=2
	cmpb	$7, %r13b
	jne	.LBB35_135
# %bb.131:                              #   in Loop: Header=BB35_125 Depth=2
	movb	$0, skip_osc(%rip)
	jmp	.LBB35_135
	.p2align	4
.LBB35_132:                             #   in Loop: Header=BB35_125 Depth=2
	cmpb	$10, %r13b
	jne	.LBB35_134
# %bb.133:                              #   in Loop: Header=BB35_125 Depth=2
	movl	$13, %edi
	callq	metal_putc
.LBB35_134:                             #   in Loop: Header=BB35_125 Depth=2
	movl	%r13d, %edi
	callq	metal_putc
	movq	-56(%rbp), %rax                 # 8-byte Reload
	jmp	.LBB35_135
.LBB35_157:                             #   in Loop: Header=BB35_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_160
# %bb.158:                              #   in Loop: Header=BB35_1 Depth=1
	cmpb	$7, %r15b
	jne	.LBB35_163
# %bb.159:                              #   in Loop: Header=BB35_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB35_163
.LBB35_74:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB35_75:                              #   in Loop: Header=BB35_1 Depth=1
	movq	(%rax), %r15
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_77
# %bb.76:                               #   in Loop: Header=BB35_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	jmp	.LBB35_79
.LBB35_77:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpb	$0, skip_osc(%rip)
	jne	.LBB35_79
# %bb.78:                               #   in Loop: Header=BB35_1 Depth=1
	movl	$120, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB35_79:                              #   in Loop: Header=BB35_1 Depth=1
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
	jmp	.LBB35_62
.LBB35_82:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rax
	leaq	8(%rax), %rcx
	movq	%rcx, 8(%r12)
.LBB35_83:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%rax), %r13d
	testl	%r9d, %r9d
	je	.LBB35_84
# %bb.98:                               #   in Loop: Header=BB35_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB35_100
# %bb.99:                               #   in Loop: Header=BB35_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB35_106
.LBB35_69:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB35_70:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%rdx), %edi
.LBB35_71:                              #   in Loop: Header=BB35_1 Depth=1
	xorl	%edx, %edx
	cmpb	$88, (%r14)
	sete	%dl
	subq	$8, %rsp
	movl	$16, %esi
	jmp	.LBB35_60
.LBB35_48:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
.LBB35_49:                              #   in Loop: Header=BB35_1 Depth=1
	movslq	(%rcx), %r11
.LBB35_50:                              #   in Loop: Header=BB35_1 Depth=1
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
	jmp	.LBB35_61
.LBB35_118:                             #   in Loop: Header=BB35_1 Depth=1
	leal	1(%r15), %r12d
	movl	%r12d, %eax
	subl	%r13d, %eax
	testl	%eax, %eax
	jle	.LBB35_123
# %bb.119:                              #   in Loop: Header=BB35_1 Depth=1
	movzbl	skip_osc(%rip), %eax
	subl	%ebx, %r12d
	jmp	.LBB35_120
	.p2align	4
.LBB35_122:                             #   in Loop: Header=BB35_120 Depth=2
	incl	outn(%rip)
	decl	%r12d
	movl	%ecx, %eax
	cmpl	$1, %r12d
	jbe	.LBB35_123
.LBB35_120:                             #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB35_122
# %bb.121:                              #   in Loop: Header=BB35_120 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB35_122
.LBB35_128:                             #   in Loop: Header=BB35_1 Depth=1
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB35_1
.LBB35_55:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$40, %ecx
	ja	.LBB35_57
# %bb.56:                               #   in Loop: Header=BB35_1 Depth=1
	movq	%rcx, %rdx
	addq	16(%r12), %rdx
	addl	$8, %ecx
	movl	%ecx, (%r12)
	jmp	.LBB35_58
.LBB35_84:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$2, %r15d
	jl	.LBB35_89
# %bb.85:                               #   in Loop: Header=BB35_1 Depth=1
	movzbl	skip_osc(%rip), %ecx
	incl	%r15d
	jmp	.LBB35_86
	.p2align	4
.LBB35_88:                              #   in Loop: Header=BB35_86 Depth=2
	incl	outn(%rip)
	decl	%r15d
	movl	%eax, %ecx
	cmpl	$2, %r15d
	jbe	.LBB35_89
.LBB35_86:                              #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB35_88
# %bb.87:                               #   in Loop: Header=BB35_86 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB35_88
.LBB35_89:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$27, %r13d
	jne	.LBB35_91
# %bb.90:                               #   in Loop: Header=BB35_1 Depth=1
	movb	$1, skip_osc(%rip)
	jmp	.LBB35_97
.LBB35_54:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rcx
	leaq	8(%rcx), %rdx
	movq	%rdx, 8(%r12)
	movq	(%rcx), %rdi
	jmp	.LBB35_59
.LBB35_100:                             #   in Loop: Header=BB35_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_103
# %bb.101:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB35_106
# %bb.102:                              #   in Loop: Header=BB35_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB35_106
.LBB35_160:                             #   in Loop: Header=BB35_1 Depth=1
	cmpb	$10, %r15b
	jne	.LBB35_162
# %bb.161:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB35_162:                             #   in Loop: Header=BB35_1 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	movl	outn(%rip), %eax
.LBB35_163:                             #   in Loop: Header=BB35_1 Depth=1
	incl	%eax
	movl	%eax, outn(%rip)
	jmp	.LBB35_164
.LBB35_57:                              #   in Loop: Header=BB35_1 Depth=1
	movq	8(%r12), %rdx
	leaq	8(%rdx), %rcx
	movq	%rcx, 8(%r12)
.LBB35_58:                              #   in Loop: Header=BB35_1 Depth=1
	movl	(%rdx), %edi
.LBB35_59:                              #   in Loop: Header=BB35_1 Depth=1
	subq	$8, %rsp
	movl	$10, %esi
	xorl	%edx, %edx
.LBB35_60:                              #   in Loop: Header=BB35_1 Depth=1
	movl	%r15d, %ecx
                                        # kill: def $r8d killed $r8d killed $r8
	pushq	$0
	pushq	$0
.LBB35_61:                              #   in Loop: Header=BB35_1 Depth=1
	pushq	%rax
.LBB35_62:                              #   in Loop: Header=BB35_1 Depth=1
	callq	unum
	addq	$32, %rsp
	incq	%r14
	jmp	.LBB35_1
.LBB35_91:                              #   in Loop: Header=BB35_1 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB35_94
# %bb.92:                               #   in Loop: Header=BB35_1 Depth=1
	cmpl	$7, %r13d
	jne	.LBB35_97
# %bb.93:                               #   in Loop: Header=BB35_1 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB35_97
.LBB35_103:                             #   in Loop: Header=BB35_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB35_105
# %bb.104:                              #   in Loop: Header=BB35_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB35_105:                             #   in Loop: Header=BB35_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB35_106:                             #   in Loop: Header=BB35_1 Depth=1
	movl	outn(%rip), %eax
	incl	%eax
	movl	%eax, outn(%rip)
	cmpl	$2, %r15d
	movl	$1, %r13d
	jl	.LBB35_164
# %bb.107:                              #   in Loop: Header=BB35_1 Depth=1
	movzbl	skip_osc(%rip), %edx
	incl	%r15d
	jmp	.LBB35_108
	.p2align	4
.LBB35_110:                             #   in Loop: Header=BB35_108 Depth=2
	incl	%eax
	movl	%eax, outn(%rip)
	decl	%r15d
	movl	%ecx, %edx
	cmpl	$2, %r15d
	jbe	.LBB35_164
.LBB35_108:                             #   Parent Loop BB35_1 Depth=1
                                        # =>  This Inner Loop Header: Depth=2
	movb	$1, %cl
	testb	$1, %dl
	jne	.LBB35_110
# %bb.109:                              #   in Loop: Header=BB35_108 Depth=2
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	movl	outn(%rip), %eax
	jmp	.LBB35_110
.LBB35_164:                             #   in Loop: Header=BB35_1 Depth=1
	incq	%r14
	jmp	.LBB35_1
.LBB35_94:                              #   in Loop: Header=BB35_1 Depth=1
	cmpl	$10, %r13d
	jne	.LBB35_96
# %bb.95:                               #   in Loop: Header=BB35_1 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB35_96:                              #   in Loop: Header=BB35_1 Depth=1
	movl	%r13d, %edi
	callq	metal_putc
.LBB35_97:                              #   in Loop: Header=BB35_1 Depth=1
	incl	outn(%rip)
	movl	$1, %r13d
	incq	%r14
	jmp	.LBB35_1
.LBB35_165:
	movl	outn(%rip), %eax
	addq	$24, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.Lfunc_end35:
	.size	vprintf, .Lfunc_end35-vprintf
	.section	.rodata,"a",@progbits
	.p2align	3, 0x0
.LJTI35_0:
	.quad	.LBB35_21
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_21
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_22
	.quad	.LBB35_18
	.quad	.LBB35_15
	.quad	.LBB35_20
	.quad	.LBB35_15
	.quad	.LBB35_15
	.quad	.LBB35_19
.LJTI35_1:
	.quad	.LBB35_152
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_149
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_145
	.quad	.LBB35_141
	.quad	.LBB35_145
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_38
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_63
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_80
	.quad	.LBB35_42
	.quad	.LBB35_145
	.quad	.LBB35_141
	.quad	.LBB35_145
	.quad	.LBB35_38
	.quad	.LBB35_42
	.quad	.LBB35_38
	.quad	.LBB35_153
	.quad	.LBB35_38
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_72
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_111
	.quad	.LBB35_38
	.quad	.LBB35_51
	.quad	.LBB35_153
	.quad	.LBB35_153
	.quad	.LBB35_63
	.quad	.LBB35_153
	.quad	.LBB35_38
                                        # -- End function
	.text
	.p2align	4                               # -- Begin function oc
	.type	oc,@function
oc:                                     # @oc
# %bb.0:
	cmpl	$27, %edi
	jne	.LBB36_2
# %bb.1:
	movb	$1, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB36_2:
	cmpb	$1, skip_osc(%rip)
	jne	.LBB36_5
# %bb.3:
	cmpl	$7, %edi
	jne	.LBB36_8
# %bb.4:
	movb	$0, skip_osc(%rip)
	incl	outn(%rip)
	retq
.LBB36_5:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%rax
	cmpl	$10, %edi
	jne	.LBB36_7
# %bb.6:
	movl	%edi, %ebx
	movl	$13, %edi
	callq	metal_putc
	movl	%ebx, %edi
.LBB36_7:
	callq	metal_putc
	addq	$8, %rsp
	popq	%rbx
	popq	%rbp
.LBB36_8:
	incl	outn(%rip)
	retq
.Lfunc_end36:
	.size	oc, .Lfunc_end36-oc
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
	jne	.LBB37_2
# %bb.1:
	movb	$48, -80(%rbp)
	movl	$1, %r12d
	jmp	.LBB37_9
.LBB37_2:
	testq	%rdi, %rdi
	je	.LBB37_3
# %bb.4:
	movl	%esi, %esi
	xorl	%r12d, %r12d
	jmp	.LBB37_5
	.p2align	4
.LBB37_7:                               #   in Loop: Header=BB37_5 Depth=1
	movq	%rdi, %rax
	xorl	%edx, %edx
	divq	%rsi
.LBB37_8:                               #   in Loop: Header=BB37_5 Depth=1
	movzbl	(%rcx,%rdx), %edx
	movb	%dl, -80(%rbp,%r12)
	incq	%r12
	cmpq	%rsi, %rdi
	movq	%rax, %rdi
	jb	.LBB37_9
.LBB37_5:                               # =>This Inner Loop Header: Depth=1
	movq	%rdi, %rax
	shrq	$32, %rax
	jne	.LBB37_7
# %bb.6:                                #   in Loop: Header=BB37_5 Depth=1
	movl	%edi, %eax
	xorl	%edx, %edx
	divl	%esi
                                        # kill: def $edx killed $edx def $rdx
                                        # kill: def $eax killed $eax def $rax
	jmp	.LBB37_8
.LBB37_3:
	xorl	%r12d, %r12d
.LBB37_9:
	cmpl	%r14d, %r12d
	movl	%r14d, %r15d
	cmovgl	%r12d, %r15d
	movl	%r8d, %eax
	orl	24(%rbp), %eax
	addl	%r15d, %eax
	movl	%eax, -44(%rbp)                 # 4-byte Spill
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB37_16
# %bb.10:
	cmpl	$0, 16(%rbp)
	setne	%al
	testl	%r14d, %r14d
	sets	%cl
	testb	%al, %cl
	jne	.LBB37_16
# %bb.11:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB37_16
# %bb.12:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB37_13
	.p2align	4
.LBB37_15:                              #   in Loop: Header=BB37_13 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB37_16
.LBB37_13:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB37_15
# %bb.14:                               #   in Loop: Header=BB37_13 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB37_15
.LBB37_16:
	cmpl	$0, 24(%rbp)
	je	.LBB37_18
# %bb.17:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB37_22
.LBB37_21:
	callq	metal_putc
.LBB37_22:
	incl	outn(%rip)
.LBB37_23:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	jne	.LBB37_31
# %bb.24:
	testl	%r14d, %r14d
	jns	.LBB37_31
# %bb.25:
	cmpl	$0, 16(%rbp)
	je	.LBB37_31
# %bb.26:
	movl	%r13d, %ebx
	subl	-44(%rbp), %ebx                 # 4-byte Folded Reload
	jle	.LBB37_31
# %bb.27:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB37_28
	.p2align	4
.LBB37_30:                              #   in Loop: Header=BB37_28 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB37_31
.LBB37_28:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB37_30
# %bb.29:                               #   in Loop: Header=BB37_28 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB37_30
.LBB37_31:
	subl	%r12d, %r15d
	jle	.LBB37_36
# %bb.32:
	movzbl	skip_osc(%rip), %eax
	incl	%r15d
	jmp	.LBB37_33
	.p2align	4
.LBB37_35:                              #   in Loop: Header=BB37_33 Depth=1
	incl	outn(%rip)
	decl	%r15d
	movl	%ecx, %eax
	cmpl	$1, %r15d
	jbe	.LBB37_36
.LBB37_33:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB37_35
# %bb.34:                               #   in Loop: Header=BB37_33 Depth=1
	movl	$48, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB37_35
.LBB37_36:
	testl	%r12d, %r12d
	je	.LBB37_47
# %bb.37:
	movslq	%r12d, %r14
	jmp	.LBB37_38
	.p2align	4
.LBB37_39:                              #   in Loop: Header=BB37_38 Depth=1
	movb	$1, skip_osc(%rip)
.LBB37_46:                              #   in Loop: Header=BB37_38 Depth=1
	decq	%r14
	incl	outn(%rip)
	testq	%r14, %r14
	je	.LBB37_47
.LBB37_38:                              # =>This Inner Loop Header: Depth=1
	movsbl	-81(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB37_39
# %bb.40:                               #   in Loop: Header=BB37_38 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB37_43
# %bb.41:                               #   in Loop: Header=BB37_38 Depth=1
	cmpb	$7, %r15b
	jne	.LBB37_46
# %bb.42:                               #   in Loop: Header=BB37_38 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB37_46
	.p2align	4
.LBB37_43:                              #   in Loop: Header=BB37_38 Depth=1
	cmpb	$10, %r15b
	jne	.LBB37_45
# %bb.44:                               #   in Loop: Header=BB37_38 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB37_45:                              #   in Loop: Header=BB37_38 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB37_46
.LBB37_47:
	cmpl	$0, -48(%rbp)                   # 4-byte Folded Reload
	je	.LBB37_53
# %bb.48:
	subl	-44(%rbp), %r13d                # 4-byte Folded Reload
	jle	.LBB37_53
# %bb.49:
	movzbl	skip_osc(%rip), %eax
	incl	%r13d
	jmp	.LBB37_50
	.p2align	4
.LBB37_52:                              #   in Loop: Header=BB37_50 Depth=1
	incl	outn(%rip)
	decl	%r13d
	movl	%ecx, %eax
	cmpl	$1, %r13d
	jbe	.LBB37_53
.LBB37_50:                              # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB37_52
# %bb.51:                               #   in Loop: Header=BB37_50 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB37_52
.LBB37_53:
	addq	$40, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB37_18:
	cmpl	$0, 32(%rbp)
	je	.LBB37_23
# %bb.19:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB37_21
	jmp	.LBB37_22
.Lfunc_end37:
	.size	unum, .Lfunc_end37-unum
                                        # -- End function
	.p2align	4                               # -- Begin function pad
	.type	pad,@function
pad:                                    # @pad
# %bb.0:
	testl	%edi, %edi
	jle	.LBB38_6
# %bb.1:
	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%r14
	pushq	%rbx
	movl	%esi, %ebx
	movl	%edi, %r14d
	movzbl	skip_osc(%rip), %ecx
	incl	%r14d
	jmp	.LBB38_2
	.p2align	4
.LBB38_4:                               #   in Loop: Header=BB38_2 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%eax, %ecx
	cmpl	$1, %r14d
	jbe	.LBB38_5
.LBB38_2:                               # =>This Inner Loop Header: Depth=1
	movb	$1, %al
	testb	$1, %cl
	jne	.LBB38_4
# %bb.3:                                #   in Loop: Header=BB38_2 Depth=1
	movl	%ebx, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %eax
	jmp	.LBB38_4
.LBB38_5:
	popq	%rbx
	popq	%r14
	popq	%rbp
.LBB38_6:
	retq
.Lfunc_end38:
	.size	pad, .Lfunc_end38-pad
                                        # -- End function
	.section	.rodata.cst16,"aM",@progbits,16
	.p2align	4, 0x0                          # -- Begin function fnum
.LCPI39_0:
	.quad	0x8000000000000000              # double -0
	.quad	0x8000000000000000              # double -0
.LCPI39_5:
	.long	1127219200                      # 0x43300000
	.long	1160773632                      # 0x45300000
	.long	0                               # 0x0
	.long	0                               # 0x0
.LCPI39_6:
	.quad	0x4330000000000000              # double 4503599627370496
	.quad	0x4530000000000000              # double 1.9342813113834067E+25
	.section	.rodata.cst8,"aM",@progbits,8
	.p2align	3, 0x0
.LCPI39_1:
	.quad	0x4024000000000000              # double 10
.LCPI39_2:
	.quad	0x3ff0000000000000              # double 1
.LCPI39_3:
	.quad	0x3fe0000000000000              # double 0.5
.LCPI39_4:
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
	jp	.LBB39_135
# %bb.1:
	movl	%ecx, %r15d
	movl	%edx, %r11d
	movapd	.LCPI39_0(%rip), %xmm5          # xmm5 = [-0.0E+0,-0.0E+0]
	xorpd	%xmm0, %xmm5
	maxsd	%xmm0, %xmm5
	testl	%edi, %edi
	movl	$6, %r9d
	cmovnsl	%edi, %r9d
	testl	%r8d, %r8d
	je	.LBB39_9
# %bb.2:
	cmpl	$1, %r9d
	movl	%r9d, %edi
	adcl	$0, %edi
	xorpd	%xmm1, %xmm1
	xorl	%esi, %esi
	ucomisd	%xmm1, %xmm0
	jne	.LBB39_3
	jnp	.LBB39_12
.LBB39_3:
	ucomisd	.LCPI39_1(%rip), %xmm5
	movapd	%xmm5, %xmm1
	jb	.LBB39_6
# %bb.4:
	xorl	%esi, %esi
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	movapd	%xmm5, %xmm1
	.p2align	4
.LBB39_5:                               # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	incl	%esi
	ucomisd	%xmm2, %xmm1
	jae	.LBB39_5
.LBB39_6:
	movsd	.LCPI39_2(%rip), %xmm2          # xmm2 = [1.0E+0,0.0E+0]
	ucomisd	%xmm1, %xmm2
	jbe	.LBB39_13
# %bb.7:
	movsd	.LCPI39_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_8:                               # =>This Inner Loop Header: Depth=1
	mulsd	%xmm3, %xmm1
	decl	%esi
	ucomisd	%xmm1, %xmm2
	ja	.LBB39_8
	jmp	.LBB39_13
.LBB39_9:
	testl	%r9d, %r9d
	je	.LBB39_21
# %bb.10:
	movl	%r9d, %eax
	andl	$7, %eax
	cmpl	$8, %r9d
	jae	.LBB39_22
# %bb.11:
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB39_25
.LBB39_12:
	movapd	%xmm5, %xmm1
.LBB39_13:
	cmpl	$-4, %esi
	setge	%al
	cmpl	%edi, %esi
	setl	%cl
	testb	%cl, %al
	je	.LBB39_17
# %bb.14:
	movl	%esi, %r8d
	notl	%r8d
	addl	%edi, %r8d
	testl	%r8d, %r8d
	jle	.LBB39_42
# %bb.15:
	movl	%edi, %ecx
	subl	%esi, %ecx
	addl	$-2, %ecx
	movl	%r8d, %eax
	andl	$7, %eax
	cmpl	$7, %ecx
	jae	.LBB39_44
# %bb.16:
	movl	%r11d, %r13d
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB39_47
.LBB39_17:
	leal	-1(%rdi), %ecx
	cmpl	$2, %r9d
	jb	.LBB39_20
# %bb.18:
	leal	-2(%rdi), %edx
	movl	%ecx, %eax
	andl	$7, %eax
	cmpl	$7, %edx
	jae	.LBB39_71
# %bb.19:
	movsd	.LCPI39_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB39_74
.LBB39_20:
	movsd	.LCPI39_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	jmp	.LBB39_76
.LBB39_21:
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB39_27
.LBB39_22:
	movl	%r9d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_23:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB39_23
# %bb.24:
	testl	%eax, %eax
	je	.LBB39_27
.LBB39_25:
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_26:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB39_26
.LBB39_27:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI39_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %rsi
	andq	%rcx, %rsi
	orq	%rax, %rsi
	xorl	%r12d, %r12d
	movabsq	$-3689348814741910323, %r8      # imm = 0xCCCCCCCCCCCCCCCD
	movq	%rsi, %rcx
	.p2align	4
.LBB39_28:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB39_28
# %bb.29:
	movslq	%r12d, %rdx
	cmpl	$32, %edx
	jae	.LBB39_31
# %bb.30:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB39_35
.LBB39_31:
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
.LBB39_32:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB39_32
# %bb.33:
	cmpq	%rcx, %r12
	jne	.LBB39_35
# %bb.34:
	movq	%rcx, %rax
	orq	$1, %rax
	decq	%rcx
	jmp	.LBB39_37
.LBB39_35:
	leaq	-80(%rbp), %r8
	addq	%r8, %rdx
	decq	%rdx
	subq	%rcx, %rax
	decq	%rcx
	addq	%rdi, %rax
	.p2align	4
.LBB39_36:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx), %r8d
	movb	%r8b, -143(%rbp,%rcx)
	incq	%rcx
	decq	%rdx
	cmpq	%rcx, %rdi
	jne	.LBB39_36
.LBB39_37:
	testl	%r9d, %r9d
	je	.LBB39_105
# %bb.38:
	movb	$46, -144(%rbp,%r12)
	cmpq	$57, %rcx
	ja	.LBB39_43
# %bb.39:
	movq	%rsi, %xmm1
	punpckldq	.LCPI39_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI39_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	movl	$1, %ecx
	movsd	.LCPI39_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_40:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	movb	%dl, -144(%rbp,%rax)
	leaq	1(%rax), %r12
	cmpl	%r9d, %ecx
	jae	.LBB39_105
# %bb.41:                               #   in Loop: Header=BB39_40 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	incl	%ecx
	cmpq	$59, %rax
	movq	%r12, %rax
	jb	.LBB39_40
	jmp	.LBB39_105
.LBB39_42:
	movl	%r11d, %r13d
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	jmp	.LBB39_49
.LBB39_43:
	addl	$2, %ecx
	movl	%ecx, %r12d
	jmp	.LBB39_105
.LBB39_44:
	movl	%r8d, %ecx
	andl	$2147483640, %ecx               # imm = 0x7FFFFFF8
	movsd	.LCPI39_3(%rip), %xmm1          # xmm1 = [5.0E-1,0.0E+0]
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_45:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	divsd	%xmm2, %xmm1
	addl	$-8, %ecx
	jne	.LBB39_45
# %bb.46:
	movl	%r11d, %r13d
	testl	%eax, %eax
	je	.LBB39_49
.LBB39_47:
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_48:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm1
	decl	%eax
	jne	.LBB39_48
.LBB39_49:
	addsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %rax
	movq	%rax, %rcx
	movapd	%xmm5, %xmm1
	subsd	.LCPI39_4(%rip), %xmm1
	sarq	$63, %rcx
	cvttsd2si	%xmm1, %r10
	andq	%rcx, %r10
	orq	%rax, %r10
	xorl	%r9d, %r9d
	movabsq	$-3689348814741910323, %r11     # imm = 0xCCCCCCCCCCCCCCCD
	movq	%r10, %rcx
	.p2align	4
.LBB39_50:                              # =>This Inner Loop Header: Depth=1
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
	ja	.LBB39_50
# %bb.51:
	movslq	%r9d, %rcx
	cmpl	$32, %ecx
	jae	.LBB39_53
# %bb.52:
	movl	$2, %eax
	xorl	%r12d, %r12d
	jmp	.LBB39_57
.LBB39_53:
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
.LBB39_54:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB39_54
# %bb.55:
	cmpq	%r12, %r9
	jne	.LBB39_57
# %bb.56:
	orq	$1, %r12
	jmp	.LBB39_60
.LBB39_57:
	leaq	-192(%rbp), %rdx
	addq	%rcx, %rdx
	decq	%rdx
	leaq	(%r12,%rbp), %r11
	addq	$-144, %r11
	subq	%r9, %r12
	xorl	%ecx, %ecx
	.p2align	4
.LBB39_58:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rdx,%rcx), %r14d
	movb	%r14b, (%r11)
	decq	%rcx
	incq	%r11
	cmpq	%rcx, %r12
	jne	.LBB39_58
# %bb.59:
	notq	%rcx
	addq	%rax, %rcx
	movq	%rcx, %r12
.LBB39_60:
	movl	%r13d, %r11d
	testl	%r8d, %r8d
	jle	.LBB39_68
# %bb.61:
	movq	%r10, %xmm1
	punpckldq	.LCPI39_5(%rip), %xmm1  # xmm1 = xmm1[0],mem[0],xmm1[1],mem[1]
	subpd	.LCPI39_6(%rip), %xmm1
	movapd	%xmm1, %xmm2
	unpckhpd	%xmm1, %xmm2                    # xmm2 = xmm2[1],xmm1[1]
	addsd	%xmm1, %xmm2
	subsd	%xmm2, %xmm5
	xorl	%ecx, %ecx
	movsd	.LCPI39_1(%rip), %xmm1          # xmm1 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_62:                              # =>This Inner Loop Header: Depth=1
	mulsd	%xmm1, %xmm5
	cvttsd2si	%xmm5, %edx
	addb	$48, %dl
	leaq	1(%rcx), %rax
	movb	%dl, -80(%rbp,%rcx)
	cmpl	%eax, %r8d
	jbe	.LBB39_64
# %bb.63:                               #   in Loop: Header=BB39_62 Depth=1
	cvttpd2dq	%xmm5, %xmm2
	cvtdq2pd	%xmm2, %xmm2
	subsd	%xmm2, %xmm5
	cmpq	$29, %rcx
	movq	%rax, %rcx
	jb	.LBB39_62
.LBB39_64:
	subl	%esi, %edi
	addl	$-2, %edi
	cmpl	$29, %edi
	movl	$29, %ecx
	cmovbl	%edi, %ecx
	incl	%ecx
	.p2align	4
.LBB39_65:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rax)
	jne	.LBB39_69
# %bb.66:                               #   in Loop: Header=BB39_65 Depth=1
	decq	%rax
	decl	%ecx
	leal	1(%rax), %edx
	cmpl	$1, %edx
	jg	.LBB39_65
.LBB39_68:
	movl	%r9d, %r12d
	jmp	.LBB39_105
.LBB39_69:
	movb	$46, -144(%rbp,%r9)
	cmpl	$32, %ecx
	jae	.LBB39_88
# %bb.70:
	xorl	%edx, %edx
	jmp	.LBB39_91
.LBB39_71:
	movl	%ecx, %edx
	andl	$-8, %edx
	movsd	.LCPI39_3(%rip), %xmm3          # xmm3 = [5.0E-1,0.0E+0]
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_72:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	divsd	%xmm2, %xmm3
	addl	$-8, %edx
	jne	.LBB39_72
# %bb.73:
	testl	%eax, %eax
	je	.LBB39_76
.LBB39_74:
	movsd	.LCPI39_1(%rip), %xmm2          # xmm2 = [1.0E+1,0.0E+0]
	.p2align	4
.LBB39_75:                              # =>This Inner Loop Header: Depth=1
	divsd	%xmm2, %xmm3
	decl	%eax
	jne	.LBB39_75
.LBB39_76:
	addsd	%xmm3, %xmm1
	movsd	.LCPI39_1(%rip), %xmm3          # xmm3 = [1.0E+1,0.0E+0]
	ucomisd	%xmm3, %xmm1
	sbbl	$-1, %esi
	ucomisd	%xmm3, %xmm1
	jb	.LBB39_78
# %bb.77:
	divsd	%xmm3, %xmm1
.LBB39_78:
	cvttsd2si	%xmm1, %edx
	leal	48(%rdx), %eax
	movb	%al, -144(%rbp)
	movl	$1, %eax
	cmpl	$2, %r9d
	jb	.LBB39_102
# %bb.79:
	xorps	%xmm2, %xmm2
	cvtsi2sd	%edx, %xmm2
	subsd	%xmm2, %xmm1
	movl	%ecx, %edx
	cmpl	$1, %ecx
	jne	.LBB39_81
# %bb.80:
	xorl	%r8d, %r8d
	jmp	.LBB39_84
.LBB39_81:
	movl	%edx, %r9d
	andl	$2147483646, %r9d               # imm = 0x7FFFFFFE
	xorl	%r8d, %r8d
	.p2align	4
.LBB39_82:                              # =>This Inner Loop Header: Depth=1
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
	jne	.LBB39_82
# %bb.83:
	testb	$1, %dl
	je	.LBB39_85
.LBB39_84:
	mulsd	.LCPI39_1(%rip), %xmm1
	cvttsd2si	%xmm1, %r9d
	addb	$48, %r9b
	movb	%r9b, -80(%rbp,%r8)
.LBB39_85:
	testl	%ecx, %ecx
	je	.LBB39_102
	.p2align	4
.LBB39_86:                              # =>This Inner Loop Header: Depth=1
	cmpb	$48, -81(%rbp,%rdx)
	jne	.LBB39_94
# %bb.87:                               #   in Loop: Header=BB39_86 Depth=1
	decq	%rdx
	decl	%edi
	cmpl	$1, %edi
	jg	.LBB39_86
	jmp	.LBB39_102
.LBB39_88:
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
.LBB39_89:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%r8), %xmm2
	movapd	-64(%rbp,%r8), %xmm1
	movupd	%xmm2, -16(%rdi,%r8)
	movupd	%xmm1, (%rdi,%r8)
	addq	$32, %r8
	cmpq	%r8, %rcx
	jne	.LBB39_89
# %bb.90:
	cmpl	%esi, %edx
	je	.LBB39_105
.LBB39_91:
	leaq	(%rdx,%rbp), %rcx
	addq	$-80, %rcx
	subq	%rdx, %rax
	leaq	(%r12,%rbp), %rsi
	addq	$-144, %rsi
	xorl	%edx, %edx
	.p2align	4
.LBB39_92:                              # =>This Inner Loop Header: Depth=1
	movzbl	(%rcx,%rdx), %edi
	movb	%dil, (%rsi,%rdx)
	incq	%rdx
	cmpq	%rdx, %rax
	jne	.LBB39_92
# %bb.93:
	addq	%rdx, %r12
	jmp	.LBB39_105
.LBB39_94:
	movb	$46, -143(%rbp)
	cmpl	$32, %edx
	jae	.LBB39_96
# %bb.95:
	movl	$2, %eax
	xorl	%ecx, %ecx
	jmp	.LBB39_99
.LBB39_96:
	movl	%edx, %ecx
	andl	$2147483616, %ecx               # imm = 0x7FFFFFE0
	leaq	2(%rcx), %rax
	xorl	%edi, %edi
	.p2align	4
.LBB39_97:                              # =>This Inner Loop Header: Depth=1
	movapd	-80(%rbp,%rdi), %xmm2
	movapd	-64(%rbp,%rdi), %xmm1
	movupd	%xmm2, -142(%rbp,%rdi)
	movupd	%xmm1, -126(%rbp,%rdi)
	addq	$32, %rdi
	cmpq	%rdi, %rcx
	jne	.LBB39_97
# %bb.98:
	cmpq	%rcx, %rdx
	je	.LBB39_102
.LBB39_99:
	leaq	(%rcx,%rbp), %rdi
	addq	$-80, %rdi
	subq	%rcx, %rdx
	leaq	(%rax,%rbp), %r8
	addq	$-144, %r8
	xorl	%ecx, %ecx
	.p2align	4
.LBB39_100:                             # =>This Inner Loop Header: Depth=1
	movzbl	(%rdi,%rcx), %r9d
	movb	%r9b, (%r8,%rcx)
	incq	%rcx
	cmpq	%rcx, %rdx
	jne	.LBB39_100
# %bb.101:
	addq	%rcx, %rax
.LBB39_102:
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
	jb	.LBB39_104
# %bb.103:
	imulq	$1374389535, %rsi, %rdi         # imm = 0x51EB851F
	shrq	$37, %rdi
	addb	$48, %dil
	addl	$3, %eax
	movb	%dil, -144(%rbp,%rdx)
	movl	%eax, %edx
.LBB39_104:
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
.LBB39_105:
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
	je	.LBB39_130
.LBB39_106:
	xorpd	%xmm1, %xmm1
	ucomisd	%xmm0, %xmm1
	jbe	.LBB39_128
# %bb.107:
	movl	$45, %edi
	cmpb	$0, skip_osc(%rip)
	jne	.LBB39_109
.LBB39_108:
	callq	metal_putc
.LBB39_109:
	incl	outn(%rip)
.LBB39_110:
	testl	%r12d, %r12d
	jle	.LBB39_121
# %bb.111:
	movl	%r12d, %r12d
	xorl	%r14d, %r14d
	jmp	.LBB39_114
	.p2align	4
.LBB39_112:                             #   in Loop: Header=BB39_114 Depth=1
	movb	$1, skip_osc(%rip)
.LBB39_113:                             #   in Loop: Header=BB39_114 Depth=1
	incl	outn(%rip)
	incq	%r14
	cmpq	%r14, %r12
	je	.LBB39_121
.LBB39_114:                             # =>This Inner Loop Header: Depth=1
	movsbl	-144(%rbp,%r14), %r15d
	cmpl	$27, %r15d
	je	.LBB39_112
# %bb.115:                              #   in Loop: Header=BB39_114 Depth=1
	cmpb	$1, skip_osc(%rip)
	jne	.LBB39_118
# %bb.116:                              #   in Loop: Header=BB39_114 Depth=1
	cmpb	$7, %r15b
	jne	.LBB39_113
# %bb.117:                              #   in Loop: Header=BB39_114 Depth=1
	movb	$0, skip_osc(%rip)
	jmp	.LBB39_113
	.p2align	4
.LBB39_118:                             #   in Loop: Header=BB39_114 Depth=1
	cmpb	$10, %r15b
	jne	.LBB39_120
# %bb.119:                              #   in Loop: Header=BB39_114 Depth=1
	movl	$13, %edi
	callq	metal_putc
.LBB39_120:                             #   in Loop: Header=BB39_114 Depth=1
	movl	%r15d, %edi
	callq	metal_putc
	jmp	.LBB39_113
.LBB39_121:
	cmpl	$0, -44(%rbp)                   # 4-byte Folded Reload
	je	.LBB39_127
# %bb.122:
	subl	%r13d, %ebx
	jle	.LBB39_127
# %bb.123:
	movzbl	skip_osc(%rip), %eax
	incl	%ebx
	jmp	.LBB39_125
	.p2align	4
.LBB39_124:                             #   in Loop: Header=BB39_125 Depth=1
	incl	outn(%rip)
	decl	%ebx
	movl	%ecx, %eax
	cmpl	$1, %ebx
	jbe	.LBB39_127
.LBB39_125:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_124
# %bb.126:                              #   in Loop: Header=BB39_125 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_124
.LBB39_127:
	addq	$152, %rsp
	popq	%rbx
	popq	%r12
	popq	%r13
	popq	%r14
	popq	%r15
	popq	%rbp
	retq
.LBB39_128:
	testl	%r15d, %r15d
	je	.LBB39_110
# %bb.129:
	movl	$43, %edi
	cmpb	$0, skip_osc(%rip)
	je	.LBB39_108
	jmp	.LBB39_109
.LBB39_130:
	movl	%ebx, %r14d
	subl	%r13d, %r14d
	jle	.LBB39_106
# %bb.131:
	movzbl	skip_osc(%rip), %eax
	incl	%r14d
	movapd	%xmm0, -160(%rbp)               # 16-byte Spill
	jmp	.LBB39_133
	.p2align	4
.LBB39_132:                             #   in Loop: Header=BB39_133 Depth=1
	incl	outn(%rip)
	decl	%r14d
	movl	%ecx, %eax
	cmpl	$1, %r14d
	jbe	.LBB39_106
.LBB39_133:                             # =>This Inner Loop Header: Depth=1
	movb	$1, %cl
	testb	$1, %al
	jne	.LBB39_132
# %bb.134:                              #   in Loop: Header=BB39_133 Depth=1
	movl	$32, %edi
	callq	metal_putc
	movapd	-160(%rbp), %xmm0               # 16-byte Reload
	movzbl	skip_osc(%rip), %ecx
	jmp	.LBB39_132
.LBB39_135:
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
.Lfunc_end39:
	.size	fnum, .Lfunc_end39-fnum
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
	je	.LBB40_2
# %bb.1:
	movaps	%xmm0, -160(%rbp)
	movaps	%xmm1, -144(%rbp)
	movaps	%xmm2, -128(%rbp)
	movaps	%xmm3, -112(%rbp)
	movaps	%xmm4, -96(%rbp)
	movaps	%xmm5, -80(%rbp)
	movaps	%xmm6, -64(%rbp)
	movaps	%xmm7, -48(%rbp)
.LBB40_2:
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
.Lfunc_end40:
	.size	printf, .Lfunc_end40-printf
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
