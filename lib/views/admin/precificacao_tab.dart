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
  final List<dynamic> _itensCatalogoSalvos = [];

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
                          "• Usar a Calculadora Completa em 6 etapas (Ingredientes, Embalagens, Despesas Fixas, Taxas/Fidelidade, Empresa e Resultado por Canal)\n\n"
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
    } else if (RegExp(r'^[1-9]\d{0,2}(\.\d{3})+$').hasMatch(s)) {
      s = s.replaceAll('.', '');
    }
    return double.tryParse(s.trim()) ?? 0.0;
  }

  String _fmt(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  double _arredondar50(double v) => (v * 2 - 1e-9).ceil() / 2.0;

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
    bool modoReordenar = false;
    String mensagemStatus = '';
    int? produtoAlvoId = produtoId;

    final List<List<String>> camposFixas = [
      ['prolabore', 'Pró-labore (seu salário)', 'Quanto você quer receber por mês pelo seu trabalho.'],
      ['aluguel', 'Aluguel', 'Aluguel do ponto por mês. Se não paga, deixe vazio.'],
      ['energia', 'Energia elétrica', 'Valor médio da conta de luz por mês.'],
      ['agua', 'Água', 'Conta de água por mês.'],
      ['internet', 'Internet', 'Mensalidade da internet da loja.'],
      ['func', 'Funcionário', 'Total pago a funcionários por mês.'],
      ['diaria', 'Ajudante / diária fixa', 'Soma das diárias fixas do mês.'],
      ['das', 'Imposto MEI (DAS)', 'Boleto mensal do MEI.'],
      ['alvara', 'Alvará / taxas (ano ÷ 12)', 'Some as taxas do ano e divida por 12.'],
      ['limpeza', 'Produtos de limpeza', 'Gasto mensal com produtos de limpeza.'],
      ['celular', 'Celular / WhatsApp da loja', 'Conta do celular ou WhatsApp da loja.'],
      ['mkt', 'Marketing e divulgação', 'Gasto mensal com divulgação.'],
      ['man', 'Manutenção de equipamentos', 'Valor reservado por mês para consertos.'],
      ['adm', 'Despesas administrativas', 'Papelaria, sistemas e outros gastos do escritório.'],
      ['outros', 'Outros custos', 'Gasto mensal que não entrou nos outros campos.'],
    ];

    Map<String, dynamic> criarNovoEstado({String? nomeInit}) {
      return {
        'produtoId': produtoAlvoId,
        'nome': nomeInit ?? 'Açaí 400g',
        'un': 'Gramas (g)',
        'ing': [
          {'n': 'Açaí', 'p': '90,00', 'c': '4200', 'u': '150'},
        ],
        'emba': [
          {'n': 'Copo com tampa e colher', 'p': '1,50', 'c': '1', 'u': '1'},
        ],
        'desp': '',
        'prolabore': '',
        'aluguel': '',
        'energia': '120,00',
        'agua': '',
        'internet': '99,90',
        'func': '',
        'diaria': '',
        'das': '',
        'alvara': '',
        'limpeza': '',
        'celular': '',
        'mkt': '',
        'man': '',
        'adm': '',
        'outros': '',
        'ifood': '12',
        'n99': '',
        'imp': '',
        'maq': '2,5',
        'var': '',
        'selos': '10',
        'gramas': '250',
        'clote': '',
        'cqtd': '',
        'fat': '9000',
        'reinv': '5',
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

    final Map<String, TextEditingController> ctrls = {};
    final chavesTexto = [
      'nome', 'desp', 'ifood', 'n99', 'imp', 'maq', 'var',
      'selos', 'gramas', 'clote', 'cqtd', 'fat', 'reinv',
      ...camposFixas.map((f) => f[0]),
    ];
    for (var k in chavesTexto) {
      ctrls[k] = TextEditingController(text: (dados[k] ?? '').toString());
    }

    void sincronizarControllers() {
      for (var k in chavesTexto) {
        ctrls[k]?.text = (dados[k] ?? '').toString();
      }
    }

    void puxarControllersParaDados() {
      for (var k in chavesTexto) {
        dados[k] = ctrls[k]?.text ?? '';
      }
    }

    double custoItem(dynamic item) {
      final p = _parse((item['p'] ?? '').toString());
      final c = _parse((item['c'] ?? '').toString());
      final u = _parse((item['u'] ?? '').toString());
      return c > 0 ? (p / c) * u : 0.0;
    }

    double pesoDoNome(String nomeStr) {
      final m = RegExp(r'(\d+(?:[.,]\d+)?)\s*(kg|g)\b', caseSensitive: false).firstMatch(nomeStr);
      if (m == null) return 0.0;
      final val = _parse(m.group(1) ?? '0');
      return (m.group(2) ?? '').toLowerCase() == 'kg' ? val * 1000.0 : val;
    }

    double multUnidade(String un) {
      if (un == 'Centímetro (cm)') return 10.0;
      if (un.contains('Quilo') || un.contains('Litro') || un.contains('Metro')) return 1000.0;
      return 1.0;
    }

    String siglaUnidade(String un) {
      const mapa = {
        'Unidade': 'un',
        'Quilo (kg)': 'kg',
        'Gramas (g)': 'g',
        'Litro (L)': 'L',
        'Mililitro (mL)': 'mL',
        'Metro (m)': 'm',
        'Centímetro (cm)': 'cm',
      };
      return mapa[un] ?? 'g';
    }

    Map<String, dynamic> calcularPara(Map<String, dynamic> d) {
      final List<dynamic> ingList = d['ing'] ?? [];
      final List<dynamic> embaList = d['emba'] ?? [];
      final List<dynamic> extList = d['extras'] ?? [];
      final double despPerc = _parse((d['desp'] ?? '').toString());

      final double baseIng = ingList.fold(0.0, (s, i) => s + custoItem(i));
      final double baseEmb = embaList.fold(0.0, (s, i) => s + custoItem(i));
      final double ingComDesp = baseIng * (1 + despPerc / 100.0);
      final double embComDesp = baseEmb * (1 + despPerc / 100.0);

      double mes = 0.0;
      for (var f in camposFixas) {
        mes += _parse((d[f[0]] ?? '').toString());
      }
      double extrasVarFixo = 0.0;
      double extrasVarPct = 0.0;
      for (var ex in extList) {
        final v = _parse((ex['v'] ?? '').toString());
        if (ex['g'] == 'v') {
          if (ex['pct'] == true) {
            extrasVarPct += v;
          } else {
            extrasVarFixo += v;
          }
        } else {
          mes += v;
        }
      }

      double custoDireto = ingComDesp + embComDesp + _parse((d['var'] ?? '').toString()) + extrasVarFixo;
      final double taxaBase = (_parse((d['imp'] ?? '').toString()) + _parse((d['maq'] ?? '').toString()) + extrasVarPct) / 100.0;
      final double fat = _parse((d['fat'] ?? '').toString());
      final double fx = fat > 0 ? mes / fat : 0.0;
      final double r = _parse((d['reinv'] ?? '').toString()) / 100.0;

      double fid = 0.0;
      double brinde = 0.0;
      final double cqtd = _parse((d['cqtd'] ?? '').toString());
      final double cartao = cqtd > 0 ? _parse((d['clote'] ?? '').toString()) / cqtd : 0.0;
      final double selos = _parse((d['selos'] ?? '').toString());
      final double p0 = (taxaBase + fx + r) < 1.0 ? custoDireto / (1.0 - taxaBase - fx - r) : 0.0;

      final String un = (d['un'] ?? 'Gramas (g)').toString();
      if (selos > 0 && p0 > 10.0) {
        final bool isContado = un == 'Unidade' || un.contains('Metro') || un.contains('Centí');
        final double pesoTotal = isContado
            ? 0.0
            : (pesoDoNome((d['nome'] ?? '').toString()) > 0
                ? pesoDoNome((d['nome'] ?? '').toString())
                : ingList.fold(0.0, (s, i) => s + _parse((i['u'] ?? '').toString())) * multUnidade(un));
        final double gramasBrinde = _parse((d['gramas'] ?? '250').toString());
        brinde = pesoTotal > 0 ? (ingComDesp * gramasBrinde / pesoTotal) + embComDesp : custoDireto;
        fid = (brinde + cartao) / selos;
        custoDireto += fid;
      }

      final String erro = (taxaBase + fx + r) >= 1.0
          ? 'Despesas, taxas e reinvestimento passam de 100% do faturamento. Confira a Etapa 5.'
          : '';
      final double preco = erro.isNotEmpty ? 0.0 : custoDireto / (1.0 - taxaBase - fx - r);
      final double rateio = preco * fx;
      final double custoTotal = custoDireto + rateio;
      final double lucro = preco * r;

      return {
        'baseIng': baseIng,
        'baseEmb': baseEmb,
        'ing': ingComDesp,
        'emb': embComDesp,
        'mes': mes,
        'taxa': taxaBase,
        'fx': fx,
        'r': r,
        'fid': fid,
        'brinde': brinde,
        'cartao': cartao,
        'direto': custoDireto,
        'rateio': rateio,
        'custo': custoTotal,
        'lucro': lucro,
        'taxas': preco * taxaBase,
        'preco': preco,
        'erro': erro,
      };
    }

    void guardarItensNoCatalogo(Map<String, dynamic> d) {
      for (final k in ['ing', 'emba']) {
        final List<dynamic> lista = d[k] ?? [];
        for (final x in lista) {
          final nome = (x['n'] ?? '').toString().trim();
          if (nome.isEmpty || _parse((x['p'] ?? '').toString()) <= 0) continue;
          final idx = _itensCatalogoSalvos.indexWhere(
            (i) => i['k'] == k && i['n'].toString().toLowerCase() == nome.toLowerCase(),
          );
          final item = {'k': k, 'n': nome, 'p': x['p'], 'c': x['c'], 'un': d['un']};
          if (idx < 0) {
            _itensCatalogoSalvos.add(item);
          } else {
            _itensCatalogoSalvos[idx] = item;
          }
        }
      }
    }

    final etapasLabels = [
      'Produto',
      'Ingredientes',
      'Despesas Fixas',
      'Taxas',
      'Empresa',
      'Resultado',
    ];

    final unidadesOpcoes = [
      'Unidade',
      'Quilo (kg)',
      'Gramas (g)',
      'Litro (L)',
      'Mililitro (mL)',
      'Metro (m)',
      'Centímetro (cm)',
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            puxarControllersParaDados();
            final screenW = MediaQuery.of(ctx).size.width;
            final bool isCompact = screenW < 760;

            final Color cBg = bgColor;
            final Color cPanel = cardColor;
            final Color cCard = _isDarkMode ? const Color(0xFF27293D) : Colors.white;
            final Color cInputBg = _isDarkMode ? const Color(0xFF1E1E2C) : const Color(0xFFF4F6F8);
            final Color cBorder = _isDarkMode ? Colors.white12 : Colors.grey[300]!;
            final Color cNeon = accentColor;
            final Color cHighlight = _isDarkMode ? const Color(0xFFFFD21A) : accentColor;
            final Color cText = textColor;
            final Color cMuted = textSecColor;
            const Color cOnNeon = Colors.white;

            final calc = calcularPara(dados);
            final List<dynamic> ingredientes = dados['ing'] as List<dynamic>;
            final List<dynamic> embalagens = dados['emba'] as List<dynamic>;
            final List<dynamic> extras = dados['extras'] as List<dynamic>;
            final String sig = siglaUnidade((dados['un'] ?? 'Gramas (g)').toString());

            void mostrarAjuda(String tituloAjuda, String textoAjuda) {
              showDialog(
                context: ctx,
                builder: (c2) => AlertDialog(
                  backgroundColor: cPanel,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cBorder)),
                  title: Text(tituloAjuda, style: TextStyle(color: cHighlight, fontWeight: FontWeight.w900, fontSize: 15)),
                  content: Text(textoAjuda, style: TextStyle(color: cText, fontSize: 13.5, height: 1.4)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c2),
                      child: Text('Entendi', style: TextStyle(color: cHighlight, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            }

            void salvarSnapshotNaLista({bool aplicarNoProduto = false}) {
              final nomeLimpo = (dados['nome'] ?? '').toString().trim();
              if (nomeLimpo.isEmpty) {
                setModalState(() {
                  etapa = 0;
                  vendoListaSalvos = false;
                  mensagemStatus = 'Digite o nome do produto na Etapa 1.';
                });
                return;
              }
              if ((calc['erro'] as String).isNotEmpty) {
                setModalState(() => mensagemStatus = calc['erro']);
                return;
              }
              if (!ingredientes.any((i) => custoItem(i) > 0)) {
                setModalState(() {
                  etapa = 1;
                  vendoListaSalvos = false;
                  mensagemStatus = 'Adicione pelo menos um item com preço e quantidades antes de salvar.';
                });
                return;
              }

              guardarItensNoCatalogo(dados);
              final copia = jsonDecode(jsonEncode(dados));
              _calculosSalvos.removeWhere((x) => x['nome'].toString().toLowerCase() == nomeLimpo.toLowerCase());
              _calculosSalvos.insert(0, {
                'produtoId': produtoAlvoId,
                'nome': nomeLimpo,
                'custo': calc['custo'],
                'preco': calc['preco'],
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
                final formatado = _fmt(calc['preco'] as double);
                _precoControllers[idMatch]?.text = formatado;
                _marcarAlteracao(idMatch, formatado);
                setModalState(() {
                  mensagemStatus = '✓ $nomeLimpo salvo e aplicado na lista por R\$ $formatado!';
                });
                _mostrarMsg('Preço de "$nomeLimpo" aplicado na lista! Clique em "Salvar Alterações".', Colors.green);
              } else {
                setModalState(() {
                  mensagemStatus = '✓ $nomeLimpo salvo na lista: R\$ ${_fmt(calc['preco'] as double)}';
                });
              }
            }

            Widget linhaInput(String chave, String label, {String? prefix, String? suffix, String? ajuda}) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: cCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cBorder, width: 1.2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              style: TextStyle(color: cText, fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                          ),
                          if (ajuda != null) ...[
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () => mostrarAjuda(label, ajuda),
                              child: Container(
                                width: 20,
                                height: 20,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: cBorder, width: 1.3),
                                ),
                                child: Text('i', style: TextStyle(color: cMuted, fontSize: 11, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: isCompact ? 115 : 140,
                      child: TextField(
                        controller: ctrls[chave],
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        style: TextStyle(color: cText, fontWeight: FontWeight.w800, fontSize: 14),
                        decoration: InputDecoration(
                          prefixText: prefix,
                          prefixStyle: TextStyle(color: cMuted, fontWeight: FontWeight.bold),
                          suffixText: suffix,
                          suffixStyle: TextStyle(color: cHighlight, fontWeight: FontWeight.bold),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          filled: true,
                          fillColor: cInputBg,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: cBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: cNeon, width: 2),
                          ),
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget linhaSaida(String label, String valor, {bool destaque = false, Color? corValor}) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: cCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: destaque ? cNeon : cBorder, width: destaque ? 2 : 1.2),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(label, style: TextStyle(color: cText, fontWeight: destaque ? FontWeight.w800 : FontWeight.w600, fontSize: 13.5))),
                    const SizedBox(width: 8),
                    Text(
                      valor,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: corValor ?? (destaque ? cHighlight : cText),
                        fontWeight: FontWeight.w900,
                        fontSize: destaque ? 20 : 14.5,
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget caixaDica(String texto) {
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: cCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb, color: cHighlight, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(texto, style: TextStyle(color: cMuted, fontSize: 12.5, height: 1.35))),
                  ],
                ),
              );
            }

            Widget tituloSecao(String a, String b, String sub) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: TextStyle(fontSize: isCompact ? 18 : 22, fontWeight: FontWeight.w900, color: cText),
                        children: [
                          TextSpan(text: '$a '),
                          TextSpan(text: b, style: TextStyle(color: cHighlight)),
                        ],
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(sub, style: TextStyle(color: cMuted, fontSize: 13)),
                    ],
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
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: cBorder)),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              key: ValueKey('ex_n_${idx}_${extras.length}'),
                              initialValue: (ex['n'] ?? '').toString(),
                              style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Nome da despesa',
                                hintStyle: TextStyle(color: cMuted, fontSize: 12),
                                isDense: true,
                                filled: true,
                                fillColor: cInputBg,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              ),
                              onChanged: (v) => ex['n'] = v,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              key: ValueKey('ex_v_${idx}_${extras.length}'),
                              initialValue: (ex['v'] ?? '').toString(),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.right,
                              style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13),
                              decoration: InputDecoration(
                                prefixText: isPct ? null : 'R\$ ',
                                suffixText: isPct ? '%' : null,
                                isDense: true,
                                filled: true,
                                fillColor: cInputBg,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              ),
                              onChanged: (v) => setModalState(() => ex['v'] = v),
                            ),
                          ),
                          if (grupo == 'v')
                            IconButton(
                              tooltip: isPct ? 'Usar R\$' : 'Usar %',
                              icon: Icon(isPct ? Icons.percent : Icons.attach_money, color: cHighlight, size: 18),
                              onPressed: () => setModalState(() => ex['pct'] = !isPct),
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                            onPressed: () => setModalState(() => extras.removeAt(idx)),
                          ),
                        ],
                      ),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: cHighlight,
                          side: BorderSide(color: cBorder, width: 1.4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => setModalState(() => extras.add({'g': grupo, 'n': '', 'v': '', 'pct': false})),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text('Adicionar $tituloBotao', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              );
            }

            Widget seletorItemSalvo(String chaveLista, String labelTipo) {
              final opcoes = _itensCatalogoSalvos.where((i) => i['k'] == chaveLista).toList();
              if (opcoes.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 10),
                child: DropdownButtonFormField<int>(
                  value: null,
                  dropdownColor: cPanel,
                  style: TextStyle(color: cText, fontSize: 13, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '▾ Escolher $labelTipo salvo',
                    hintStyle: TextStyle(color: cMuted, fontSize: 13),
                    isDense: true,
                    filled: true,
                    fillColor: cCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: cBorder)),
                  ),
                  items: opcoes.asMap().entries.map((e) {
                    final it = e.value;
                    return DropdownMenuItem<int>(
                      value: e.key,
                      child: Text('${it['n']} — R\$ ${it['p']} / ${it['c']}', overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (idx) {
                    if (idx == null) return;
                    final it = opcoes[idx];
                    setModalState(() {
                      (dados[chaveLista] as List<dynamic>).add({
                        'n': it['n'],
                        'p': it['p'],
                        'c': it['c'],
                        'u': '',
                      });
                    });
                  },
                ),
              );
            }

            Widget listaEditavelItens(String chaveLista, String labelItem, String labelPreco, String labelQtdComp, String labelQtdUso) {
              final lista = dados[chaveLista] as List<dynamic>;
              return Column(
                children: [
                  ...lista.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final it = entry.value;
                    final cUsado = custoItem(it);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: cBorder)),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey('${chaveLista}_n_${idx}_${lista.length}'),
                                  initialValue: (it['n'] ?? '').toString(),
                                  style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13.5),
                                  decoration: InputDecoration(
                                    labelText: labelItem,
                                    labelStyle: TextStyle(color: cMuted, fontSize: 12),
                                    isDense: true,
                                    filled: true,
                                    fillColor: cInputBg,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => it['n'] = v,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                onPressed: () => setModalState(() => lista.removeAt(idx)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey('${chaveLista}_p_${idx}_${lista.length}'),
                                  initialValue: (it['p'] ?? '').toString(),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: InputDecoration(
                                    labelText: labelPreco,
                                    labelStyle: TextStyle(color: cMuted, fontSize: 11),
                                    prefixText: 'R\$ ',
                                    isDense: true,
                                    filled: true,
                                    fillColor: cInputBg,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => setModalState(() => it['p'] = v),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey('${chaveLista}_c_${idx}_${lista.length}'),
                                  initialValue: (it['c'] ?? '').toString(),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: InputDecoration(
                                    labelText: labelQtdComp,
                                    labelStyle: TextStyle(color: cMuted, fontSize: 11),
                                    isDense: true,
                                    filled: true,
                                    fillColor: cInputBg,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => setModalState(() => it['c'] = v),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: TextFormField(
                                  key: ValueKey('${chaveLista}_u_${idx}_${lista.length}'),
                                  initialValue: (it['u'] ?? '').toString(),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 13),
                                  decoration: InputDecoration(
                                    labelText: labelQtdUso,
                                    labelStyle: TextStyle(color: cMuted, fontSize: 11),
                                    isDense: true,
                                    filled: true,
                                    fillColor: cInputBg,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  ),
                                  onChanged: (v) => setModalState(() => it['u'] = v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Custo usado', style: TextStyle(color: cMuted, fontSize: 12)),
                              Text('R\$ ${_fmt(cUsado)}', style: TextStyle(color: cHighlight, fontWeight: FontWeight.w900, fontSize: 14)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              );
            }

            Widget conteudoEtapaAtual() {
              if (vendoListaSalvos) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('Lista de', 'Produtos', '${_calculosSalvos.length} produto(s) salvo(s).'),
                    if (_calculosSalvos.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: cHighlight,
                              side: BorderSide(color: cBorder),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: () {
                              int atualizados = 0;
                              for (var item in _calculosSalvos) {
                                final Map<String, dynamic> dItem = jsonDecode(jsonEncode(dados));
                                final Map<String, dynamic> orig = item['dados'];
                                for (var k in ['nome', 'un', 'ing', 'emba', 'selos', 'desp']) {
                                  dItem[k] = orig[k];
                                }
                                final res = calcularPara(dItem);
                                if ((res['erro'] as String).isEmpty) {
                                  item['dados'] = dItem;
                                  item['custo'] = res['custo'];
                                  item['preco'] = res['preco'];
                                  atualizados++;
                                }
                              }
                              setModalState(() => mensagemStatus = '$atualizados preço(s) atualizado(s) com os dados atuais da loja.');
                            },
                            icon: const Icon(Icons.sync, size: 18),
                            label: const Text('Atualizar preços com os dados atuais da loja', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                          ),
                        ),
                      ),
                    if (_calculosSalvos.isEmpty)
                      caixaDica('Nenhum produto ainda. Preencha e toque em "Salvar e Finalizar", na etapa 6.')
                    else
                      ..._calculosSalvos.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final dSalvo = item['dados'] as Map<String, dynamic>;
                        final resSalvo = calcularPara(dSalvo);
                        final double precoBalcao = resSalvo['preco'] as double;
                        final double maqP = _parse((dSalvo['maq'] ?? '').toString()) / 100.0;
                        final double ifoodP = _parse((dSalvo['ifood'] ?? '').toString());
                        final double n99P = _parse((dSalvo['n99'] ?? '').toString());
                        final double txIfood = (resSalvo['taxa'] as double) - maqP + (ifoodP / 100.0) + (resSalvo['fx'] as double) + (resSalvo['r'] as double);
                        final double tx99 = (resSalvo['taxa'] as double) - maqP + (n99P / 100.0) + (resSalvo['fx'] as double) + (resSalvo['r'] as double);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: cBorder)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['nome'], style: TextStyle(color: cText, fontWeight: FontWeight.w900, fontSize: 16)),
                              const SizedBox(height: 8),
                              linhaSaida('Custo', 'R\$ ${_fmt(resSalvo['custo'] as double)}'),
                              linhaSaida('Preço no balcão', 'R\$ ${_fmt(precoBalcao)}', destaque: true),
                              linhaSaida('Arredondado para cobrar', 'R\$ ${_fmt(_arredondar50(precoBalcao))}'),
                              linhaSaida('Preço no iFood', (ifoodP > 0 && txIfood < 1) ? 'R\$ ${_fmt((resSalvo['direto'] as double) / (1 - txIfood))}' : 'Sem taxa informada'),
                              linhaSaida('Preço no 99Food', (n99P > 0 && tx99 < 1) ? 'R\$ ${_fmt((resSalvo['direto'] as double) / (1 - tx99))}' : 'Sem taxa informada'),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () {
                                      setModalState(() {
                                        dados = jsonDecode(jsonEncode(item['dados']));
                                        produtoAlvoId = item['produtoId'];
                                        sincronizarControllers();
                                        vendoListaSalvos = false;
                                        etapa = 0;
                                      });
                                    },
                                    icon: const Icon(Icons.edit, size: 16),
                                    label: const Text('Editar'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => setModalState(() => _calculosSalvos.removeAt(idx)),
                                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 16),
                                    label: const Text('Excluir', style: TextStyle(color: Colors.redAccent)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                );
              }

              if (etapa == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('1. Identificação do', 'Produto', 'Informe o nome e a unidade:'),
                    TextField(
                      controller: ctrls['nome'],
                      style: TextStyle(color: cText, fontWeight: FontWeight.bold, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'Nome do produto',
                        labelStyle: TextStyle(color: cMuted),
                        hintText: 'Ex.: Açaí 400g',
                        hintStyle: TextStyle(color: cMuted),
                        filled: true,
                        fillColor: cCard,
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: cBorder)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: cNeon, width: 2)),
                      ),
                      onChanged: (v) => setModalState(() => dados['nome'] = v),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: unidadesOpcoes.map((u) {
                        final sel = dados['un'] == u;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setModalState(() => dados['un'] = u),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: sel ? cNeon : cCard,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: sel ? cNeon : cBorder, width: sel ? 2 : 1.2),
                            ),
                            child: Text(
                              u,
                              style: TextStyle(color: sel ? cOnNeon : cText, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              }

              if (etapa == 1) {
                if (modoReordenar) {
                  Widget blocoOrdem(String chave, String titulo) {
                    final lista = dados[chave] as List<dynamic>;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(titulo, style: TextStyle(color: cHighlight, fontWeight: FontWeight.w900, fontSize: 16)),
                        ),
                        ...lista.asMap().entries.map((e) {
                          final idx = e.key;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(10), border: Border.all(color: cBorder)),
                            child: Row(
                              children: [
                                Expanded(child: Text((e.value['n'] ?? 'Sem nome').toString(), style: TextStyle(color: cText, fontWeight: FontWeight.bold))),
                                IconButton(
                                  icon: Icon(Icons.arrow_upward, color: idx == 0 ? cMuted.withOpacity(0.3) : cText),
                                  onPressed: idx == 0
                                      ? null
                                      : () => setModalState(() {
                                            final tmp = lista[idx];
                                            lista[idx] = lista[idx - 1];
                                            lista[idx - 1] = tmp;
                                          }),
                                ),
                                IconButton(
                                  icon: Icon(Icons.arrow_downward, color: idx == lista.length - 1 ? cMuted.withOpacity(0.3) : cText),
                                  onPressed: idx == lista.length - 1
                                      ? null
                                      : () => setModalState(() {
                                            final tmp = lista[idx];
                                            lista[idx] = lista[idx + 1];
                                            lista[idx + 1] = tmp;
                                          }),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: cNeon, foregroundColor: cOnNeon),
                          onPressed: () => setModalState(() => modoReordenar = false),
                          icon: const Icon(Icons.check),
                          label: const Text('Concluir ordem', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      blocoOrdem('ing', 'Ingredientes'),
                      blocoOrdem('emba', 'Embalagens'),
                    ],
                  );
                }

                final double baseIng = calc['baseIng'] as double;
                final double baseEmb = calc['baseEmb'] as double;
                final double despP = _parse(ctrls['desp']!.text);
                final double perda = (baseIng + baseEmb) * (despP / 100.0);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: cText, side: BorderSide(color: cBorder)),
                        onPressed: () => setModalState(() => modoReordenar = true),
                        icon: const Icon(Icons.swap_vert, size: 18),
                        label: const Text('Reordenar itens', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    tituloSecao('2.', dados['un'] == 'Unidade' ? 'Itens do produto' : 'Ingredientes', 'Quantidades em $sig. Item contado (ex.: bombom) pode ser em unidades.'),
                    listaEditavelItens('ing', dados['un'] == 'Unidade' ? 'Item' : 'Ingrediente', 'Preço compra', 'Qtd ($sig)', 'Usada ($sig)'),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: cNeon, foregroundColor: cOnNeon, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        onPressed: () => setModalState(() => ingredientes.add({'n': '', 'p': '', 'c': '', 'u': ''})),
                        icon: const Icon(Icons.add),
                        label: const Text('Adicionar item', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    seletorItemSalvo('ing', 'ingrediente'),
                    const SizedBox(height: 16),
                    tituloSecao('', 'Embalagens', 'Copo, tampa, colher, sacola etc.'),
                    listaEditavelItens('emba', 'Item', 'Preço pacote', 'Qtd pacote', 'Qtd usada'),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: cNeon, foregroundColor: cOnNeon, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        onPressed: () => setModalState(() => embalagens.add({'n': '', 'p': '', 'c': '', 'u': ''})),
                        icon: const Icon(Icons.add),
                        label: const Text('Adicionar embalagem', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    seletorItemSalvo('emba', 'embalagem'),
                    const SizedBox(height: 10),
                    linhaInput('desp', 'Desperdício (%)', suffix: '%', ajuda: 'Perda estimada com sobras e estragos, em porcentagem. Vale para ingredientes e embalagens.'),
                    linhaSaida('Custo dos ingredientes', 'R\$ ${_fmt(baseIng)}'),
                    linhaSaida('Embalagens', 'R\$ ${_fmt(baseEmb)}'),
                    linhaSaida('Desperdício (${despP.toStringAsFixed(1)}%)', 'R\$ ${_fmt(perda)}'),
                    linhaSaida('Total do produto', 'R\$ ${_fmt(baseIng + baseEmb + perda)}', destaque: true),
                  ],
                );
              }

              if (etapa == 2) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('3. Despesas', 'Fixas', 'Valores por mês:'),
                    ...camposFixas.map((f) => linhaInput(f[0], '${f[1]} (R\$)', prefix: 'R\$ ', ajuda: f[2])),
                    blocoExtras('f', 'despesa fixa'),
                    linhaSaida('Total das despesas fixas', 'R\$ ${_fmt(calc['mes'] as double)}', destaque: true),
                    caixaDica('A conta do mês será calculada sobre o faturamento da loja, informado na Etapa 5.'),
                  ],
                );
              }

              if (etapa == 3) {
                final bool isContado = dados['un'] == 'Unidade' || (dados['un'] ?? '').toString().contains('Metro') || (dados['un'] ?? '').toString().contains('Centí');
                final double selosVal = _parse(ctrls['selos']!.text);
                final double brindeVal = calc['brinde'] as double;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('4. Taxas e', 'Variáveis', 'Taxas em % da venda; o resto em R\$ por unidade.'),
                    linhaInput('ifood', 'iFood (%)', suffix: '%', ajuda: 'Porcentagem que o iFood cobra em cada venda.'),
                    linhaInput('n99', '99Food (%)', suffix: '%', ajuda: 'Porcentagem que a 99Food cobra em cada venda.'),
                    linhaInput('imp', 'Imposto sobre a venda (%)', suffix: '%', ajuda: 'Imposto em % sobre a venda. Se já colocou o DAS, deixe vazio.'),
                    linhaInput('maq', 'Maquininha (%)', suffix: '%', ajuda: 'Taxa da maquininha em porcentagem.'),
                    linhaInput('var', 'Outras variáveis (R\$)', prefix: 'R\$ ', ajuda: 'Outro gasto em reais que acontece a cada unidade vendida.'),
                    blocoExtras('v', 'despesa variável'),
                    const SizedBox(height: 12),
                    tituloSecao('Cartão', 'fidelidade', 'Vale um selo por compra acima de R\$ 10.'),
                    linhaInput('selos', 'Compras para ganhar o brinde (0 = sem cartão)', ajuda: 'Quantas compras o cliente faz para ganhar o brinde. 0 desliga o cartão.'),
                    if (isContado)
                      caixaDica('O brinde é igual a este produto.')
                    else
                      linhaInput('gramas', 'Tamanho do brinde (${(dados['un'] ?? '').toString().toLowerCase().contains('litro') ? 'mL' : 'g'})', ajuda: 'Tamanho do produto que o cliente ganha.'),
                    linhaInput('clote', 'Valor pago na gráfica (R\$)', prefix: 'R\$ ', ajuda: 'Total pago para imprimir os cartões (opcional).'),
                    linhaInput('cqtd', 'Quantos cartões vieram', ajuda: 'Quantos cartões vieram nesse pagamento.'),
                    if (selosVal <= 0)
                      linhaSaida('Cartão fidelidade', 'Desligado')
                    else if (brindeVal > 0) ...[
                      linhaSaida('Custo do brinde', 'R\$ ${_fmt(brindeVal)}'),
                      linhaSaida('Custo de 1 cartão', 'R\$ ${_fmt(calc['cartao'] as double)}'),
                      linhaSaida('Custo por compra', 'R\$ ${_fmt(calc['fid'] as double)}', destaque: true),
                    ] else
                      caixaDica('Não entra na conta: só vale para produto acima de R\$ 10. Confira também os ingredientes.'),
                  ],
                );
              }

              if (etapa == 4) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('5. Minha', 'Empresa', 'Dados da loja toda.'),
                    linhaInput('fat', 'Quanto a loja vende por mês? (R\$)', prefix: 'R\$ ', ajuda: 'Tudo que a loja vende em um mês, somando balcão e aplicativos. Ex.: 9000'),
                    caixaDica('Some tudo que entra no mês: balcão e aplicativos (ex.: 9000).'),
                    linhaInput('reinv', 'Reinvestimento na loja (% de cada venda)', suffix: '%', ajuda: 'Dinheiro para equipamentos, melhorias e imprevistos. Com 5%, de cada R\$ 100 vendidos, R\$ 5 ficam guardados.'),
                    caixaDica('Com 5%, de cada R\$ 100 vendidos, R\$ 5 ficam guardados para melhorias e imprevistos.'),
                  ],
                );
              }

              final String erroStr = calc['erro'] as String;
              if (erroStr.isNotEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tituloSecao('6.', 'Resultado', 'Resumo por unidade:'),
                    caixaDica(erroStr),
                  ],
                );
              }

              final String un = (dados['un'] ?? 'Gramas (g)').toString();
              final double pesoG = un == 'Unidade'
                  ? 0.0
                  : (pesoDoNome((dados['nome'] ?? '').toString()) > 0
                      ? pesoDoNome((dados['nome'] ?? '').toString())
                      : ingredientes.fold(0.0, (s, i) => s + _parse((i['u'] ?? '').toString())) * multUnidade(un));

              final double precoBalcao = calc['preco'] as double;
              final double fatVal = _parse(ctrls['fat']!.text);
              final double mesVal = calc['mes'] as double;
              final double contrib = precoBalcao * (1.0 - (calc['taxa'] as double)) - ((calc['custo'] as double) - (calc['rateio'] as double));

              final canais = [
                {'nome': 'Balcão', 'pl': 0.0, 'ativo': true},
                {'nome': 'iFood', 'pl': _parse(ctrls['ifood']!.text) / 100.0, 'ativo': _parse(ctrls['ifood']!.text) > 0},
                {'nome': '99Food', 'pl': _parse(ctrls['n99']!.text) / 100.0, 'ativo': _parse(ctrls['n99']!.text) > 0},
              ];

              final List<dynamic> quebraCusto = [
                {'n': 'Ingredientes', 'v': calc['ing'] as double},
                {'n': 'Embalagem', 'v': calc['emb'] as double},
                {'n': 'Despesas do mês (parte deste produto)', 'v': calc['rateio'] as double},
                {'n': 'Cartão fidelidade', 'v': calc['fid'] as double},
                {'n': 'Outras variáveis', 'v': (calc['direto'] as double) - (calc['ing'] as double) - (calc['emb'] as double) - (calc['fid'] as double)},
              ].where((x) => (x['v'] as double) > 0.005).toList();
              quebraCusto.sort((a, b) => (b['v'] as double).compareTo(a['v'] as double));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tituloSecao('6.', 'Resultado', 'Resumo por unidade:'),
                  if (fatVal <= 0 && mesVal > 0)
                    caixaDica('Preencha o faturamento na Etapa 5: as despesas do mês ainda não entraram no preço.'),
                  tituloSecao('1. Preço', 'sugerido', ''),
                  ...canais.map((canal) {
                    final String cNome = canal['nome'] as String;
                    final bool ativo = canal['ativo'] as bool;
                    final double pl = canal['pl'] as double;
                    if (!ativo) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: cBorder)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Venda no $cNome', style: TextStyle(color: cHighlight, fontWeight: FontWeight.w900, fontSize: 15)),
                            const SizedBox(height: 6),
                            Text('Preencha a taxa na Etapa 4 para ver o preço.', style: TextStyle(color: cMuted, fontSize: 12.5)),
                          ],
                        ),
                      );
                    }
                    final double tx = (calc['taxa'] as double) + pl - (pl > 0 ? _parse(ctrls['maq']!.text) / 100.0 : 0.0);
                    if (tx + (calc['fx'] as double) + (calc['r'] as double) >= 1.0) return const SizedBox.shrink();
                    final double sug = (calc['direto'] as double) / (1.0 - tx - (calc['fx'] as double) - (calc['r'] as double));
                    final String labelMedida = un.toLowerCase().contains('litro')
                        ? 'Valor do litro'
                        : (un.contains('Metro') || un.contains('Centí'))
                            ? 'Valor do metro'
                            : 'Valor do quilo (1 kg)';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: cCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: cBorder)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Venda no $cNome', style: TextStyle(color: cHighlight, fontWeight: FontWeight.w900, fontSize: 16)),
                          const SizedBox(height: 8),
                          linhaSaida(dados['nome'].toString().isEmpty ? 'Produto' : dados['nome'].toString(), 'R\$ ${_fmt(sug)}', destaque: true),
                          linhaSaida('Arredondado para cobrar', 'R\$ ${_fmt(_arredondar50(sug))}'),
                          if (pesoG > 0) linhaSaida(labelMedida, 'R\$ ${_fmt(sug * 1000.0 / pesoG)}'),
                          Text(
                            'Neste preço: custo R\$ ${_fmt((calc['direto'] as double) + sug * (calc['fx'] as double))} • taxas R\$ ${_fmt(sug * tx)} • reinvestimento R\$ ${_fmt(sug * (calc['r'] as double))}',
                            style: TextStyle(color: cMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  tituloSecao('2. Para onde vai', 'o custo', 'Do maior para o menor:'),
                  ...quebraCusto.map((it) {
                    final double v = it['v'] as double;
                    final double ct = calc['custo'] as double;
                    final int pct = ct > 0 ? ((v / ct) * 100).round() : 0;
                    return linhaSaida(it['n'] as String, 'R\$ ${_fmt(v)} ($pct%)');
                  }),
                  linhaSaida('Custo total: ${dados['nome']}', 'R\$ ${_fmt(calc['custo'] as double)}', destaque: true),
                  const SizedBox(height: 8),
                  tituloSecao('3. Quanto vender', 'por mês', 'No preço sugerido do balcão:'),
                  if (contrib <= 0)
                    caixaDica('Nesse preço, cada venda não cobre o custo.')
                  else ...[
                    if (mesVal > 0)
                      linhaSaida(
                        'Empatar (0 a 0)',
                        '${(mesVal / contrib).ceil()} un. (${((mesVal / contrib).ceil() / 30).ceil()}/dia)\nR\$ ${_fmt((mesVal / contrib).ceil() * precoBalcao)}',
                        destaque: true,
                      ),
                    if (fatVal > 0 && precoBalcao > 0)
                      linhaSaida(
                        'Faturando R\$ ${_fmt(fatVal)}, ${(fatVal * contrib / precoBalcao) >= mesVal ? "sobra" : "falta"}',
                        'R\$ ${_fmt(((fatVal * contrib / precoBalcao) - mesVal).abs())}',
                        destaque: true,
                        corValor: (fatVal * contrib / precoBalcao) >= mesVal ? Colors.greenAccent : Colors.redAccent,
                      ),
                  ],
                ],
              );
            }

            return Dialog(
              backgroundColor: cBg,
              insetPadding: EdgeInsets.zero,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  height: double.infinity,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 24, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isDarkMode
                                ? [const Color(0xFF1E1E2C), const Color(0xFF2A2D3E)]
                                : [accentColor, accentColor.withOpacity(0.85)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          border: Border(bottom: BorderSide(color: cNeon.withOpacity(0.5), width: 2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                image: DecorationImage(image: _obterLogoProvider(), fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RichText(
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  style: TextStyle(fontSize: isCompact ? 14 : 18, fontWeight: FontWeight.w900, color: Colors.white),
                                  children: [
                                    const TextSpan(text: 'CALCULADORA COMPLETA – '),
                                    TextSpan(
                                      text: dados['nome'].toString().trim().isEmpty ? 'Novo produto' : dados['nome'].toString().trim(),
                                      style: const TextStyle(color: Color(0xFFFFD21A)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cNeon,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => setModalState(() => vendoListaSalvos = !vendoListaSalvos),
                              child: Text(
                                vendoListaSalvos ? 'Calculadora' : 'Ver lista (${_calculosSalvos.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              icon: Icon(_isDarkMode ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
                              tooltip: 'Alternar Tema',
                              onPressed: () {
                                setState(() => _isDarkMode = !_isDarkMode);
                                setModalState(() {});
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white, size: 26),
                              tooltip: 'Fechar',
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 24, vertical: 12),
                        color: cPanel,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: Row(
                              children: List.generate(etapasLabels.length, (idx) {
                                final bool ativa = !vendoListaSalvos && etapa == idx;
                                final bool concluida = !vendoListaSalvos && idx < etapa;
                                return Expanded(
                                  child: InkWell(
                                    onTap: () => setModalState(() {
                                      vendoListaSalvos = false;
                                      modoReordenar = false;
                                      etapa = idx;
                                    }),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                height: 2,
                                                color: idx == 0 ? Colors.transparent : (idx <= etapa ? cNeon : cBorder),
                                              ),
                                            ),
                                            Container(
                                              width: 32,
                                              height: 32,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: (ativa || concluida) ? cNeon : cBg,
                                                border: Border.all(color: ativa ? cHighlight : cBorder, width: 2),
                                              ),
                                              child: concluida
                                                  ? const Icon(Icons.check, color: cOnNeon, size: 16)
                                                  : Text('${idx + 1}', style: TextStyle(color: (ativa || concluida) ? cOnNeon : cText, fontWeight: FontWeight.w900, fontSize: 12.5)),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 2,
                                                color: idx == etapasLabels.length - 1 ? Colors.transparent : (idx < etapa ? cNeon : cBorder),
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
                                          style: TextStyle(color: ativa ? cHighlight : cText, fontSize: isCompact ? 9.5 : 12, fontWeight: ativa ? FontWeight.w900 : FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(isCompact ? 12 : 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1100),
                              child: conteudoEtapaAtual(),
                            ),
                          ),
                        ),
                      ),
                      if (mensagemStatus.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                          color: cPanel,
                          child: Text(mensagemStatus, textAlign: TextAlign.center, style: TextStyle(color: cHighlight, fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: cPanel,
                          border: Border(top: BorderSide(color: cBorder, width: 1.5)),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: cText,
                                    side: BorderSide(color: cBorder),
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                                  label: const Text('Voltar', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                Row(
                                  children: [
                                    if (!vendoListaSalvos && etapa == 5 && (calc['erro'] as String).isEmpty) ...[
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: cText,
                                          side: BorderSide(color: cBorder),
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                                                  pw.Text('Produto: ${dados['nome']} (${dados['un']})'),
                                                  pw.Divider(),
                                                  pw.Text('Ingredientes (c/ desperdício): R\$ ${_fmt(calc['ing'] as double)}'),
                                                  pw.Text('Embalagens (c/ desperdício): R\$ ${_fmt(calc['emb'] as double)}'),
                                                  pw.Text('Rateio Despesas Fixas: R\$ ${_fmt(calc['rateio'] as double)}'),
                                                  pw.Text('Cartão Fidelidade: R\$ ${_fmt(calc['fid'] as double)}'),
                                                  pw.Text('Custo Total Unitário: R\$ ${_fmt(calc['custo'] as double)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                                                  pw.Divider(),
                                                  pw.Text('PREÇO SUGERIDO (BALCÃO): R\$ ${_fmt(calc['preco'] as double)}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                                                  pw.Text('Arredondado para cobrar: R\$ ${_fmt(_arredondar50(calc['preco'] as double))}'),
                                                ],
                                              ),
                                            ),
                                          );
                                          await Printing.sharePdf(
                                            bytes: await pdf.save(),
                                            filename: 'Precificacao_${dados['nome'].toString().trim().replaceAll(' ', '_')}.pdf',
                                          );
                                        },
                                        icon: Icon(Icons.picture_as_pdf, color: cHighlight, size: 18),
                                        label: const Text('PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: etapa == 5 ? Colors.green : const Color(0xFFFFD21A),
                                        foregroundColor: etapa == 5 ? Colors.white : const Color(0xFF210744),
                                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
                                      icon: Icon(etapa == 5 ? Icons.check : Icons.arrow_forward_ios, size: 16),
                                      label: Text(
                                        etapa == 5 ? 'Salvar e Finalizar' : 'Próximo',
                                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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
                              backgroundColor: const Color(0xFFFFD21A),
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
                            icon: const Icon(Icons.analytics_outlined, color: Color(0xFFFFD21A)),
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
                                                  icon: const Icon(Icons.analytics_outlined, color: Color(0xFFFFD21A)),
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