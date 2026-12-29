"""Genera los sprites pixel art (48x48, fondo transparente) de Heis Juego.

Uso:   python tools/generar_sprites.py
Salida: assets/images/personajes/*.png

Los colores de Doki y Violeta se tomaron de doki_y_violeta.jpeg.
Se dibuja sin suavizado y al final se agrega un contorno de 1 px, para que
las siluetas se distingan sobre cualquier fondo.
"""
from pathlib import Path
from PIL import Image, ImageDraw

LADO = 48
SALIDA = Path(__file__).resolve().parent.parent / "assets/images/personajes"


class Lienzo:
    """Atajos para dibujar formas simples sobre una cuadrícula de 48x48."""

    def __init__(self):
        self.img = Image.new("RGBA", (LADO, LADO), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def ovalo(self, x0, y0, x1, y1, color):
        self.d.ellipse((x0, y0, x1, y1), fill=color)

    def caja(self, x0, y0, x1, y1, color):
        self.d.rectangle((x0, y0, x1, y1), fill=color)

    def poli(self, puntos, color):
        self.d.polygon(puntos, fill=color)

    def px(self, color, *puntos):
        for p in puntos:
            self.img.putpixel(p, tuple(bytes.fromhex(color[1:])) + (255,))

    def ojo(self, x, y, iris="#1B1420"):
        """Ojo de 3x4 con brillo: mantiene el mismo estilo en todos."""
        self.caja(x, y, x + 2, y + 3, iris)
        self.px("#FFFFFF", (x, y), (x + 1, y), (x, y + 1))

    def contorno(self, color):
        """Pinta los píxeles vacíos que tocan la figura."""
        origen = self.img.copy()
        alfa = origen.getchannel("A").load()
        tinta = tuple(bytes.fromhex(color[1:])) + (255,)
        for y in range(LADO):
            for x in range(LADO):
                if alfa[x, y]:
                    continue
                vecinos = ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                if any(0 <= a < LADO and 0 <= b < LADO and alfa[a, b]
                       for a, b in vecinos):
                    self.img.putpixel((x, y), tinta)


def doki():
    """Perrito café, hocico oscuro, pañoleta azul y lengua lila con manchas."""
    c = Lienzo()
    base, claro, sombra, crema = "#A8683F", "#C98A5C", "#6D4A3A", "#EAD3BC"
    # Cola y cuerpo sentado
    c.poli([(35, 36), (41, 27), (44, 28), (43, 34), (37, 42)], base)
    c.px(claro, (42, 29), (42, 30), (41, 31), (41, 32))
    c.ovalo(13, 27, 36, 45, base)
    c.ovalo(18, 31, 30, 45, crema)
    c.caja(15, 39, 20, 45, claro)
    c.caja(28, 39, 33, 45, claro)
    c.px(sombra, (17, 45), (19, 45), (30, 45), (32, 45))
    # Cabeza y orejas caídas
    c.ovalo(10, 5, 38, 30, base)
    c.ovalo(15, 6, 33, 15, claro)
    c.poli([(12, 7), (6, 11), (5, 22), (9, 25), (13, 18)], sombra)
    c.poli([(36, 7), (42, 11), (43, 22), (39, 25), (35, 18)], sombra)
    # Hocico: mejillas crema con la máscara oscura de la referencia
    c.ovalo(15, 17, 33, 29, crema)
    c.poli([(21, 15), (27, 15), (30, 22), (18, 22)], "#6D5A53")
    c.caja(21, 18, 27, 20, "#1B1420")
    c.px("#FFFFFF", (22, 18))
    c.ojo(15, 13)
    c.ojo(31, 13)
    # Pañoleta azul (antes de la lengua, para que esta quede encima)
    c.poli([(12, 28), (36, 28), (34, 32), (14, 32)], "#2468C8")
    c.poli([(18, 32), (30, 32), (24, 39)], "#2468C8")
    c.px("#9CC9FF", (15, 30), (20, 30), (28, 30), (33, 30), (24, 34))
    # Lengua lila con manchitas: homenaje a Super
    c.caja(18, 23, 30, 23, "#4A3034")
    c.caja(21, 24, 27, 29, "#C49BE0")
    c.caja(22, 30, 26, 30, "#C49BE0")
    c.px("#5B3A78", (22, 25), (25, 26), (26, 26), (23, 28), (26, 29))
    c.contorno("#2E1B18")
    return c.img


def violeta():
    """Forpus coelestis verde con mochila de hojas."""
    c = Lienzo()
    verde, claro, sombra = "#6E9A5E", "#9CC784", "#44634F"
    # Cola y patas
    c.poli([(15, 34), (6, 45), (10, 46), (20, 40)], sombra)
    c.caja(22, 41, 23, 45, "#D9BBB1")
    c.caja(28, 41, 29, 45, "#D9BBB1")
    c.caja(21, 45, 25, 45, "#D9BBB1")
    c.caja(27, 45, 31, 45, "#D9BBB1")
    # Mochila de hojas, asomada a la espalda
    c.poli([(4, 24), (10, 17), (17, 20), (17, 34), (9, 35)], "#2F8F3E")
    c.poli([(5, 24), (11, 20), (15, 25), (9, 28)], "#63C558")
    c.poli([(7, 30), (13, 27), (16, 31), (10, 34)], "#63C558")
    c.px("#1F6A2D", (8, 24), (9, 24), (10, 24), (11, 24),
         (10, 31), (11, 31), (12, 31), (13, 31))
    # Cuerpo, pecho y ala con la franja amarilla y turquesa
    c.ovalo(13, 18, 36, 42, verde)
    c.ovalo(23, 22, 36, 41, claro)
    c.ovalo(13, 23, 25, 37, sombra)
    c.poli([(14, 32), (25, 32), (23, 35), (15, 35)], "#F0CF55")
    c.poli([(15, 36), (23, 36), (19, 38)], "#2C8E9E")
    # Cabeza celeste grisácea
    c.ovalo(17, 4, 38, 25, verde)
    c.ovalo(20, 4, 37, 14, "#A0CAC3")
    c.ovalo(28, 14, 36, 22, claro)
    c.caja(26, 10, 31, 15, "#FFFFFF")
    c.ojo(28, 11)
    # Pico curvo y tirante de la mochila
    c.poli([(35, 13), (41, 14), (41, 19), (38, 22), (36, 18)], "#E8C2B4")
    c.px("#A87968", (37, 18), (38, 19), (39, 19))
    c.px("#1F6A2D", (24, 25), (25, 26), (26, 27), (26, 28), (26, 29),
         (26, 30), (25, 31))
    c.contorno("#1E3324")
    return c.img


def gallina():
    """Mamá Valiente: blanca, cresta roja y mirada decidida."""
    c = Lienzo()
    blanco, sombra, rojo = "#FFF6E3", "#E3C9A0", "#D8322F"
    c.caja(20, 41, 21, 45, "#E8912D")
    c.caja(28, 41, 29, 45, "#E8912D")
    c.caja(18, 45, 22, 45, "#E8912D")
    c.caja(27, 45, 31, 45, "#E8912D")
    # Cola de plumas y cuerpo
    c.poli([(14, 33), (3, 17), (9, 18), (10, 14), (15, 19), (22, 27)], sombra)
    c.poli([(15, 31), (8, 20), (12, 19), (20, 27)], blanco)
    c.ovalo(9, 21, 38, 43, blanco)
    c.ovalo(12, 27, 27, 38, sombra)
    c.ovalo(13, 26, 26, 35, "#F3DFBC")
    # Cuello, cabeza y cresta
    c.poli([(23, 14), (37, 14), (38, 32), (24, 28)], blanco)
    c.ovalo(25, 3, 32, 10, rojo)
    c.ovalo(30, 2, 37, 10, rojo)
    c.ovalo(22, 7, 38, 22, blanco)
    c.ojo(31, 12)
    c.px("#8A5A2B", (29, 10), (30, 10), (31, 11), (32, 11), (33, 11))
    c.px("#F6A48C", (29, 17), (30, 17), (29, 18), (30, 18))
    c.poli([(37, 13), (43, 16), (37, 18)], "#F2A93B")
    c.ovalo(35, 18, 38, 23, rojo)
    c.contorno("#4A2B1B")
    return c.img


def gatito():
    """Gato negro de ojos amarillos; contorno lila para verse en la cueva."""
    c = Lienzo()
    negro, brillo = "#1C1826", "#3A3350"
    # Cola en alto
    c.poli([(33, 40), (40, 35), (41, 24), (38, 19), (41, 17), (45, 23),
            (45, 36), (37, 45)], negro)
    c.ovalo(13, 25, 36, 45, negro)
    c.ovalo(19, 30, 30, 44, brillo)
    c.caja(15, 39, 20, 45, negro)
    c.caja(28, 39, 33, 45, negro)
    c.px("#8E82B8", (17, 45), (19, 45), (30, 45), (32, 45))
    # Orejas y cabeza
    c.poli([(10, 16), (10, 2), (21, 9)], negro)
    c.poli([(38, 16), (38, 2), (27, 9)], negro)
    c.poli([(12, 11), (12, 6), (17, 9)], "#8A5A86")
    c.poli([(36, 11), (36, 6), (31, 9)], "#8A5A86")
    c.ovalo(9, 7, 39, 30, negro)
    c.ovalo(17, 8, 31, 13, brillo)
    # Ojos grandes brillantes con pupila vertical
    for x in (13, 28):
        c.ovalo(x, 14, x + 7, 22, "#FFD93B")
        c.caja(x + 3, 15, x + 4, 21, "#1C1826")
        c.px("#FFFFFF", (x + 2, 16), (x + 2, 17))
    c.px("#F29CB0", (23, 23), (24, 23), (25, 23), (24, 24))
    # Sonrisa traviesa y bigotes
    c.px("#B9AEDC", (21, 25), (22, 26), (23, 26), (24, 25), (25, 26),
         (26, 26), (27, 25), (28, 24))
    c.px("#B9AEDC", (11, 24), (12, 24), (13, 24), (35, 24), (36, 24),
         (37, 24))
    c.contorno("#8E82B8")
    return c.img


# --- Otras vistas de los héroes, para girarlos en la tienda y el inventario.
#     El lado izquierdo es el derecho en espejo, así que no se dibuja. ------

def doki_lado():
    c = Lienzo()
    base, claro, sombra, crema = "#A8683F", "#C98A5C", "#6D4A3A", "#EAD3BC"
    c.poli([(13, 40), (5, 33), (2, 23), (6, 21), (10, 29), (18, 34)], base)
    c.px(claro, (5, 24), (5, 25), (6, 26), (6, 27))
    c.ovalo(9, 25, 32, 45, base)
    c.ovalo(22, 27, 33, 42, crema)
    c.caja(27, 36, 32, 45, claro)
    c.ovalo(9, 33, 22, 45, claro)
    c.caja(14, 43, 24, 45, claro)
    c.px(sombra, (22, 45), (24, 45), (29, 45), (31, 45))
    # Cabeza, hocico largo y oreja caída
    c.ovalo(12, 5, 35, 28, base)
    c.ovalo(17, 6, 31, 14, claro)
    c.poli([(28, 15), (42, 17), (43, 23), (38, 27), (26, 27)], crema)
    c.poli([(30, 13), (43, 16), (43, 20), (31, 20)], "#6D5A53")
    c.caja(41, 15, 44, 18, "#1B1420")
    c.px("#FFFFFF", (42, 15))
    c.caja(32, 23, 41, 23, "#4A3034")
    c.poli([(15, 8), (23, 8), (24, 19), (20, 26), (14, 23)], sombra)
    c.ojo(28, 11)
    c.poli([(15, 28), (33, 28), (33, 32), (16, 32)], "#2468C8")
    c.poli([(24, 32), (34, 32), (31, 39)], "#2468C8")
    c.px("#9CC9FF", (18, 30), (23, 30), (28, 30), (31, 34))
    c.caja(34, 24, 38, 29, "#C49BE0")
    c.px("#5B3A78", (35, 26), (37, 25), (37, 28))
    c.contorno("#2E1B18")
    return c.img


def doki_espalda():
    c = Lienzo()
    base, claro, sombra = "#A8683F", "#C98A5C", "#6D4A3A"
    c.ovalo(12, 27, 36, 45, base)
    c.caja(13, 41, 19, 45, claro)
    c.caja(29, 41, 35, 45, claro)
    c.ovalo(10, 5, 38, 30, base)
    c.ovalo(15, 6, 33, 15, claro)
    c.poli([(12, 7), (6, 11), (5, 22), (9, 25), (13, 18)], sombra)
    c.poli([(36, 7), (42, 11), (43, 22), (39, 25), (35, 18)], sombra)
    # Pañoleta anudada atrás
    c.poli([(12, 28), (36, 28), (35, 32), (13, 32)], "#2468C8")
    c.poli([(23, 31), (17, 36), (21, 37), (25, 33)], "#2468C8")
    c.poli([(25, 31), (31, 36), (27, 37), (23, 33)], "#2468C8")
    c.caja(22, 29, 26, 33, "#9CC9FF")
    # Cola levantada
    c.poli([(22, 45), (21, 39), (26, 34), (29, 36), (26, 40), (27, 45)],
           sombra)
    c.contorno("#2E1B18")
    return c.img


def violeta_frente():
    c = Lienzo()
    verde, claro, sombra = "#6E9A5E", "#9CC784", "#44634F"
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        # Hojas de la mochila asomadas a cada lado
        c.poli(f([(13, 20), (5, 17), (5, 26), (12, 30)]), "#2F8F3E")
        c.poli(f([(12, 22), (7, 19), (8, 25), (12, 27)]), "#63C558")
        c.poli(f([(18, 41), (19, 41), (19, 45), (18, 45)]), "#D9BBB1")
        c.poli(f([(16, 45), (21, 45), (21, 45), (16, 45)]), "#D9BBB1")
    c.ovalo(11, 18, 36, 42, verde)
    c.ovalo(16, 22, 31, 41, claro)
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(13, 23), (17, 25), (16, 36), (12, 38), (9, 32)]), sombra)
        c.poli(f([(9, 31), (16, 31), (16, 34), (10, 34)]), "#F0CF55")
        c.poli(f([(11, 35), (16, 35), (13, 39)]), "#2C8E9E")
        c.d.line(f([(18, 24), (18, 31)]), fill="#1F6A2D")
    c.ovalo(12, 4, 35, 25, verde)
    c.ovalo(14, 4, 33, 14, "#A0CAC3")
    c.ovalo(14, 15, 33, 24, claro)
    c.caja(14, 10, 19, 15, "#FFFFFF")
    c.caja(28, 10, 33, 15, "#FFFFFF")
    c.ojo(16, 11)
    c.ojo(29, 11)
    c.poli([(20, 13), (27, 13), (27, 18), (24, 22), (23, 22), (20, 18)],
           "#E8C2B4")
    c.px("#A87968", (22, 15), (25, 15), (23, 20), (24, 20), (23, 21),
         (24, 21))
    c.contorno("#1E3324")
    return c.img


