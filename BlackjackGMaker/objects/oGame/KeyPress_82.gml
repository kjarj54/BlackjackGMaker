if (keyboard_check(vk_control)) {
    reiniciar_juego();
} else if (!juego_activo && !puede_apostar) {
    nueva_ronda_simple();
}
