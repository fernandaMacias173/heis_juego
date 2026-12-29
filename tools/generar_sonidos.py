"""Genera los efectos de sonido (WAV mono de 22 kHz) sin dependencias.

Uso: python tools/generar_sonidos.py  ->  assets/sonidos/*.wav
Cada efecto es una lista de notas (frecuencia inicial, final, segundos).
"""
import math
import random
import struct
import wave
from pathlib import Path

HZ = 22050
AZAR = random.Random(5)  # Fijo: siempre genera los mismos archivos.
SALIDA = Path(__file__).resolve().parent.parent / "assets/sonidos"
EFECTOS = {
    "paso": (0.25, [(260, 180, 0.06)]),
    "tesoro": (0.5, [(660, 660, 0.08), (880, 880, 0.08), (1320, 1320, 0.2)]),
    "objeto": (0.45, [(520, 780, 0.1), (780, 1040, 0.12)]),
    "golpe": (0.45, [(300, 110, 0.22)]),
    "mareo": (0.45, [(900, 500, 0.12), (800, 400, 0.12), (700, 300, 0.16)]),
    "poder": (0.45, [(300, 1100, 0.25)]),
    "alerta": (0.4, [(330, 330, 0.14), (0, 0, 0.05), (330, 330, 0.14)]),
    "moneda": (0.4, [(988, 988, 0.07), (1319, 1319, 0.18)]),
    "gavilan": (0.35, [(900, 1500, 0.09), (1400, 700, 0.2)]),
    # Frecuencia -1: ruido suave, como hojas que se rozan.
    "hojas": (0.22, [(-1, -1, 0.07), (0, 0, 0.03), (-1, -1, 0.1)]),
    "victoria": (0.5, [(523, 523, 0.12), (659, 659, 0.12), (784, 784, 0.12),
                       (1047, 1047, 0.35)]),
}


def sintetizar(volumen, notas):
    datos, fase = bytearray(), 0.0
    for inicio, fin, dur in notas:
        n = int(HZ * dur)
        for i in range(n):
            t = i / n
            fase += 2 * math.pi * (inicio + (fin - inicio) * t) / HZ
            # Entrada y salida suaves para que no haya chasquidos.
            env = min(1, t * 20) * (1 - t) ** 1.2
            if inicio < 0:
                onda = AZAR.uniform(-1, 1)
            else:
                onda = math.sin(fase) + 0.3 * math.sin(2 * fase)
            datos += struct.pack("<h", int(24000 * volumen * env * onda))
    return bytes(datos)


SALIDA.mkdir(parents=True, exist_ok=True)
for nombre, (volumen, notas) in EFECTOS.items():
    with wave.open(str(SALIDA / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(HZ)
        w.writeframes(sintetizar(volumen, notas))
print("OK", len(EFECTOS), "efectos")