def violeta_espalda():
    c = Lienzo()
    verde, claro, sombra = "#6E9A5E", "#9CC784", "#44634F"
    c.poli([(18, 36), (29, 36), (26, 46), (21, 46)], sombra)
    c.ovalo(11, 18, 36, 42, verde)
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(14, 21), (22, 24), (21, 38), (15, 40), (9, 32)]), sombra)
        c.poli(f([(9, 32), (21, 34), (20, 37), (11, 36)]), "#F0CF55")
        c.poli(f([(12, 37), (20, 38), (15, 41)]), "#2C8E9E")
    c.ovalo(12, 4, 35, 25, verde)
    c.ovalo(15, 4, 32, 12, "#A0CAC3")
    c.ovalo(17, 14, 30, 23, claro)
    # Mochila de hojas completa
    c.poli([(23, 19), (31, 24), (32, 33), (24, 38), (23, 38), (15, 33),
            (16, 24)], "#2F8F3E")
    c.poli([(23, 21), (17, 25), (17, 31), (23, 28)], "#63C558")
    c.poli([(24, 26), (30, 25), (30, 32), (24, 35)], "#63C558")
    c.d.line([(23, 21), (23, 36)], fill="#1F6A2D")
    c.contorno("#1E3324")
    return c.img


def gallina_frente():
    c = Lienzo()
    blanco, sombra, rojo = "#FFF6E3", "#E3C9A0", "#D8322F"
    for x in (18, 28):
        c.caja(x, 41, x + 1, 45, "#E8912D")
        c.caja(x - 2, 45, x + 3, 45, "#E8912D")
    c.poli([(12, 27), (6, 16), (13, 18), (24, 24), (34, 18), (41, 16),
            (35, 27)], sombra)
    c.ovalo(8, 21, 39, 43, blanco)
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(10, 26), (15, 27), (15, 36), (11, 39), (7, 33)]), sombra)
    c.ovalo(19, 1, 28, 11, rojo)
    c.ovalo(16, 4, 23, 12, rojo)
    c.ovalo(24, 4, 31, 12, rojo)
    c.poli([(16, 16), (31, 16), (34, 30), (13, 30)], blanco)
    c.ovalo(14, 7, 33, 24, blanco)
    c.ojo(17, 12)
    c.ojo(28, 12)
    c.px("#8A5A2B", (16, 10), (17, 10), (18, 10), (19, 11),
         (31, 10), (30, 10), (29, 10), (28, 11))
    c.px("#F6A48C", (16, 18), (17, 18), (30, 18), (31, 18))
    c.ovalo(20, 19, 23, 25, rojo)
    c.ovalo(24, 19, 27, 25, rojo)
    c.poli([(20, 15), (27, 15), (24, 20), (23, 20)], "#F2A93B")
    c.contorno("#4A2B1B")
    return c.img


