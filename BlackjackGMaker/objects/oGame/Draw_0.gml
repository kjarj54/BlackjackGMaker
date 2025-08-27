draw_set_alpha(1);

// Fondo y mesa
if (sprite_exists(sFloor)) draw_sprite(sFloor, 0, 0, 0);
if (sprite_exists(sTable)) draw_sprite(sTable, 0, 0, 0);
if (sprite_exists(sFloor)) draw_sprite(sFloor, 0, 0, sprite_get_height(sTable));

// Área de apuesta
draw_set_alpha(0.7);
draw_set_color(c_gray);
draw_rectangle(area_x, area_y, area_x+area_w, area_y+area_h, false);
draw_set_alpha(1);
draw_set_color(c_white);
draw_rectangle(area_x, area_y, area_x+area_w, area_y+area_h, true);
draw_text(area_x+50, area_y+20, "ÁREA DE APUESTA");

// Fichas apuestadas
for (var i=0; i<ds_list_size(fichas_apuestadas); i++) {
    var f = fichas_apuestadas[| i];
    var key = string(f.valor);
    var col = c_white;
    if (ds_map_exists(colores_fichas, key)) col = colores_fichas[? key];
    draw_set_color(col);
    draw_circle(f.x, f.y, 15, false);
    draw_set_color(c_white);
    draw_circle(f.x, f.y, 15, true);
    draw_text(f.x-10, f.y-7, string(f.valor));
}

// UI fichas seleccionables
draw_text(25, 490, "SELECCIONA FICHAS:");
draw_text(600, 520, "Dinero: $" + string(dinero_jugador));
draw_text(600, 540, "Apuesta: $" + string(apuesta_actual));

for (var i=0; i<array_length(fichas_sel); i++) {
    var fs = fichas_sel[i];
    var afford = (dinero_jugador >= fs.valor) && puede_apostar;
    var key = string(fs.valor);
    var col = afford && ds_map_exists(colores_fichas, key) ? colores_fichas[? key] : make_color_rgb(80,80,80);
    draw_set_color(col);
    draw_circle(fs.x, fs.y, fs.r, false);
    draw_set_color(c_white);
    draw_circle(fs.x, fs.y, fs.r, true);
    draw_text(fs.x-15, fs.y-7, "$"+string(fs.valor));
}

// Pila de fichas del dealer (decorativa)
for (var i=0; i<array_length(dealer_stack); i++) {
    var p = dealer_stack[i];
    // Si tienes sChips, dibújalo pequeño; si no, un rectángulo
    if (sprite_exists(sChips)) {
        draw_sprite_ext(sChips, 0, p[0], p[1], 0.1, 0.1, 0, c_white, 1);
    } else {
        draw_set_color(c_white);
        draw_rectangle(p[0], p[1], p[0]+12, p[1]+6, false);
    }
}

// Pila de reversos (decorativa)
if (sprite_exists(sCardBack)) {
    var rot = 64;
    for (var i=reverso_count-1; i>=0; i--) {
        draw_sprite_ext(sCardBack, 0, reverso_x + i*3, reverso_y - i*5, 0.2, 0.2, rot, c_white, 1);
    }
}

// Cartas animadas (en mesa)
for (var i=0; i<ds_list_size(animaciones); i++) {
    var a = animaciones[| i];
    if (a.back) {
        if (sprite_exists(sCardBack)) {
            draw_sprite_ext(sCardBack, 0, a.x, a.y, 0.2, 0.2, 0, c_white, 1);
        }
    } else {
        // carta cara
        var sub = carta_subimg(a.carta.palo, a.carta.valor);
        if (sprite_exists(sCards)) {
            draw_sprite_ext(sCards, sub, a.x, a.y, escala_carta, escala_carta, 0, c_white, 1);
        } else {
            // placeholder
            draw_set_color(c_white);
            draw_rectangle(a.x, a.y, a.x+ (69*escala_carta), a.y+(107*escala_carta), false);
        }
    }
}

// Info del juego
draw_set_color(c_white);
if (juego_activo) {
    var vJ = valor_mano(mano_jugador);
    draw_text_borde(350, 450, "Jugador: " + string(vJ), c_white, c_black);

    // Dealer visible: primera carta
    var vis = 0;
    if (ds_list_size(mano_dealer) > 0) {
        var c = mano_dealer[| 0];
        var val = valor_carta(c);
        vis = val;
    }

    if (turno_jugador) {
        draw_text_borde(310, 110, "Dealer: " + string(vis) + " + ?", c_white, c_black);
        draw_text_borde(200, 480, "H: Pedir  |  S: Plantarse", c_white, c_black);
    } else {
        var vD = valor_mano(mano_dealer);
        draw_text_borde(310, 110, "Dealer: " + string(vD), c_white, c_black);
        if (esperando_dealer) draw_text_borde(310, 130, "Dealer está jugando...", c_white, c_black);
    }

} else {
    // Ronda terminada o sin empezar
    if (ds_list_size(mano_jugador) > 0 && ds_list_size(mano_dealer) > 0) {
        var vJ2 = valor_mano(mano_jugador);
        var vD2 = valor_mano(mano_dealer);
        var g = calcular_ganancias();

        draw_text_borde(350, 450, "Jugador: " + string(vJ2), c_white, c_black);
        draw_text_borde(310, 110, "Dealer: " + string(vD2), c_white, c_black);

        var resultado = "";
        if (g > 0) {
            if (vJ2 == 21 && ds_list_size(mano_jugador) == 2) resultado = "¡BLACKJACK! Ganaste $"+string(g);
            else resultado = "¡Ganaste $"+string(g)+"!";
        } else if (g < 0) {
            resultado = "Perdiste $"+string(abs(g));
        } else {
            resultado = "Empate - Recuperas tu apuesta";
        }
        draw_text_borde(200, 250, resultado, c_white, c_black);
        draw_text_borde(180, 270, "R: Nueva ronda  |  Ctrl+R: Reiniciar juego", c_white, c_black);
        if (puede_apostar) draw_text_borde(250, 290, "Haz clic en las fichas para apostar", c_white, c_black);
        if (dinero_jugador == 0) draw_text_borde(150, 310, "¡Sin dinero! Ctrl+R para reiniciar", c_white, c_black);
    } else {
        draw_text_borde(240, 200, "Haz clic en las fichas para apostar", c_white, c_black);
        draw_text_borde(200, 220, "ESPACIO para comenzar (mín. $5)", c_white, c_black);
        draw_text_borde(180, 240, "C: Limpiar apuesta  |  Ctrl+R: Reiniciar", c_white, c_black);
    }
}
