import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/unidades_federativas.dart';
import '../services/cidades_service.dart';

class EstadoCidadeCampos extends StatefulWidget {
  final ValueNotifier<String> estado;
  final ValueNotifier<String> cidade;
  final String estadoDoCadastro;
  final String? cidadeDoCadastro;

  const EstadoCidadeCampos({
    super.key,
    required this.estado,
    required this.cidade,
    required this.estadoDoCadastro,
    this.cidadeDoCadastro,
  });

  @override
  State<EstadoCidadeCampos> createState() => _EstadoCidadeCamposState();
}

class _EstadoCidadeCamposState extends State<EstadoCidadeCampos> {
  final _cidades = ValueNotifier<List<String>>(const []);
  final _carregando = ValueNotifier(false);
  final _cidadesService = const CidadesService();
  var _estadoAnterior = '';
  var _serial = 0;

  @override
  void initState() {
    super.initState();
    _estadoAnterior = widget.estado.value;
    widget.estado.addListener(_aoMudarEstado);
    _carregar(widget.estado.value);
  }

  @override
  void dispose() {
    widget.estado.removeListener(_aoMudarEstado);
    _cidades.dispose();
    _carregando.dispose();
    super.dispose();
  }

  void _aoMudarEstado() {
    final atual = widget.estado.value;
    if (atual == _estadoAnterior) return;
    _estadoAnterior = atual;
    if (widget.cidade.value.isNotEmpty) widget.cidade.value = '';
    _carregar(atual);
  }

  Future<void> _carregar(String uf) async {
    if (uf.isEmpty) {
      _cidades.value = const [];
      _carregando.value = false;
      return;
    }
    final serial = ++_serial;
    _cidades.value = const [];
    _carregando.value = true;
    try {
      final lista = await _cidadesService.listar(uf);
      if (!mounted || serial != _serial) return;
      _cidades.value = _comCidadeDoCadastro(uf, lista);
    } catch (_) {
      if (!mounted || serial != _serial) return;
      _cidades.value = _comCidadeDoCadastro(uf, const []);
    } finally {
      if (mounted && serial == _serial) _carregando.value = false;
    }
  }

  List<String> _comCidadeDoCadastro(String uf, List<String> lista) {
    final cidades = List<String>.from(lista);
    final sugerida = widget.cidadeDoCadastro?.trim();
    if (uf == widget.estadoDoCadastro &&
        sugerida != null &&
        sugerida.isNotEmpty &&
        !cidades.any((cidade) => cidade.toLowerCase() == sugerida.toLowerCase())) {
      cidades.add(sugerida);
      cidades.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    }
    final selecionada = widget.cidade.value.trim();
    if (selecionada.isNotEmpty &&
        !cidades.any((cidade) => cidade.toLowerCase() == selecionada.toLowerCase())) {
      cidades.insert(0, selecionada);
    }
    return cidades;
  }