def gallina_espalda():
    c = Lienzo()
    blanco, sombra, rojo = "#FFF6E3", "#E3C9A0", "#D8322F"
    for x in (18, 28):
        c.caja(x, 41, x + 1, 45, "#E8912D")
        c.caja(x - 2, 45, x + 3, 45, "#E8912D")
    c.ovalo(19, 1, 28, 11, rojo)
    c.ovalo(17, 4, 30, 12, rojo)
    c.ovalo(8, 21, 39, 43, blanco)
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(10, 26), (16, 27), (16, 36), (11, 39), (7, 33)]), sombra)
    c.poli([(16, 16), (31, 16), (34, 30), (13, 30)], blanco)
    c.ovalo(14, 7, 33, 24, blanco)
    # Abanico de plumas de la cola
    c.poli([(20, 41), (12, 31), (15, 28), (19, 30), (19, 25), (24, 23),
            (28, 25), (28, 30), (32, 28), (35, 31), (27, 41)], sombra)
    c.poli([(22, 38), (17, 32), (22, 33), (24, 26), (25, 33), (30, 32),
            (25, 38)], blanco)
    c.contorno("#4A2B1B")
    return c.img


def gatito_lado():
    c = Lienzo()
    negro, brillo = "#1C1826", "#3A3350"
    c.poli([(15, 44), (6, 40), (2, 31), (4, 21), (9, 18), (10, 22), (7, 27),
            (9, 35), (17, 38)], negro)
    c.ovalo(10, 24, 32, 45, negro)
    c.ovalo(12, 32, 23, 44, brillo)
    c.caja(15, 43, 24, 45, negro)
    c.caja(27, 34, 32, 45, negro)
    c.px("#8E82B8", (22, 45), (24, 45), (29, 45), (31, 45))
    c.poli([(14, 14), (15, 1), (25, 8)], negro)
    c.poli([(16, 10), (17, 5), (21, 8)], "#8A5A86")
    c.poli([(27, 8), (33, 2), (35, 13)], negro)
    c.ovalo(12, 7, 38, 29, negro)
    c.ovalo(17, 8, 30, 13, brillo)
    c.ovalo(33, 18, 41, 26, negro)
    c.ovalo(28, 13, 35, 21, "#FFD93B")
    c.caja(32, 14, 33, 20, "#1C1826")
    c.px("#FFFFFF", (30, 15), (30, 16))
    c.px("#F29CB0", (40, 20), (41, 20), (41, 21))
    c.px("#B9AEDC", (39, 24), (38, 25), (37, 25), (36, 24),
         (32, 23), (31, 23), (30, 23), (32, 25), (31, 26))
    c.contorno("#8E82B8")
    return c.img


