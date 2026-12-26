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

  final List<dynamic> _calculosSalvos = [];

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

  static const Color _calcBg = Color(0xFF0C0220);
  static const Color _calcPanel = Color(0xFF1D0743);
  static const Color _calcCard = Color(0xFF2A0C5C);
  static const Color _calcBorder = Color(0xFF7B2FD6);
  static const Color _calcNeon = Color(0xFF9B0CFF);
  static const Color _calcYellow = Color(0xFFFFD21A);
  static const Color _calcMuted = Color(0xFFCDB8EE);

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
                          "• Usar a Calculadora Completa em 6 etapas (Ingredientes, Despesas Fixas, Taxas, Outros Custos e Resultado)\n\n"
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

  double _parse(String v) {
    String s = v.replaceAll(RegExp(r'[^\d.,]'), '');
    if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(s.trim()) ?? 0.0;
  }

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
    bool vendoListaSalvos = false;
    String mensagemStatus = '';
    int? produtoAlvoId = produtoId;

    Map<String, dynamic> criarNovoEstado({String? nomeInit}) {
      return {
        'produtoId': produtoAlvoId,
        'nome': nomeInit ?? 'Açaí 400g',
        'un': 'Gramas (g)',
        'ing': [
          {'n': 'Açaí', 'p': '90,00', 'c': '4200', 'u': '150'},
        ],
        'vendas': '300',
        'energia': '120,00',
        'aluguel': '0,00',
        'internet': '99,90',
        'fixas': '0,00',
        'plat': '12',
        'maq': '2,5',
        'emb': '1,50',
        'var': '0,00',
        'mkt': '5,00',
        'man': '3,00',
        'adm': '2,00',
        'outros': '0,00',
        'margem': '80',
        'extras': <dynamic>[],
      };
    }

    Map<String, dynamic> dados = criarNovoEstado(nomeInit: nomeProduto);

    final existente = _calculosSalvos.where((x) {
      if (produtoId != null && x['produtoId'] == produtoId) return true;
      if (nomeProduto != null && x['nome'].toString().toLowerCase() == nomeProduto.toLowerCase()) return true;
      return false;
    }).toList();

    if (existente.isNotEmpty) {
      dados = jsonDecode(jsonEncode(existente.first['dados']));
    }

    final nomeCtrl = TextEditingController(text: dados['nome']);
    final vendasCtrl = TextEditingController(text: dados['vendas']);
    final energiaCtrl = TextEditingController(text: dados['energia']);
    final aluguelCtrl = TextEditingController(text: dados['aluguel']);
    final internetCtrl = TextEditingController(text: dados['internet']);
    final fixasCtrl = TextEditingController(text: dados['fixas']);
    final platCtrl = TextEditingController(text: dados['plat']);
    final maqCtrl = TextEditingController(text: dados['maq']);
    final embCtrl = TextEditingController(text: dados['emb']);
    final varCtrl = TextEditingController(text: dados['var']);
    final mktCtrl = TextEditingController(text: dados['mkt']);
    final manCtrl = TextEditingController(text: dados['man']);
    final admCtrl = TextEditingController(text: dados['adm']);
    final outrosCtrl = TextEditingController(text: dados['outros']);
    final margemCtrl = TextEditingController(text: dados['margem']);

    void sincronizarControllers() {
      nomeCtrl.text = dados['nome'] ?? '';
      vendasCtrl.text = dados['vendas'] ?? '300';
      energiaCtrl.text = dados['energia'] ?? '0,00';
      aluguelCtrl.text = dados['aluguel'] ?? '0,00';
      internetCtrl.text = dados['internet'] ?? '0,00';
      fixasCtrl.text = dados['fixas'] ?? '0,00';
      platCtrl.text = dados['plat'] ?? '0';
      maqCtrl.text = dados['maq'] ?? '0';
      embCtrl.text = dados['emb'] ?? '0,00';
      varCtrl.text = dados['var'] ?? '0,00';
      mktCtrl.text = dados['mkt'] ?? '0,00';
      manCtrl.text = dados['man'] ?? '0,00';
      admCtrl.text = dados['adm'] ?? '0,00';
      outrosCtrl.text = dados['outros'] ?? '0,00';
      margemCtrl.text = dados['margem'] ?? '80';
    }

    final etapasLabels = [
      'Produto',
      'Ingredientes',
      'Despesas Fixas',
      'Taxas e Variáveis',
      'Outros Custos',
      'Resultado',
    ];

    final unidadesOpcoes = [
      {'label': 'Unidade', 'icon': Icons.inventory_2_outlined},
      {'label': 'Quilo (kg)', 'icon': Icons.shopping_bag_outlined},
      {'label': 'Gramas (g)', 'icon': Icons.scale_outlined},
      {'label': 'Litro (L)', 'icon': Icons.water_drop_outlined},
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final screenW = MediaQuery.of(ctx).size.width;
            final bool isCompact = screenW < 760;

            double custoIngrediente(dynamic item) {
              final p = _parse((item['p'] ?? '').toString());
              final c = _parse((item['c'] ?? '').toString());
              final u = _parse((item['u'] ?? '').toString());
              return c > 0 ? (p / c) * u : 0.0;
            }

            double custoUnitarioIng(dynamic item) {
              final p = _parse((item['p'] ?? '').toString());
              final c = _parse((item['c'] ?? '').toString());
              return c > 0 ? (p / c) : 0.0;
            }

            final List<dynamic> ingredientes = dados['ing'] as List<dynamic>;
            final List<dynamic> extras = dados['extras'] as List<dynamic>;

            final double totalIng = ingredientes.fold(0.0, (s, item) => s + custoIngrediente(item));
            final double vendasMes = _parse(vendasCtrl.text);

            double totalMes = _parse(energiaCtrl.text) +
                _parse(aluguelCtrl.text) +
                _parse(internetCtrl.text) +
                _parse(fixasCtrl.text) +
                _parse(mktCtrl.text) +
                _parse(manCtrl.text) +
                _parse(admCtrl.text) +
                _parse(outrosCtrl.text);

            for (var ex in extras) {
              if (ex['g'] != 'v') {
                totalMes += _parse((ex['v'] ?? '').toString());
              }
            }

            double extrasVarFixo = 0.0;
            double extrasVarPct = 0.0;
            for (var ex in extras) {
              if (ex['g'] == 'v') {
                if (ex['pct'] == true) {
                  extrasVarPct += _parse((ex['v'] ?? '').toString());
                } else {
                  extrasVarFixo += _parse((ex['v'] ?? '').toString());
                }
              }
            }

            final double rateioMensal = vendasMes > 0 ? totalMes / vendasMes : 0.0;
            final double custoTotal = totalIng + _parse(embCtrl.text) + _parse(varCtrl.text) + extrasVarFixo + rateioMensal;
            final double taxaPerc = (_parse(platCtrl.text) + _parse(maqCtrl.text) + extrasVarPct) / 100.0;
            final double margemPerc = _parse(margemCtrl.text);
            final double lucroValor = custoTotal * (margemPerc / 100.0);

            String erroCalc = '';
            if (totalMes > 0 && vendasMes <= 0) {
              erroCalc = 'Informe quantas unidades você vende por mês (Etapa 3).';
            } else if (taxaPerc >= 1.0) {
              erroCalc = 'As taxas somam 100% ou mais. Reduza na Etapa 4.';
            }

            final double precoSugerido = erroCalc.isNotEmpty ? 0.0 : (custoTotal + lucroValor) / (1.0 - taxaPerc);
            final double valorTaxas = precoSugerido * taxaPerc;

            void salvarSnapshotNaLista({bool aplicarNoProduto = false}) {
              final nomeLimpo = nomeCtrl.text.trim();
              if (nomeLimpo.isEmpty) {
                setModalState(() {
                  etapa = 0;
                  vendoListaSalvos = false;
                  mensagemStatus = 'Digite o nome do produto na Etapa 1.';
                });
                return;
              }
              if (erroCalc.isNotEmpty) {
                setModalState(() => mensagemStatus = erroCalc);
                return;
              }

              dados['nome'] = nomeLimpo;
              dados['vendas'] = vendasCtrl.text;
              dados['energia'] = energiaCtrl.text;
              dados['aluguel'] = aluguelCtrl.text;
              dados['internet'] = internetCtrl.text;
              dados['fixas'] = fixasCtrl.text;
              dados['plat'] = platCtrl.text;
              dados['maq'] = maqCtrl.text;
              dados['emb'] = embCtrl.text;
              dados['var'] = varCtrl.text;
              dados['mkt'] = mktCtrl.text;
              dados['man'] = manCtrl.text;
              dados['adm'] = admCtrl.text;
              dados['outros'] = outrosCtrl.text;
              dados['margem'] = margemCtrl.text;

              final copia = jsonDecode(jsonEncode(dados));
              _calculosSalvos.removeWhere((x) => x['nome'].toString().toLowerCase() == nomeLimpo.toLowerCase());
              _calculosSalvos.insert(0, {
                'produtoId': produtoAlvoId,
                'nome': nomeLimpo,
                'custo': custoTotal,
                'preco': precoSugerido,
                'lucro': lucroValor,
                'margem': margemPerc,
                'dados': copia,
              });

              int? idMatch = produtoAlvoId;
              if (idMatch == null) {
                for (var p in _todosProdutos) {
                  final pNome = (p['name'] ?? p['Name'] ?? '').toString().trim().toLowerCase();
                  if (pNome == nomeLimpo.toLowerCase()) {
                    idMatch = _getId(p);
                    break;
                  }
                }
              }

              if (aplicarNoProduto && idMatch != null && _precoControllers.containsKey(idMatch)) {
                final formatado = _fmt(precoSugerido);
                _precoControllers[idMatch]?.text = formatado;
                _marcarAlteracao(idMatch, formatado);
                setModalState(() {
                  mensagemStatus = '✓ $nomeLimpo salvo e aplicado na lista por R\$ $formatado!';
                });
                _mostrarMsg('Preço de "$nomeLimpo" aplicado na lista! Clique em "Salvar Alterações".', Colors.green);
              } else {
                setModalState(() {
                  mensagemStatus = '✓ $nomeLimpo salvo na lista de cálculos: R\$ ${_fmt(precoSugerido)}';
                });
              }
            }

            Widget linhaInput(IconData icone, String label, TextEditingController ctrl, {String? prefix, String? suffix, Color? iconColor}) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _calcCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _calcBorder, width: 1.3),
                ),
                child: Row(
                  children: [
                    Icon(icone, color: iconColor ?? Colors.white, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: isCompact ? 115 : 140,
                      child: TextField(
                        controller: ctrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                        decoration: InputDecoration(
                          prefixText: prefix,
                          prefixStyle: const TextStyle(color: _calcMuted, fontWeight: FontWeight.bold),
                          suffixText: suffix,
                          suffixStyle: const TextStyle(color: _calcYellow, fontWeight: FontWeight.bold),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          filled: true,
                          fillColor: _calcPanel,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFA98AD8)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: _calcYellow, width: 2),
                          ),
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget blocoExtras(String grupo, String tituloBotao) {
              final itensGrupo = <int>[];
              for (int i = 0; i < extras.length; i++) {
                if (extras[i]['g'] == grupo) itensGrupo.add(i);
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...itensGrupo.map((idx) {
                    final ex = extras[idx];
                    final isPct = ex['pct'] == true;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _calcCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _calcBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  initialValue: (ex['n'] ?? '').toString(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: 'Nome da despesa',
                                    hintStyle: const TextStyle(color: _calcMuted, fontSize: 12),
                                    isDense: true,
                                    filled: true,
                                    fillColor: _calcPanel,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => ex['n'] = v,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  initialValue: (ex['v'] ?? '').toString(),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: InputDecoration(
                                    prefixText: isPct ? null : 'R\$ ',
                                    suffixText: isPct ? '%' : null,
                                    isDense: true,
                                    filled: true,
                                    fillColor: _calcPanel,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => setModalState(() => ex['v'] = v),
                                ),
                              ),
                              if (grupo == 'v')
                                IconButton(
                                  tooltip: isPct ? 'Trocar para R\$' : 'Trocar para %',
                                  icon: Icon(isPct ? Icons.percent : Icons.attach_money, color: _calcYellow, size: 20),
                                  onPressed: () => setModalState(() => ex['pct'] = !isPct),
                                ),
                              IconButton(
                                tooltip: 'Remover',
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                onPressed: () => setModalState(() => extras.removeAt(idx)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _calcYellow,
                        side: const BorderSide(color: _calcBorder, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setModalState(() {
                          extras.add({'g': grupo, 'n': '', 'v': '0,00', 'pct': false});
                        });
                      },
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: Text('Adicionar $tituloBotao', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                    ),
                  ),
                ],
              );
            }

            Widget caixaDica(String texto) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: _calcCard.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _calcBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb, color: _calcYellow, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        texto,
                        style: const TextStyle(color: _calcMuted, fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget cabecalhoEtapa(IconData icone, String parte1, String parteAmarela, String subtitulo) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [_calcNeon, Color(0xFF6B1BFF)]),
                        boxShadow: [BoxShadow(color: _calcNeon.withOpacity(0.55), blurRadius: 14)],
                      ),
                      child: Icon(icone, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(fontSize: isCompact ? 18 : 22, fontWeight: FontWeight.w900, color: Colors.white),
                              children: [
                                TextSpan(text: '$parte1 '),
                                TextSpan(text: parteAmarela, style: const TextStyle(color: _calcYellow)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(subtitulo, style: const TextStyle(color: _calcMuted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget cardArteLateral() {
              IconData bigIcon;
              String tituloArte;
              String subArte;
              switch (etapa) {
                case 0:
                  bigIcon = Icons.icecream;
                  tituloArte = nomeCtrl.text.trim().isEmpty ? 'Açaí 400g' : nomeCtrl.text.trim();
                  subArte = dados['un'] ?? 'Gramas (g)';
                  break;
                case 1:
                  bigIcon = Icons.blender_outlined;
                  tituloArte = '${ingredientes.length} Ingrediente(s)';
                  subArte = 'Custo: R\$ ${_fmt(totalIng)}';
                  break;
                case 2:
                  bigIcon = Icons.home_work_outlined;
                  tituloArte = 'Despesas Fixas';
                  subArte = 'Rateio: R\$ ${_fmt(rateioMensal)}/un';
                  break;
                case 3:
                  bigIcon = Icons.settings_suggest_outlined;
                  tituloArte = 'Taxas e Variáveis';
                  subArte = 'Taxas: ${(taxaPerc * 100).toStringAsFixed(1)}%';
                  break;
                case 4:
                  bigIcon = Icons.monetization_on_outlined;
                  tituloArte = 'Outros Custos';
                  subArte = 'Total Mês: R\$ ${_fmt(totalMes)}';
                  break;
                default:
                  bigIcon = Icons.emoji_events_outlined;
                  tituloArte = 'R\$ ${_fmt(precoSugerido)}';
                  subArte = 'Lucro: ${margemPerc.toStringAsFixed(0)}%';
              }

              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3A0C7D), Color(0xFF1A053B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _calcBorder, width: 1.5),
                  boxShadow: [BoxShadow(color: _calcNeon.withOpacity(0.25), blurRadius: 18)],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [_calcNeon, Color(0xFFE040FB)]),
                        boxShadow: [BoxShadow(color: _calcNeon.withOpacity(0.6), blurRadius: 24, spreadRadius: 2)],
                      ),
                      child: Icon(bigIcon, color: _calcYellow, size: 50),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tituloArte,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _calcBg.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _calcYellow.withOpacity(0.5)),
                      ),
                      child: Text(
                        subArte,
                        style: const TextStyle(color: _calcYellow, fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Custo Unitário: R\$ ${_fmt(custoTotal)}',
                      style: const TextStyle(color: _calcMuted, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              );
            }

            Widget conteudoEtapaAtual() {
              if (vendoListaSalvos) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.list_alt, 'Lista de', 'Produtos Salvos', 'Toque em um produto para editar ou aplicar na lista principal:'),
                    if (_calculosSalvos.isEmpty)
                      caixaDica('Nenhum produto salvo ainda. Preencha as etapas e toque em "Aplicar na Lista" ou "Salvar e Finalizar".')
                    else
                      ..._calculosSalvos.asMap().entries.map((entry) {
                        final item = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _calcCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _calcBorder),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item['nome'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Custo: R\$ ${_fmt((item['custo'] as double))} • Margem: ${(item['margem'] as double).toStringAsFixed(0)}%',
                                      style: const TextStyle(color: _calcMuted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'R\$ ${_fmt((item['preco'] as double))}',
                                    style: const TextStyle(color: _calcYellow, fontWeight: FontWeight.w900, fontSize: 18),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () {
                                          setModalState(() {
                                            dados = jsonDecode(jsonEncode(item['dados']));
                                            produtoAlvoId = item['produtoId'];
                                            sincronizarControllers();
                                            vendoListaSalvos = false;
                                            etapa = 0;
                                          });
                                        },
                                        child: const Text('Editar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                                        onPressed: () => setModalState(() => _calculosSalvos.removeAt(entry.key)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _calcNeon,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setModalState(() {
                          produtoAlvoId = null;
                          dados = criarNovoEstado(nomeInit: '');
                          sincronizarControllers();
                          vendoListaSalvos = false;
                          etapa = 0;
                        });
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Cadastrar Novo Produto', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                );
              }

              if (etapa == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.inventory_2_outlined, '1. Identificação do', 'Produto', 'Informe o nome do seu produto e escolha a unidade:'),
                    const Text('Nome do Produto', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nomeCtrl,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Ex.: Açaí 400g, Sorvete, Bolo...',
                        hintStyle: const TextStyle(color: _calcMuted),
                        suffixIcon: const Icon(Icons.edit, color: _calcMuted, size: 18),
                        filled: true,
                        fillColor: _calcCard,
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _calcBorder, width: 1.5)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _calcYellow, width: 2)),
                      ),
                      onChanged: (v) => setModalState(() => dados['nome'] = v),
                    ),
                    const SizedBox(height: 16),
                    const Text('Unidade de Medida', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: unidadesOpcoes.map((u) {
                        final label = u['label'] as String;
                        final icone = u['icon'] as IconData;
                        final sel = dados['un'] == label;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setModalState(() => dados['un'] = label),
                          child: Container(
                            width: isCompact ? 135 : 122,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                            decoration: BoxDecoration(
                              color: sel ? _calcNeon : _calcCard,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: sel ? _calcYellow : _calcBorder, width: sel ? 2 : 1.3),
                              boxShadow: sel ? [BoxShadow(color: _calcNeon.withOpacity(0.5), blurRadius: 12)] : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(icone, color: Colors.white, size: 18),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    label,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    caixaDica('Escolha a unidade correta para calcular o custo com precisão.'),
                  ],
                );
              }

              if (etapa == 1) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.restaurant_menu, '2. Ingredientes:', nomeCtrl.text.isEmpty ? 'Produto' : nomeCtrl.text, 'Use a mesma medida na quantidade comprada e na usada (ex.: g e g):'),
                    ...ingredientes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final ing = entry.value;
                      final cUnit = custoUnitarioIng(ing);
                      final cUsado = custoIngrediente(ing);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _calcCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _calcBorder, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('ing_n_${idx}_${ingredientes.length}'),
                                    initialValue: (ing['n'] ?? '').toString(),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                                    decoration: InputDecoration(
                                      labelText: 'Ingrediente',
                                      labelStyle: const TextStyle(color: _calcMuted, fontSize: 12),
                                      isDense: true,
                                      filled: true,
                                      fillColor: _calcPanel,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                    onChanged: (v) => ing['n'] = v,
                                  ),
                                ),
                                if (ingredientes.length > 1)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                    onPressed: () => setModalState(() => ingredientes.removeAt(idx)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('ing_p_${idx}_${ingredientes.length}'),
                                    initialValue: (ing['p'] ?? '').toString(),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                    decoration: InputDecoration(
                                      labelText: 'Preço Compra',
                                      labelStyle: const TextStyle(color: _calcMuted, fontSize: 11),
                                      prefixText: 'R\$ ',
                                      isDense: true,
                                      filled: true,
                                      fillColor: _calcPanel,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                    onChanged: (v) => setModalState(() => ing['p'] = v),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('ing_c_${idx}_${ingredientes.length}'),
                                    initialValue: (ing['c'] ?? '').toString(),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                    decoration: InputDecoration(
                                      labelText: 'Qtd Comprada',
                                      labelStyle: const TextStyle(color: _calcMuted, fontSize: 11),
                                      isDense: true,
                                      filled: true,
                                      fillColor: _calcPanel,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                    onChanged: (v) => setModalState(() => ing['c'] = v),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('ing_u_${idx}_${ingredientes.length}'),
                                    initialValue: (ing['u'] ?? '').toString(),
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                    decoration: InputDecoration(
                                      labelText: 'Qtd Utilizada',
                                      labelStyle: const TextStyle(color: _calcMuted, fontSize: 11),
                                      isDense: true,
                                      filled: true,
                                      fillColor: _calcPanel,
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                    onChanged: (v) => setModalState(() => ing['u'] = v),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(color: _calcPanel, borderRadius: BorderRadius.circular(10)),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Custo por grama/un', style: TextStyle(color: _calcMuted, fontSize: 10.5)),
                                        Text('R\$ ${cUnit.toStringAsFixed(5).replaceAll('.', ',')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _calcNeon.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: _calcNeon),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Custo da quantidade', style: TextStyle(color: _calcMuted, fontSize: 10.5)),
                                        Text('R\$ ${_fmt(cUsado)}', style: const TextStyle(color: _calcYellow, fontWeight: FontWeight.w900, fontSize: 16)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.greenAccent.withOpacity(0.6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Total em ingredientes: R\$ ${_fmt(totalIng)}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }

              if (etapa == 2) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.balance, '3. Despesas', 'Fixas', 'Informe os custos fixos que você tem por mês:'),
                    linhaInput(Icons.bolt, 'Energia Elétrica', energiaCtrl, prefix: 'R\$ ', iconColor: _calcYellow),
                    linhaInput(Icons.home, 'Aluguel / Água', aluguelCtrl, prefix: 'R\$ '),
                    linhaInput(Icons.wifi, 'Internet', internetCtrl, prefix: 'R\$ '),
                    linhaInput(Icons.more_horiz, 'Outras Despesas Fixas', fixasCtrl, prefix: 'R\$ '),
                    blocoExtras('f', 'despesa fixa'),
                    linhaInput(Icons.shopping_cart_checkout, 'Unidades Vendidas / Mês', vendasCtrl, iconColor: _calcYellow),
                    caixaDica('Essas despesas não variam com a quantidade vendida. A conta do mês é dividida pelas unidades vendidas.'),
                  ],
                );
              }

              if (etapa == 3) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.settings, '4. Taxas e', 'Variáveis', 'Taxas em % da venda; embalagem e outros em R\$ por unidade:'),
                    linhaInput(Icons.percent, 'Taxa da Plataforma (iFood, etc.)', platCtrl, suffix: '%', iconColor: _calcYellow),
                    linhaInput(Icons.credit_card, 'Taxa de Pagamento (maquininha)', maqCtrl, suffix: '%'),
                    linhaInput(Icons.inventory_2_outlined, 'Embalagem (por unidade)', embCtrl, prefix: 'R\$ '),
                    linhaInput(Icons.local_shipping_outlined, 'Outras Taxas Variáveis', varCtrl, prefix: 'R\$ '),
                    blocoExtras('v', 'despesa variável'),
                    caixaDica('Essas taxas e custos variáveis podem mudar conforme a forma de venda ou entrega.'),
                  ],
                );
              }

              if (etapa == 4) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cabecalhoEtapa(Icons.more_horiz, '5. Outros', 'Custos', 'Informe outros custos mensais do seu negócio:'),
                    linhaInput(Icons.trending_up, 'Marketing e Divulgação', mktCtrl, prefix: 'R\$ ', iconColor: _calcYellow),
                    linhaInput(Icons.build_outlined, 'Manutenção de Equipamentos', manCtrl, prefix: 'R\$ '),
                    linhaInput(Icons.description_outlined, 'Despesas Administrativas', admCtrl, prefix: 'R\$ '),
                    linhaInput(Icons.add_circle_outline, 'Outros Custos', outrosCtrl, prefix: 'R\$ '),
                    blocoExtras('o', 'outro custo'),
                    caixaDica('Inclua aqui qualquer outro custo mensal que faça parte do seu negócio.'),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  cabecalhoEtapa(Icons.emoji_events, '6.', 'Resultado', 'Confira o resumo dos custos e o preço ideal de venda:'),
                  linhaInput(Icons.percent, 'Margem de Lucro Desejada', margemCtrl, suffix: '%', iconColor: _calcYellow),
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: _calcCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: _calcBorder)),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(children: [Icon(Icons.shopping_cart, color: Colors.white, size: 20), SizedBox(width: 10), Text('Custo Total do Produto', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))]),
                            Text('R\$ ${_fmt(custoTotal)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Ingredientes / Insumos', style: TextStyle(color: _calcMuted, fontSize: 12)),
                            Text('R\$ ${_fmt(totalIng)}', style: const TextStyle(color: _calcMuted, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Rateio Mensal (Fixas + Outros)', style: TextStyle(color: _calcMuted, fontSize: 12)),
                            Text('R\$ ${_fmt(rateioMensal)}', style: const TextStyle(color: _calcMuted, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Taxas sobre a venda (${(taxaPerc * 100).toStringAsFixed(1)}%)', style: const TextStyle(color: _calcMuted, fontSize: 12)),
                            Text('R\$ ${_fmt(valorTaxas)}', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: _calcCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: _calcBorder)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [const Icon(Icons.local_offer, color: Colors.white, size: 20), const SizedBox(width: 10), Text('Margem de Lucro (${margemPerc.toStringAsFixed(0)}%)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))]),
                        Text('R\$ ${_fmt(erroCalc.isNotEmpty ? 0.0 : lucroValor)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w900, fontSize: 18)),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_calcNeon, Color(0xFF6B1BFF)]),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _calcYellow, width: 2),
                      boxShadow: [BoxShadow(color: _calcNeon.withOpacity(0.55), blurRadius: 16)],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(children: [Icon(Icons.calculate, color: Colors.white, size: 24), SizedBox(width: 10), Text('Preço de Venda Sugerido', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15))]),
                        Text(
                          erroCalc.isNotEmpty ? '—' : 'R\$ ${_fmt(precoSugerido)}',
                          style: const TextStyle(color: _calcYellow, fontWeight: FontWeight.w900, fontSize: 26),
                        ),
                      ],
                    ),
                  ),
                  if (erroCalc.isNotEmpty)
                    caixaDica(erroCalc)
                  else
                    caixaDica('Esse é o preço ideal para você vender seu ${nomeCtrl.text.isEmpty ? "produto" : nomeCtrl.text} com uma margem de lucro de ${margemPerc.toStringAsFixed(0)}%.'),
                ],
              );
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.all(isCompact ? 8 : 20),
              child: Container(
                width: 920,
                constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.92),
                decoration: BoxDecoration(
                  color: _calcPanel,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _calcBorder, width: 2.5),
                  boxShadow: [BoxShadow(color: _calcNeon.withOpacity(0.35), blurRadius: 30, spreadRadius: 2)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20, vertical: 14),
                      decoration: const BoxDecoration(
                        color: _calcBg,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                        border: Border(bottom: BorderSide(color: _calcBorder, width: 1.5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: _calcCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: _calcBorder)),
                            child: const Icon(Icons.calculate, color: _calcYellow, size: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                style: TextStyle(fontSize: isCompact ? 14 : 18, fontWeight: FontWeight.w900, color: Colors.white),
                                children: [
                                  const TextSpan(text: 'Calculadora Completa – '),
                                  TextSpan(
                                    text: nomeCtrl.text.trim().isEmpty ? 'Novo Produto' : nomeCtrl.text.trim(),
                                    style: const TextStyle(color: _calcYellow),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _calcNeon,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFB96BFF))),
                            ),
                            onPressed: () => salvarSnapshotNaLista(aplicarNoProduto: true),
                            icon: const Icon(Icons.playlist_add_check, size: 18),
                            label: Text(isCompact ? 'Aplicar' : 'Aplicar na Lista', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: _calcBorder),
                              padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 12, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () => setModalState(() => vendoListaSalvos = !vendoListaSalvos),
                            icon: Icon(vendoListaSalvos ? Icons.calculate_outlined : Icons.list_alt, size: 16, color: _calcYellow),
                            label: Text(
                              vendoListaSalvos ? 'Voltar' : (isCompact ? '${_calculosSalvos.length}' : 'Salvos (${_calculosSalvos.length})'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      color: _calcPanel,
                      child: Row(
                        children: List.generate(etapasLabels.length, (idx) {
                          final bool ativa = !vendoListaSalvos && etapa == idx;
                          final bool concluida = !vendoListaSalvos && idx < etapa;
                          return Expanded(
                            child: InkWell(
                              onTap: () => setModalState(() {
                                vendoListaSalvos = false;
                                etapa = idx;
                              }),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          height: 2.5,
                                          color: idx == 0 ? Colors.transparent : (idx <= etapa ? _calcNeon : _calcBorder.withOpacity(0.5)),
                                        ),
                                      ),
                                      Container(
                                        width: 32,
                                        height: 32,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: (ativa || concluida) ? _calcNeon : _calcBg,
                                          border: Border.all(color: ativa ? Colors.white : _calcBorder, width: 2),
                                          boxShadow: ativa ? [BoxShadow(color: _calcNeon.withOpacity(0.8), blurRadius: 14, spreadRadius: 2)] : [],
                                        ),
                                        child: concluida
                                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                                            : Text('${idx + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 2.5,
                                          color: idx == etapasLabels.length - 1 ? Colors.transparent : (idx < etapa ? _calcNeon : _calcBorder.withOpacity(0.5)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    etapasLabels[idx],
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: ativa ? _calcYellow : Colors.white,
                                      fontSize: isCompact ? 9.5 : 11,
                                      fontWeight: ativa ? FontWeight.w900 : FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        padding: EdgeInsets.all(isCompact ? 12 : 18),
                        decoration: BoxDecoration(
                          color: _calcBg.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _calcBorder.withOpacity(0.7)),
                        ),
                        child: SingleChildScrollView(
                          child: isCompact || vendoListaSalvos
                              ? conteudoEtapaAtual()
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(width: 240, child: cardArteLateral()),
                                    const SizedBox(width: 18),
                                    Expanded(child: conteudoEtapaAtual()),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    if (mensagemStatus.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
                        child: Text(
                          mensagemStatus,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _calcYellow, fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        runSpacing: 10,
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4A257A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: const BorderSide(color: _calcBorder)),
                            ),
                            onPressed: (etapa == 0 && !vendoListaSalvos)
                                ? null
                                : () => setModalState(() {
                                      if (vendoListaSalvos) {
                                        vendoListaSalvos = false;
                                      } else {
                                        etapa--;
                                      }
                                    }),
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Voltar', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          if (!vendoListaSalvos && etapa == 1)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _calcNeon,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: const BorderSide(color: Color(0xFFB96BFF))),
                              ),
                              onPressed: () {
                                setModalState(() {
                                  ingredientes.add({'n': '', 'p': '', 'c': '', 'u': ''});
                                });
                              },
                              icon: const Icon(Icons.add_circle_outline, size: 18),
                              label: const Text('Adicionar Ingrediente', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          if (!vendoListaSalvos && etapa == 5)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _calcCard,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: const BorderSide(color: _calcBorder)),
                              ),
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
                                        pw.Text('Produto: ${nomeCtrl.text} (${dados['un']})'),
                                        pw.Divider(),
                                        pw.Text('Ingredientes: R\$ ${_fmt(totalIng)}'),
                                        pw.Text('Rateio Mensal (Fixas + Outros): R\$ ${_fmt(rateioMensal)}'),
                                        pw.Text('Embalagem e Variáveis (R\$): R\$ ${_fmt(_parse(embCtrl.text) + _parse(varCtrl.text) + extrasVarFixo)}'),
                                        pw.Text('Custo Total Unitário: R\$ ${_fmt(custoTotal)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                                        pw.Text('Taxas sobre Venda (${(taxaPerc * 100).toStringAsFixed(1)}%): R\$ ${_fmt(valorTaxas)}'),
                                        pw.Divider(),
                                        pw.Text('PREÇO SUGERIDO: R\$ ${_fmt(precoSugerido)}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                                        pw.Text('Lucro Estimado (${margemPerc.toStringAsFixed(0)}%): R\$ ${_fmt(lucroValor)}'),
                                      ],
                                    ),
                                  ),
                                );
                                await Printing.sharePdf(
                                  bytes: await pdf.save(),
                                  filename: 'Precificacao_${nomeCtrl.text.trim().replaceAll(' ', '_')}.pdf',
                                );
                              },
                              icon: const Icon(Icons.picture_as_pdf, color: _calcYellow, size: 18),
                              label: const Text('PDF', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _calcYellow,
                              foregroundColor: const Color(0xFF210744),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                            ),
                            onPressed: () {
                              if (vendoListaSalvos) {
                                setModalState(() => vendoListaSalvos = false);
                                return;
                              }
                              if (etapa == 5) {
                                salvarSnapshotNaLista(aplicarNoProduto: true);
                              } else {
                                setModalState(() {
                                  mensagemStatus = '';
                                  etapa++;
                                });
                              }
                            },
                            icon: Icon(etapa == 5 ? Icons.check : Icons.arrow_forward_ios, size: 18),
                            label: Text(
                              etapa == 5 ? 'Salvar e Finalizar' : 'Próximo',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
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
                              backgroundColor: _calcYellow,
                              foregroundColor: const Color(0xFF210744),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () => _abrirCalculadoraCompleta(),
                            icon: const Icon(Icons.analytics_outlined, size: 18),
                            label: const Text('CALCULADORA COMPLETA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                          )
                        else
                          IconButton(
                            icon: const Icon(Icons.analytics_outlined, color: _calcYellow),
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
                                                  icon: const Icon(Icons.analytics_outlined, color: _calcYellow),
                                                  tooltip: 'Calculadora Completa (6 Etapas)',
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