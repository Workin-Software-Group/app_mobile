"""Gera os PNGs do logo Workin a partir do símbolo (traço preto em fundo branco).

Uso (na raiz do app): python -I tool/logo/gerar_logo.py
Saídas:
  assets/images/logo_simbolo.png         símbolo preto, transparente, 512px (login)
  assets/images/logo_simbolo_branco.png  símbolo branco, transparente, 512px (splash)
  assets/icon/app_icon.png               símbolo em fundo branco, 1024px, sem alpha (iOS/legado)
  assets/icon/app_icon_foreground.png    símbolo transparente na área segura (Android adaptativo)
Depois: dart run flutter_launcher_icons
"""
from pathlib import Path

from PIL import Image, ImageOps

ORIGEM = Path("tool/logo/origem/simbolo.jpg")
PRETO = (17, 17, 17)
BRANCO = (255, 255, 255)


def mascara(origem: Path) -> Image.Image:
    """Alpha a partir da luminância (traço escuro = opaco), recortado e quadrado."""
    cinza = Image.open(origem).convert("L")
    alpha = ImageOps.invert(cinza).point(
        lambda v: 0 if v < 40 else min(255, int((v - 40) * 255 / 180))
    )
    alpha = alpha.crop(alpha.getbbox())
    w, h = alpha.size
    lado = max(w, h)
    quadrado = Image.new("L", (lado, lado), 0)
    quadrado.paste(alpha, ((lado - w) // 2, (lado - h) // 2))
    return quadrado


def pintar(alpha: Image.Image, cor: tuple, lado: int, margem: float = 0.0) -> Image.Image:
    """Símbolo na cor dada, centralizado em lado×lado transparente, com margem (fração)."""
    interno = round(lado * (1 - 2 * margem))
    camada = Image.new("RGBA", (interno, interno), cor + (255,))
    camada.putalpha(alpha.resize((interno, interno), Image.LANCZOS))
    imagem = Image.new("RGBA", (lado, lado), cor + (0,))
    deslocamento = (lado - interno) // 2
    imagem.alpha_composite(camada, (deslocamento, deslocamento))
    return imagem


def main() -> None:
    alpha = mascara(ORIGEM)
    pintar(alpha, PRETO, 512, 0.04).save("assets/images/logo_simbolo.png", optimize=True)
    pintar(alpha, BRANCO, 512, 0.04).save("assets/images/logo_simbolo_branco.png", optimize=True)

    icone = Image.new("RGBA", (1024, 1024), BRANCO + (255,))
    icone.alpha_composite(pintar(alpha, PRETO, 1024, 0.22))
    icone.convert("RGB").save("assets/icon/app_icon.png", optimize=True)

    # Área segura do ícone adaptativo: círculo de 66dp numa tela de 108dp. Com o
    # inset de 16% do flutter_launcher_icons, 10% de margem deixa o símbolo
    # com raio de ~31dp (limite: 33dp).
    pintar(alpha, PRETO, 1024, 0.10).save("assets/icon/app_icon_foreground.png", optimize=True)
    print("logo gerado")


if __name__ == "__main__":
    main()