def gatito_espalda():
    c = Lienzo()
    negro, brillo = "#1C1826", "#3A3350"
    c.ovalo(12, 25, 36, 45, negro)
    c.poli([(10, 16), (10, 2), (21, 9)], negro)
    c.poli([(38, 16), (38, 2), (27, 9)], negro)
    c.ovalo(9, 7, 39, 30, negro)
    c.ovalo(16, 8, 32, 14, brillo)
    # Cola en S sobre la espalda
    c.d.line([(24, 45), (19, 41), (21, 36), (28, 34), (29, 29)],
             fill="#8E82B8", width=5)
    c.d.line([(24, 45), (19, 41), (21, 36), (28, 34), (29, 29)],
             fill=brillo, width=3)
    c.contorno("#8E82B8")
    return c.img


def gavilan():
    """Gavilán Gris: coleccionista despistado, con un ojo más grande."""
    c = Lienzo()
    gris, claro, sombra = "#7E8794", "#C9D0D8", "#4C5563"
    # Cola y patas
    c.poli([(18, 36), (30, 36), (32, 45), (16, 45)], sombra)
    c.caja(17, 42, 31, 42, claro)
    # Alas abiertas con plumas escalonadas
    for espejo in (False, True):
        ala = [(17, 21), (9, 15), (1, 17), (2, 24), (5, 24), (5, 30),
               (9, 29), (10, 35), (16, 34)]
        c.poli([(47 - x, y) if espejo else (x, y) for x, y in ala], sombra)
        luz = [(16, 22), (9, 17), (4, 19), (8, 24), (15, 28)]
        c.poli([(47 - x, y) if espejo else (x, y) for x, y in luz], gris)
    # Cuerpo barrado
    c.ovalo(13, 17, 34, 41, gris)
    c.ovalo(17, 22, 30, 40, claro)
    for y in (27, 31, 35):
        c.px(gris, *[(x, y) for x in range(19, 29) if x % 3])
    # Cabeza, ojos dispares y pico
    c.ovalo(12, 4, 35, 24, gris)
    c.poli([(20, 5), (24, 0), (28, 5)], sombra)
    c.ovalo(13, 9, 22, 18, "#FFFFFF")
    c.ovalo(26, 10, 33, 17, "#FFFFFF")
    c.caja(18, 12, 20, 15, "#1B1420")
    c.caja(27, 13, 29, 15, "#1B1420")
    c.poli([(21, 15), (27, 15), (24, 22)], "#F2A93B")
    c.px("#A86A16", (24, 20), (24, 21), (24, 22))
    # Gema brillante de su colección
    c.poli([(24, 38), (28, 41), (24, 46), (20, 41)], "#3FD0E0")
    c.px("#FFFFFF", (23, 41), (23, 42), (24, 40))
    c.contorno("#262B36")
    return c.img


