"""Gera os SVGs dos ícones Workin para o app Flutter.

Uso: python -I gerar_icones.py <landing_components_dir> <saida_assets_icons_dir>

- Converte os 24 ícones do site (service-icons.tsx / feature-icons.tsx) para SVG.
- Escreve os ícones novos (ilustrados) e todos os de linha.
- No app os ícones saem só com o traço: a mancha (ACCENT) é descartada.
"""
import re
import sys
from pathlib import Path

ACCENT = "#D98CF0"
MASK = "#FFFFFE"  # trocável via WorkinIcon.maskColor
STROKE_ILUSTRADO = 3
STROKE_LINHA = 3.5
STROKE_NEGRITO = 4
NEGRITO = ["casa", "prancheta", "recibo", "chat", "usuario"]  # barra de navegação

A = f'fill="{ACCENT}" stroke="none"'  # mancha
M = f'fill="{MASK}"'                  # máscara (corta traços atrás)
F = 'fill="currentColor"'             # preenchimento na cor do traço

# ── Ilustrados novos (Fase 1) ────────────────────────────────────────────────
ILUSTRADOS = {
    "galeria": f'''<rect {A} x="14" y="14" width="28" height="26" rx="4"/>
<rect x="6" y="8" width="30" height="26" rx="4"/>
<path d="M6 28l9-9 8 8 4-4 9 9"/>
<circle cx="27" cy="16" r="2.5"/>
<path d="M12 40h24q4 0 4-4V16"/>''',
    "camera": f'''<circle {A} cx="28" cy="29" r="11"/>
<path d="M6 16q0-3 3-3h6l3-5h12l3 5h6q3 0 3 3v20q0 3-3 3H9q-3 0-3-3z"/>
<circle cx="24" cy="25" r="8"/>''',
    "usuario": f'''<circle {A} cx="27" cy="18" r="9"/>
<path {A} d="M12 44q0-12 15-12t15 12z"/>
<circle cx="24" cy="15" r="8"/>
<path d="M8 41q0-12 16-12t16 12"/>''',
    "ampulheta": f'''<path {A} d="M20 41q0-6 7-10 7 4 7 10z"/>
<path {A} d="M19 12h16q-2 5-8 8-6-3-8-8z"/>
<path d="M12 6h24M12 42h24"/>
<path d="M15 6v6q0 6 9 12-9 6-9 12v6M33 6v6q0 6-9 12 9 6 9 12v6"/>''',
    "erro": f'''<circle {A} cx="27" cy="27" r="16"/>
<circle cx="23" cy="23" r="16"/>
<path d="M23 14v11"/>
<path d="M23 31.5h.01" stroke-width="4.5"/>''',
    "escudo_alerta": f'''<path {A} transform="translate(3 3)" d="M24 5l15 6v11c0 10-6.5 17-15 21-8.5-4-15-11-15-21V11z"/>
<path d="M24 5l15 6v11c0 10-6.5 17-15 21-8.5-4-15-11-15-21V11z"/>
<path d="M24 15v10"/>
<path d="M24 31.5h.01" stroke-width="4.5"/>''',
    "casa": f'''<rect {A} x="15" y="24" width="27" height="19" rx="2"/>
<path d="M5 23L24 7l19 16"/>
<path d="M10 19v21h28V19"/>
<path d="M20 40V29h8v11"/>''',
    "recibo": f'''<rect {A} x="14" y="10" width="26" height="33" rx="2"/>
<path d="M10 6h24v34l-4-3-4 3-4-3-4 3-4-3-4 3z"/>
<path d="M16 15h12M16 22h12M16 29h7"/>''',
    "documento": f'''<rect {A} x="14" y="10" width="26" height="34" rx="3"/>
<path d="M28 6H12q-2 0-2 2v30q0 2 2 2h22q2 0 2-2V14z"/>
<path d="M28 6v8h8"/>
<path d="M16 22h14M16 28h14M16 34h8"/>''',
    "celular": f'''<rect {A} x="17" y="9" width="22" height="36" rx="4"/>
<rect x="13" y="5" width="22" height="36" rx="4"/>
<path d="M21 35h6"/>''',
    "imagem": f'''<rect {A} x="10" y="12" width="34" height="28" rx="4"/>
<rect x="6" y="8" width="34" height="28" rx="4"/>
<path d="M6 30l10-10 9 9 5-5 10 10"/>
<circle cx="30" cy="16" r="3"/>''',
    "imagem_quebrada": f'''<rect {A} x="10" y="12" width="34" height="28" rx="4"/>
<path d="M22 8H10q-4 0-4 4v20q0 4 4 4h8l4-14-6-5z"/>
<path d="M28 8h8q4 0 4 4v20q0 4-4 4H24l4-12-6-5z"/>''',
    "trofeu": f'''<path {A} d="M18 9h20v10a10 10 0 0 1-20 0z"/>
<path d="M14 6h20v11a10 10 0 0 1-20 0z"/>
<path d="M14 10H8v3a7 7 0 0 0 7 7M34 10h6v3a7 7 0 0 1-7 7"/>
<path d="M24 27v7M16 42h16M18 42q0-6 6-8 6 2 6 8"/>''',
    "localizacao": f'''<circle {A} cx="27" cy="21" r="11"/>
<path d="M24 43S10 29.5 10 19a14 14 0 0 1 28 0c0 10.5-14 24-14 24z"/>
<circle cx="24" cy="19" r="5"/>''',
    "agenda_confirmada": f'''<rect {A} x="10" y="14" width="27" height="25" rx="4"/>
<rect x="6" y="10" width="30" height="28" rx="4"/>
<path d="M14 6v8M28 6v8M6 18h30"/>
<path d="M14 28l5 5 9-9"/>''',
    "email": f'''<rect {A} x="9" y="15" width="34" height="24" rx="3"/>
<rect x="5" y="11" width="34" height="24" rx="3"/>
<path d="M6 13l16 12 16-12"/>''',
    "email_novo": f'''<rect {A} x="9" y="15" width="32" height="24" rx="3"/>
<rect x="5" y="11" width="32" height="24" rx="3"/>
<path d="M6 13l15 11 15-11"/>
<circle {M} cx="38" cy="11" r="6.5"/>
<circle {F} stroke="none" cx="38" cy="11" r="4"/>''',
    "email_lido": f'''<path {A} d="M9 25l19-13 19 13v19H9z"/>
<path d="M5 20l19-13 19 13v20q0 2-2 2H7q-2 0-2-2z"/>
<path d="M5 20l19 13 19-13"/>''',
    "ia": f'''<path {A} transform="translate(3 3)" d="M20 6q1.5 11 12 13-10.5 2-12 13-1.5-11-12-13 10.5-2 12-13z"/>
<path d="M20 6q1.5 11 12 13-10.5 2-12 13-1.5-11-12-13 10.5-2 12-13z"/>
<path d="M36 27q.7 5 5 6-4.3 1-5 6-.7-5-5-6 4.3-1 5-6z"/>
<path d="M36 6v6M33 9h6"/>''',
    "montador": f'''<rect {A} x="14" y="25" width="28" height="8" rx="2"/>
<path d="M14 22V9q0-3 3-3h14q3 0 3 3v13"/>
<rect x="10" y="22" width="28" height="7" rx="2"/>
<path d="M14 29v13M34 29v13"/>''',
    "chaveiro": f'''<circle {A} cx="19" cy="32" r="10"/>
<circle cx="15" cy="29" r="9"/>
<path d="M21.5 22.5L40 4M33 11l5 5M28 16l4 4"/>''',
    "informatica": f'''<rect {A} x="12" y="12" width="30" height="20" rx="2"/>
<rect x="9" y="9" width="30" height="20" rx="2"/>
<path d="M4 35h40l-3 5H7z"/>
<path d="M20 15l-3 4 3 4M28 15l3 4-3 4"/>''',
    "dedetizacao": f'''<ellipse {A} cx="27" cy="29" rx="9" ry="12"/>
<ellipse cx="24" cy="26" rx="9" ry="12"/>
<path d="M24 15v23"/>
<path d="M15 22l-7-3M15 29H8M16 35l-6 4M33 22l7-3M33 29h7M32 35l6 4"/>
<path d="M21 14l-3-6M27 14l3-6"/>''',
    "reparos": f'''<rect {A} x="10" y="20" width="34" height="21" rx="3"/>
<rect x="6" y="16" width="34" height="21" rx="3"/>
<path d="M17 16v-4q0-2 2-2h8q2 0 2 2v4"/>
<path d="M6 25h34"/>
<path d="M20 22v6h6v-6"/>''',
    "premio": f'''<circle {A} cx="27" cy="32" r="10"/>
<path d="M17 5l6 13M31 5l-6 13"/>
<circle cx="24" cy="29" r="11"/>
<path d="M24 23.5l1.7 3.4 3.8.6-2.8 2.7.7 3.8-3.4-1.8-3.4 1.8.7-3.8-2.8-2.7 3.8-.6z"/>''',
    "sem_conexao": f'''<circle {A} cx="28" cy="27" r="13"/>
<path d="M7 18a24 24 0 0 1 34 0M12 24a17 17 0 0 1 24 0M17 30a10 10 0 0 1 14 0"/>
<path d="M24 37h.01" stroke-width="5"/>
<path d="M8 6l32 36"/>''',
    "codigo": f'''<rect {A} x="8" y="16" width="36" height="20" rx="4"/>
<rect x="4" y="12" width="36" height="20" rx="4"/>
<path d="M12 22h.01M19 22h.01M26 22h.01M33 22h.01" stroke-width="5"/>''',
    "redefinir_senha": f'''<circle {A} cx="27" cy="27" r="15"/>
<path d="M8 24a16 16 0 1 0 5-11.6"/>
<path d="M8 8v8h8"/>
<rect x="17" y="22" width="14" height="11" rx="2"/>
<path d="M20 22v-3a4 4 0 0 1 8 0v3"/>''',
    "selo_verificado": f'''<path {A} transform="translate(3 3)" d="M24 4l4.1 3.2 5.1-.8 2 4.8 4.8 2-.8 5.1 3.2 4.1-3.2 4.1.8 5.1-4.8 2-2 4.8-5.1-.8-4.1 3.2-4.1-3.2-5.1.8-2-4.8-4.8-2 .8-5.1-3.2-4.1 3.2-4.1-.8-5.1 4.8-2 2-4.8 5.1.8z"/>
<path d="M24 4l4.1 3.2 5.1-.8 2 4.8 4.8 2-.8 5.1 3.2 4.1-3.2 4.1.8 5.1-4.8 2-2 4.8-5.1-.8-4.1 3.2-4.1-3.2-5.1.8-2-4.8-4.8-2 .8-5.1-3.2-4.1 3.2-4.1-.8-5.1 4.8-2 2-4.8 5.1.8z"/>
<path d="M17 22.5l5 5 9-9.5"/>''',
    "cancelado": f'''<circle {A} cx="27" cy="27" r="16"/>
<circle cx="23" cy="23" r="16"/>
<path d="M17 17l12 12M29 17L17 29"/>''',
    # ── Fase 2 ──
    "relogio": f'''<circle {A} cx="27" cy="27" r="16"/>
<circle cx="23" cy="23" r="16"/>
<path d="M23 14v9l6 4"/>''',
    "bloqueado": f'''<circle {A} cx="27" cy="27" r="16"/>
<circle cx="23" cy="23" r="16"/>
<path d="M12 12l22 22"/>''',
    "dinheiro": f'''<rect {A} x="9" y="15" width="36" height="22" rx="3"/>
<rect x="5" y="11" width="36" height="22" rx="3"/>
<circle cx="23" cy="22" r="5"/>
<path d="M11 17h.01M35 27h.01" stroke-width="4.5"/>''',
    "anotacao": f'''<rect {A} x="12" y="12" width="24" height="30" rx="3"/>
<rect x="8" y="8" width="24" height="30" rx="3"/>
<path d="M14 16h12M14 22h12M14 28h6"/>
<path {M} d="M37 21l5 5-14 14h-5v-5z"/>''',
    "categoria": f'''<rect {A} x="10" y="10" width="15" height="15" rx="3"/>
<circle {A} cx="38" cy="38" r="7.5"/>
<rect x="6" y="6" width="15" height="15" rx="3"/>
<rect x="27" y="6" width="15" height="15" rx="3"/>
<rect x="6" y="27" width="15" height="15" rx="3"/>
<circle cx="34.5" cy="34.5" r="7.5"/>''',
    "acordo": f'''<path {A} d="M14 19l8-3 6 3 6-3 8 3v12l-10 9H22l-8-9z"/>
<path d="M4 14h6v18H4M44 14h-6v18h6"/>
<path d="M10 16l8-3 6 3 6-3 8 3v12l-10 9a3 3 0 0 1-4-1l-1-1a3 3 0 0 1-4-1l-1-1a3 3 0 0 1-3-3L10 28"/>
<path d="M24 16l-6 6a2.5 2.5 0 0 0 3.5 3.5l5.5-4 6 5.5"/>''',
    "info": f'''<circle {A} cx="27" cy="27" r="16"/>
<circle cx="23" cy="23" r="16"/>
<path d="M23 21v11"/>
<path d="M23 15h.01" stroke-width="4.5"/>''',
    "cartao": f'''<rect {A} x="9" y="15" width="36" height="24" rx="4"/>
<rect x="5" y="11" width="36" height="24" rx="4"/>
<path d="M5 19h36M11 28h8"/>''',
    "telefone": f'''<path {A} transform="translate(3 3)" d="M14 6h6l3 9-4.5 3a24 24 0 0 0 11.5 11.5l3-4.5 9 3v6a4 4 0 0 1-4 4C21 38 10 27 10 10a4 4 0 0 1 4-4z"/>
<path d="M14 6h6l3 9-4.5 3a24 24 0 0 0 11.5 11.5l3-4.5 9 3v6a4 4 0 0 1-4 4C21 38 10 27 10 10a4 4 0 0 1 4-4z"/>''',
    "adicionar_local": f'''<circle {A} cx="27" cy="21" r="11"/>
<path d="M24 43S10 29.5 10 19a14 14 0 0 1 28 0c0 10.5-14 24-14 24z"/>
<path d="M24 13v12M18 19h12"/>''',
}

