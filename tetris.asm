ORG 0X7C00


; PIT = Programmable interval timer aka how you manage to create ticks in the game
PIT_COMMAND equ 0x43            ; 0x43 is the number of the input/output register command port that 
                                ; receives the chip configuration

PIT_CHANNEL_0 equ 0x40          ; PIT has 3 channels: 0, 1 and 2, 0x40 is the port of data for channel 0. the
                                ; channel's job is to send the IRQ 0 (Interrupt ReQuest) which interrupts the CPU

PIT_FREQUENCY equ 1193182       ; hardcoded value because the frequency of the internal physical clock is 1193182 Hz

DESIRED_FREQ equ 60             ; how many times you want the timer to interrupt per second, 60 means 60 ticks per second

DIVISOR equ PIT_FREQUENCY/DESIRED_FREQ  ; clock/desired_frequency --> number sent to PIT and divides clock by it







;=======================================================================================================================;
;                                                      FUNCTIONS                                                        ;
;=======================================================================================================================;

start:
    xor ax, ax                  ; ax becomes 0
    mov ds, ax                  ; ds becomes 0 
    mov es, ax                  ; es becomes 0
    mov ss, ax                  ; ss becomes 0
    mov sp, 0x7C00              ; defines the stack pointer to 0x7C00 (address where the BIOS loads the code)

    mov al, 0x13                ; stores video mode value in al
                                ; video mode gives you color and it's 320x200 resolution
    int 0x10                    ; calls BIOS to read al

    call timer_setup


    jmp $                       ; eternal loop: jumps to the address it already is ($ stores the current address)

fill_pixel:
    mov byte [edi], COLOR_RED
    ret

draw_box:
    mov edi, DRAW_START         ; moves to edi the byte valeu of the first pixel in the screen
    mov eax, [sq_y]             ; moves the start height value to eax
    mov ebx, 320                ; stores the amount of horizontal pixels in the screen to ebx
    mul ebx                     ; the mul instruction multiplies and stores in eax (eax is implicit)
                                ; meaning: mul ebx --> eax = eax*ebx
                                ; so these last 3 lines are how we move down [sq_y] pixels
    add edi, eax                ; now we add the result to the first pixel
    add edi, [sq_x]             ; and then we add the x distance

    jmp .put_pixel              ; and we goto put pixel



.move_down:
    add edi, 320                ; adds the width of the screen to edi so it moves 1 pixel down
    sub edi, [sq_width]         ; so it goes back to the beginning of the square

.put_pixel:
    push eax                    ; push eax to the stack so the value is saved
    mov al, [colorDraw]
    mov byte [edi], al   ; colors the current byte we are in the screen (i.e. in edi) as red
    pop eax                     ; pop eax back from the stack
    inc edi                     ; moves to the next pixel
    inc ecx                     ; width
    cmp ecx, [sq_width]         ; checks if it reached the end of the width
    jl .put_pixel               ; if it didn't then go back to the begginning to add another pixel

    mov ecx, $0                 ; if it did than we clear ecx --> (xor ecx, ecx) is another option

    inc edx                     ; add one to height
    cmp edx, [sq_height]        ; checks if it reached the end of the height
    jl .move_down               ; if it didn't than goto .move_down
.done:
    ret                         ; if it did the code ends







;=======================================================================================================================;
;                                                         MAIN                                                          ;
;=======================================================================================================================;

timer_event:                    ; basically the int main(void) function as of now

    mov al, 0x0                 ; 0x0 -> color Black
    mov [colorDraw], al 

    call draw_box
    
    mov eax, [sq_x]
    inc eax
    mov [sq_x], eax

    mov al, 0xA                 ; 0xA -> color Green
    mov [colorDraw], al 

    call draw_box
    ret







;=======================================================================================================================;
;                                                     TIMER SETUP                                                       ;
;=======================================================================================================================;

timer_interrupt:
    call timer_event
    mov al, 0x20
    out 0x20, al
    iret

timer_setup:
    cli                         ; turns interruptions off. If any interruptions arrived while doing the setup the
                                ; computer would use a half setup which could lead to a problem
    mov al, 00110100b           
    out PIT_COMMAND, al

    mov ax, DIVISOR
    out PIT_CHANNEL_0, al
    mov al, ah
    out PIT_CHANNEL_0, al
    ; setup the timer ISR
    mov word [0x0020], timer_interrupt
    mov word [0x0022], 0x0000

    sti                         ; turn interruptions back on
    ret







;=======================================================================================================================;
;                                                      VARIABLES                                                        ;
;=======================================================================================================================;

begin_draw dd 0                 ; dd is for 4 bytes (db 1 byte, dw 2 bytes)

colorDraw db 0

sq_x dd 10

sq_y dd 50

sq_width dd 40

sq_height dd 70

DRAW_START equ 0xA0000          ; start location of buffer that has every single pixel of the screen (64.000 pixels)

COLOR_RED equ 0x04              ; equ is fixed, meaning it cannot change throughout the code



times 510-($-$$) db 0           ; fills all the bytes (except the last 2) with 0

dw 0xAA55                       ; writes the bios signature in the last 2 bytes of the 512