  Future<void> _abrirCidades({
    required String uf,
    required List<String> cidades,
    required String selecionada,
  }) async {
    final escolhida = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CidadeSheet(
        uf: uf,
        cidades: cidades,
        selecionada: selecionada,
      ),
    );
    if (!mounted || escolhida == null) return;
    widget.cidade.value = escolhida;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Rotulo('ESTADO'),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: widget.estado,
          builder: (context, estado, _) {
            final sigla = unidadesFederativas.any((uf) => uf.sigla == estado)
                ? estado
                : unidadesFederativas.first.sigla;
            return DropdownButtonFormField<String>(
              key: ValueKey(sigla),
              initialValue: sigla,
              isExpanded: true,
              decoration: _decoracao,
              items: [
                for (final uf in unidadesFederativas)
                  DropdownMenuItem(
                    value: uf.sigla,
                    child: Text('${uf.sigla} · ${uf.nome}'),
                  ),
              ],
              onChanged: (valor) {
                if (valor != null && valor != widget.estado.value) {
                  widget.estado.value = valor;
                }
              },
            );
          },
        ),
        const SizedBox(height: 16),
        const _Rotulo('CIDADE'),
        const SizedBox(height: 8),
        ValueListenableBuilder<String>(
          valueListenable: widget.estado,
          builder: (context, ufAtual, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: _carregando,
              builder: (context, carregando, _) {
                return ValueListenableBuilder<List<String>>(
                  valueListenable: _cidades,
                  builder: (context, cidades, _) {
                    return ValueListenableBuilder<String>(
                      valueListenable: widget.cidade,
                      builder: (context, cidade, _) {
                        final rotulo = cidade.trim().isEmpty
                            ? 'Todas as cidades'
                            : cidade.trim();
                        return InkWell(
                          onTap: carregando || ufAtual.isEmpty
                              ? null
                              : () => _abrirCidades(
                                    uf: ufAtual,
                                    cidades: cidades,
                                    selecionada: cidade.trim(),
                                  ),
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: _decoracao.copyWith(
                              hintText: carregando
                                  ? 'Carregando cidades...'
                                  : 'Todas as cidades',
                              suffixIcon: carregando
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : const Icon(Icons.expand_more),
                            ),
                            child: Text(
                              carregando ? 'Carregando cidades...' : rotulo,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                color: cidade.trim().isEmpty
                                    ? AppColors.textTertiary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _CidadeSheet extends StatefulWidget {
  final String uf;
  final List<String> cidades;
  final String selecionada;

  const _CidadeSheet({
    required this.uf,
    required this.cidades,
    required this.selecionada,
  });

  @override
  State<_CidadeSheet> createState() => _CidadeSheetState();
}

class _CidadeSheetState extends State<_CidadeSheet> {
  final _busca = TextEditingController();
  late final List<String> _chaves;
  late final ValueNotifier<List<String>> _filtradas;

  @override
  void initState() {
    super.initState();
    _chaves = [for (final cidade in widget.cidades) cidade.toLowerCase()];
    _filtradas = ValueNotifier(widget.cidades);
    _busca.addListener(_aplicarBusca);
  }

  @override
  void dispose() {
    _busca.removeListener(_aplicarBusca);
    _busca.dispose();
    _filtradas.dispose();
    super.dispose();
  }

  void _aplicarBusca() {
    final q = _busca.text.trim().toLowerCase();
    if (q.isEmpty) {
      if (!identical(_filtradas.value, widget.cidades)) {
        _filtradas.value = widget.cidades;
      }
      return;
    }
    final cidades = widget.cidades;
    final saida = <String>[];
    for (var i = 0; i < cidades.length; i++) {
      if (_chaves[i].contains(q)) saida.add(cidades[i]);
    }
    _filtradas.value = saida;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final teclado = media.viewInsets.bottom;
    final livre = media.size.height - teclado;
    final disponivel = livre < 0 ? 0.0 : livre;
    final preferida = media.size.height * 0.7;
    final altura = preferida < disponivel ? preferida : disponivel;

    return Padding(
      padding: EdgeInsets.only(bottom: teclado),
      child: SizedBox(
        height: altura,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Cidades · ${widget.uf}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: _busca,
                decoration: _decoracao.copyWith(
                  hintText: 'Buscar cidade',
                  prefixIcon: const Icon(Icons.search, size: 20),
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<List<String>>(
                valueListenable: _filtradas,
                builder: (context, filtradas, _) {
                  return ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: filtradas.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final ativa = widget.selecionada.isEmpty;
                        return ListTile(
                          title: const Text('Todas as cidades'),
                          trailing: ativa
                              ? const Icon(
                                  Icons.check,
                                  color: AppColors.primary,
                                )
                              : null,
                          onTap: () => Navigator.pop(context, ''),
                        );
                      }
                      final nome = filtradas[index - 1];
                      final ativa = nome.toLowerCase() ==
                          widget.selecionada.toLowerCase();
                      return ListTile(
                        title: Text(nome, overflow: TextOverflow.ellipsis),
                        trailing: ativa
                            ? const Icon(Icons.check, color: AppColors.primary)
                            : null,
                        onTap: () => Navigator.pop(context, nome),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _decoracao = InputDecoration(
  filled: true,
  fillColor: AppColors.background,
  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: AppColors.border),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
    borderSide: BorderSide(color: AppColors.border),
  ),
);

class _Rotulo extends StatelessWidget {
  final String texto;

  const _Rotulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textTertiary,
      ),
    );
  }
}