def pollito():
    c = Lienzo()
    c.caja(19, 39, 20, 43, "#E8912D")
    c.caja(27, 39, 28, 43, "#E8912D")
    c.poli([(22, 11), (20, 5), (24, 8), (28, 5), (26, 11)], "#FFD84D")
    c.ovalo(9, 10, 38, 40, "#FFD84D")
    c.ovalo(15, 26, 32, 39, "#FFEFA6")
    c.poli([(9, 24), (4, 29), (12, 32)], "#F0B52E")
    c.poli([(38, 24), (43, 29), (35, 32)], "#F0B52E")
    c.ojo(15, 19)
    c.ojo(30, 19)
    c.poli([(20, 23), (27, 23), (24, 27)], "#E8762D")
    c.px("#F6A48C", (13, 25), (14, 25), (33, 25), (34, 25))
    c.contorno("#6B4312")
    return c.img


def huevo():
    c = Lienzo()
    c.ovalo(11, 6, 36, 43, "#FFF6E3")
    c.ovalo(14, 9, 26, 28, "#FFFFFF")
    # Zigzag y rombos: se reconoce por forma, no solo por color
    c.d.line([(11, 25), (15, 21), (19, 25), (23, 21), (27, 25), (31, 21),
              (36, 25)], fill="#2C8E9E", width=2)
    for x in (18, 24, 30):
        c.poli([(x, 30), (x + 2, 33), (x, 36), (x - 2, 33)], "#5E1A78")
    c.contorno("#4A2B1B")
    return c.img


# --- Fauna nativa: un animal por zona. Cuida su espacio, no es villana. ---

def serpiente():
    c = Lienzo()
    v, l, s = "#4E9A4A", "#B7D96A", "#2F6B38"
    c.ovalo(5, 30, 42, 45, s)
    c.ovalo(6, 28, 41, 41, v)
    c.ovalo(14, 31, 33, 38, s)
    c.ovalo(11, 21, 36, 34, v)
    c.ovalo(18, 25, 29, 30, s)
    c.poli([(19, 27), (18, 15), (28, 15), (29, 27)], v)
    c.ovalo(14, 5, 34, 20, v)
    c.ovalo(18, 13, 30, 20, l)
    for x, y in ((10, 34), (17, 39), (26, 39), (35, 35), (15, 27), (30, 28)):
        c.poli([(x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y)], l)
    c.ojo(17, 9)
    c.ojo(29, 9)
    c.px("#E0486A", (24, 20), (24, 21), (24, 22), (23, 23), (25, 23))
    c.contorno("#17301C")
    return c.img


def murcielago():
    c = Lienzo()
    a, l, s = "#7A5C8E", "#C9A9D6", "#54406B"
    for e in (False, True):
        ala = [(18, 20), (10, 10), (1, 14), (2, 31), (7, 27), (10, 34),
               (14, 29), (18, 34)]
        c.poli([(47 - x, y) if e else (x, y) for x, y in ala], s)
        luz = [(17, 21), (10, 14), (5, 17), (6, 24), (16, 27)]
        c.poli([(47 - x, y) if e else (x, y) for x, y in luz], a)
        oreja = [(15, 16), (13, 3), (22, 11)]
        c.poli([(47 - x, y) if e else (x, y) for x, y in oreja], a)
    c.ovalo(14, 22, 33, 41, a)
    c.ovalo(18, 26, 29, 39, l)
    c.ovalo(12, 9, 35, 28, a)
    c.ojo(17, 16)
    c.ojo(28, 16)
    c.caja(22, 20, 25, 21, "#F29CB0")
    c.px("#FFFFFF", (21, 25), (21, 26), (26, 25), (26, 26))
    c.contorno("#241A30")
    return c.img


def cangrejo():
    c = Lienzo()
    r, l, s = "#E2583E", "#F79A72", "#A8362A"
    for x in (9, 13, 17):
        c.d.line([(x + 3, 35), (x - 3, 43)], fill=s, width=2)
        c.d.line([(44 - x, 35), (50 - x, 43)], fill=s, width=2)
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.d.line(f([(12, 28), (7, 20)]), fill=s, width=3)
        c.poli(f([(2, 9), (5, 6), (7, 12), (11, 6), (14, 11), (12, 19),
                  (5, 20), (2, 15)]), r)
        c.d.line(f([(18, 23), (18, 15)]), fill=s, width=2)
    c.ovalo(8, 20, 39, 40, r)
    c.ovalo(13, 22, 34, 29, l)
    c.ovalo(14, 10, 21, 17, "#FFFFFF")
    c.ovalo(26, 10, 33, 17, "#FFFFFF")
    c.ojo(17, 12)
    c.ojo(28, 12)
    c.px("#5E1A14", (20, 32), (21, 33), (22, 34), (23, 34), (24, 34),
         (25, 34), (26, 33), (27, 32))
    c.contorno("#4A1511")
    return c.img


