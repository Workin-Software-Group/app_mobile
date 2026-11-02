import 'package:flutter_test/flutter_test.dart';
import 'package:workin/core/utils/categoria_icone.dart';
import 'package:workin/core/widgets/workin_icon.dart';

void main() {
  test('categorias usam os ícones de serviço Workin', () {
    const casos = {
      'Eletricista': WorkinIcons.eletricista,
      'Encanador': WorkinIcons.encanador,
      'Hidráulica': WorkinIcons.encanador,
      'Limpeza': WorkinIcons.limpeza,
      'Pintura': WorkinIcons.pintor,
      'Marcenaria': WorkinIcons.marceneiro,
      'Montagem de móveis': WorkinIcons.montador,
      'Jardinagem': WorkinIcons.jardineiro,
      'Ar-condicionado': WorkinIcons.arCondicionado,
      'Ar condicionado': WorkinIcons.arCondicionado,
      'Chaveiro': WorkinIcons.chaveiro,
      'Informática': WorkinIcons.informatica,
      'Dedetização': WorkinIcons.dedetizacao,
      'Reforma': WorkinIcons.pedreiro,
      'Obras': WorkinIcons.pedreiro,
      'Mecânico': WorkinIcons.mecanico,
      'Mudança': WorkinIcons.mudancas,
      'Elétrica': WorkinIcons.eletricista,
      'Instalações elétricas': WorkinIcons.eletricista,
      'Mecânica': WorkinIcons.mecanico,
      'Jardinagem e paisagismo': WorkinIcons.jardineiro,
      'Outra coisa': WorkinIcons.reparos,
    };
    casos.forEach((nome, esperado) {
      expect(iconeDaCategoria(nome), esperado, reason: nome);
    });
  });
}
