; Shared macros and constants for Stage 2

%define E820_COUNT_ADDR 0x0500
%define E820_ENTRIES_ADDR 0x0504
%define E820_MAX_ENTRIES 32

%macro SLOG 1
    mov si, %1
    call serial_print
%endmacro

%macro SLOG32 1
    mov esi, %1
    call serial_print32
%endmacro

%macro SLOG64 1
    mov rsi, %1
    call serial_print64
%endmacro

%macro PRINT 1
    mov si, %1
    call print_string
%endmacro

%macro SLOG_HEX8 1
    mov si, %1
    call serial_print
    call serial_hex8
    mov si, slog_crlf
    call serial_print
%endmacro

%macro SLOG_HEX32 1
    mov si, %1
    call serial_print
    call serial_hex32
    mov si, slog_crlf
    call serial_print
%endmacro