def zorro():
    c = Lienzo()
    n, g, crema = "#C9793F", "#8C8790", "#F6E3C8"
    c.poli([(33, 41), (42, 34), (44, 22), (40, 18), (36, 25), (31, 33)], g)
    c.poli([(44, 22), (40, 18), (38, 22)], crema)
    c.ovalo(13, 26, 35, 45, n)
    c.ovalo(18, 30, 30, 45, crema)
    c.caja(15, 40, 19, 45, "#5B3A2A")
    c.caja(29, 40, 33, 45, "#5B3A2A")
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(9, 16), (10, 1), (21, 9)]), n)
        c.poli(f([(12, 11), (12, 6), (17, 9)]), "#5B3A2A")
    c.poli([(9, 13), (15, 8), (32, 8), (38, 13), (34, 23), (24, 31),
            (14, 23)], n)
    c.poli([(10, 17), (19, 20), (24, 30), (15, 25)], crema)
    c.poli([(37, 17), (28, 20), (24, 30), (32, 25)], crema)
    c.poli([(20, 8), (27, 8), (24, 17)], g)
    c.ojo(16, 14)
    c.ojo(29, 14)
    c.caja(22, 27, 25, 29, "#1B1420")
    c.contorno("#3A2016")
    return c.img


def condor():
    c = Lienzo()
    n, l, b = "#2B2D3A", "#4C5064", "#F2F2F2"
    for e in (False, True):
        ala = [(17, 23), (9, 14), (1, 18), (1, 26), (4, 26), (4, 33),
               (8, 32), (9, 39), (16, 37)]
        c.poli([(47 - x, y) if e else (x, y) for x, y in ala], n)
        luz = [(15, 24), (9, 19), (5, 22), (8, 27), (15, 29)]
        c.poli([(47 - x, y) if e else (x, y) for x, y in luz], b)
    c.poli([(17, 37), (30, 37), (32, 45), (15, 45)], n)
    c.ovalo(12, 20, 35, 42, n)
    c.ovalo(17, 26, 30, 40, l)
    c.ovalo(13, 17, 34, 25, b)
    c.ovalo(15, 4, 32, 21, "#D99A8C")
    c.ovalo(20, 1, 27, 8, "#B0473F")
    c.ojo(17, 10)
    c.ojo(28, 10)
    c.poli([(21, 13), (26, 13), (26, 18), (24, 21), (21, 18)], "#F4E6C0")
    c.contorno("#0E0F16")
    return c.img


def conejo():
    c = Lienzo()
    g, l, r = "#A58F7C", "#E9DCCB", "#E9A9A5"
    for e in (False, True):
        f = lambda ps: [(47 - x, y) if e else (x, y) for x, y in ps]
        c.poli(f([(14, 15), (11, 3), (14, 0), (19, 2), (21, 13)]), g)
        c.poli(f([(15, 11), (14, 4), (17, 4), (18, 11)]), r)
    c.ovalo(33, 34, 41, 42, l)
    c.ovalo(12, 25, 36, 45, g)
    c.ovalo(17, 30, 31, 45, l)
    c.ovalo(10, 9, 37, 30, g)
    c.ovalo(17, 19, 30, 29, l)
    c.ojo(15, 15)
    c.ojo(30, 15)
    c.px(r, (22, 21), (23, 21), (24, 21), (25, 21), (23, 22), (24, 22))
    c.caja(22, 25, 25, 27, "#FFFFFF")
    c.caja(14, 42, 20, 45, l)
    c.caja(27, 42, 33, 45, l)
    c.contorno("#40302A")
    return c.img


def mono():
    c = Lienzo()
    p, s, cara = "#7A5233", "#4B3020", "#F0CFA4"
    c.d.line([(34, 40), (42, 37), (44, 28), (40, 23), (37, 27)], fill=p,
             width=3)
    c.ovalo(13, 26, 34, 45, p)
    c.ovalo(18, 30, 29, 43, cara)
    c.caja(14, 41, 19, 45, s)
    c.caja(28, 41, 33, 45, s)
    c.ovalo(4, 12, 14, 23, p)
    c.ovalo(33, 12, 43, 23, p)
    c.ovalo(7, 15, 12, 20, cara)
    c.ovalo(35, 15, 40, 20, cara)
    c.ovalo(9, 4, 38, 30, p)
    c.ovalo(13, 9, 25, 22, cara)
    c.ovalo(22, 9, 34, 22, cara)
    c.ovalo(15, 16, 32, 29, cara)
    c.poli([(16, 5), (31, 5), (24, 12)], s)
    c.ojo(17, 13)
    c.ojo(28, 13)
    c.px(s, (22, 20), (25, 20), (20, 24), (21, 25), (22, 25), (23, 25),
         (24, 25), (25, 25), (26, 25), (27, 24))
    c.contorno("#2A1A10")
    return c.img


def tucan():
    c = Lienzo()
    n, b = "#23212E", "#FFF3D0"
    c.poli([(13, 33), (4, 43), (9, 45), (20, 39)], n)
    c.caja(20, 41, 21, 45, "#4F8FC0")
    c.caja(26, 41, 27, 45, "#4F8FC0")
    c.ovalo(10, 16, 32, 42, n)
    c.ovalo(12, 23, 23, 38, "#3C3A4D")
    c.ovalo(10, 4, 30, 24, n)
    c.ovalo(17, 12, 31, 28, b)
    c.poli([(27, 8), (38, 7), (45, 12), (46, 20), (42, 22), (40, 18),
            (28, 18)], "#F2A02E")
    c.poli([(28, 15), (40, 15), (43, 20), (40, 18), (28, 18)], "#D9562B")
    c.caja(43, 18, 46, 22, n)
    c.caja(18, 8, 24, 14, "#5CB6D9")
    c.ojo(20, 9)
    c.caja(17, 37, 27, 40, "#C8372F")
    c.contorno("#0D0C14")
    return c.img


