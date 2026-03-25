#![no_std]
#![no_main]

use core::panic::PanicInfo;

#[panic_handler]
fn panic(_: &PanicInfo) -> ! { loop {} }

#[no_mangle]
#[link_section = ".text._start"]
pub extern "C" fn _start() -> ! {
    let vga = 0xb8000 as *mut u8;

    // Efface l'écran (80 colonnes × 25 lignes)
    for i in 0..80 * 25 {
        unsafe {
            *vga.add(i * 2)     = b' ';  // caractère espace
            *vga.add(i * 2 + 1) = 0x0f;  // attribut blanc sur noir
        }
    }

    // Affiche "Hello OS!" à la position (ligne 0, colonne 0)
    let msg = b"Hello OS!";
    for (i, &byte) in msg.iter().enumerate() {
        unsafe {
            *vga.add(i * 2)     = byte;
            *vga.add(i * 2 + 1) = 0x0f;
        }
    }

    unsafe { core::arch::asm!("cli; hlt", options(noreturn)); }
}