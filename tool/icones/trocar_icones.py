"""Troca Icons.* → WorkinIcons.* e Icon( → WorkinIcon( nos arquivos dados.

Uso: python -I tool/icones/trocar_icones.py <arquivo.dart>...
Ícones fora do MAP (ex.: pix, g_mobiledata) ficam intocados, e as linhas que
os usam mantêm Icon(. Confira sempre com `flutter analyze` e revise o diff:
o script troca TODO IconData do arquivo por WorkinIcons.
"""
import re
import sys
from pathlib import Path

MAP = {
    "photo_library": "galeria", "photo_camera": "camera", "camera_alt": "camera",
    "badge": "documentoVerificado", "face": "usuario", "hourglass_top": "ampulheta",
    "hourglass_empty": "ampulheta", "verified_user": "escudo", "shield": "escudo",
    "error_outline": "erro", "refresh": "atualizar", "gpp_bad": "escudoAlerta",
    "upload": "upload", "home": "casa", "list_alt": "prancheta", "receipt_long": "recibo",
    "receipt": "recibo", "chat_bubble": "chat", "chat_bubble_outline": "chat",
    "person": "usuario", "person_outline": "usuario", "visibility": "mostrar",
    "visibility_off": "ocultar", "search": "buscar", "inbox": "propostas",
    "notifications": "sino", "description": "documento", "smartphone": "celular",
    "close": "fechar", "bolt": "raio", "flash_on": "raio", "chevron_right": "chevronDireita",
    "chevron_left": "chevronEsquerda", "image": "imagem", "broken_image": "imagemQuebrada",
    "emoji_events": "trofeu", "tune": "filtros", "star": "estrelaCheia",
    "star_half": "estrelaMeia", "star_outline": "estrelaVazia",
    "arrow_back_ios_new": "voltar", "arrow_back": "voltar", "check": "confirmar",
    "mic": "microfone", "location_on": "localizacao", "keyboard_arrow_down": "chevronBaixo",
    "event_available": "agendaConfirmada", "mark_email_unread": "emailNovo",
    "auto_awesome": "ia", "arrow_forward": "avancar", "electrical_services": "eletricista",
    "plumbing": "encanador", "cleaning_services": "limpeza", "format_paint": "pintor",
    "chair": "montador", "grass": "jardineiro", "yard": "jardineiro",
    "ac_unit": "arCondicionado", "key": "chaveiro", "computer": "informatica",
    "pest_control": "dedetizacao", "handyman": "reparos", "home_repair_service": "reparos",
    "carpenter": "marceneiro", "construction": "pedreiro", "workspace_premium": "premio",
    "my_location": "minhaLocalizacao", "wifi_off": "semConexao", "mail_outline": "email",
    "email": "email", "lock_outline": "cadeado", "lock": "cadeado", "pin": "codigo",
    "lock_reset": "redefinirSenha", "verified": "seloVerificado", "cancel": "cancelado",
    "mark_email_read": "emailLido", "check_circle": "check", "task_alt": "check",
    "calendar_today": "agenda", "today": "agenda", "gavel": "balanca", "add": "mais",
    "send": "enviar", "delete_outline": "excluir", "more_horiz": "maisOpcoes",
    "schedule": "relogio", "timer": "relogio", "block": "bloqueado",
    "payments": "dinheiro", "attach_money": "dinheiro", "edit_note": "anotacao",
    "category": "categoria", "handshake": "acordo", "info_outline": "info",
    "credit_card": "cartao", "phone": "telefone", "add_location_alt": "adicionarLocal",
}

ICON_RE = re.compile(r"(?<!Workin)Icons\.([a-z0-9_]+)")


def _novo(m: re.Match) -> str:
    base = re.sub(r"_(outlined|rounded|sharp)$", "", m.group(1))
    return f"WorkinIcons.{MAP[base]}" if base in MAP else m.group(0)


def _import(path: Path) -> str:
    rel = path.as_posix().split("lib/", 1)[1]
    return f"import '{'../' * rel.count('/')}core/widgets/workin_icon.dart';"


def processar(path: Path) -> None:
    src = path.read_text(encoding="utf-8")
    out = ICON_RE.sub(_novo, src)
    linhas = []
    for linha in out.split("\n"):
        if not ICON_RE.search(linha):
            linha = re.sub(r"(?<![\w.])Icon\(", "WorkinIcon(", linha)
        linhas.append(linha)
    out = "\n".join(linhas)
    out = re.sub(r"\bIconData\b", "WorkinIcons", out)
    if out != src and "workin_icon.dart" not in out:
        partes = out.split("\n")
        ultimo = max(i for i, l in enumerate(partes) if l.startswith("import "))
        partes.insert(ultimo + 1, _import(path))
        out = "\n".join(partes)
    if out != src:
        path.write_text(out, encoding="utf-8", newline="")
        mantidos = [m.group(0) for m in ICON_RE.finditer(out)]
        print(f"{path}: ok" + (f" (mantidos: {mantidos})" if mantidos else ""))


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        processar(Path(arg))