def jaguar():
    c = Lienzo()
    a, crema, m = "#E8A83E", "#FFF0CF", "#4A2C14"
    c.d.line([(33, 41), (41, 38), (44, 29), (42, 23)], fill=a, width=4)
    c.caja(41, 21, 44, 24, m)
    c.ovalo(12, 26, 36, 45, a)
    c.ovalo(18, 31, 30, 45, crema)
    c.caja(14, 40, 20, 45, a)
    c.caja(28, 40, 34, 45, a)
    c.ovalo(8, 3, 18, 13, a)
    c.ovalo(30, 3, 40, 13, a)
    c.ovalo(11, 6, 15, 10, m)
    c.ovalo(33, 6, 37, 10, m)
    c.ovalo(9, 5, 39, 30, a)
    c.ovalo(15, 18, 33, 30, crema)
    c.ojo(15, 14, "#1F4A2A")
    c.ojo(31, 14, "#1F4A2A")
    c.poli([(21, 18), (27, 18), (24, 22)], "#C8605A")
    c.px(m, (24, 23), (24, 24), (21, 26), (22, 26), (23, 25), (25, 25),
         (26, 26), (27, 26))
    for x, y in ((20, 8), (24, 7), (28, 8), (22, 11), (26, 11), (12, 19),
                 (36, 19), (14, 31), (33, 31), (15, 36), (32, 36), (38, 38)):
        c.caja(x, y, x + 1, y + 1, m)
    c.contorno("#33200F")
    return c.img


# --- Objetos escondidos -------------------------------------------------

def pescado():
    c = Lienzo()
    c.poli([(33, 24), (45, 13), (45, 36)], "#2F7FB8")
    c.poli([(17, 14), (24, 5), (31, 14)], "#2F7FB8")
    c.ovalo(3, 11, 37, 38, "#57B4E0")
    c.ovalo(6, 24, 32, 37, "#D7F0FA")
    c.ojo(10, 19)
    for x in (19, 25, 31):
        c.d.line([(x, 19), (x + 2, 24), (x, 29)], fill="#2F7FB8", width=2)
    c.contorno("#123A57")
    return c.img


def aji():
    c = Lienzo()
    c.poli([(12, 13), (28, 10), (37, 18), (39, 30), (45, 42), (32, 38),
            (20, 29)], "#E23B2E")
    c.poli([(17, 15), (26, 14), (32, 21), (33, 28), (25, 23)], "#FF8A6B")
    c.poli([(8, 14), (14, 8), (28, 8), (29, 13), (13, 18)], "#3FA34D")
    c.d.line([(16, 10), (12, 3)], fill="#3FA34D", width=3)
    c.contorno("#4F1410")
    return c.img


def mora():
    c = Lienzo()
    c.poli([(24, 13), (10, 5), (14, 13), (7, 16), (24, 18), (41, 16),
            (34, 13), (38, 5)], "#3FA34D")
    for x, y in ((8, 16), (18, 14), (28, 16), (11, 25), (21, 24), (28, 26),
                 (17, 33)):
        c.ovalo(x, y, x + 12, y + 12, "#7B2F8E")
        c.ovalo(x + 1, y + 1, x + 10, y + 10, "#9C4BB3")
        c.caja(x + 3, y + 3, x + 5, y + 4, "#E3B8EE")
    c.contorno("#2E0F38")
    return c.img


# --- Objetos especiales de cada héroe y moneda ----------------------------

def pluma():
    c = Lienzo()
    c.poli([(12, 40), (10, 26), (18, 12), (34, 4), (40, 8), (38, 22),
            (28, 34), (16, 38)], "#5FC86A")
    c.poli([(16, 34), (22, 20), (37, 8), (36, 20), (26, 31)], "#A5E88F")
    c.poli([(31, 6), (40, 8), (38, 17)], "#F0CF55")
    c.d.line([(7, 45), (15, 34), (34, 11)], fill="#FFFFFF", width=2)
    c.px("#2F7D46", (13, 27), (14, 27), (15, 28), (30, 30), (29, 30), (28, 29))
    c.contorno("#1E3324")
    return c.img


def huesito():
    c = Lienzo()
    for x, y in ((6, 27), (12, 33), (27, 6), (33, 12)):
        c.ovalo(x, y, x + 10, y + 10, "#FFF3DC")
    c.poli([(13, 30), (30, 13), (36, 19), (19, 36)], "#FFF3DC")
    c.d.line([(18, 30), (31, 17)], fill="#E3C9A0", width=2)
    c.contorno("#5A3B22")
    return c.img


def cascaron():
    c = Lienzo()
    c.ovalo(7, 8, 40, 44, "#FFF6E3")
    c.d.rectangle((0, 0, 47, 21), fill=(0, 0, 0, 0))
    c.poli([(7, 26), (8, 20), (13, 25), (18, 18), (23, 25), (28, 18),
            (33, 25), (39, 19), (40, 26)], "#FFF6E3")
    c.poli([(17, 30), (30, 30), (30, 36), (24, 41), (17, 36)], "#D8322F")
    c.poli([(20, 32), (24, 32), (24, 38), (20, 35)], "#F98B7B")
    c.contorno("#4A2B1B")
    return c.img


