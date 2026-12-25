import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:acaiteria_front/features/auth/services/produto_service.dart';
import 'package:acaiteria_front/features/auth/services/empresa_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PrecificacaoTab extends StatefulWidget {
  const PrecificacaoTab({super.key});

  @override
  State<PrecificacaoTab> createState() => _PrecificacaoTabState();
}

class _PrecificacaoTabState extends State<PrecificacaoTab> {
  final _produtoService = ProdutoService();
  final _empresaService = EmpresaService();
  final _buscaController = TextEditingController();
  final _valorReajusteController = TextEditingController();

  List<dynamic> _todosProdutos = [];
  List<String> _categorias = ['Todas'];
  String _categoriaSelecionada = 'Todas';
  String _termoBusca = '';

  String _tipoOperacao = 'aumentar';
  String _tipoCalculo = 'percentual';

  final Map<int, TextEditingController> _precoControllers = {};
  final Map<int, double> _precosOriginais = {};
  final Set<int> _produtosAlterados = {};

  String _logoUrl = '';
  String _mascoteUrl = '';
  String _nomeEmpresa = 'Açaiteria Shalom';

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDarkMode = true;

  Color get accentColor => _isDarkMode ? const Color(0xFFE040FB) : const Color(0xFF4A0E4E);
  Color get bgColor => _isDarkMode ? const Color(0xFF1E1E2C) : const Color(0xFFF4F6F8);
  Color get cardColor => _isDarkMode ? const Color(0xFF27293D) : Colors.white;
  Color get textColor => _isDarkMode ? Colors.white : Colors.black87;
  Color get textSecColor => _isDarkMode ? Colors.white54 : Colors.grey[600]!;

