/// --- Estado general del juego ---
globalvar dinero_jugador, apuesta_actual, puede_apostar;
globalvar juego_activo, turno_jugador, carta_dealer_oculta;
globalvar esperando_dealer, timer_dealer;

dinero_jugador    = 1000;
apuesta_actual    = 0;
puede_apostar     = true;

juego_activo      = false;
turno_jugador     = true;
carta_dealer_oculta = noone;

esperando_dealer  = false;
timer_dealer      = 0;

/// --- Config visual / layout ---
room_w = room_width;
room_h = room_height;

// Área de apuesta
area_x = 300;
area_y = 300;
area_w = 200;
area_h = 60;

// Reverso de la baraja (pila a la derecha)
reverso_x = 570;
reverso_y = 200;
reverso_count = 15;   // solo visual

// Escala de carta
escala_carta = 0.6;

// 🔹 Inicializamos el mazo aquí para evitar errores
mazo = ds_list_create();

// Posiciones de manos
function pos_carta(es_dealer, indice) {
    if (es_dealer) return [310 + (indice-1)*60, 140];
    else           return [350 + (indice-1)*60, 380];
}

// Fichas seleccionables (como en tu LÖVE)
valores_fichas = [5,10,25,50,100];
fichas_sel = [];
var fichaX = 50, fichaY = 550, sep = 80;
for (var i=0; i<array_length(valores_fichas); i++) {
    var v = valores_fichas[i];
    var rec = {
        valor: v,
        x: fichaX + i*sep,
        y: fichaY,
        r: 25
    };
    array_push(fichas_sel, rec);
}

// Colores de fichas (RGB 0..255)
colores_fichas = ds_map_create();
ds_map_add(colores_fichas, "5",   make_color_rgb(255,  0,  0)); // rojo
ds_map_add(colores_fichas, "10",  make_color_rgb(  0,  0,255)); // azul
ds_map_add(colores_fichas, "25",  make_color_rgb(  0,255,  0)); // verde
ds_map_add(colores_fichas, "50",  make_color_rgb(  0,  0,  0)); // negro
ds_map_add(colores_fichas, "100", make_color_rgb(255,255,  0)); // amarillo

// “Fichas apuestadas” (puntos aleatorios dentro del área)
fichas_apuestadas = ds_list_create();

/// --- Manos y animaciones ---
mano_jugador = ds_list_create();
mano_dealer  = ds_list_create();
animaciones  = ds_list_create(); // cada item: {carta:{...}, x,y, tx,ty, t, back, revelada, es_dealer, indice}

// Pila de fichas del dealer (decorativo)
dealer_stack = [];
var dealerX=350, dealerY=20, vis=10;
for (var i=0; i<vis; i++) array_push(dealer_stack, [dealerX, dealerY + i*5]);

/// --- Mazos y cartas ---
enum Palo { Corazones=0, Diamantes=1, Treboles=2, Picas=3 }
rank_names = ["A","2","3","4","5","6","7","8","9","10","J","Q","K"];
palo_names = ["corazones","diamantes","treboles","picas"];

// Devuelve subimagen (0..51) dado palo (0..3) y valor (0..12)
function carta_subimg(palo, valor_index) {
    return palo*13 + valor_index;
}

// Crea una carta como struct (sin sprite aún)
function crear_carta(palo, valor_index) {
    return {
        palo: palo,             // 0..3
        valor: valor_index,     // 0..12 (A=0, ..., K=12)
    };
}

// Generar "mazo" aleatorio de 100 cartas (como tu LÖVE)
function generar_mazo() {
    if (is_undefined(mazo)) mazo = ds_list_create(); else ds_list_clear(mazo);
    var cantidad = 100;
    for (var i=0; i<cantidad; i++) {
        var p = irandom_range(0,3);
        var v = irandom_range(0,12);
        ds_list_add(mazo, crear_carta(p, v));
    }
}
generar_mazo();

