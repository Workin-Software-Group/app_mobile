"""Testes do script de troca. Rodar (de dentro de tool/icones): python -m unittest test_trocar_icones"""
import tempfile
import unittest
from pathlib import Path

import trocar_icones


def trocar(codigo: str) -> str:
    with tempfile.TemporaryDirectory() as d:
        arq = Path(d) / "lib" / "features" / "x" / "tela.dart"
        arq.parent.mkdir(parents=True)
        arq.write_text("import 'package:flutter/material.dart';\n" + codigo, encoding="utf-8")
        trocar_icones.processar(arq)
        return arq.read_text(encoding="utf-8")


class TrocarIconesTest(unittest.TestCase):
    def test_troca_icone_mapeado_em_varias_linhas(self):
        out = trocar("final w = const Icon(\n  Icons.close_rounded,\n  size: 18,\n);\n")
        self.assertIn("const WorkinIcon(\n  WorkinIcons.fechar,", out)
        self.assertIn("import '../../core/widgets/workin_icon.dart';", out)

    def test_mantem_icon_quando_icone_nao_mapeado_em_varias_linhas(self):
        out = trocar("final w = const Icon(\n  Icons.pix_rounded,\n  size: 18,\n);\n")
        self.assertIn("const Icon(\n  Icons.pix_rounded,", out)
        self.assertNotIn("WorkinIcon(", out)

    def test_nao_mexe_em_outras_classes_de_icones(self):
        out = trocar("final w = Icon(CupertinoIcons.home);\n")
        self.assertIn("Icon(CupertinoIcons.home)", out)
        self.assertNotIn("WorkinIcons", out)


if __name__ == "__main__":
    unittest.main()
