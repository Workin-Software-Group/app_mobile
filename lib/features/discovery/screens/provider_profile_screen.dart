import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/categoria_icone.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/kyc_guard.dart';
import '../../../core/utils/midia_url.dart';
import '../../../core/utils/navegacao.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/imagem_rede.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/voice_input_button.dart';
import '../../../core/widgets/workin_icon.dart';
import '../../auth/providers/auth_provider.dart';
import '../../chat/screens/chats_list_screen.dart' show chatsProvider;
import '../../profile/screens/addresses_screen.dart'
    show addressesProvider, AddressModel;
import '../../providers/services/provider_response_parser.dart';
import '../../requests/screens/requests_list_screen.dart'
    show clientRequestsProvider;
import '../../../core/widgets/star_rating.dart';
import '../../providers/widgets/capa_perfil.dart';
import '../models/provider_model.dart';

final providerPublicProvider = FutureProvider.autoDispose
    .family<ProviderModel, String>((ref, id) async {
      final res = await ApiClient.dio.get('/providers/$id');
      final responseData = _asStringMap(res.data);
      final data = _asStringMap(responseData?['data']) ?? responseData;
      final provider = _asStringMap(data?['prestador']) ?? data;
      if (provider == null) {
        throw const FormatException('Resposta de perfil invalida.');
      }
      return ProviderModel.fromJson(provider);
    });

final _providerServicesProvider = FutureProvider.autoDispose
    .family<List<_ServicoPerfil>, String>((ref, id) async {
      final res = await ApiClient.dio.get(
        '/services',
        queryParameters: {'prestador_id': id},
      );
      final data = _unwrapData(res.data);
      final list = data is Map ? data['services'] ?? data['data'] ?? [] : data;
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => _ServicoPerfil.fromJson(_asStringMap(e)!))
          .toList(growable: false);
    });

final _providerPortfolioProvider = FutureProvider.autoDispose
    .family<List<_FotoPortfolio>, String>((ref, id) async {
      final res = await ApiClient.dio.get('/portfolio/$id');
      try {
        return parseProviderList(
          res.data,
          'portfolio',
        ).map(_FotoPortfolio.fromJson).toList(growable: false);
      } on FormatException {
        return const [];
      }
    });

final providerReviewsProvider = FutureProvider.autoDispose
    .family<ProviderReviews, String>((ref, id) async {
      final res = await ApiClient.dio.get('/reviews/provider/$id');
      return ProviderReviews.fromResponse(_unwrapData(res.data));
    });

/// Avaliações do prestador já normalizadas para a aba de avaliações.
class ProviderReviews {
  const ProviderReviews({
    required this.reviews,
    required this.total,
    this.media,
  });

  factory ProviderReviews.fromResponse(Object? data) {
    final map = _asStringMap(data);
    final rawReviews = map?['reviews'] ?? (data is List ? data : null);
    final reviews = rawReviews is List
        ? rawReviews
              .whereType<Map>()
              .map((item) => ProviderReview.fromJson(_asStringMap(item)!))
              .toList(growable: false)
        : const <ProviderReview>[];
    final summary = _asStringMap(map?['summary']) ?? const {};
    return ProviderReviews(
      reviews: reviews,
      total: num.tryParse('${summary['total']}')?.toInt() ?? reviews.length,
      media: num.tryParse(summary['media']?.toString() ?? '')?.toDouble(),
    );
  }

  final List<ProviderReview> reviews;
  final int total;
  final double? media;
}

class ProviderReview {
  const ProviderReview({
    required this.nome,
    required this.nota,
    this.foto,
    this.comentario,
    this.criadoEm,
  });

  factory ProviderReview.fromJson(Map<String, dynamic> json) {
    final avaliador = _asStringMap(json['avaliador']);
    final criadoEm = json['criado_em'];
    return ProviderReview(
      nome: avaliador?['nome']?.toString() ?? 'Usuario',
      foto: resolverUrlMidia(avaliador?['foto_perfil']?.toString()),
      nota: num.tryParse(json['nota']?.toString() ?? '')?.toDouble() ?? 0,
      comentario: json['comentario']?.toString(),
      criadoEm: criadoEm == null ? null : DateTime.tryParse('$criadoEm'),
    );
  }

