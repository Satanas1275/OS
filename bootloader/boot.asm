; boot.asm — bootloader avec long mode 64 bits
BITS 16
ORG 0x7C00

start:
    ; initialise les segments et la stack
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; affiche 'B' pour confirmer le boot
    mov ah, 0x0E
    mov al, 'B'
    int 0x10

    ; charge le kernel en mémoire à 0x8000
    mov ah, 0x02           ; lire secteurs
    mov al, 10             ; 10 secteurs
    mov ch, 0              ; cylindre 0
    mov cl, 2              ; secteur 2
    mov dh, 0              ; tête 0
    mov bx, 0x8000         ; destination
    int 0x13
    jc disk_error          ; si erreur → panic

    ; vérifie que le CPU supporte le long mode
    mov eax, 0x80000001
    cpuid
    test edx, (1 << 29)    ; bit LM
    jz no_long_mode

    ; affiche 'L' — long mode supporté
    mov ah, 0x0E
    mov al, 'L'
    int 0x10

    ; === ÉTAPE 1 : prépare les tables de pagination ===
    ; on va mettre les tables à 0x1000
    ; PML4 à 0x1000, PDPT à 0x2000, PD à 0x3000

    ; efface les 3 tables (3 * 4096 octets)
    mov edi, 0x1000
    xor eax, eax
    mov ecx, 3 * 4096 / 4
    rep stosd

    ; PML4[0] → PDPT à 0x2000
    mov dword [0x1000], 0x2003     ; présent + writable

    ; PDPT[0] → PD à 0x3000
    mov dword [0x2000], 0x3003     ; présent + writable

    ; PD[0] → mappe les 2 premiers Mo (huge page 2MB)
    ; on mappe 4 entrées = 8MB pour avoir de la marge
    mov dword [0x3000], 0x000083   ; 0MB, présent + writable + huge
    mov dword [0x3008], 0x200083   ; 2MB
    mov dword [0x3010], 0x400083   ; 4MB
    mov dword [0x3018], 0x600083   ; 6MB

    ; === ÉTAPE 2 : charge la GDT 64 bits ===
    lgdt [gdt64_descriptor]

    ; === ÉTAPE 3 : active les registres nécessaires ===

    ; active PAE (Physical Address Extension) — obligatoire
    mov eax, cr4
    or eax, (1 << 5)
    mov cr4, eax

    ; pointe cr3 vers notre PML4
    mov eax, 0x1000
    mov cr3, eax

    ; active le long mode dans EFER MSR
    mov ecx, 0xC0000080
    rdmsr
    or eax, (1 << 8)       ; bit LME
    wrmsr

    ; active le mode protégé + pagination
    mov eax, cr0
    or eax, (1 << 0) | (1 << 31)  ; PE + PG
    mov cr0, eax

    ; far jump → active vraiment le long mode
    jmp 0x08:long_mode_entry

; === erreurs ===
disk_error:
    mov ah, 0x0E
    mov al, 'D'            ; D = disk error
    int 0x10
    hlt

no_long_mode:
    mov ah, 0x0E
    mov al, 'X'            ; X = pas de long mode
    int 0x10
    hlt

; === GDT 64 bits ===
gdt64_start:
    dq 0                   ; descripteur nul

gdt64_code:                ; segment code 64 bits
    dw 0                   ; limit (ignoré en 64 bits)
    dw 0                   ; base low (ignoré)
    db 0                   ; base mid (ignoré)
    db 10011010b           ; access : présent, ring0, code
    db 10101111b           ; flags : long mode (bit L=1)
    db 0                   ; base high (ignoré)

gdt64_data:                ; segment data
    dw 0
    dw 0
    db 0
    db 10010010b           ; access : présent, ring0, data
    db 00000000b
    db 0

gdt64_descriptor:
    dw $ - gdt64_start - 1
    dq gdt64_start

; === entry point 64 bits ===
BITS 64
long_mode_entry:
    ; configure les segments data
    mov ax, 0x10
    mov ds, ax
    mov ss, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    ; nouvelle stack en haute mémoire
    mov rsp, 0x90000

    ; affiche 'M' — long mode actif !
    mov rax, 0x0f4d        ; 'M' + attribut blanc sur noir
    mov qword [0xb8000], rax

    ; saute sur le kernel Rust à 0x8000
    jmp 0x8000

; padding + signature
TIMES 510-($-$$) db 0
DW 0xAA55