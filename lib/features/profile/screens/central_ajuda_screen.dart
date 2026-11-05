import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_links.dart';
import '../../../core/widgets/workin_icon.dart';
import '../widgets/perfil_widgets.dart';

class _Topico {
  const _Topico(this.pergunta, this.resposta);

  final String pergunta;
  final String resposta;
}

class _Categoria {
  const _Categoria(this.icone, this.titulo, this.subtitulo, this.topicos);

  final WorkinIcons icone;
  final String titulo;
  final String subtitulo;
  final List<_Topico> topicos;
}

const _categorias = [
  _Categoria(WorkinIcons.usuario, 'Minha conta', 'Cadastro e acesso', [
    _Topico(
      'Como criar uma conta e fazer login',
      'Na tela inicial, toque em criar conta, informe nome, e-mail, telefone e '
          'senha, escolha se você é cliente ou prestador e aceite os Termos de '
          'Uso e a Política de Privacidade. Enviaremos um código de verificação '
          'para o seu e-mail: digite-o no app para ativar a conta. Se preferir, '
          'você também pode entrar com a sua conta Google.\n\n'
          'Para fazer login, use o e-mail e a senha cadastrados ou o botão do '
          'Google.',
    ),
    _Topico(
      'Como editar dados pessoais e foto de perfil',
      'Vá em Perfil > Dados pessoais. Ali você altera o nome, o telefone e a '
          'foto (PNG ou JPG de até 5 MB) e toca em Salvar alterações.\n\n'
          'O e-mail não pode ser alterado. Para mudar o CPF ou CNPJ já '
          'cadastrado, fale com o suporte.',
    ),
    _Topico(
      'Como alterar e recuperar a senha',
      'Para alterar: Perfil > Segurança & senha > Alterar senha. Você precisa '
          'informar a senha atual e escolher uma nova.\n\n'
          'Para recuperar: na tela de login, toque em "Esqueci minha senha", '
          'informe seu e-mail, digite o código que enviaremos e defina uma nova '
          'senha.\n\n'
          'Contas criadas com o Google não têm senha própria, por isso a '
          'alteração fica indisponível para elas.',
    ),
    _Topico(
      'Como excluir a conta',
      'A exclusão da conta é feita pela nossa equipe. Toque em "Entrar em '
          'contato com o suporte" abaixo e peça a exclusão a partir do e-mail '
          'cadastrado. A conta fica desativada e deixa de aparecer para outros '
          'usuários.',
    ),
    _Topico(
      'Como funciona a verificação de identidade',
      'Você envia uma foto do seu documento e uma selfie. Nossa equipe analisa '
          'e o status aparece como pendente, aprovado ou recusado. Se for '
          'recusada, você pode enviar os arquivos novamente.\n\n'
          'A verificação é necessária para prestadores e libera recursos como '
          'o saque do saldo e o selo de verificado no perfil.',
    ),
  ]),
  _Categoria(WorkinIcons.propostas, 'Solicitações', 'Pedidos e propostas', [
    _Topico(
      'Como encontrar prestadores próximos',
      'Use a busca na tela inicial para procurar por serviço ou categoria, ou '
          'peça uma recomendação da nossa IA descrevendo o que você precisa. '
          'Abra o perfil de cada prestador para ver avaliações, serviços, '
          'portfólio e métricas.',
    ),
    _Topico(
      'Como solicitar um serviço',
      'No perfil do prestador, toque em "Solicitar serviço" (ou escolha um dos '
          'serviços dele) e descreva o que você precisa. Você também pode criar '
          'uma solicitação aberta, que pode receber propostas de vários '
          'prestadores. É possível ter até 5 solicitações abertas ao mesmo '
          'tempo.',
    ),
    _Topico(
      'Como receber e comparar propostas',
      'Os prestadores respondem com propostas, que aparecem na sua '
          'solicitação em Solicitações. Compare valor, avaliação e perfil de '
          'cada um. Se quiser ajustar algo, envie uma contraproposta: a '
          'negociação pode ter até 10 rodadas.',
    ),
    _Topico(
      'Como aceitar ou cancelar uma contratação',
      'Ao aceitar uma proposta, é gerada uma ordem de serviço (OS) que fica '
          'aguardando o pagamento. Você também pode recusar propostas.\n\n'
          'A OS pode ser cancelada pelo cliente ou pelo prestador enquanto '
          'estiver aguardando pagamento, com pagamento confirmado ou '
          'agendada. Depois que o serviço começa, não há cancelamento: se '
          'houver um problema, abra uma disputa.',
    ),
    _Topico(
      'Como acompanhar o andamento de uma solicitação',
      'Em Pedidos você vê cada OS e a etapa em que ela está: aguardando '
          'pagamento, pagamento confirmado, agendado, em andamento, concluído '
          'e finalizado. Avisamos você por notificação a cada mudança.',
    ),
  ]),
  _Categoria(WorkinIcons.carteira, 'Pagamentos', 'Cobranças e repasses', [
    _Topico(
      'Quais formas de pagamento são aceitas',
      'Por enquanto aceitamos Pix, com confirmação na hora. Sobre o valor do '
          'serviço é cobrada uma taxa Workin de 2,5%, mostrada antes de você '
          'pagar.',
    ),
    _Topico(
      'Como consultar o histórico de pagamentos',
      'O valor e o status do pagamento de cada serviço aparecem no detalhe '
          'do pedido, em Pedidos. Prestadores também têm o extrato de '
          'movimentações na Carteira.',
    ),
    _Topico(
      'Como funcionam reembolsos e estornos',
      'O valor pago fica retido pela plataforma e só é repassado ao prestador '
          'quando você aprova a conclusão do serviço. Se algo der errado, abra '
          'uma disputa na OS: nossa equipe analisa o caso e pode reembolsar '
          'o valor total ou parcialmente.\n\n'
          'Se o pedido for cancelado antes de o serviço começar, devolvemos '
          'por Pix tudo o que você pagou, taxa incluída.',
    ),
    _Topico(
      'Como o prestador recebe o dinheiro',
      'Quando o cliente aprova a conclusão, o valor é liberado na Carteira do '
          'prestador. O prestador recebe 100% do valor combinado: a taxa '
          'Workin é paga pelo cliente.\n\n'
          'Para sacar, é preciso ter a identidade verificada e uma chave Pix '
          'cadastrada na Carteira. O valor mínimo de saque é R\$ 20,00 e a '
          'transferência é feita em até 2 dias úteis. Ao trocar a chave, os '
          'saques ficam bloqueados por 24 horas.',
    ),
    _Topico(
      'Como resolver pagamentos pendentes ou recusados',
      'Cada código Pix vale por 30 minutos. Se ele expirar antes do '
          'pagamento, volte ao pedido e toque em "Realizar pagamento" para '
          'gerar um novo. Se o valor foi debitado e o pedido '
          'continua aguardando pagamento, fale com o suporte com o '
          'comprovante.',
    ),
  ]),
  _Categoria(WorkinIcons.escudo, 'Segurança', 'Proteção e denúncias', [
    _Topico(
      'Como denunciar um usuário',
      'Abra o perfil público do prestador e toque no ícone de bandeira no '
          'topo. Escolha o motivo (perfil falso, golpe ou fraude, '
          'comportamento abusivo, conteúdo inadequado ou outro), descreva o '
          'que aconteceu e envie. A denúncia é anônima para o prestador e é '
          'analisada pela nossa equipe.',
    ),
    _Topico(
      'Como reportar fraude ou comportamento suspeito',
      'Denuncie o perfil pelo ícone de bandeira escolhendo "Golpe ou fraude" '
          'e, se quiser enviar prints ou mais detalhes, escreva para o '
          'suporte. Para sua segurança, combine e pague sempre pelo app: '
          'serviços pagos fora dele não têm a proteção da plataforma.',
    ),
    _Topico(
      'Como funciona a verificação de prestadores',
      'Prestadores enviam documento e selfie, e nossa equipe confere os '
          'dados. Perfis aprovados recebem o selo de verificado, que aparece '
          'ao lado do nome.',
    ),
    _Topico(
      'Como proteger os dados da conta',
      'Use uma senha forte e exclusiva e nunca compartilhe os códigos que '
          'enviamos por e-mail. Em Perfil > Segurança & senha você vê os '
          'dispositivos conectados e pode encerrar sessões que não '
          'reconhece. Se perceber algo estranho, troque a senha e avise o '
          'suporte.',
    ),
    _Topico(
      'O que fazer em caso de problemas durante uma contratação',
      'Converse primeiro com a outra parte pelo chat da OS. Se não resolver, '
          'abra uma disputa na OS enquanto ela estiver em andamento ou '
          'concluída: o pagamento fica retido, nossa equipe analisa o caso e '
          'decide a favor do cliente ou do prestador. Evite aprovar a '
          'conclusão antes de resolver o problema.',
    ),
  ]),
  _Categoria(WorkinIcons.chat, 'Mensagens', 'Chat e comunicação', [
    _Topico(
      'Como conversar com um prestador ou cliente',
      'Cada ordem de serviço tem seu próprio chat. Acesse pela aba Mensagens '
          'ou pelo detalhe da OS e envie suas mensagens. Você recebe uma '
          'notificação quando chegar uma resposta.',
    ),
    _Topico(
      'Como enviar fotos e informações sobre o serviço',
      'Por enquanto, o chat aceita apenas texto. Descreva o serviço com o '
          'máximo de detalhes (local, medidas, o que precisa ser feito). '
          'Prestadores podem mostrar exemplos de trabalhos no portfólio do '
          'perfil.',
    ),
    _Topico(
      'Como denunciar mensagens inadequadas',
      'Ainda não há denúncia direta de uma mensagem. Denuncie o perfil da '
          'pessoa pelo ícone de bandeira no perfil público ou fale com o '
          'suporte enviando um print da conversa.',
    ),
    _Topico(
      'O que fazer quando as mensagens não são enviadas',
      'Verifique sua conexão com a internet, volte à lista de conversas e '
          'abra o chat de novo. Se o problema continuar, atualize o app e, '
          'se for preciso, fale com o suporte.',
    ),
  ]),
  _Categoria(WorkinIcons.estrela, 'Avaliações', 'Notas e comentários', [
    _Topico(
      'Como avaliar um serviço',
      'Depois que a OS é finalizada, cliente e prestador podem se avaliar. '
          'Dê uma nota de 1 a 5 estrelas e, se quiser, deixe um comentário. '
          'Cada OS aceita uma avaliação de cada lado.',
    ),
    _Topico(
      'Como funcionam as notas e avaliações',
      'A nota do prestador é a média das avaliações recebidas e aparece no '
          'perfil, junto com o total de avaliações e os comentários. Só quem '
          'contratou ou prestou um serviço finalizado pode avaliar.',
    ),
    _Topico(
      'Como contestar uma avaliação',
      'Ainda não é possível contestar pelo app. Escreva para o suporte '
          'explicando o motivo e informando a OS relacionada, e nossa equipe '
          'analisa o caso.',
    ),
    _Topico(
      'Como denunciar avaliações falsas',
      'Fale com o suporte informando o perfil e a avaliação que parece '
          'falsa. Como só quem concluiu um serviço pode avaliar, avaliações '
          'sem uma contratação real são investigadas.',
    ),
  ]),
];