  @override
  void initState() {
    super.initState();
    _carregarDadosEmpresa();
    _carregarProdutos();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _valorReajusteController.dispose();
    for (var c in _precoControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregarDadosEmpresa() async {
    try {
      final dados = await _empresaService.obterEmpresa();
      if (dados != null && mounted) {
        setState(() {
          _logoUrl = (dados['logo_url'] ?? '').toString();
          _mascoteUrl = (dados['mascote_url'] ?? '').toString();
          final nome = (dados['nome_empresa'] ?? '').toString().trim();
          if (nome.isNotEmpty) _nomeEmpresa = nome;
        });
      }
    } catch (_) {}
  }

  ImageProvider _obterLogoProvider() {
    if (_logoUrl.isNotEmpty) {
      if (_logoUrl.startsWith('data:image')) {
        try {
          return MemoryImage(base64Decode(_logoUrl.split(',')[1].replaceAll(RegExp(r'\s+'), '')));
        } catch (_) {}
      } else {
        return NetworkImage(_logoUrl);
      }
    }
    return const AssetImage('assets/images/logo.jpg');
  }

  Widget _buildMascoteImage(double size, {BoxFit fit = BoxFit.cover}) {
    if (_mascoteUrl.isNotEmpty) {
      if (_mascoteUrl.startsWith('data:image')) {
        try {
          return Image.memory(
            base64Decode(_mascoteUrl.split(',')[1].replaceAll(RegExp(r'\s+'), '')),
            width: size,
            height: size,
            fit: fit,
            errorBuilder: (_, __, ___) => Icon(Icons.sentiment_satisfied_alt, size: size, color: accentColor),
          );
        } catch (_) {}
      } else {
        return Image.network(
          _mascoteUrl,
          width: size,
          height: size,
          fit: fit,
          errorBuilder: (_, __, ___) => Icon(Icons.sentiment_satisfied_alt, size: size, color: accentColor),
        );
      }
    }
    return Image.asset(
      'assets/images/mascote_acenando.gif',
      width: size,
      height: size,
      fit: fit,
      errorBuilder: (_, __, ___) => Icon(Icons.sentiment_satisfied_alt, size: size, color: accentColor),
    );
  }

  void _mostrarMensagemMascote() {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            constraints: const BoxConstraints(maxWidth: 600),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accentColor, width: 3),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 2)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _buildMascoteImage(90, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(16)),
                        child: Text(
                          "Olá! Sou o mascote da $_nomeEmpresa! 🍇\n\n"
                          "Aqui na Precificação você pode:\n"
                          "• Reajustar preços em massa por % ou R\$\n"
                          "• Editar o preço de cada produto direto na lista\n"
                          "• Usar a Calculadora Rápida ou a Calculadora Completa (com rateio e PDF)\n\n"
                          "Depois de ajustar, clique em Salvar Alterações!",
                          style: TextStyle(fontSize: 14, color: textSecColor, height: 1.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Entendi!', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _getId(dynamic p) {
    return int.tryParse((p['id'] ?? p['ID'] ?? 0).toString()) ?? 0;
  }

  double _getPreco(dynamic p) {
    return double.tryParse((p['price'] ?? p['Price'] ?? 0).toString().replaceAll(',', '.')) ?? 0.0;
  }

  double _parse(String v) =>
      double.tryParse(v.replaceAll(',', '.').trim()) ?? 0.0;

  String _fmt(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  Future<void> _carregarProdutos() async {
    setState(() => _isLoading = true);

    for (var c in _precoControllers.values) {
      c.dispose();
    }
    _precoControllers.clear();
    _precosOriginais.clear();
    _produtosAlterados.clear();

    try {
      final res = await _produtoService.buscarProdutos(1, limit: 1000, semFoto: false);
      final List<dynamic> lista = res['produtos'] ?? [];

      final Set<String> cats = {'Todas'};
      for (var p in lista) {
        final int id = _getId(p);
        final double preco = _getPreco(p);
        final String cat = (p['category'] ?? p['Category'] ?? '').toString().trim();
        if (cat.isNotEmpty) cats.add(cat);

        _precosOriginais[id] = preco;
        _precoControllers[id] = TextEditingController(
          text: preco.toStringAsFixed(2).replaceAll('.', ','),
        );
      }

      if (mounted) {
        setState(() {
          _todosProdutos = lista;
          _categorias = cats.toList();
          if (!_categorias.contains(_categoriaSelecionada)) {
            _categoriaSelecionada = 'Todas';
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _produtosFiltrados {
    return _todosProdutos.where((p) {
      final nome = (p['name'] ?? p['Name'] ?? '').toString().toLowerCase();
      final cat = (p['category'] ?? p['Category'] ?? '').toString().trim();

      final bateCat = _categoriaSelecionada == 'Todas' || cat == _categoriaSelecionada;
      final bateBusca = _termoBusca.isEmpty || nome.contains(_termoBusca.toLowerCase());
      return bateCat && bateBusca;
    }).toList();
  }

  void _marcarAlteracao(int id, String valorTexto) {
    final novoPreco = double.tryParse(valorTexto.replaceAll(',', '.'));
    final original = _precosOriginais[id] ?? 0.0;

    setState(() {
      if (novoPreco != null && (novoPreco - original).abs() > 0.001) {
        _produtosAlterados.add(id);
      } else {
        _produtosAlterados.remove(id);
      }
    });
  }

  void _abrirCalculadoraCusto({int? produtoId, String? nomeProduto}) {
    final custoProdCtrl = TextEditingController();
    final custoEmbCtrl = TextEditingController(text: '0,00');
    final taxaCtrl = TextEditingController(text: '0');
    final margemCtrl = TextEditingController(text: '100');

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final custoProd = _parse(custoProdCtrl.text);
            final custoEmb = _parse(custoEmbCtrl.text);
            final taxa = _parse(taxaCtrl.text);
            final margem = _parse(margemCtrl.text);

            final custoTotal = custoProd + custoEmb;
            final precoComLucro = custoTotal * (1 + (margem / 100.0));
            final precoSugerido = (taxa > 0 && taxa < 100)
                ? precoComLucro / (1 - (taxa / 100.0))
                : precoComLucro;
            final valorTaxas = precoSugerido * (taxa / 100.0);
            final lucroLiquido = precoSugerido - custoTotal - valorTaxas;

            return AlertDialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(Icons.calculate, color: accentColor, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      nomeProduto != null ? 'Cálculo Rápido: $nomeProduto' : 'Calculadora Rápida',
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: custoProdCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          labelText: 'Custo do Produto / Insumos (R\$)',
                          labelStyle: TextStyle(color: textSecColor),
                          prefixText: 'R\$ ',
                          filled: true,
                          fillColor: bgColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: custoEmbCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          labelText: 'Embalagem / Extras (R\$)',
                          labelStyle: TextStyle(color: textSecColor),
                          prefixText: 'R\$ ',
                          filled: true,
                          fillColor: bgColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: margemCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                              decoration: InputDecoration(
                                labelText: 'Lucro Desejado (%)',
                                labelStyle: TextStyle(color: textSecColor),
                                suffixText: '%',
                                filled: true,
                                fillColor: bgColor,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                              onChanged: (_) => setModalState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: taxaCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                              decoration: InputDecoration(
                                labelText: 'Taxas / Cartão (%)',
                                labelStyle: TextStyle(color: textSecColor),
                                suffixText: '%',
                                filled: true,
                                fillColor: bgColor,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                              onChanged: (_) => setModalState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: accentColor.withOpacity(0.4)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Custo Total:', style: TextStyle(color: textSecColor, fontSize: 13)),
                                Text('R\$ ${_fmt(custoTotal)}', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            if (taxa > 0) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Taxas (${taxa.toStringAsFixed(1)}%):', style: TextStyle(color: textSecColor, fontSize: 13)),
                                  Text('R\$ ${_fmt(valorTaxas)}', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Lucro Líquido:', style: TextStyle(color: textSecColor, fontSize: 13)),
                                Text('R\$ ${_fmt(lucroLiquido)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Divider(height: 20, color: textSecColor.withOpacity(0.3)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('PREÇO SUGERIDO:', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 14)),
                                Text(
                                  'R\$ ${_fmt(precoSugerido)}',
                                  style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 22),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('FECHAR', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                if (produtoId != null)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: precoSugerido <= 0
                        ? null
                        : () {
                            final formatado = _fmt(precoSugerido);
                            _precoControllers[produtoId]?.text = formatado;
                            _marcarAlteracao(produtoId, formatado);
                            Navigator.pop(ctx);
                            _mostrarMsg('Preço aplicado! Clique em "Salvar Alterações" para confirmar.', Colors.green);
                          },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('APLICAR PREÇO', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  void _abrirCalculadoraCompleta({int? produtoId, String? nomeProduto, String? categoriaProduto}) {
    int etapa = 0;

    final nomeCtrl = TextEditingController(text: nomeProduto ?? 'Balde de Açaí 300g');
    final catTexto = categoriaProduto ?? 'Açaí';

    final mpPrecoCompraCtrl = TextEditingController(text: '90,00');
    final mpQtdCompradaCtrl = TextEditingController(text: '4200');
    final mpQtdUtilizadaCtrl = TextEditingController(text: '300');

    final List<dynamic> ingredientes = [
      {'nome': 'Açaí', 'qtd': '300 g', 'custo': 6.43},
      {'nome': 'Creme de Ninho', 'qtd': '50 g', 'custo': 1.20},
      {'nome': 'Morango', 'qtd': '50 g', 'custo': 1.00},
      {'nome': 'Granola', 'qtd': '30 g', 'custo': 0.45},
    ];

    final aluguelCtrl = TextEditingController(text: '900,00');
    final funcionariosCtrl = TextEditingController(text: '1600,00');
    final energiaCtrl = TextEditingController(text: '350,00');
    final aguaCtrl = TextEditingController(text: '50,00');
    final internetCtrl = TextEditingController(text: '80,00');
    final outrasFixasCtrl = TextEditingController(text: '120,00');
    final qtdMesCtrl = TextEditingController(text: '300');

    final taxaMaqCtrl = TextEditingController(text: '3,00');
    final taxaImpCtrl = TextEditingController(text: '6,00');
    final taxaIfoodCtrl = TextEditingController(text: '15,00');
    final taxaPerdasCtrl = TextEditingController(text: '5,00');
    final taxaOutrasCtrl = TextEditingController(text: '0,00');
    final taxaReservaCtrl = TextEditingController(text: '5,00');

    final List<dynamic> extras = [
      {'descricao': 'Embalagem', 'valor': 0.80},
      {'descricao': 'Colher', 'valor': 0.20},
      {'descricao': 'Etiqueta', 'valor': 0.10},
    ];

    final margemCtrl = TextEditingController(text: '20');

    final etapas = [
      '1. Matéria-Prima',
      '2. Composição',
      '3. Despesas Fixas',
      '4. Taxas Variáveis',
      '5. Extras',
      '6. Resultado',
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final mpPreco = _parse(mpPrecoCompraCtrl.text);
            final mpQtdComp = _parse(mpQtdCompradaCtrl.text);
            final mpQtdUso = _parse(mpQtdUtilizadaCtrl.text);
            final custoPorGrama = mpQtdComp > 0 ? mpPreco / mpQtdComp : 0.0;
            final custoMpCalc = custoPorGrama * mpQtdUso;

            final totalComposicao = ingredientes.isEmpty
                ? custoMpCalc
                : ingredientes.fold(0.0, (s, item) => s + (item['custo'] as double));

            final totalFixas = _parse(aluguelCtrl.text) +
                _parse(funcionariosCtrl.text) +
                _parse(energiaCtrl.text) +
                _parse(aguaCtrl.text) +
                _parse(internetCtrl.text) +
                _parse(outrasFixasCtrl.text);
            final qtdMes = _parse(qtdMesCtrl.text);
            final rateioFixo = qtdMes > 0 ? totalFixas / qtdMes : 0.0;

            final totalTaxasPerc = _parse(taxaMaqCtrl.text) +
                _parse(taxaImpCtrl.text) +
                _parse(taxaIfoodCtrl.text) +
                _parse(taxaPerdasCtrl.text) +
                _parse(taxaOutrasCtrl.text) +
                _parse(taxaReservaCtrl.text);

            final totalExtras = extras.fold(0.0, (s, item) => s + (item['valor'] as double));
            final margemPerc = _parse(margemCtrl.text);

            final custoBase = totalComposicao + totalExtras + rateioFixo;
            final divisor = 1.0 - ((totalTaxasPerc + margemPerc) / 100.0);
            final precoSugerido = divisor > 0.01 ? custoBase / divisor : custoBase * 2;
            final valorTaxas = precoSugerido * (totalTaxasPerc / 100.0);
            final custoTotal = custoBase + valorTaxas;
            final lucroEstimado = precoSugerido - custoTotal;
            final margemReal = precoSugerido > 0 ? (lucroEstimado / precoSugerido) * 100.0 : 0.0;

            Widget campo(TextEditingController c, String label, {String? prefix, String? suffix}) {
              return TextField(
                controller: c,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14),
                decoration: InputDecoration(
                  labelText: label,
                  labelStyle: TextStyle(color: textSecColor, fontSize: 12),
                  prefixText: prefix,
                  suffixText: suffix,
                  isDense: true,
                  filled: true,
                  fillColor: bgColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
                onChanged: (_) => setModalState(() {}),
              );
            }

            Widget conteudoEtapa() {
              if (etapa == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nomeCtrl,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: 'Produto',
                        labelStyle: TextStyle(color: textSecColor),
                        filled: true,
                        fillColor: bgColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: campo(mpPrecoCompraCtrl, 'Preço Compra', prefix: 'R\$ ')),
                        const SizedBox(width: 8),
                        Expanded(child: campo(mpQtdCompradaCtrl, 'Qtd Comprada (g/ml)')),
                        const SizedBox(width: 8),
                        Expanded(child: campo(mpQtdUtilizadaCtrl, 'Qtd Utilizada')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text('Custo por grama/un', style: TextStyle(color: textSecColor, fontSize: 11)),
                              Text('R\$ ${custoPorGrama.toStringAsFixed(5).replaceAll('.', ',')}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 15)),
                            ],
                          ),
                          Column(
                            children: [
                              Text('Custo da quantidade', style: TextStyle(color: textSecColor, fontSize: 11)),
                              Text('R\$ ${_fmt(custoMpCalc)}', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 18)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }

              if (etapa == 1) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: () {
                          final nC = TextEditingController();
                          final qC = TextEditingController();
                          final vC = TextEditingController();
                          showDialog(
                            context: ctx,
                            builder: (c2) => AlertDialog(
                              backgroundColor: cardColor,
                              title: Text('Novo Ingrediente', style: TextStyle(color: textColor)),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(controller: nC, style: TextStyle(color: textColor), decoration: const InputDecoration(labelText: 'Ingrediente')),
                                  TextField(controller: qC, style: TextStyle(color: textColor), decoration: const InputDecoration(labelText: 'Quantidade (ex: 50g)')),
                                  TextField(controller: vC, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: TextStyle(color: textColor), decoration: const InputDecoration(labelText: 'Custo (R\$)')),
                                ],
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c2), child: const Text('Cancelar')),
                                ElevatedButton(
                                  onPressed: () {
                                    if (nC.text.trim().isEmpty) return;
                                    setModalState(() {
                                      ingredientes.add({'nome': nC.text.trim(), 'qtd': qC.text.trim(), 'custo': _parse(vC.text)});
                                    });
                                    Navigator.pop(c2);
                                  },
                                  child: const Text('Adicionar'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Adicionar Ingrediente'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...ingredientes.asMap().entries.map((e) => ListTile(
                          dense: true,
                          title: Text(e.value['nome'], style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                          subtitle: Text(e.value['qtd'], style: TextStyle(color: textSecColor)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('R\$ ${_fmt(e.value['custo'])}', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                onPressed: () => setModalState(() => ingredientes.removeAt(e.key)),
                              ),
                            ],
                          ),
                        )),
                    const Divider(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('Total Composição: R\$ ${_fmt(totalComposicao)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900)),
                    ),
                  ],
                );
              }

              if (etapa == 2) {
                return Column(
                  children: [
                    Row(children: [Expanded(child: campo(aluguelCtrl, 'Aluguel', prefix: 'R\$ ')), const SizedBox(width: 8), Expanded(child: campo(funcionariosCtrl, 'Funcionários', prefix: 'R\$ '))]),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: campo(energiaCtrl, 'Energia', prefix: 'R\$ ')), const SizedBox(width: 8), Expanded(child: campo(aguaCtrl, 'Água', prefix: 'R\$ '))]),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: campo(internetCtrl, 'Internet', prefix: 'R\$ ')), const SizedBox(width: 8), Expanded(child: campo(outrasFixasCtrl, 'Outras Fixas', prefix: 'R\$ '))]),
                    const SizedBox(height: 8),
                    campo(qtdMesCtrl, 'Quantidade de Produtos Vendidos/Mês'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Fixas: R\$ ${_fmt(totalFixas)}', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                          Text('Rateio/Un: R\$ ${_fmt(rateioFixo)}', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ],
                );
              }

              if (etapa == 3) {
                return Column(
                  children: [
                    Row(children: [Expanded(child: campo(taxaMaqCtrl, 'Maquininha', suffix: '%')), const SizedBox(width: 8), Expanded(child: campo(taxaImpCtrl, 'Impostos', suffix: '%'))]),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: campo(taxaIfoodCtrl, 'iFood / App', suffix: '%')), const SizedBox(width: 8), Expanded(child: campo(taxaPerdasCtrl, 'Perdas', suffix: '%'))]),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: campo(taxaOutrasCtrl, 'Outras', suffix: '%')), const SizedBox(width: 8), Expanded(child: campo(taxaReservaCtrl, 'Reserva', suffix: '%'))]),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: accentColor.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                      child: Text('Total Taxas Variáveis: ${_fmt(totalTaxasPerc)}%', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900)),
                    ),
                  ],
                );
              }

              if (etapa == 4) {
                return Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: () {
                          final dC = TextEditingController();
                          final vC = TextEditingController();
                          showDialog(
                            context: ctx,
                            builder: (c2) => AlertDialog(
                              backgroundColor: cardColor,
                              title: Text('Nova Despesa Extra', style: TextStyle(color: textColor)),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(controller: dC, style: TextStyle(color: textColor), decoration: const InputDecoration(labelText: 'Descrição')),
                                  TextField(controller: vC, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: TextStyle(color: textColor), decoration: const InputDecoration(labelText: 'Valor (R\$)')),
                                ],
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c2), child: const Text('Cancelar')),
                                ElevatedButton(
                                  onPressed: () {
                                    if (dC.text.trim().isEmpty) return;
                                    setModalState(() {
                                      extras.add({'descricao': dC.text.trim(), 'valor': _parse(vC.text)});
                                    });
                                    Navigator.pop(c2);
                                  },
                                  child: const Text('Adicionar'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Adicionar Despesa'),
                      ),
                    ),
                    ...extras.asMap().entries.map((e) => ListTile(
                          dense: true,
                          title: Text(e.value['descricao'], style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('R\$ ${_fmt(e.value['valor'])}', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                onPressed: () => setModalState(() => extras.removeAt(e.key)),
                              ),
                            ],
                          ),
                        )),
                    const Divider(),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('Total Extras: R\$ ${_fmt(totalExtras)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900)),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  SizedBox(width: 220, child: campo(margemCtrl, 'Margem de Lucro Desejada', suffix: '%')),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.green[700], borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      children: [
                        const Text('PREÇO SUGERIDO', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
                        Text('R\$ ${_fmt(precoSugerido)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 32)),
                        Text('Lucro Estimado: R\$ ${_fmt(lucroEstimado)} • Margem Real: ${_fmt(margemReal)}%', style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      children: [
                        _linhaResumoModal('Matéria-Prima / Composição', totalComposicao),
                        _linhaResumoModal('Embalagem e Extras', totalExtras),
                        _linhaResumoModal('Despesa Fixa (Rateio)', rateioFixo),
                        _linhaResumoModal('Taxas Variáveis (${_fmt(totalTaxasPerc)}%)', valorTaxas),
                        const Divider(),
                        _linhaResumoModal('Custo Total', custoTotal, destaque: true),
                      ],
                    ),
                  ),
                ],
              );
            }

            return Dialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              insetPadding: const EdgeInsets.all(16),
              child: Container(
                width: 680,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Calculadora Completa — ${nomeCtrl.text}',
                            style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 17),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(icon: Icon(Icons.close, color: textSecColor), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: etapas.length,
                        itemBuilder: (_, idx) {
                          final ativa = etapa == idx;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(etapas[idx], style: TextStyle(color: ativa ? Colors.white : textColor, fontSize: 11, fontWeight: FontWeight.bold)),
                              selected: ativa,
                              selectedColor: accentColor,
                              backgroundColor: bgColor,
                              onSelected: (_) => setModalState(() => etapa = idx),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 360),
                      child: SingleChildScrollView(child: conteudoEtapa()),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (etapa > 0)
                          TextButton.icon(
                            onPressed: () => setModalState(() => etapa--),
                            icon: const Icon(Icons.arrow_back, size: 16),
                            label: const Text('Voltar'),
                          )
                        else
                          const SizedBox.shrink(),
                        Row(
                          children: [
                            if (etapa == etapas.length - 1) ...[
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: accentColor, foregroundColor: Colors.white),
                                onPressed: () async {
                                  final pdf = pw.Document();
                                  pdf.addPage(
                                    pw.Page(
                                      pageFormat: PdfPageFormat.a4,
                                      margin: const pw.EdgeInsets.all(28),
                                      build: (_) => pw.Column(
                                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                                        children: [
                                          pw.Text('RELATÓRIO DE PRECIFICAÇÃO - ${_nomeEmpresa.toUpperCase()}', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                                          pw.SizedBox(height: 8),
                                          pw.Text('Produto: ${nomeCtrl.text} ($catTexto)'),
                                          pw.Divider(),
                                          pw.Text('Composição: R\$ ${_fmt(totalComposicao)}'),
                                          pw.Text('Extras: R\$ ${_fmt(totalExtras)}'),
                                          pw.Text('Rateio Fixo: R\$ ${_fmt(rateioFixo)}'),
                                          pw.Text('Taxas Variáveis (${_fmt(totalTaxasPerc)}%): R\$ ${_fmt(valorTaxas)}'),
                                          pw.Text('Custo Total: R\$ ${_fmt(custoTotal)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                                          pw.Divider(),
                                          pw.Text('PREÇO SUGERIDO: R\$ ${_fmt(precoSugerido)}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                                          pw.Text('Lucro Estimado: R\$ ${_fmt(lucroEstimado)} (Margem Real: ${_fmt(margemReal)}%)'),
                                        ],
                                      ),
                                    ),
                                  );
                                  await Printing.sharePdf(bytes: await pdf.save(), filename: 'Precificacao_${nomeCtrl.text.replaceAll(' ', '_')}.pdf');
                                },
                                icon: const Icon(Icons.print, size: 16),
                                label: const Text('PDF'),
                              ),
                              const SizedBox(width: 8),
                              if (produtoId != null)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                  onPressed: () {
                                    final formatado = _fmt(precoSugerido);
                                    _precoControllers[produtoId]?.text = formatado;
                                    _marcarAlteracao(produtoId, formatado);
                                    Navigator.pop(ctx);
                                    _mostrarMsg('Preço sugerido aplicado na lista! Clique em "Salvar Alterações".', Colors.green);
                                  },
                                  icon: const Icon(Icons.check, size: 16),
                                  label: const Text('Aplicar na Lista'),
                                ),
                            ] else
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFD700), foregroundColor: Colors.black),
                                onPressed: () => setModalState(() => etapa++),
                                icon: const Icon(Icons.arrow_forward, size: 16),
                                label: const Text('Próximo', style: TextStyle(fontWeight: FontWeight.w900)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _linhaResumoModal(String label, double val, {bool destaque = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: destaque ? textColor : textSecColor, fontWeight: destaque ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
          Text('R\$ ${_fmt(val)}', style: TextStyle(color: destaque ? accentColor : textColor, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  void _aplicarReajusteEmMassa() {
    final valor = _parse(_valorReajusteController.text);
    if (valor <= 0) {
      _mostrarMsg('Digite um valor válido para o reajuste!', Colors.redAccent);
      return;
    }

    final alvos = _produtosFiltrados;
    if (alvos.isEmpty) {
      _mostrarMsg('Nenhum produto na lista para reajustar.', Colors.orange);
      return;
    }

    setState(() {
      for (var p in alvos) {
        final id = _getId(p);
        final ctrl = _precoControllers[id];
        if (ctrl == null) continue;

        double atual = double.tryParse(ctrl.text.replaceAll(',', '.')) ?? (_precosOriginais[id] ?? 0.0);
        double novo = atual;

        if (_tipoCalculo == 'percentual') {
          final fator = valor / 100.0;
          novo = _tipoOperacao == 'aumentar' ? atual * (1 + fator) : atual * (1 - fator);
        } else {
          novo = _tipoOperacao == 'aumentar' ? atual + valor : atual - valor;
        }

        if (novo < 0) novo = 0.0;

        ctrl.text = _fmt(novo);
        final original = _precosOriginais[id] ?? 0.0;
        if ((novo - original).abs() > 0.001) {
          _produtosAlterados.add(id);
        } else {
          _produtosAlterados.remove(id);
        }
      }
    });

    _mostrarMsg(
      'Reajuste aplicado em ${alvos.length} produto(s). Clique em "Salvar Alterações" para confirmar!',
      Colors.blueAccent,
    );
  }

  Future<void> _salvarAlteracoes() async {
    if (_produtosAlterados.isEmpty) {
      _mostrarMsg('Nenhum preço foi alterado.', Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    int salvos = 0;
    int erros = 0;

    for (var p in _todosProdutos) {
      final id = _getId(p);
      if (!_produtosAlterados.contains(id)) continue;

      final texto = _precoControllers[id]?.text.replaceAll(',', '.') ?? '';
      final novoPreco = double.tryParse(texto);
      if (novoPreco == null || novoPreco < 0) {
        erros++;
        continue;
      }

      final dadosAtualizados = Map<String, dynamic>.from(p);
      dadosAtualizados['price'] = double.parse(novoPreco.toStringAsFixed(2));

      try {
        await _produtoService.editarProduto(id, dadosAtualizados);
        p['price'] = dadosAtualizados['price'];
        _precosOriginais[id] = dadosAtualizados['price'];
        salvos++;
      } catch (_) {
        erros++;
      }
    }

    if (mounted) {
      setState(() {
        _isSaving = false;
        _produtosAlterados.clear();
      });

      if (erros == 0) {
        _mostrarMsg('$salvos produto(s) atualizado(s) com sucesso!', Colors.green);
      } else {
        _mostrarMsg('$salvos atualizado(s) e $erros com erro.', Colors.orange);
      }
    }
  }

  void _mostrarMsg(String msg, Color cor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: cor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final filtrados = _produtosFiltrados;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isDarkMode
                        ? [const Color(0xFF1E1E2C), const Color(0xFF2A2D3E)]
                        : [accentColor, accentColor.withOpacity(0.85)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  border: Border(bottom: BorderSide(color: accentColor.withOpacity(0.5), width: 2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                          onPressed: () {
                            context.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
                          },
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            image: DecorationImage(image: _obterLogoProvider(), fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PRECIFICAÇÃO',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: isMobile ? 14 : 18, letterSpacing: 1.2),
                            ),
                            const Text(
                              'CALCULE POR CUSTO OU REAJUSTE EM MASSA',
                              style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (!isMobile)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD700),
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () => _abrirCalculadoraCompleta(),
                            icon: const Icon(Icons.analytics_outlined, size: 18),
                            label: const Text('CALCULADORA COMPLETA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                          )
                        else
                          IconButton(
                            icon: const Icon(Icons.analytics_outlined, color: Color(0xFFFFD700)),
                            tooltip: 'Calculadora Completa',
                            onPressed: () => _abrirCalculadoraCompleta(),
                          ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.calculate, color: Colors.white),
                          tooltip: 'Calculadora Rápida',
                          onPressed: () => _abrirCalculadoraCusto(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          tooltip: 'Recarregar',
                          onPressed: _isSaving ? null : _carregarProdutos,
                        ),
                        IconButton(
                          icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
                          tooltip: 'Alternar Tema',
                          onPressed: () => setState(() => _isDarkMode = !_isDarkMode),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              Expanded(
                child: _isLoading
                    ? Center(child: CircularProgressIndicator(color: accentColor))
                    : Padding(
                        padding: EdgeInsets.all(isMobile ? 12 : 24),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: _isDarkMode ? Colors.white10 : Colors.grey[300]!),
                              ),
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  SizedBox(
                                    width: isMobile ? double.infinity : 230,
                                    child: TextField(
                                      controller: _buscaController,
                                      style: TextStyle(color: textColor),
                                      decoration: InputDecoration(
                                        labelText: 'Buscar produto',
                                        labelStyle: TextStyle(color: textSecColor),
                                        prefixIcon: Icon(Icons.search, color: accentColor),
                                        isDense: true,
                                        filled: true,
                                        fillColor: bgColor,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                      ),
                                      onChanged: (v) => setState(() => _termoBusca = v.trim()),
                                    ),
                                  ),
                                  SizedBox(
                                    width: isMobile ? double.infinity : 200,
                                    child: DropdownButtonFormField<String>(
                                      value: _categoriaSelecionada,
                                      dropdownColor: cardColor,
                                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        labelText: 'Categoria',
                                        labelStyle: TextStyle(color: textSecColor),
                                        isDense: true,
                                        filled: true,
                                        fillColor: bgColor,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                      ),
                                      items: _categorias.map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis))).toList(),
                                      onChanged: (v) => setState(() => _categoriaSelecionada = v ?? 'Todas'),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 145,
                                    child: DropdownButtonFormField<String>(
                                      value: _tipoOperacao,
                                      dropdownColor: cardColor,
                                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        labelText: 'Ação',
                                        labelStyle: TextStyle(color: textSecColor),
                                        isDense: true,
                                        filled: true,
                                        fillColor: bgColor,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: 'aumentar', child: Text('Aumentar (+)')),
                                        DropdownMenuItem(value: 'diminuir', child: Text('Diminuir (-)')),
                                      ],
                                      onChanged: (v) => setState(() => _tipoOperacao = v ?? 'aumentar'),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: DropdownButtonFormField<String>(
                                      value: _tipoCalculo,
                                      dropdownColor: cardColor,
                                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        labelText: 'Tipo',
                                        labelStyle: TextStyle(color: textSecColor),
                                        isDense: true,
                                        filled: true,
                                        fillColor: bgColor,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: 'percentual', child: Text('%')),
                                        DropdownMenuItem(value: 'fixo', child: Text('R\$')),
                                      ],
                                      onChanged: (v) => setState(() => _tipoCalculo = v ?? 'percentual'),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 120,
                                    child: TextField(
                                      controller: _valorReajusteController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                                      decoration: InputDecoration(
                                        labelText: _tipoCalculo == 'percentual' ? 'Valor (%)' : 'Valor (R\$)',
                                        labelStyle: TextStyle(color: textSecColor),
                                        isDense: true,
                                        filled: true,
                                        fillColor: bgColor,
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                      ),
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: accentColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: _isSaving ? null : _aplicarReajusteEmMassa,
                                    icon: const Icon(Icons.auto_fix_high, size: 18),
                                    label: const Text('APLICAR NA LISTA', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cardColor,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _isDarkMode ? Colors.white10 : Colors.grey[300]!),
                                ),
                                child: filtrados.isEmpty
                                    ? Center(child: Text('Nenhum produto encontrado.', style: TextStyle(color: textSecColor)))
                                    : ListView.separated(
                                        padding: const EdgeInsets.all(12),
                                        itemCount: filtrados.length,
                                        separatorBuilder: (_, __) => Divider(color: _isDarkMode ? Colors.white10 : Colors.grey[200]),
                                        itemBuilder: (context, index) {
                                          final p = filtrados[index];
                                          final id = _getId(p);
                                          final nome = (p['name'] ?? p['Name'] ?? 'Sem nome').toString();
                                          final cat = (p['category'] ?? p['Category'] ?? '').toString();
                                          final original = _precosOriginais[id] ?? 0.0;
                                          final alterado = _produtosAlterados.contains(id);
                                          final imgUrl = (p['image_url'] ?? p['ImageURL'] ?? '').toString();
                                          final fotos = imgUrl.split('|||').where((s) => s.isNotEmpty).toList();

                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: alterado ? Colors.green.withOpacity(0.1) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(10),
                                              border: alterado ? Border.all(color: Colors.green.withOpacity(0.5)) : null,
                                            ),
                                            child: Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius: BorderRadius.circular(8),
                                                  child: SizedBox(
                                                    width: 44,
                                                    height: 44,
                                                    child: fotos.isEmpty || fotos.first == 'null'
                                                        ? Container(color: bgColor, child: Icon(Icons.fastfood, color: textSecColor, size: 20))
                                                        : (fotos.first.startsWith('data:image')
                                                            ? Image.memory(base64Decode(fotos.first.split(',')[1]), fit: BoxFit.cover)
                                                            : Image.network(fotos.first, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(Icons.image, color: textSecColor))),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(nome, style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 14)),
                                                      Text(
                                                        '$cat • Atual: R\$ ${_fmt(original)}',
                                                        style: TextStyle(color: textSecColor, fontSize: 12),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  icon: Icon(Icons.calculate_outlined, color: accentColor),
                                                  tooltip: 'Cálculo Rápido',
                                                  onPressed: () => _abrirCalculadoraCusto(produtoId: id, nomeProduto: nome),
                                                ),
                                                IconButton(
                                                  icon: const Icon(Icons.analytics_outlined, color: Color(0xFFFFD700)),
                                                  tooltip: 'Calculadora Completa (Custos + Rateio)',
                                                  onPressed: () => _abrirCalculadoraCompleta(produtoId: id, nomeProduto: nome, categoriaProduto: cat),
                                                ),
                                                const SizedBox(width: 6),
                                                SizedBox(
                                                  width: 130,
                                                  child: TextField(
                                                    controller: _precoControllers[id],
                                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                                    textAlign: TextAlign.right,
                                                    style: TextStyle(
                                                      color: alterado ? Colors.greenAccent : textColor,
                                                      fontWeight: FontWeight.w900,
                                                      fontSize: 15,
                                                    ),
                                                    decoration: InputDecoration(
                                                      prefixText: 'R\$ ',
                                                      prefixStyle: TextStyle(color: textSecColor, fontWeight: FontWeight.bold),
                                                      isDense: true,
                                                      filled: true,
                                                      fillColor: bgColor,
                                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: accentColor, width: 2)),
                                                    ),
                                                    onChanged: (v) => _marcarAlteracao(id, v),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${_produtosAlterados.length} produto(s) com preço alterado',
                                  style: TextStyle(
                                    color: _produtosAlterados.isNotEmpty ? Colors.greenAccent : textSecColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: (_isSaving || _produtosAlterados.isEmpty) ? null : _salvarAlteracoes,
                                  icon: _isSaving
                                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                      : const Icon(Icons.save),
                                  label: Text(
                                    _isSaving ? 'SALVANDO...' : 'SALVAR ALTERAÇÕES',
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
          Positioned(
            bottom: 92,
            right: 24,
            child: GestureDetector(
              onTap: _mostrarMensagemMascote,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: _buildMascoteImage(64),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}