// Saca carta aleatoria del mazo
function repartir_carta() {
    if (ds_list_size(mazo) == 0) generar_mazo();
    var i = irandom(ds_list_size(mazo)-1);
    var c = mazo[| i];
    ds_list_delete(mazo, i);
    return c;
}

// Valor numérico de una carta
function valor_carta(c) {
    if (c.valor == 0) return 11; // As
    if (c.valor >= 10) return 10; // J,Q,K
    return c.valor + 1; // 2..10
}

// Suma de la mano con ajuste de As
function valor_mano(lista) {
    var total = 0, ases = 0;
    var n = ds_list_size(lista);
    for (var i=0; i<n; i++) {
        var c = lista[| i];
        var v = valor_carta(c);
        total += v;
        if (c.valor == 0) ases += 1;
    }
    while (total > 21 && ases > 0) {
        total -= 10;
        ases -= 1;
    }
    return total;
}

// Ganancias (replica tu lógica LÖVE)
function calcular_ganancias() {
    var vJ = valor_mano(mano_jugador);
    var vD = valor_mano(mano_dealer);

    if (vJ == 21 && ds_list_size(mano_jugador) == 2 && !(vD == 21 && ds_list_size(mano_dealer) == 2)) {
        return floor(apuesta_actual * 1.5);
    } else if (vJ > 21 && vD > 21) {
        return -apuesta_actual;
    } else if (vJ > 21) {
        return -apuesta_actual;
    } else if (vD > 21) {
        return apuesta_actual;
    } else if (vJ > vD) {
        return apuesta_actual;
    } else if (vD > vJ) {
        return -apuesta_actual;
    } else {
        return 0;
    }
}

// Helper para meter animación de carta en “animaciones”
function push_anim(carta, tx, ty, back, es_dealer, indice) {
    var anim = {
        carta: carta,
        x: reverso_x,
        y: reverso_y,
        tx: tx,
        ty: ty,
        t: 0,               // 0..1
        back: back,         // true => dibuja reverso
        revelada: !back,    // si no va reverso, ya está revelada
        es_dealer: es_dealer,
        indice: indice
    };
    ds_list_add(animaciones, anim);
}

// Iniciar animación de reparto inicial (2 y 2, segunda del dealer oculta)
function iniciar_reparto() {
    ds_list_clear(animaciones);
    ds_list_clear(mano_jugador);
    ds_list_clear(mano_dealer);
    carta_dealer_oculta = noone;

    // J1
    var c1J = repartir_carta(); ds_list_add(mano_jugador, c1J);
    var p = pos_carta(false, 1); push_anim(c1J, p[0], p[1], false, false, 1);

    // D1
    var c1D = repartir_carta(); ds_list_add(mano_dealer, c1D);
    p = pos_carta(true, 1); push_anim(c1D, p[0], p[1], false, true, 1);

    // J2
    var c2J = repartir_carta(); ds_list_add(mano_jugador, c2J);
    p = pos_carta(false, 2); push_anim(c2J, p[0], p[1], false, false, 2);

    // D2 (oculta)
    var c2D = repartir_carta(); ds_list_add(mano_dealer, c2D); carta_dealer_oculta = c2D;
    p = pos_carta(true, 2); push_anim(c2D, p[0], p[1], true, true, 2);

    juego_activo = true;
    turno_jugador = true;
    esperando_dealer = false;
    timer_dealer = 0;
}

// Revelar la segunda del dealer
function revelar_dealer() {
    var n = ds_list_size(animaciones);
    for (var i=0; i<n; i++) {
        var a = animaciones[| i];
        if (a.es_dealer && a.indice == 2 && a.back) {
            a.back = false;
            a.revelada = true;
            animaciones[| i] = a;
            break;
        }
    }
}

