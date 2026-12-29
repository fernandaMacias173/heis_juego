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


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for dibujar in (doki, violeta, gallina, gatito, gavilan, pollito, huevo):
        ruta = SALIDA / f"{dibujar.__name__}.png"
        dibujar().save(ruta, optimize=True)
        print("OK", ruta.name)


if __name__ == "__main__":
    main()
