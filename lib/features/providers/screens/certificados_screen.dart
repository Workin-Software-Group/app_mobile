import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/provider_profile_provider.dart';

class CertificadosScreen extends ConsumerStatefulWidget {
  const CertificadosScreen({super.key});

  @override
  ConsumerState<CertificadosScreen> createState() => _CertificadosScreenState();
}

class _CertificadosScreenState extends ConsumerState<CertificadosScreen> {
  final _enviandoId = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final usuarioId = ref.read(currentUserProvider)?.id;
      final lista = professionalCertificatesProvider(usuarioId);
      final certificados = ref.read(lista);
      if (!certificados.isLoading) ref.invalidate(lista);
    });
  }

  @override
  void dispose() {
    _enviandoId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(providerProfileProvider);
    final usuarioId = ref.watch(currentUserProvider.select((user) => user?.id));
    final lista = professionalCertificatesProvider(usuarioId);
    final certificados = ref.watch(lista);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Certificados',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: perfil.when(
        loading: () => const _Carregando(),
        error: (_, _) => _Erro(
          onRetry: () {
            ref.invalidate(providerProfileProvider);
            ref.invalidate(lista);
          },
        ),
        data: (profile) {
          final categorias = _categorias(profile);
          if (categorias.isEmpty) {
            return _Vazio(
              texto:
                  'Escolha as categorias de serviço no perfil antes de enviar um certificado.',
              onVoltar: () => context.pop(),
            );
          }
          return certificados.when(
            skipLoadingOnRefresh: false,
            loading: () => const _Carregando(),
            error: (_, _) => _Erro(onRetry: () => ref.invalidate(lista)),
            data: (itens) => ValueListenableBuilder<String?>(
              valueListenable: _enviandoId,
              builder: (context, enviando, _) {
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  itemCount: categorias.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Envie um certificado da categoria. O selo aparece para o cliente depois da aprovação.',
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    }
                    final categoria = categorias[index - 1];
                    final atual = _atual(itens, categoria.id);
                    final bloqueado =
                        enviando != null || atual?.status == 'PENDENTE';
                    return _LinhaCategoria(
                      nome: categoria.nome,
                      atual: atual,
                      enviando: enviando == categoria.id,
                      onEnviar: bloqueado || usuarioId == null
                          ? null
                          : () => _enviar(categoria.id, usuarioId),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _enviar(String categoriaId, String usuarioId) async {
    if (_enviandoId.value != null) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    bool sessaoAtiva() =>
        mounted && ref.read(currentUserProvider)?.id == usuarioId;

    void mostrarMensagem(String texto) {
      if (sessaoAtiva()) messenger.showSnackBar(SnackBar(content: Text(texto)));
    }

    _enviandoId.value = categoriaId;
    try {
      final resultado = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
        withData: true,
      );
      if (resultado == null || resultado.files.isEmpty || !sessaoAtiva()) {
        return;
      }

      final arquivo = resultado.files.single;
      final bytes = arquivo.bytes;
      if (bytes == null || bytes.isEmpty) {
        mostrarMensagem('Não foi possível ler o arquivo.');
        return;
      }

      await ApiClient.dio.post(
        '/certificados',
        data: FormData.fromMap({
          'categoria_id': categoriaId,
          'file': MultipartFile.fromBytes(
            bytes,
            filename: arquivo.name.trim().isEmpty
                ? 'certificado.pdf'
                : arquivo.name,
          ),
        }),
      );
      container.invalidate(professionalCertificatesProvider(usuarioId));
      mostrarMensagem('Certificado enviado para análise.');
    } on DioException catch (erro) {
      mostrarMensagem(ApiException.fromDio(erro).message);
    } catch (_) {
      mostrarMensagem('Não foi possível enviar o certificado.');
    } finally {
      if (mounted) _enviandoId.value = null;
    }
  }
}

class _Categoria {
  const _Categoria(this.id, this.nome);

  final String id;
  final String nome;
}

class _Atual {
  const _Atual({required this.status, this.motivo, this.temAprovado = false});

  final String status;
  final String? motivo;
  final bool temAprovado;
}

List<_Categoria> _categorias(Map<String, dynamic> profile) {
  final raw = profile['minhas_categorias'];
  if (raw is! List) return const [];
  final categorias = <_Categoria>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final id = item['id']?.toString().trim() ?? '';
    final nome = item['nome']?.toString().trim() ?? '';
    if (id.isEmpty || nome.isEmpty) continue;
    categorias.add(_Categoria(id, nome));
  }
  return categorias;
}

_Atual? _atual(List<Map<String, dynamic>> itens, String categoriaId) {
  const estados = {'PENDENTE', 'APROVADO', 'RECUSADO'};
  Map<String, dynamic>? maisRecente;
  var temAprovado = false;
  // A API ordena os certificados do mais recente ao mais antigo.
  for (final item in itens) {
    if (item['categoria_id']?.toString() != categoriaId) continue;
    final status = item['status'];
    if (!estados.contains(status)) continue;
    maisRecente ??= item;
    if (status == 'APROVADO') temAprovado = true;
  }
  if (maisRecente == null) return null;
  final motivo = maisRecente['motivo_recusa']?.toString().trim();
  return _Atual(
    status: maisRecente['status'] as String,
    motivo: motivo == null || motivo.isEmpty ? null : motivo,
    temAprovado: temAprovado,
  );
}

class _LinhaCategoria extends StatelessWidget {
  const _LinhaCategoria({
    required this.nome,
    required this.atual,
    required this.enviando,
    required this.onEnviar,
  });

  final String nome;
  final _Atual? atual;
  final bool enviando;
  final VoidCallback? onEnviar;

  @override
  Widget build(BuildContext context) {
    final status = _status(atual);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status.texto,
                  style: TextStyle(fontSize: 12, color: status.cor),
                ),
                if (atual?.temAprovado == true && atual?.status != 'APROVADO')
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'O selo do certificado anterior continua visível.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                if (atual?.status == 'RECUSADO' && atual?.motivo != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      atual!.motivo!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 36,
            child: enviando
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : TextButton(
                    onPressed: onEnviar,
                    child: Text(_rotuloBotao(atual)),
                  ),
          ),
        ],
      ),
    );
  }
}

({String texto, Color cor}) _status(_Atual? atual) {
  return switch (atual?.status) {
    'PENDENTE' => (texto: 'Em análise', cor: AppColors.warning),
    'APROVADO' => (texto: 'Aprovado', cor: AppColors.success),
    'RECUSADO' => (texto: 'Recusado', cor: AppColors.error),
    _ => (texto: 'Não enviado', cor: AppColors.textSecondary),
  };
}

String _rotuloBotao(_Atual? atual) {
  return switch (atual?.status) {
    'PENDENTE' => 'Enviado',
    'APROVADO' => 'Enviar outro',
    'RECUSADO' => 'Reenviar',
    _ => 'Enviar',
  };
}

class _Carregando extends StatelessWidget {
  const _Carregando();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            height: 72,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
      ],
    );
  }
}

class _Erro extends StatelessWidget {
  const _Erro({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Não foi possível carregar os certificados.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
          ],
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.texto, required this.onVoltar});

  final String texto;
  final VoidCallback onVoltar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              texto,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: onVoltar,
              child: const Text('Voltar ao perfil'),
            ),
          ],
        ),
      ),
    );
  }
}
