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
      return;
    }
    final serial = ++_serial;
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
        ValueListenableBuilder<bool>(
          valueListenable: _carregando,
          builder: (context, carregando, _) {
            return ValueListenableBuilder<List<String>>(
              valueListenable: _cidades,
              builder: (context, cidades, _) {
                return ValueListenableBuilder<String>(
                  valueListenable: widget.cidade,
                  builder: (context, cidade, _) {
                    final selecionada = cidades.any(
                      (item) => item.toLowerCase() == cidade.toLowerCase(),
                    )
                        ? cidades.firstWhere(
                            (item) => item.toLowerCase() == cidade.toLowerCase(),
                          )
                        : '';
                    return DropdownButtonFormField<String>(
                      key: ValueKey('$selecionada-${cidades.length}-$carregando'),
                      initialValue: selecionada,
                      isExpanded: true,
                      decoration: _decoracao,
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Todas as cidades'),
                        ),
                        for (final nome in cidades)
                          DropdownMenuItem(
                            value: nome,
                            child: Text(nome, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: carregando
                          ? null
                          : (valor) {
                              widget.cidade.value = valor ?? '';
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