STAR = "M24 5.5l5.7 11.6 12.8 1.9-9.3 9 2.2 12.7L24 34.7l-11.4 6 2.2-12.7-9.3-9 12.8-1.9z"

# ── Linha (controles) ────────────────────────────────────────────────────────
LINHA = {
    "mais": '<path d="M24 10v28M10 24h28"/>',
    "mais_circulo": '<circle cx="24" cy="24" r="17"/><path d="M24 16v16M16 24h16"/>',
    "remover": '<circle cx="24" cy="24" r="17"/><path d="M16 24h16"/>',
    "voltar": '<path d="M30 10L16 24l14 14"/>',
    "avancar": '<path d="M9 24h30M28 13l11 11-11 11"/>',
    "seta_cima": '<path d="M24 39V9M13 20L24 9l11 11"/>',
    "seta_baixo": '<path d="M24 9v30M13 28l11 11 11-11"/>',
    "chevron_esquerda": '<path d="M29 12L17 24l12 12"/>',
    "chevron_direita": '<path d="M19 12l12 12-12 12"/>',
    "chevron_baixo": '<path d="M12 19l12 12 12-12"/>',
    "fechar": '<path d="M13 13l22 22M35 13L13 35"/>',
    "confirmar": '<path d="M9 25l10 10 20-21"/>',
    "enviado": '<path d="M11 25l9 9 17-18"/>',
    "lido": '<path d="M4 25l9 9 17-18M23 32l2 2 17-18"/>',
    "excluir": '<path d="M9 13h30M19 13V9h10v4M13 13l2 26q.2 2 2.2 2h13.6q2 0 2.2-2L35 13M21 21v12M27 21v12"/>',
    "editar": '<path d="M30 9l9 9-21 21H9v-9zM26 13l9 9"/>',
    "buscar": '<circle cx="21" cy="21" r="13"/><path d="M31 31l9 9"/>',
    "filtros": '<path d="M8 14h19M37 14h3M8 34h4M22 34h18"/><circle cx="32" cy="14" r="5"/><circle cx="17" cy="34" r="5"/>',
    "atualizar": '<path d="M39 24a15 15 0 1 1-4.4-10.6"/><path d="M39 8v9h-9"/>',
    "mais_opcoes": '<path d="M11 24h.01M24 24h.01M37 24h.01" stroke-width="6"/>',
    "enviar": '<path d="M41 7L21 27"/><path d="M41 7L28 41l-7-14-14-7z"/>',
    "mostrar": '<path d="M4 24s7-13 20-13 20 13 20 13-7 13-20 13S4 24 4 24z"/><circle cx="24" cy="24" r="5.5"/>',
    "ocultar": '<path d="M18 11.6Q21 11 24 11c13 0 20 13 20 13a33 33 0 0 1-5 6.6M28.2 28.4a6 6 0 0 1-8.5-8.5M12.4 15.4C7 19 4 24 4 24s7 13 20 13q5 0 9.4-2.3"/><path d="M6 6l36 36"/>',
    "microfone": '<rect x="18" y="6" width="12" height="22" rx="6"/><path d="M11 22a13 13 0 0 0 26 0M24 35v7M17 42h14"/>',
    "sair": '<path d="M20 8h-9q-3 0-3 3v26q0 3 3 3h9"/><path d="M30 15l9 9-9 9M39 24H19"/>',
    "upload": '<path d="M24 30V8M15 17l9-9 9 9"/><path d="M8 30v7q0 3 3 3h26q3 0 3-3v-7"/>',
    "minha_localizacao": f'<circle cx="24" cy="24" r="12"/><circle {F} cx="24" cy="24" r="4"/><path d="M24 4v8M24 36v8M4 24h8M36 24h8"/>',
    "ponto": f'<circle {F} stroke="none" cx="24" cy="24" r="9"/>',
    "radio_vazio": '<circle cx="24" cy="24" r="17"/>',
    "estrela_cheia": f'<path {F} d="{STAR}"/>',
    "estrela_vazia": f'<path d="{STAR}"/>',
    "estrela_meia": f'<path {F} stroke="none" d="M24 5.5v29.2l-11.4 6 2.2-12.7-9.3-9 12.8-1.9z"/><path d="{STAR}"/>',
}


