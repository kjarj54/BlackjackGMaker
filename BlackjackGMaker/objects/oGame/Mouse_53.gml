if (!puede_apostar) exit;

var mx = device_mouse_x_to_gui(0); // si usas GUI; si no, usa mouse_x
var my = device_mouse_y_to_gui(0);

if (mx == 0 && my == 0) { mx = mouse_x; my = mouse_y; } // fallback

for (var i=0; i<array_length(fichas_sel); i++) {
    var fs = fichas_sel[i];
    var dx = mx - fs.x;
    var dy = my - fs.y;
    if (sqrt(dx*dx + dy*dy) <= fs.r) {
        colocar_ficha(fs.valor);
        break;
    }
}
