class UnidadeFederativa {
  final String sigla;
  final String nome;

  const UnidadeFederativa(this.sigla, this.nome);
}

const unidadesFederativas = <UnidadeFederativa>[
  UnidadeFederativa('AC', 'Acre'),
  UnidadeFederativa('AL', 'Alagoas'),
  UnidadeFederativa('AP', 'Amapá'),
  UnidadeFederativa('AM', 'Amazonas'),
  UnidadeFederativa('BA', 'Bahia'),
  UnidadeFederativa('CE', 'Ceará'),
  UnidadeFederativa('DF', 'Distrito Federal'),
  UnidadeFederativa('ES', 'Espírito Santo'),
  UnidadeFederativa('GO', 'Goiás'),
  UnidadeFederativa('MA', 'Maranhão'),
  UnidadeFederativa('MT', 'Mato Grosso'),
  UnidadeFederativa('MS', 'Mato Grosso do Sul'),
  UnidadeFederativa('MG', 'Minas Gerais'),
  UnidadeFederativa('PA', 'Pará'),
  UnidadeFederativa('PB', 'Paraíba'),
  UnidadeFederativa('PR', 'Paraná'),
  UnidadeFederativa('PE', 'Pernambuco'),
  UnidadeFederativa('PI', 'Piauí'),
  UnidadeFederativa('RJ', 'Rio de Janeiro'),
  UnidadeFederativa('RN', 'Rio Grande do Norte'),
  UnidadeFederativa('RS', 'Rio Grande do Sul'),
  UnidadeFederativa('RO', 'Rondônia'),
  UnidadeFederativa('RR', 'Roraima'),
  UnidadeFederativa('SC', 'Santa Catarina'),
  UnidadeFederativa('SP', 'São Paulo'),
  UnidadeFederativa('SE', 'Sergipe'),
  UnidadeFederativa('TO', 'Tocantins'),
];

const _nomesParaSigla = <String, String>{
  'ACRE': 'AC',
  'ALAGOAS': 'AL',
  'AMAPA': 'AP',
  'AMAZONAS': 'AM',
  'BAHIA': 'BA',
  'CEARA': 'CE',
  'DISTRITO FEDERAL': 'DF',
  'ESPIRITO SANTO': 'ES',
  'GOIAS': 'GO',
  'MARANHAO': 'MA',
  'MATO GROSSO': 'MT',
  'MATO GROSSO DO SUL': 'MS',
  'MINAS GERAIS': 'MG',
  'PARA': 'PA',
  'PARAIBA': 'PB',
  'PARANA': 'PR',
  'PERNAMBUCO': 'PE',
  'PIAUI': 'PI',
  'RIO DE JANEIRO': 'RJ',
  'RIO GRANDE DO NORTE': 'RN',
  'RIO GRANDE DO SUL': 'RS',
  'RONDONIA': 'RO',
  'RORAIMA': 'RR',
  'SANTA CATARINA': 'SC',
  'SAO PAULO': 'SP',
  'SERGIPE': 'SE',
  'TOCANTINS': 'TO',
};

const _acentos = 'ÁÀÂÃÄÅÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑáàâãäåéèêëíìîïóòôõöúùûüçñ';
const _semAcentos = 'AAAAAAEEEEIIIIOOOOOUUUUCNAAAAAAEEEEIIIIOOOOOUUUUCN';

String? normalizarUf(String? valor) {
  if (valor == null) return null;
  final texto = _semAcento(valor).trim().toUpperCase().replaceAll(
    RegExp(r'\s+'),
    ' ',
  );
  if (texto.isEmpty) return null;
  for (final uf in unidadesFederativas) {
    if (uf.sigla == texto) return uf.sigla;
  }
  return _nomesParaSigla[texto];
}

String _semAcento(String valor) {
  final buffer = StringBuffer();
  for (final caractere in valor.runes) {
    final letra = String.fromCharCode(caractere);
    final indice = _acentos.indexOf(letra);
    buffer.write(indice >= 0 ? _semAcentos[indice] : letra);
  }
  return buffer.toString();
}