def garrita():
    c = Lienzo()
    c.ovalo(10, 22, 37, 43, "#2A2438")
    for x, y in ((4, 15), (14, 7), (25, 7), (35, 15)):
        c.ovalo(x, y, x + 9, y + 12, "#2A2438")
        c.poli([(x + 2, y + 2), (x + 4, y - 6), (x + 7, y + 2)], "#FFE98A")
    c.ovalo(16, 27, 31, 39, "#F29CB0")
    c.contorno("#8E82B8")
    return c.img


def moneda():
    c = Lienzo()
    c.ovalo(5, 5, 42, 42, "#E0A21B")
    c.ovalo(8, 8, 39, 39, "#FFD93B")
    c.d.ellipse((12, 12, 35, 35), outline="#E0A21B", width=2)
    # Huellita al centro
    c.ovalo(19, 23, 28, 31, "#A86A16")
    for x, y in ((15, 19), (19, 15), (25, 15), (29, 19)):
        c.ovalo(x, y, x + 4, y + 5, "#A86A16")
    c.px("#FFFFFF", (13, 12), (14, 11), (15, 10), (12, 13), (12, 14))
    c.contorno("#6B4312")
    return c.img


# --- Ropa. Cabeza: el borde inferior va en (24, 30). Cuello: arriba en
#     (24, 12). La app la coloca y escala sobre cada héroe. ----------------

def chullo():
    c = Lienzo()
    c.poli([(11, 28), (10, 38), (14, 40), (17, 29)], "#C8322F")
    c.poli([(37, 28), (38, 38), (34, 40), (31, 29)], "#C8322F")
    c.poli([(11, 30), (12, 21), (17, 14), (24, 11), (31, 14), (36, 21),
            (37, 30)], "#C8322F")
    c.caja(12, 22, 36, 26, "#2C8E9E")
    for x in range(12, 36, 4):
        c.px("#FFD93B", (x, 25), (x + 1, 24), (x + 2, 23), (x + 3, 24))
    c.caja(11, 28, 37, 30, "#FFF3D0")
    c.ovalo(20, 4, 28, 12, "#FFD93B")
    c.contorno("#4A1511")
    return c.img


def sombrero():
    """Paja toquilla, como los de Montecristi."""
    c = Lienzo()
    c.ovalo(4, 24, 44, 33, "#F3DFAE")
    c.poli([(13, 28), (14, 15), (19, 11), (24, 14), (29, 11), (34, 15),
            (35, 28)], "#FFF0C8")
    c.caja(13, 23, 35, 27, "#2B2D3A")
    c.px("#E3C98C", (17, 17), (20, 19), (24, 18), (28, 20), (31, 17),
         (9, 28), (12, 30), (36, 30), (39, 28), (24, 31), (18, 31), (30, 31))
    c.contorno("#5A4326")
    return c.img


def corona():
    c = Lienzo()
    c.poli([(12, 30), (10, 14), (18, 22), (24, 10), (30, 22), (38, 14),
            (36, 30)], "#FFD93B")
    c.caja(12, 27, 36, 30, "#E0A21B")
    for x, col in ((16, "#C8322F"), (23, "#2C8E9E"), (30, "#C8322F")):
        c.caja(x, 23, x + 2, 25, col)
    c.contorno("#6B4312")
    return c.img


def lazo():
    c = Lienzo()
    c.poli([(24, 26), (9, 17), (9, 34)], "#E85A9B")
    c.poli([(24, 26), (39, 17), (39, 34)], "#E85A9B")
    c.poli([(20, 26), (12, 22), (12, 30)], "#F9A6C9")
    c.poli([(28, 26), (36, 22), (36, 30)], "#F9A6C9")
    c.ovalo(20, 21, 28, 30, "#C22E72")
    c.contorno("#5A1236")
    return c.img


def bufanda():
    c = Lienzo()
    c.poli([(27, 15), (35, 15), (36, 32), (29, 32)], "#7B2F8E")
    c.caja(29, 22, 35, 24, "#FFD93B")
    c.caja(29, 28, 35, 30, "#FFD93B")
    c.ovalo(10, 9, 38, 20, "#7B2F8E")
    for x in (14, 21, 28):
        c.caja(x, 10, x + 2, 18, "#FFD93B")
    c.contorno("#2E0F38")
    return c.img


def panuelo():
    c = Lienzo()
    c.poli([(11, 11), (37, 11), (36, 16), (24, 29), (12, 16)], "#D8322F")
    c.px("#FFFFFF", (15, 14), (20, 14), (25, 14), (30, 14), (33, 14),
         (18, 18), (23, 18), (28, 18), (21, 22), (26, 22), (24, 26))
    c.contorno("#4F1410")
    return c.img


def collar():
    """Flores de la Amazonía."""
    c = Lienzo()
    for (x, y), col in zip(((9, 9), (13, 15), (20, 18), (27, 15), (31, 9)),
                           ("#F2A02E", "#E85A9B", "#FFFFFF", "#E85A9B",
                            "#F2A02E")):
        c.ovalo(x, y, x + 8, y + 8, col)
        c.caja(x + 3, y + 3, x + 5, y + 5, "#FFD93B")
    c.contorno("#5A1236")
    return c.img


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for dibujar in (doki, violeta, gallina, gatito, gavilan, pollito, huevo,
                    serpiente, murcielago, cangrejo, zorro, condor, conejo,
                    mono, tucan, jaguar, pescado, aji, mora,
                    pluma, huesito, cascaron, garrita, moneda, chullo,
                    sombrero, corona, lazo, bufanda, panuelo, collar,
                    doki_lado, doki_espalda, violeta_frente, violeta_espalda,
                    gallina_frente, gallina_espalda, gatito_lado,
                    gatito_espalda):
        ruta = SALIDA / f"{dibujar.__name__}.png"
        dibujar().save(ruta, optimize=True)
        print("OK", ruta.name)


if __name__ == "__main__":
    main()