// Pedir carta (player)
function pedir() {
    if (!juego_activo || !turno_jugador) return;
    var c = repartir_carta();
    ds_list_add(mano_jugador, c);
    var idx = ds_list_size(mano_jugador);
    var p = pos_carta(false, idx);
    push_anim(c, p[0], p[1], false, false, idx);

    if (valor_mano(mano_jugador) > 21) {
        turno_jugador = false;
        revelar_dealer();
        esperando_dealer = true;
        timer_dealer = 0;
    }
}

// Plantarse
function plantarse() {
    if (!juego_activo || !turno_jugador) return;
    turno_jugador = false;
    revelar_dealer();
    esperando_dealer = true;
    timer_dealer = 0;
}

// Turno del dealer (IA 17+ como en tu código)
function turno_dealer() {
    var vD = valor_mano(mano_dealer);
    var vJ = valor_mano(mano_jugador);

    var debe_pedir = false;
    if (vJ > 21) { // jugador bust
        if (vD < 17) debe_pedir = true;
    } else {
        if (vD < 17) debe_pedir = true;
    }

    if (debe_pedir) {
        var c = repartir_carta();
        ds_list_add(mano_dealer, c);
        var idx = ds_list_size(mano_dealer);
        var p = pos_carta(true, idx);
        push_anim(c, p[0], p[1], false, true, idx);
        esperando_dealer = true; // seguirá en step con retardo
    } else {
        finalizar_ronda();
        esperando_dealer = false;
    }
}

// Final de ronda: paga y desbloquea apuesta
function finalizar_ronda() {
    var g = calcular_ganancias();
    dinero_jugador += (apuesta_actual + g);
    apuesta_actual = 0;
    ds_list_clear(fichas_apuestadas);
    juego_activo = false;
    puede_apostar = true;
}

// Nueva ronda (requiere apuesta >= 5)
function nueva_ronda() {
    if (apuesta_actual < 5) return;
    puede_apostar = false;
    iniciar_reparto();
}

// “Nueva ronda simple” (R sin apuesta, como tu atajo)
function nueva_ronda_simple() {
    puede_apostar = true;
    apuesta_actual = 0;
    ds_list_clear(fichas_apuestadas);
    ds_list_clear(mano_jugador);
    ds_list_clear(mano_dealer);
    ds_list_clear(animaciones);
    juego_activo = false;
    turno_jugador = true;
    carta_dealer_oculta = noone;
    esperando_dealer = false;
    timer_dealer = 0;
}

// Reinicio total (Ctrl+R)
function reiniciar_juego() {
    dinero_jugador = 1000;
    apuesta_actual = 0;
    puede_apostar = true;
    ds_list_clear(fichas_apuestadas);
    ds_list_clear(mano_jugador);
    ds_list_clear(mano_dealer);
    ds_list_clear(animaciones);
    juego_activo = false;
    turno_jugador = true;
    carta_dealer_oculta = noone;
    esperando_dealer = false;
    timer_dealer = 0;
    generar_mazo();
}

// Apuesta: colocar ficha
function colocar_ficha(v) {
    if (!puede_apostar || dinero_jugador < v) return false;
    dinero_jugador -= v;
    apuesta_actual += v;
    var fx = area_x + irandom_range(-30,30);
    var fy = area_y + irandom_range(-10,10);
    var rec = { valor:v, x:fx, y:fy };
    ds_list_add(fichas_apuestadas, rec);
    return true;
}

// Limpiar apuesta
function limpiar_apuesta() {
    dinero_jugador += apuesta_actual;
    apuesta_actual = 0;
    ds_list_clear(fichas_apuestadas);
}

function draw_text_borde(_x, _y, _str, _col_texto, _col_borde) {
    draw_set_color(_col_borde);
    draw_text(_x-1, _y,   _str);
    draw_text(_x+1, _y,   _str);
    draw_text(_x,   _y-1, _str);
    draw_text(_x,   _y+1, _str);

    draw_set_color(_col_texto);
    draw_text(_x, _y, _str);
}