  final String nome;
  final String? foto;
  final double nota;
  final String? comentario;
  final DateTime? criadoEm;
}

class _ServicoPerfil {
  const _ServicoPerfil({
    required this.titulo,
    required this.descricao,
    required this.precoLabel,
    this.tituloOriginal,
    this.categoriaId,
    this.certificado = false,
  });

  factory _ServicoPerfil.fromJson(Map<String, dynamic> service) {
    final minPrice = parseProviderDouble(
      service['preco_min'] ?? service['preco_base'] ?? service['preco'],
    );
    final maxPrice = parseProviderDouble(service['preco_max']);
    final titulo = service['titulo']?.toString();
    return _ServicoPerfil(
      titulo: titulo ?? 'Servico',
      tituloOriginal: titulo,
      categoriaId: service['categoria_id']?.toString(),
      descricao: service['descricao']?.toString() ?? '',
      precoLabel: maxPrice > minPrice && minPrice > 0
          ? '${AppFormatters.currency(minPrice)} – ${AppFormatters.currency(maxPrice)}'
          : AppFormatters.currency(minPrice),
      certificado: service['certificado'] == true,
    );
  }

  final String titulo;
  final String? tituloOriginal;
  final String? categoriaId;
  final String descricao;
  final String precoLabel;
  final bool certificado;
}

class _FotoPortfolio {
  const _FotoPortfolio({required this.id, this.url});

  factory _FotoPortfolio.fromJson(Map<String, dynamic> item) => _FotoPortfolio(
    id: item['id']?.toString() ?? '',
    url: urlMidiaPortfolio(item),
  );

  final String id;
  final String? url;
}

Object? _unwrapData(Object? responseData) =>
    responseData is Map ? responseData['data'] ?? responseData : responseData;

