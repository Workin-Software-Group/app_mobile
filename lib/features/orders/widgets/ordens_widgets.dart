import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../requests/widgets/solicitacoes_widgets.dart';
import '../models/order_model.dart';

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// Texto, cor e ícone do status de uma OS, no padrão da tela de Solicitações.
/// "Agendado" leva o dia e a hora (ex.: "Agendado · 14/10 às 09:00").
StatusVisual statusDaOrdem(OrderModel ordem) {
  final rotulo = AppFormatters.statusLabel(ordem.status);
  switch (ordem.status) {
    case 'AGENDADO':
      final data = ordem.dataAgendada?.toLocal();
      return StatusVisual(
        data == null
            ? rotulo
            : '$rotulo · ${_doisDigitos(data.day)}/${_doisDigitos(data.month)}'
                  ' às ${_doisDigitos(data.hour)}:${_doisDigitos(data.minute)}',
        corTextoInfo,
        WorkinIcons.agendaConfirmada,
      );
    case 'AGUARDANDO_PAGAMENTO':
      return StatusVisual(rotulo, corTextoAviso, WorkinIcons.dinheiro);
    case 'PAGAMENTO_CONFIRMADO':
      return StatusVisual(rotulo, corTextoSucesso, WorkinIcons.seloVerificado);
    case 'EM_ANDAMENTO':
      return StatusVisual(rotulo, corTextoAviso, WorkinIcons.reparos);
    case 'CONCLUIDO' || 'FINALIZADO':
      return StatusVisual(rotulo, corTextoSucesso, WorkinIcons.check);
    case 'EM_DISPUTA':
      return StatusVisual(rotulo, corTextoUrgente, WorkinIcons.escudoAlerta);
    case 'CANCELADO':
      return StatusVisual(rotulo, corTextoUrgente, WorkinIcons.cancelado);
    default:
      return StatusVisual(rotulo, AppColors.textSecondary, WorkinIcons.info);
  }
}