def sem_mancha(inner: str) -> str:
    """O app usa só o traço: remove os elementos da mancha (o site mantém)."""
    return "\n".join(l for l in inner.strip().split("\n") if A not in l)


def svg(inner: str, stroke: float) -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" fill="none" '
        f'stroke="currentColor" stroke-width="{stroke}" stroke-linecap="round" '
        f'stroke-linejoin="round">\n{inner.strip()}\n</svg>\n'
    )


# ── Conversão dos ícones do site (TSX → SVG) ─────────────────────────────────
SITE_NAMES = {
    # service-icons.tsx
    "mecanico": "mecanico", "pintor": "pintor", "pedreiro": "pedreiro",
    "eletricista": "eletricista", "encanador": "encanador", "marceneiro": "marceneiro",
    '"ar-condicionado"': "ar_condicionado", "jardineiro": "jardineiro",
    "mudancas": "mudancas", "limpeza": "limpeza",
    # feature-icons.tsx
    "sino": "sino", "carteira": "carteira", "agenda": "agenda", "cadeado": "cadeado",
    "verificado": "documento_verificado", "chat": "chat", "conversa": "conversa",
    "estrela": "estrela", "balanca": "balanca", "prancheta": "prancheta",
    "propostas": "propostas", "raio": "raio", "escudo": "escudo", "check": "check",
}


