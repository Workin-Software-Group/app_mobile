import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
import '../models/order_model.dart';

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// Texto, cor e ícone do status de uma OS, no padrão da tela de Solicitações.
/// Com data de serviço, ela vai junto (ex.: "Agendado · 14/10 às 09:00").
StatusVisual statusDaOrdem(OrderModel ordem) {
  final (cor, icone) = switch (ordem.status) {
    'AGENDADO' => (corTextoInfo, WorkinIcons.agendaConfirmada),
    'AGUARDANDO_AGENDAMENTO' => (corTextoInfo, WorkinIcons.agenda),
    'AGUARDANDO_PAGAMENTO' => (corTextoAviso, WorkinIcons.dinheiro),
    'PAGAMENTO_CONFIRMADO' => (corTextoSucesso, WorkinIcons.seloVerificado),
    'EM_ANDAMENTO' => (corTextoAviso, WorkinIcons.reparos),
    'CONCLUIDO' || 'FINALIZADO' => (corTextoSucesso, WorkinIcons.check),
    'EM_DISPUTA' => (corTextoUrgente, WorkinIcons.escudoAlerta),
    'CANCELADO' => (corTextoUrgente, WorkinIcons.cancelado),
    _ => (AppColors.textSecondary, WorkinIcons.info),
  };
  final rotulo = AppFormatters.statusLabel(ordem.status);
  final data = ordem.dataAgendada?.toLocal();
  final texto = data == null
      ? rotulo
      : '$rotulo · ${_doisDigitos(data.day)}/${_doisDigitos(data.month)}'
            ' às ${_doisDigitos(data.hour)}:${_doisDigitos(data.minute)}';
  return StatusVisual(texto, cor, icone);
}
