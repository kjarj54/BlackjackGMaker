var dt = delta_time / 1000000; // segundos

// Animaciones de cartas (interpolación simple)
var comp = 0;
for (var i=0; i<ds_list_size(animaciones); i++) {
    var a = animaciones[| i];
    a.t = clamp(a.t + dt*2, 0, 1); // velocidad
    a.x += (a.tx - a.x) * a.t;
    a.y += (a.ty - a.y) * a.t;
    if (a.t >= 1) comp += 1;
    animaciones[| i] = a;
}
// (cuando todas llegan a destino, ya no “animamos”, no hace falta flag)

// Turno del dealer con retardo
if (esperando_dealer) {
    timer_dealer += dt;
    if (timer_dealer >= 1.5) {
        timer_dealer = 0;
        esperando_dealer = false;
        turno_dealer();
    }
}