def jsx_to_svg(jsx: str) -> str:
    s = jsx.replace("<>", "").replace("</>", "")
    s = re.sub(r"className=\{accent\}", A, s)
    s = re.sub(r"className=\{mask\}", M, s)
    s = re.sub(r"strokeWidth=\{([\d.]+)\}", r'stroke-width="\1"', s)
    s = re.sub(r"\n\s+", "\n", s)
    s = re.sub(r"<(path|rect|circle)\n", r"<\1 ", s)  # junta atributos quebrados em linhas
    s = re.sub(r'"\n(?=[a-z])', '" ', s)
    s = s.replace("\n/>", "/>")
    return s.strip()


def site_icons(components: Path) -> dict[str, str]:
    out = {}
    for f in ("service-icons.tsx", "feature-icons.tsx"):
        src = (components / f).read_text(encoding="utf-8")
        body = src[src.index("const icons"):]
        for m in re.finditer(r'^  ([\w"-]+): \(\n(.*?)\n  \),$', body, re.S | re.M):
            key = m.group(1)
            if key in SITE_NAMES:
                out[SITE_NAMES[key]] = jsx_to_svg(m.group(2))
    missing = set(SITE_NAMES.values()) - set(out)
    assert not missing, f"faltando: {missing}"
    return out


def main() -> None:
    components, dest = Path(sys.argv[1]), Path(sys.argv[2])
    (dest / "ilustrados").mkdir(parents=True, exist_ok=True)
    (dest / "linha").mkdir(parents=True, exist_ok=True)
    ilustrados = {**site_icons(components), **ILUSTRADOS}
    for name, inner in ilustrados.items():
        (dest / "ilustrados" / f"{name}.svg").write_text(svg(sem_mancha(inner), STROKE_ILUSTRADO), encoding="utf-8")
    for name, inner in LINHA.items():
        (dest / "linha" / f"{name}.svg").write_text(svg(inner, STROKE_LINHA), encoding="utf-8")
    (dest / "negrito").mkdir(parents=True, exist_ok=True)
    for name in NEGRITO:
        (dest / "negrito" / f"{name}.svg").write_text(
            svg(sem_mancha(ilustrados[name]), STROKE_NEGRITO), encoding="utf-8"
        )
    print(f"{len(ilustrados)} ilustrados, {len(LINHA)} linha, {len(NEGRITO)} negrito")


if __name__ == "__main__":
    main()
