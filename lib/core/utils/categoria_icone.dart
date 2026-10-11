import '../widgets/workin_icon.dart';

/// Ícone Workin para o nome de uma categoria de serviço.
WorkinIcons iconeDaCategoria(String nome) {
  final n = _semAcento(nome.toLowerCase());
  if (n.contains('eletri')) return WorkinIcons.eletricista;
  if (n.contains('encan') || n.contains('hidr')) return WorkinIcons.encanador;
  if (n.contains('limp')) return WorkinIcons.limpeza;
  if (n.contains('pint')) return WorkinIcons.pintor;
  if (n.contains('marcen')) return WorkinIcons.marceneiro;
  if (n.contains('mont')) return WorkinIcons.montador;
  if (n.contains('jardin')) return WorkinIcons.jardineiro;
  if (n.contains('ar-cond') || n.contains('ar cond')) {
    return WorkinIcons.arCondicionado;
  }
  if (n.contains('chave')) return WorkinIcons.chaveiro;
  if (n.contains('inform')) return WorkinIcons.informatica;
  if (n.contains('dedet')) return WorkinIcons.dedetizacao;
  if (n.contains('reform') || n.contains('obra')) return WorkinIcons.pedreiro;
  if (n.contains('mecan')) return WorkinIcons.mecanico;
  if (n.contains('mudan')) return WorkinIcons.mudancas;
  return WorkinIcons.reparos;
}

String _semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  final b = StringBuffer();
  for (final c in s.split('')) {
    final i = de.indexOf(c);
    b.write(i < 0 ? c : para[i]);
  }
  return b.toString();
}