Future<void> _contatarSuporte(BuildContext context, [String? assunto]) async {
  final uri = Uri(
    scheme: 'mailto',
    path: emailSuporte,
    queryParameters: {
      'subject': assunto == null ? 'Ajuda Workin' : 'Ajuda Workin: $assunto',
    },
  );
  final aberto = await launchUrl(uri);
  if (!aberto && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o e-mail')),
    );
  }
}

/// Perguntas e respostas de uma categoria da Central de Ajuda.
class _CategoriaAjudaScreen extends StatelessWidget {
  const _CategoriaAjudaScreen(this.categoria);

  final _Categoria categoria;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          categoria.titulo,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(
              categoria.subtitulo,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ),
          for (final t in categoria.topicos) _TopicoTile(t),
          const RotuloSecao('Não encontrou o que procurava?'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: ElevatedButton(
              onPressed: () => _contatarSuporte(context, categoria.titulo),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Entrar em contato com o suporte'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pergunta que expande para mostrar a resposta.
class _TopicoTile extends StatelessWidget {
  const _TopicoTile(this.topico);

  final _Topico topico;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          iconColor: AppColors.textPrimary,
          collapsedIconColor: AppColors.textTertiary,
          title: Text(
            topico.pergunta,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          children: [
            Text(
              topico.resposta,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CentralAjudaScreen extends StatefulWidget {
  const CentralAjudaScreen({super.key});

  @override
  State<CentralAjudaScreen> createState() => _CentralAjudaScreenState();
}

class _CentralAjudaScreenState extends State<CentralAjudaScreen> {
  String _busca = '';

  OutlineInputBorder _borda(Color cor) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: cor),
  );

  @override
  Widget build(BuildContext context) {
    final termo = _busca.trim().toLowerCase();
    final visiveis = _categorias.where(
      (c) =>
          termo.isEmpty ||
          '${c.titulo} ${c.subtitulo} '
                  '${c.topicos.map((t) => '${t.pergunta} ${t.resposta}').join(' ')}'
              .toLowerCase()
              .contains(termo),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Central de Ajuda',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              'Como podemos ajudar você?',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (v) => setState(() => _busca = v),
              decoration: InputDecoration(
                hintText: 'Buscar uma dúvida...',
                hintStyle: const TextStyle(color: AppColors.textTertiary),
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(14),
                  child: WorkinIcon(
                    WorkinIcons.buscar,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: _borda(AppColors.border),
                enabledBorder: _borda(AppColors.border),
                focusedBorder: _borda(AppColors.primary),
              ),
            ),
          ),
          const RotuloSecao('Categorias de ajuda'),
          for (final c in visiveis)
            LinhaPerfil(
              icone: c.icone,
              titulo: c.titulo,
              subtitulo: c.subtitulo,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _CategoriaAjudaScreen(c),
                ),
              ),
            ),
          if (visiveis.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Nenhum resultado para a busca.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ),
          const RotuloSecao('Ainda precisa de ajuda?'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Entre em contato com nossa equipe de suporte.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _contatarSuporte(context),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Entrar em contato com o suporte'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