Map<String, dynamic>? _asStringMap(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : null;

class ProviderProfileScreen extends ConsumerStatefulWidget {
  final String providerId;

  const ProviderProfileScreen({super.key, required this.providerId});

  @override
  ConsumerState<ProviderProfileScreen> createState() =>
      _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final providerAsync = ref.watch(providerPublicProvider(widget.providerId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: providerAsync.when(
        loading: () => const _ProfileLoadingSkeleton(),
        error: (error, stackTrace) => _ProfileError(
          onRetry: () =>
              ref.invalidate(providerPublicProvider(widget.providerId)),
        ),
        data: (provider) => _ProfileBody(
          provider: provider,
          providerId: widget.providerId,
          tabController: _tab,
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final ProviderModel provider;
  final String providerId;
  final TabController tabController;

  const _ProfileBody({
    required this.provider,
    required this.providerId,
    required this.tabController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final ehProprioPerfil =
        ref.watch(currentUserProvider)?.id == provider.userId;

    return Column(
      children: [
        Expanded(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(child: _Header(provider: provider)),
              SliverToBoxAdapter(child: _Metrics(provider: provider)),
              SliverToBoxAdapter(child: _Selos(provider: provider)),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabHeaderDelegate(_SegmentedTabs(tabController)),
              ),
            ],
            body: TabBarView(
              controller: tabController,
              children: [
                _ServicesTab(
                  providerId: providerId,
                  prestadorNome: provider.nome,
                ),
                _PortfolioTab(providerId: providerId),
                _ReviewsTab(providerId: providerId, rating: provider.avaliacao),
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                  child: _Apresentacao(provider: provider),
                ),
              ],
            ),
          ),
        ),
        if (!ehProprioPerfil)
          Container(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => _abrirChat(context, ref),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: AppColors.dark,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Icon(Icons.chat_bubble_outline_rounded),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: provider.isAtivo
                          ? () => context.push(
                              rotaNovaSolicitacao(
                                prestadorId: provider.id,
                                prestadorNome: provider.nome,
                                categoriasNomes: provider.categorias,
                              ),
                            )
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.dark,
                        disabledBackgroundColor: AppColors.border,
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        provider.isAtivo
                            ? 'Solicitar orçamento'
                            : 'Prestador indisponível',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// O chat nasce com a OS: abre a conversa existente com este prestador.
  Future<void> _abrirChat(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      final chats = await ref.read(chatsProvider.future);
      final chat = chats.where((c) => c.prestadorId == providerId).firstOrNull;
      if (chat != null) {
        router.push('/chat/${chat.id}');
        return;
      }
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'A conversa é liberada quando você tiver uma OS com este prestador.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir a conversa.')),
      );
    }
  }
}

class _Header extends StatelessWidget {
  final ProviderModel provider;

  const _Header({required this.provider});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final capa = (provider.fotoCapa ?? '').trim();
    final temCapa = capa.isNotEmpty;
    final subtitulo = provider.categorias.isEmpty
        ? null
        : provider.categorias.first;

    return ColoredBox(
      color: AppColors.surface,
      child: Stack(
        children: [
          CabecalhoCapaPerfil(
            nome: provider.nome,
            fotoPerfil: provider.fotoPerfil,
            fotoCapa: temCapa ? capa : null,
            verificado: provider.isVerificado,
            premium: provider.isPremium,
            corFundo: AppColors.surface,
            reservaTopo: topPad,
            margem: 20,
            paddingInferior: 16,
            raioCapa: BorderRadius.zero,
            aoTocarFoto: temCapa ? () => mostrarFotoCapa(context, capa) : null,
            aoTocarCapa: temCapa ? () => mostrarFotoCapa(context, capa) : null,
            rotuloCapa: temCapa ? 'Ampliar capa do perfil' : null,
            abaixoDoNome: subtitulo == null
                ? null
                : Text(
                    subtitulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
          ),
          Positioned(
            top: topPad,
            left: 4,
            right: 4,
            child: Row(
              children: [
                BotaoSobreCapa(
                  tooltip: 'Voltar',
                  sobreFoto: temCapa,
                  onPressed: () => voltar(context),
                  icone: Icons.arrow_back_rounded,
                ),
                const Spacer(),
                BotaoSobreCapa(
                  tooltip: 'Denunciar perfil',
                  sobreFoto: temCapa,
                  onPressed: () => _showReportSheet(context),
                  icone: Icons.flag_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReportSheet(prestadorId: provider.id),
    );
  }
}

class _ReportSheet extends StatefulWidget {
  final String prestadorId;

  const _ReportSheet({required this.prestadorId});

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  static const _motivos = {
    'PERFIL_FALSO': 'Perfil falso',
    'GOLPE': 'Golpe ou fraude',
    'COMPORTAMENTO_ABUSIVO': 'Comportamento abusivo',
    'CONTEUDO_INADEQUADO': 'Conteúdo inadequado',
    'OUTRO': 'Outro',
  };

  final _descricaoCtrl = TextEditingController();
  String? _motivo;
  bool _enviando = false;

  /// Exibido dentro da folha: um SnackBar ficaria escondido atrás dela.
  String? _erro;

  @override
  void dispose() {
    _descricaoCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiClient.dio.post(
        '/reports',
        data: {
          'prestador_id': widget.prestadorId,
          'motivo': _motivo,
          'descricao': _descricaoCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Denúncia enviada. Nossa equipe vai analisar.'),
          backgroundColor: AppColors.success,
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _erro = ApiException.fromDio(e).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Denunciar perfil',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sua denúncia é anônima para o prestador.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _motivo,
              onChanged: (v) => setState(() => _motivo = v),
              child: Column(
                children: [
                  for (final MapEntry(:key, :value) in _motivos.entries)
                    RadioListTile<String>(
                      value: key,
                      title: Text(value),
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.dark,
                    ),
                ],
              ),
            ),
            VoiceInputCorner(
              controller: _descricaoCtrl,
              maxLength: 1000,
              child: TextField(
                controller: _descricaoCtrl,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(
                  hintText: 'Conte o que aconteceu (opcional)',
                  border: OutlineInputBorder(),
                  counterText: '',
                  contentPadding: EdgeInsets.fromLTRB(12, 16, 48, 12),
                ),
              ),
            ),
            if (_erro != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _erro!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _motivo == null || _enviando ? null : _enviar,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Enviar denúncia'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  final ProviderModel provider;

  const _Metrics({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            _MetricItem(
              value: provider.avaliacao.toStringAsFixed(1).replaceAll('.', ','),
              star: true,
              label: '${provider.totalAvaliacoes} avaliações',
            ),
            const _MetricDivider(),
            _MetricItem(value: '${provider.totalServicos}', label: 'serviços'),
            const _MetricDivider(),
            _MetricItem(value: provider.tempoRespostaLabel, label: 'resposta'),
          ],
        ),
      ),
    );
  }
}

class _Selos extends StatelessWidget {
  final ProviderModel provider;

  const _Selos({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            provider.isVerificado
                ? const _ChipPerfil(
                    texto: 'Documentos verificados',
                    fundo: AppColors.successLight,
                    corTexto: AppColors.success,
                    icone: Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: AppColors.success,
                    ),
                  )
                : const _ChipPerfil(
                    texto: 'Perfil não verificado',
                    fundo: AppColors.errorLight,
                    corTexto: AppColors.error,
                    icone: Icon(
                      Icons.shield_outlined,
                      size: 14,
                      color: AppColors.error,
                    ),
                  ),
            for (final nome in provider.certificados)
              _ChipPerfil(
                texto: 'Certificado · $nome',
                fundo: AppColors.successLight,
                corTexto: AppColors.success,
                icone: const Icon(
                  Icons.workspace_premium_outlined,
                  size: 14,
                  color: AppColors.success,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChipPerfil extends StatelessWidget {
  const _ChipPerfil({
    required this.texto,
    this.icone,
    this.fundo = AppColors.surfaceVariant,
    this.corTexto = AppColors.textPrimary,
  });

  final String texto;
  final Widget? icone;
  final Color fundo;
  final Color corTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[icone!, const SizedBox(width: 6)],
          Flexible(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: corTexto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;

  const _SegmentedTabs(this.controller);

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(22),
        ),
        padding: const EdgeInsets.all(4),
        child: TabBar(
          controller: controller,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: AppColors.dark,
            borderRadius: BorderRadius.circular(18),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: AppColors.textSecondary,
          labelPadding: EdgeInsets.zero,
          splashBorderRadius: BorderRadius.circular(18),
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          tabs: const [
            Tab(height: 38, text: 'Serviços'),
            Tab(height: 38, text: 'Portfólio'),
            Tab(height: 38, text: 'Avaliações'),
            Tab(height: 38, text: 'Sobre'),
          ],
        ),
      ),
    );
  }
}

class _Apresentacao extends ConsumerWidget {
  final ProviderModel provider;

  const _Apresentacao({required this.provider});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bio = provider.descricao?.trim();
    final usuario = ref.watch(currentUserProvider);
    final souEu =
        usuario != null &&
        usuario.id.isNotEmpty &&
        usuario.id == provider.userId;
    final enderecos = souEu ? ref.watch(addressesProvider).valueOrNull : null;
    final areas = AreaAtendimento.porCidadeEstado(
      enderecos == null
          ? provider.areas
          : [
              for (final endereco in _enderecosOrdenados(enderecos))
                AreaAtendimento(
                  cidade: endereco.cidade,
                  estado: endereco.estado,
                  principal: endereco.isPrincipal,
                  raioKm: endereco.raioAtuacaoKm,
                ),
            ],
    );
    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SecaoTitulo('Sobre'),
          const SizedBox(height: 6),
          Text(
            bio == null || bio.isEmpty
                ? 'Este prestador ainda não escreveu uma apresentação.'
                : bio,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const _SecaoTitulo('Categorias'),
          const SizedBox(height: 8),
          provider.categorias.isEmpty
              ? const Text(
                  'Nenhuma categoria informada.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final categoria in provider.categorias)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WorkinIcon(
                              iconeDaCategoria(categoria),
                              size: 14,
                              color: AppColors.textPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              categoria,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
          const SizedBox(height: 16),
          const _SecaoTitulo('Atende em'),
          const SizedBox(height: 6),
          if (areas.isEmpty)
            const Text(
              'Local não informado.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            )
          else
            for (final area in areas) ...[
              _AreaAtendimentoLinha(area: area),
              if (area != areas.last) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

List<AddressModel> _enderecosOrdenados(List<AddressModel> enderecos) {
  final copia = List<AddressModel>.of(enderecos);
  copia.sort((a, b) {
    if (a.isPrincipal != b.isPrincipal) return a.isPrincipal ? -1 : 1;
    return a.apelido.toLowerCase().compareTo(b.apelido.toLowerCase());
  });
  return copia;
}

class _AreaAtendimentoLinha extends StatelessWidget {
  final AreaAtendimento area;

  const _AreaAtendimentoLinha({required this.area});

  @override
  Widget build(BuildContext context) {
    final local = area.cidadeEstado;
    if (local == null) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.location_on_outlined,
            size: 16,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                local,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Raio de ${area.raioKm ?? 10} km',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SecaoTitulo extends StatelessWidget {
  final String texto;

  const _SecaoTitulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String value;
  final String label;
  final bool star;

  const _MetricItem({
    required this.value,
    required this.label,
    this.star = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (star) ...[
                const SizedBox(width: 3),
                const Icon(
                  Icons.star_rounded,
                  size: 15,
                  color: Color(0xFFF5B400),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 44, color: AppColors.border);
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final PreferredSizeWidget tab;

  const _TabHeaderDelegate(this.tab);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: AppColors.surface, child: tab);
  }

  @override
  double get maxExtent => tab.preferredSize.height;

  @override
  double get minExtent => tab.preferredSize.height;

  @override
  bool shouldRebuild(_TabHeaderDelegate oldDelegate) => tab != oldDelegate.tab;
}

class _ServicesTab extends ConsumerWidget {
  final String providerId;
  final String prestadorNome;

  const _ServicesTab({required this.providerId, required this.prestadorNome});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_providerServicesProvider(providerId));
    return async.when(
      loading: () => const _ListTabSkeleton(),
      error: (error, stackTrace) => _TabEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Nao foi possivel carregar os servicos',
        subtitle: 'Verifique a conexao e tente novamente.',
        onRetry: () => ref.invalidate(_providerServicesProvider(providerId)),
      ),
      data: (services) => services.isEmpty
          ? const _TabEmptyState(
              icon: Icons.work_outline_rounded,
              title: 'Nenhum servico cadastrado',
              subtitle: 'Este prestador ainda nao publicou servicos.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
              itemCount: services.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) => _ServiceCard(
                service: services[index],
                prestadorId: providerId,
                prestadorNome: prestadorNome,
              ),
            ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final _ServicoPerfil service;
  final String prestadorId;
  final String prestadorNome;

  const _ServiceCard({
    required this.service,
    required this.prestadorId,
    required this.prestadorNome,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // Serviço pronto: só confirma. Sem categoria cai no formulário.
      onTap: () => service.categoriaId == null
          ? context.push(
              rotaNovaSolicitacao(
                prestadorId: prestadorId,
                prestadorNome: prestadorNome,
                servicoTitulo: service.tituloOriginal,
              ),
            )
          : showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (_) => _ConfirmarServicoSheet(
                service: service,
                prestadorId: prestadorId,
                prestadorNome: prestadorNome,
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (service.certificado) ...[
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(
                          Icons.workspace_premium_outlined,
                          size: 14,
                          color: AppColors.success,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Certificado',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (service.descricao.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      service.descricao,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Faixa de preco ("R$ 180,00 – R$ 260,00") nao cabe numa linha em
            // tela estreita: quebra em duas em vez de estourar a linha.
            Flexible(
              flex: 2,
              child: Text(
                service.precoLabel,
                maxLines: 2,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirma um serviço já cadastrado pelo prestador: título, descrição,
/// categoria e valor vêm do serviço; o endereço é o principal do cliente.
class _ConfirmarServicoSheet extends ConsumerStatefulWidget {
  final _ServicoPerfil service;
  final String prestadorId;
  final String prestadorNome;

  const _ConfirmarServicoSheet({
    required this.service,
    required this.prestadorId,
    required this.prestadorNome,
  });

  @override
  ConsumerState<_ConfirmarServicoSheet> createState() =>
      _ConfirmarServicoSheetState();
}

class _ConfirmarServicoSheetState
    extends ConsumerState<_ConfirmarServicoSheet> {
  bool _enviando = false;
  String? _erro;

  Future<void> _confirmar(AddressModel endereco) async {
    setState(() {
      _enviando = true;
      _erro = null;
    });
    final s = widget.service;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiClient.dio.post(
        '/requests',
        data: {
          'titulo': s.titulo,
          'descricao': [
            if (s.descricao.trim().isNotEmpty) s.descricao.trim(),
            'Serviço de ${widget.prestadorNome} · ${s.precoLabel}',
          ].join('\n\n'),
          'categoria_id': s.categoriaId,
          'endereco_id': endereco.id,
          'urgencia': 'MEDIA',
          'prestador_id': widget.prestadorId,
        },
      );
      if (!mounted) return;
      ref.invalidate(clientRequestsProvider);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Solicitação enviada')),
      );
      router.go('/client/requests');
    } on DioException catch (e) {
      if (!mounted) return;
      final erro = ApiException.fromDio(e);
      final kyc = isKycRequiredError(erro);
      setState(() {
        _enviando = false;
        _erro = kyc ? null : erro.message;
      });
      if (kyc) await showKycRequiredDialog(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final enderecos = ref.watch(addressesProvider);
    // A lista já vem com o principal primeiro.
    final endereco = enderecos.valueOrNull?.firstOrNull;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.titulo,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              widget.prestadorNome,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (s.descricao.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(s.descricao, style: const TextStyle(height: 1.4)),
            ],
            const SizedBox(height: 16),
            Text(
              s.precoLabel,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            enderecos.when(
              loading: () =>
                  const LinearProgressIndicator(color: AppColors.dark),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(addressesProvider),
                child: const Text('Erro ao carregar endereço. Tentar de novo'),
              ),
              data: (_) => endereco == null
                  ? OutlinedButton.icon(
                      onPressed: () async {
                        await context.push('/profile/addresses');
                        ref.invalidate(addressesProvider);
                      },
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Cadastrar endereço'),
                    )
                  : Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${endereco.logradouro}, ${endereco.numero} · ${endereco.bairro}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              Text(_erro!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: endereco == null || _enviando
                  ? null
                  : () => _confirmar(endereco),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dark,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Confirmar solicitação',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortfolioTab extends ConsumerWidget {
  final String providerId;

  const _PortfolioTab({required this.providerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_providerPortfolioProvider(providerId));
    final larguraCelula = (MediaQuery.sizeOf(context).width - 42) / 2;
    final larguraCache =
        (larguraCelula * MediaQuery.devicePixelRatioOf(context)).round();
    return async.when(
      loading: () => const _PortfolioSkeleton(),
      error: (error, stackTrace) => _TabEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Nao foi possivel carregar o portfolio',
        subtitle: 'Verifique a conexao e tente novamente.',
        onRetry: () => ref.invalidate(_providerPortfolioProvider(providerId)),
      ),
      data: (items) => items.isEmpty
          ? const _TabEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'Portfolio em breve',
              subtitle:
                  'O prestador ainda nao adicionou fotos do seu trabalho.',
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) => _PortfolioItem(
                key: ValueKey(items[index].id),
                foto: items[index],
                larguraCache: larguraCache,
              ),
            ),
    );
  }
}

class _PortfolioItem extends StatelessWidget {
  static final _radius = BorderRadius.circular(16);

  final _FotoPortfolio foto;
  final int larguraCache;

  const _PortfolioItem({
    super.key,
    required this.foto,
    required this.larguraCache,
  });

  @override
  Widget build(BuildContext context) {
    final url = foto.url;
    final canOpen = url != null && url.isNotEmpty;
    return Semantics(
      button: canOpen,
      label: canOpen ? 'Ampliar foto do portfólio' : 'Foto indisponível',
      child: Material(
        color: AppColors.surfaceVariant,
        borderRadius: _radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canOpen
              ? () => showDialog<void>(
                  context: context,
                  barrierColor: Colors.black,
                  builder: (_) => _PortfolioPhotoViewer(url: url),
                )
              : null,
          child: canOpen
              ? ImagemRede(url: url, larguraCache: larguraCache)
              : const Icon(
                  Icons.image_outlined,
                  color: AppColors.textSecondary,
                ),
        ),
      ),
    );
  }
}

class _PortfolioPhotoViewer extends StatelessWidget {
  final String url;

  const _PortfolioPhotoViewer({required this.url});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: ImagemRede(
                url: url,
                fit: BoxFit.contain,
                expandir: false,
                placeholder: const Center(
                  child: Icon(Icons.image_outlined, color: Colors.white70),
                ),
                erro: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 42,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Não foi possível abrir esta foto.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 12,
            child: IconButton.filled(
              tooltip: 'Fechar foto',
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: .62),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewsTab extends ConsumerWidget {
  final String providerId;
  final double rating;

  const _ReviewsTab({required this.providerId, required this.rating});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(providerReviewsProvider(providerId));
    return async.when(
      loading: () => const _ListTabSkeleton(),
      error: (error, stackTrace) => _TabEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Nao foi possivel carregar avaliacoes',
        subtitle: 'Verifique a conexao e tente novamente.',
        onRetry: () => ref.invalidate(providerReviewsProvider(providerId)),
      ),
      data: (data) {
        final reviews = data.reviews;
        if (reviews.isEmpty) {
          return const _TabEmptyState(
            icon: Icons.star_outline_rounded,
            title: 'Nenhuma avaliacao ainda',
            subtitle: 'As avaliacoes aparecem aqui depois dos servicos.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          itemCount: reviews.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReviewSummary(
                  total: data.total,
                  rating: data.media ?? rating,
                ),
              );
            }
            return _ReviewItem(review: reviews[index - 1]);
          },
        );
      },
    );
  }
}

final _cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.border),
);

class _ReviewSummary extends StatelessWidget {
  final int total;
  final double rating;

  const _ReviewSummary({required this.total, required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Row(
        children: [
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StarRating(rating: rating, size: 17),
              const SizedBox(height: 4),
              Text(
                '$total avaliacoes',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  final ProviderReview review;

  const _ReviewItem({required this.review});

  @override
  Widget build(BuildContext context) {
    final createdAt = review.criadoEm;
    final comentario = review.comentario;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppAvatar(name: review.nome, imageUrl: review.foto, radius: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.nome,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (createdAt != null)
                      Text(
                        AppFormatters.timeAgo(createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
              StarRating(rating: review.nota, size: 14),
            ],
          ),
          if (comentario != null) ...[
            const SizedBox(height: 8),
            Text(
              comentario,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileLoadingSkeleton extends StatelessWidget {
  const _ProfileLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: MediaQuery.paddingOf(context).top + 132,
                color: const Color(0xFFEDEDED),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Row(
                  children: [
                    SkeletonBox(width: 72, height: 72, borderRadius: 36),
                    SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 150, height: 16),
                        SizedBox(height: 8),
                        SkeletonBox(width: 100, height: 14),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              SkeletonBox(width: 60, height: 44),
              SkeletonBox(width: 60, height: 44),
              SkeletonBox(width: 60, height: 44),
            ],
          ),
        ),
        const Expanded(child: _ListTabSkeleton()),
      ],
    );
  }
}

class _ListTabSkeleton extends StatelessWidget {
  const _ListTabSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, _) => const SkeletonBox(
        width: double.infinity,
        height: 76,
        borderRadius: 16,
      ),
    );
  }
}

class _PortfolioSkeleton extends StatelessWidget {
  const _PortfolioSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: 4,
      itemBuilder: (_, _) => const SkeletonBox(
        width: double.infinity,
        height: double.infinity,
        borderRadius: 16,
      ),
    );
  }
}

class _TabEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const _TabEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.dark),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onRetry,
                child: const Text('Tentar novamente'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  final VoidCallback onRetry;

  const _ProfileError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error),
            const SizedBox(height: 10),
            const Text(
              'Nao foi possivel abrir o perfil',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
