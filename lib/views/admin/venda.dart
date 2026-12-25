import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:acaiteria_front/features/auth/services/produto_service.dart';
import 'package:acaiteria_front/features/auth/services/vendas_service.dart';
import 'package:acaiteria_front/features/auth/services/caixa_service.dart';
import 'package:acaiteria_front/features/auth/services/empresa_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:showcaseview/showcaseview.dart';

class VendaPage extends StatefulWidget {
  const VendaPage({super.key});

  @override
  State<VendaPage> createState() => _VendaPageState();
}

class _VendaPageState extends State<VendaPage> {
  final _produtoService = ProdutoService();
  final _vendasService = VendasService();
  final _caixaService = CaixaService();
  final _empresaService = EmpresaService();

  final _codigoInputController = TextEditingController();
  final _quantidadeController = TextEditingController(text: '1.000');
  final _nomeClienteController = TextEditingController();
  final _telefoneClienteController = TextEditingController();
  final _emailClienteController = TextEditingController();
  final _focoCodigo = FocusNode();

  List<dynamic> _carrinho = [];
  Map<String, dynamic>? _produtoUltimoLancado;

  String _logoUrl = '';
  String _mascoteUrl = '';
  String _nomeEmpresa = 'AÇAITERIA SHALOM';

  bool _buscando = false;
  bool _carregandoCaixa = true;
  bool _isCaixaAberto = false;

  double _descontoVenda = 0.0;

  final ValueNotifier<bool> _isDarkModeNotifier = ValueNotifier<bool>(true);

  final FlutterTts _flutterTts = FlutterTts();
  final GlobalKey _keyBusca = GlobalKey();
  final GlobalKey _keyCarrinho = GlobalKey();
  final GlobalKey _keyAcoes = GlobalKey();
  final GlobalKey _keyFinalizar = GlobalKey();

  final List<String> _textosMascote = [
    "Bem-vindo ao Caixa! Na barra superior, digite o nome ou código do produto e aperte a lupa. Escolha a quantidade e clique em Lançar.",
    "Aqui ficam os itens do pedido. Você pode alterar as quantidades ou excluir algo que tenha lançado errado.",
    "Coloque os dados do cliente para novidades! Você também pode aplicar descontos, cancelar itens ou lançar um Valor Avulso.",
    "Tudo certo? Confira o total e clique em Ir para Pagamento para escolher a forma de pagamento e fechar o pedido!"
  ];

  bool get isDark => _isDarkModeNotifier.value;
  Color get accentColor => isDark ? const Color(0xFFE040FB) : const Color(0xFF4A0E4E);
  Color get bgColor => isDark ? const Color(0xFF1E1E2C) : const Color(0xFFF4F6F8);
  Color get cardColor => isDark ? const Color(0xFF27293D) : Colors.white;
  Color get textColor => isDark ? Colors.white : Colors.black87;
  Color get textSecColor => isDark ? Colors.white54 : Colors.grey[600]!;

  @override
  void initState() {
    super.initState();
    _carregarDadosEmpresa();
    _verificarStatusCaixa();
    _flutterTts.setLanguage("pt-BR");
  }

  @override
  void dispose() {
    _codigoInputController.dispose();
    _quantidadeController.dispose();
    _nomeClienteController.dispose();
    _telefoneClienteController.dispose();
    _emailClienteController.dispose();
    _focoCodigo.dispose();
    _isDarkModeNotifier.dispose();
    _flutterTts.stop();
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

  Future<void> _verificarStatusCaixa() async {
    setState(() => _carregandoCaixa = true);
    try {
      final status = await _caixaService.obterStatusCaixa();
      if (mounted) {
        setState(() {
          _isCaixaAberto = status['isAberto'] ?? false;
          _carregandoCaixa = false;
        });
        if (_isCaixaAberto) {
          _focoCodigo.requestFocus();
        }
      }
    } catch (e) {
      if (mounted) setState(() => _carregandoCaixa = false);
    }
  }

  void _playAudioForStep(int? index) async {
    await _flutterTts.stop();
    await Future.delayed(const Duration(milliseconds: 300));
    if (index != null && index >= 0 && index < _textosMascote.length) {
      await _flutterTts.speak(_textosMascote[index]);
    }
  }

  Widget _buildTooltipMascote(BuildContext context, String texto, bool isLast) {
    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 15, spreadRadius: 3)],
          border: Border.all(color: accentColor, width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(color: accentColor.withOpacity(0.1), shape: BoxShape.circle),
                  child: ClipOval(
                    child: _buildMascoteImage(50),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    texto,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor, height: 1.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () {
                    _flutterTts.stop();
                    ShowCaseWidget.of(context).dismiss();
                    _focoCodigo.requestFocus();
                  },
                  icon: const Icon(Icons.cancel, size: 20, color: Colors.redAccent),
                  label: const Text('Parar', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: () {
                    _flutterTts.stop();
                    if (isLast) {
                      ShowCaseWidget.of(context).dismiss();
                      _focoCodigo.requestFocus();
                    } else {
                      ShowCaseWidget.of(context).next();
                    }
                  },
                  icon: Icon(isLast ? Icons.check_circle : Icons.arrow_forward_ios, size: 16),
                  label: Text(isLast ? 'Concluir' : 'Próximo', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarMensagemMascote(BuildContext showcaseContext) {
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
                      child: _buildMascoteImage(80, fit: BoxFit.contain),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E2C) : Colors.grey[100], borderRadius: BorderRadius.circular(16)),
                        child: Text(
                          "Olá! Sou o mascote da $_nomeEmpresa! 🍇\n\n"
                          "Neste Frente de Caixa (PDV) você pode:\n"
                          "• Buscar produtos e lançar no pedido\n"
                          "• Fazer Lançamento Avulso para vendas rápidas\n"
                          "• Aplicar descontos ou cancelar itens\n\n"
                          "Quer fazer um Tour Guiado rápido?",
                          style: TextStyle(fontSize: 14, color: textSecColor, height: 1.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          ShowCaseWidget.of(showcaseContext).startShowCase([
                            _keyBusca,
                            _keyCarrinho,
                            _keyAcoes,
                            _keyFinalizar,
                          ]);
                        },
                        icon: const Icon(Icons.slideshow, size: 24),
                        label: const Text('Iniciar Treinamento', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      )
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textColor,
                          side: BorderSide(color: textSecColor, width: 2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _focoCodigo.requestFocus();
                        },
                        child: const Text('Apenas Ler (Sair)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      )
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  void _abrirModalVendaAvulsa() {
    if (!_isCaixaAberto) {
      _mensagemPopup('ATENÇÃO: Abra o caixa na aba "Gestão de Caixa" para lançar itens!', Colors.redAccent);
      return;
    }

    final nomeController = TextEditingController(text: 'Venda de Açai');
    final valorController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Lançar Venda Avulsa (Direta)', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomeController,
                textCapitalization: TextCapitalization.characters,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'Descrição do Item',
                  labelStyle: TextStyle(color: textSecColor),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: valorController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
                decoration: InputDecoration(
                  labelText: 'Valor Total (R\$)',
                  labelStyle: TextStyle(color: textSecColor),
                  prefixText: 'R\$ ',
                  prefixStyle: const TextStyle(color: Colors.green, fontSize: 22, fontWeight: FontWeight.bold),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onSubmitted: (_) {
                  final double? valor = double.tryParse(valorController.text.replaceAll(',', '.'));
                  if (valor != null && valor > 0) {
                    _inserirAvulsoNoCarrinho(nomeController.text.trim(), valor);
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCELAR', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              onPressed: () {
                final double? valor = double.tryParse(valorController.text.replaceAll(',', '.'));
                if (valor == null || valor <= 0) {
                  _mensagemPopup('Digite um valor válido!', Colors.red);
                  return;
                }
                _inserirAvulsoNoCarrinho(nomeController.text.trim(), valor);
                Navigator.pop(context);
              },
              child: const Text('LANÇAR NO CAIXA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          ],
        );
      },
    );
  }

  void _inserirAvulsoNoCarrinho(String nome, double valor) {
    setState(() {
      _carrinho.add({
        'id': 0,
        'nome': nome.isEmpty ? 'ITEM AVULSO' : nome.toUpperCase(),
        'preco': valor,
        'quantidade': 1.0,
        'image_url': '',
      });
    });
    _focoCodigo.requestFocus();
  }

  Future<void> _tentarLancarProduto() async {
    if (!_isCaixaAberto) {
      _mensagemPopup('ATENÇÃO: Abra o caixa na aba "Gestão de Caixa" para lançar itens!', Colors.redAccent);
      return;
    }

    final termo = _codigoInputController.text.trim();
    if (termo.isEmpty) return;

    final double qtd = double.tryParse(_quantidadeController.text.replaceAll(',', '.')) ?? 1.0;

    setState(() => _buscando = true);

    try {
      final resultado = await _produtoService.buscarProdutos(1, nome: termo, limit: 30, semFoto: false);
      final List<dynamic> produtosEncontrados = resultado['produtos'] ?? [];

      if (produtosEncontrados.isEmpty) {
        _mensagemPopup('Nenhum produto encontrado!', Colors.red);
      } else if (produtosEncontrados.length == 1) {
        _verificarMontagemProduto(produtosEncontrados.first, qtd);
      } else {
        _abrirModalSelecaoProduto(produtosEncontrados, qtd);
      }
    } catch (_) {
      _mensagemPopup('Erro ao buscar produtos no servidor!', Colors.red);
    } finally {
      setState(() => _buscando = false);
      _focoCodigo.requestFocus();
    }
  }

  void _verificarMontagemProduto(dynamic produto, double qtd) async {
    final category = (produto['category'] ?? produto['Category'] ?? '').toString().toLowerCase();
    final nome = (produto['name'] ?? '').toString().toLowerCase();

    if (category.contains('montados') || category.contains('açai') || category.contains('açaí') || nome.contains('açai') || nome.contains('cupuaçu')) {
      setState(() => _buscando = true);

      final resAdicionais = await _produtoService.buscarProdutos(1, limit: 100, semFoto: false);
      final List<dynamic> todosProdutos = resAdicionais['produtos'] ?? [];

      final adicionaisDisponiveis = todosProdutos.where((p) {
        final cat = (p['category'] ?? p['Category'] ?? '').toString().toLowerCase();
        return cat.contains('adicional') || cat.contains('adicionais');
      }).toList();

      setState(() => _buscando = false);
      _abrirModalMontagemAcai(produto, adicionaisDisponiveis, qtd);
    } else {
      _inserirNoCarrinho(produto, qtd, []);
    }
  }

  void _abrirModalSelecaoProduto(List<dynamic> produtos, double qtd) {
    bool isMobileModal = MediaQuery.of(context).size.width < 800;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            width: isMobileModal ? double.infinity : 500,
            height: isMobileModal ? MediaQuery.of(context).size.height * 0.75 : 500,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Selecione o Produto Base', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 18)),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: produtos.length,
                    itemBuilder: (context, idx) {
                      final prod = produtos[idx];
                      final preco = double.tryParse((prod['price'] ?? 0).toString()) ?? 0.0;
                      final String imgUrl = prod['image_url'] ?? prod['ImageURL'] ?? '';
                      final List<String> fotos = imgUrl.split('|||').where((s) => s.isNotEmpty).toList();

                      return Card(
                        color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              width: 40, height: 40,
                              child: fotos.isEmpty || fotos.first == 'null'
                                ? Container(color: Colors.grey[300], child: const Icon(Icons.fastfood, color: Colors.grey))
                                : (fotos.first.startsWith('data:image')
                                    ? Image.memory(base64Decode(fotos.first.split(',')[1]), fit: BoxFit.cover)
                                    : Image.network(fotos.first, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)))
                            )
                          ),
                          title: Text((prod['name'] ?? '').toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                          subtitle: Text('Categoria: ${prod['category']} | R\$ ${preco.toStringAsFixed(2)}', style: TextStyle(color: textSecColor)),
                          trailing: Icon(Icons.arrow_forward_ios, size: 16, color: accentColor),
                          onTap: () {
                            Navigator.pop(context);
                            _verificarMontagemProduto(prod, qtd);
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () { Navigator.pop(context); _focoCodigo.requestFocus(); },
                    child: const Text('CANCELAR', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  void _abrirModalMontagemAcai(dynamic acaiBase, List<dynamic> adicionais, double qtdInicial) {
    List<dynamic> adicionaisEscolhidos = [];
    final pesoBaseController = TextEditingController(text: qtdInicial.toStringAsFixed(3).replaceAll('.', ','));
    int maxGratuitos = int.tryParse(acaiBase['max_adicionais_gratuitos']?.toString() ?? '0') ?? 0;

    bool isMobileModal = MediaQuery.of(context).size.width < 800;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            double qtdProdutosBase = double.tryParse(pesoBaseController.text.replaceAll(',', '.')) ?? 0.0;
            double precoBaseUnitario = double.tryParse((acaiBase['price'] ?? 0).toString()) ?? 0.0;
            double subtotalBase = precoBaseUnitario * qtdProdutosBase;

            List<dynamic> singleAddons = [];
            for (var ad in adicionaisEscolhidos) {
              int count = ad['quantidade'].toInt();
              for (int i = 0; i < count; i++) {
                singleAddons.add(ad);
              }
            }
            singleAddons.sort((a, b) => (a['preco'] as double).compareTo(b['preco'] as double));

            double subtotalAdicionais = 0.0;
            for (int i = 0; i < singleAddons.length; i++) {
              if (i >= maxGratuitos) {
                subtotalAdicionais += singleAddons[i]['preco'];
              }
            }

            double totalDoItemMontado = subtotalBase + subtotalAdicionais;

            return Dialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              insetPadding: const EdgeInsets.all(16),
              child: Container(
                width: isMobileModal ? double.infinity : 900,
                height: isMobileModal ? MediaQuery.of(context).size.height * 0.85 : 650,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    isMobileModal
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('MONTAGEM: ${(acaiBase['name'] ?? '').toString().toUpperCase()}', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('Total: R\$ ${nav(totalDoItemMontado)}', style: const TextStyle(color: Colors.green, fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            TextField(
                              controller: pesoBaseController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                              decoration: InputDecoration(
                                labelText: 'PESO (KG)',
                                labelStyle: TextStyle(fontSize: 11, color: accentColor, fontWeight: FontWeight.bold),
                                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onChanged: (_) => setModalState(() {}),
                            )
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MONTAGEM: ${(acaiBase['name'] ?? '').toString().toUpperCase()}',
                                    style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 18),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Total da Balança: R\$ ${nav(totalDoItemMontado)}',
                                    style: const TextStyle(color: Colors.green, fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 160,
                              child: TextField(
                                controller: pesoBaseController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                                decoration: InputDecoration(
                                  labelText: 'PESO (KG)',
                                  labelStyle: TextStyle(fontSize: 11, color: accentColor, fontWeight: FontWeight.bold),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                onChanged: (_) => setModalState(() {}),
                              ),
                            )
                          ],
                        ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: isMobileModal
                        ? Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Adicionais:', style: TextStyle(fontWeight: FontWeight.bold)),
                                  if (maxGratuitos > 0) Text('($maxGratuitos Grátis)', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: ListView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: adicionais.length,
                                  itemBuilder: (context, idx) {
                                    final ad = adicionais[idx];
                                    final precoAd = double.tryParse((ad['price'] ?? 0).toString()) ?? 0.0;
                                    final idAd = ad['id'] ?? ad['ID'];
                                    final String imgUrl = ad['image_url'] ?? ad['ImageURL'] ?? '';
                                    final List<String> fotos = imgUrl.split('|||').where((s) => s.isNotEmpty).toList();

                                    final idxEscolhido = adicionaisEscolhidos.indexWhere((item) => item['id'] == idAd);
                                    double qtdAtual = idxEscolhido >= 0 ? adicionaisEscolhidos[idxEscolhido]['quantidade'] : 0.0;

                                    return Card(
                                      color: isDark ? const Color(0xFF2A2D3E) : const Color(0xFFF8F9FA),
                                      margin: const EdgeInsets.symmetric(vertical: 4),
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 35, height: 35,
                                              child: fotos.isEmpty || fotos.first == 'null'
                                                ? const Icon(Icons.fastfood, color: Colors.grey)
                                                : (fotos.first.startsWith('data:image')
                                                    ? Image.memory(base64Decode(fotos.first.split(',')[1]), fit: BoxFit.cover)
                                                    : Image.network(fotos.first, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)))
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text((ad['name'] ?? '').toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 11), maxLines: 2),
                                                  Text('+R\$ ${precoAd.toStringAsFixed(2)}', style: TextStyle(color: textSecColor, fontSize: 11)),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                InkWell(
                                                  onTap: qtdAtual > 0 ? () {
                                                    setModalState(() {
                                                      if (qtdAtual <= 1) { adicionaisEscolhidos.removeAt(idxEscolhido); }
                                                      else { adicionaisEscolhidos[idxEscolhido]['quantidade'] -= 1; }
                                                    });
                                                  } : null,
                                                  child: Padding(padding: const EdgeInsets.all(8.0), child: Icon(Icons.remove, size: 18, color: qtdAtual > 0 ? Colors.red : Colors.grey)),
                                                ),
                                                Text('${qtdAtual.toInt()}', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                                InkWell(
                                                  onTap: () {
                                                    setModalState(() {
                                                      if (idxEscolhido >= 0) { adicionaisEscolhidos[idxEscolhido]['quantidade'] += 1; }
                                                      else {
                                                        adicionaisEscolhidos.add({
                                                          'id': idAd, 'nome': ad['name'] ?? '', 'preco': precoAd, 'quantidade': 1.0, 'unidade': ad['unidade_medida'] ?? 'Unid',
                                                        });
                                                      }
                                                    });
                                                  },
                                                  child: const Padding(padding: EdgeInsets.all(8.0), child: Icon(Icons.add, size: 18, color: Colors.green)),
                                                ),
                                              ],
                                            )
                                          ],
                                        ),
                                      ),
                                    );
                                  }
                                )
                              ),
                              Divider(color: textSecColor),
                              Container(
                                height: 120,
                                padding: const EdgeInsets.only(top: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Resumo: ${qtdProdutosBase.toStringAsFixed(3)} kg', style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 12)),
                                    Expanded(
                                      child: ListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: adicionaisEscolhidos.length,
                                        itemBuilder: (context, i) {
                                          final item = adicionaisEscolhidos[i];
                                          return Text('• ${item['quantidade'].toInt()}x ${item['nome']}', style: TextStyle(color: textSecColor, fontSize: 11));
                                        },
                                      ),
                                    )
                                  ],
                                ),
                              )
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Selecione os adicionais (Utilize + e - para alterar a quantidade):', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor)),
                                        if (maxGratuitos > 0)
                                          Text('Você tem $maxGratuitos opções grátis!', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Expanded(
                                      child: ListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: adicionais.length,
                                        itemBuilder: (context, idx) {
                                          final ad = adicionais[idx];
                                          final precoAd = double.tryParse((ad['price'] ?? 0).toString()) ?? 0.0;
                                          final idAd = ad['id'] ?? ad['ID'];
                                          final unidade = (ad['unidade_medida'] ?? 'Unid').toString();
                                          final String imgUrl = ad['image_url'] ?? ad['ImageURL'] ?? '';
                                          final List<String> fotos = imgUrl.split('|||').where((s) => s.isNotEmpty).toList();

                                          final idxEscolhido = adicionaisEscolhidos.indexWhere((item) => item['id'] == idAd);
                                          double qtdAtual = idxEscolhido >= 0 ? adicionaisEscolhidos[idxEscolhido]['quantidade'] : 0.0;

                                          return Card(
                                            elevation: 0,
                                            color: isDark
                                              ? (idx % 2 == 0 ? const Color(0xFF1E1E2C) : const Color(0xFF2A2D3E))
                                              : (idx % 2 == 0 ? Colors.white : const Color(0xFFF8F9FA)),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                              side: BorderSide(color: qtdAtual > 0 ? accentColor : Colors.transparent, width: 1.5)
                                            ),
                                            margin: const EdgeInsets.symmetric(vertical: 3),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              child: Row(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(6),
                                                    child: SizedBox(
                                                      width: 45, height: 45,
                                                      child: fotos.isEmpty || fotos.first == 'null'
                                                        ? Container(color: Colors.grey[300], child: const Icon(Icons.fastfood, color: Colors.grey))
                                                        : (fotos.first.startsWith('data:image')
                                                            ? Image.memory(base64Decode(fotos.first.split(',')[1]), fit: BoxFit.cover)
                                                            : Image.network(fotos.first, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)))
                                                    )
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text((ad['name'] ?? '').toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: textColor, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                                                        const SizedBox(height: 2),
                                                        Text('R\$ ${precoAd.toStringAsFixed(2)} / $unidade', style: TextStyle(color: textSecColor, fontSize: 12)),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    decoration: BoxDecoration(
                                                      border: Border.all(color: isDark ? Colors.white24 : Colors.grey[300]!),
                                                      borderRadius: BorderRadius.circular(8),
                                                      color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        InkWell(
                                                          onTap: qtdAtual > 0 ? () {
                                                            setModalState(() {
                                                              if (qtdAtual <= 1) {
                                                                adicionaisEscolhidos.removeAt(idxEscolhido);
                                                              } else {
                                                                adicionaisEscolhidos[idxEscolhido]['quantidade'] -= 1;
                                                              }
                                                            });
                                                          } : null,
                                                          borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                                                          child: Padding(
                                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                            child: Icon(Icons.remove, size: 20, color: qtdAtual > 0 ? Colors.red : Colors.grey[400]),
                                                          ),
                                                        ),
                                                        SizedBox(
                                                          width: 30,
                                                          child: Text('${qtdAtual.toInt()}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: qtdAtual > 0 ? accentColor : Colors.grey)),
                                                        ),
                                                        InkWell(
                                                          onTap: () {
                                                            setModalState(() {
                                                              if (idxEscolhido >= 0) {
                                                                adicionaisEscolhidos[idxEscolhido]['quantidade'] += 1;
                                                              } else {
                                                                adicionaisEscolhidos.add({
                                                                  'id': idAd,
                                                                  'nome': ad['name'] ?? '',
                                                                  'preco': precoAd,
                                                                  'quantidade': 1.0,
                                                                  'unidade': unidade,
                                                                });
                                                              }
                                                            });
                                                          },
                                                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                                                          child: const Padding(
                                                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                            child: Icon(Icons.add, size: 20, color: Colors.green),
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
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              VerticalDivider(width: 24, thickness: 1, color: isDark ? Colors.white10 : Colors.black12),
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Resumo da Balança:', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor)),
                                    const SizedBox(height: 8),
                                    Text('• AÇAÍ BASE: ${qtdProdutosBase.toStringAsFixed(3)} kg', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                    Divider(color: isDark ? Colors.white10 : Colors.black12),
                                    Expanded(
                                      child: adicionaisEscolhidos.isEmpty
                                        ? Center(child: Text('Nenhum adicional selecionado', style: TextStyle(color: isDark ? Colors.white30 : Colors.grey, fontStyle: FontStyle.italic)))
                                        : ListView.builder(
                                            physics: const BouncingScrollPhysics(),
                                            itemCount: adicionaisEscolhidos.length,
                                            itemBuilder: (context, i) {
                                              final item = adicionaisEscolhidos[i];
                                              final formatoQtd = item['quantidade'].toInt().toString();
                                              return Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 4),
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('• ', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                                                    Expanded(child: Text('${item['nome'].toString().toUpperCase()} (${item['unidade']})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor))),
                                                    Text('x$formatoQtd', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('CANCELAR', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: accentColor, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          onPressed: () {
                            _inserirNoCarrinho(acaiBase, qtdProdutosBase, adicionaisEscolhidos);
                            Navigator.pop(context);
                          },
                          child: const Text('CONFIRMAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        )
                      ],
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String nav(double valor) {
    return valor.toStringAsFixed(2).replaceAll('.', ',');
  }

  void _inserirNoCarrinho(dynamic produto, double qtd, List<dynamic> adicionais) {
    int maxGratuitos = int.tryParse(produto['max_adicionais_gratuitos']?.toString() ?? '0') ?? 0;

    setState(() {
      _produtoUltimoLancado = Map<String, dynamic>.from(produto);
      final idProduto = produto['id'] ?? produto['ID'];
      double precoBaseUnitario = double.tryParse((produto['price'] ?? 0).toString()) ?? 0.0;

      double subtotalItemCompleto = precoBaseUnitario * qtd;

      String nomeCompleto = '${(produto['name'] ?? '').toString().toUpperCase()} (${qtd.toStringAsFixed(3)} KG)';

      if (adicionais.isNotEmpty) {
        final nomesAdicionais = adicionais.map((a) => '${a['quantidade'].toInt()}x ${a['nome']}').join(', ');
        nomeCompleto += ' COM [$nomesAdicionais]';

        List<dynamic> singleAddons = [];
        for (var ad in adicionais) {
          int count = ad['quantidade'].toInt();
          for (int i = 0; i < count; i++) {
            singleAddons.add(ad);
          }
        }
        singleAddons.sort((a, b) => (a['preco'] as double).compareTo(b['preco'] as double));

        double subtotalAdicionais = 0.0;
        for (int i = 0; i < singleAddons.length; i++) {
          if (i >= maxGratuitos) {
            subtotalAdicionais += singleAddons[i]['preco'];
          }
        }
        subtotalItemCompleto += subtotalAdicionais;
      }

      _carrinho.add({
        'id': idProduto,
        'nome': nomeCompleto,
        'preco': subtotalItemCompleto,
        'quantidade': 1.0,
        'image_url': produto['image_url'] ?? '',
      });

      _codigoInputController.clear();
      _quantidadeController.text = '1.000';
    });
    _focoCodigo.requestFocus();
  }

  Future<void> _gerarCupomBalcaoPdf(String idVenda, String cliente, String telefone, String formaPgto) async {
    final pdf = pw.Document();

    pw.ImageProvider? logoImage;
    try {
      final ByteData bytes = await rootBundle.load('assets/images/logo.jpg');
      logoImage = pw.MemoryImage(bytes.buffer.asUint8List());
    } catch (_) {}

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(12),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: logoImage != null
                    ? pw.Container(width: 55, height: 55, child: pw.Image(logoImage))
                    : pw.SizedBox.shrink(),
              ),
              pw.SizedBox(height: 4),
              pw.Center(child: pw.Text(_nomeEmpresa.toUpperCase(), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold))),
              pw.Center(child: pw.Text('VENDA DE BALCÃO (PDV)', style: const pw.TextStyle(fontSize: 9))),
              pw.SizedBox(height: 6),
              pw.Text('CUPOM DOC #$idVenda', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.Text('CLIENTE: $cliente', style: const pw.TextStyle(fontSize: 10)),
              if (telefone.isNotEmpty) pw.Text('FONE: $telefone', style: const pw.TextStyle(fontSize: 10)),
              pw.Text('PAGAMENTO: $formaPgto', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              pw.Center(child: pw.Text('ITENS DO CUPOM', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
              pw.SizedBox(height: 4),
              ..._carrinho.map((item) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(item['nome'].toString().toUpperCase(), style: const pw.TextStyle(fontSize: 9)),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('Total do Item:', style: pw.TextStyle(color: PdfColors.grey700, fontSize: 9)),
                          pw.Text('R\$ ${item['preco'].toStringAsFixed(2).replaceAll('.', ',')}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),
              if (_descontoVenda > 0)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('DESCONTO:', style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('-R\$ ${_descontoVenda.toStringAsFixed(2).replaceAll('.', ',')}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('TOTAL GERAL:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.Text('R\$ ${_totalGeral.toStringAsFixed(2).replaceAll('.', ',')}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 15),
              pw.Center(child: pw.Text('Obrigado pela preferência!', style: const pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic))),
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(bytes: await pdf.save(), filename: 'Cupom_PDV_$idVenda.pdf');
  }

  void _abrirDialogDesconto() {
    final ctrl = TextEditingController(text: _descontoVenda.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Aplicar Desconto (R\$)', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            labelText: 'Valor do Desconto',
            labelStyle: TextStyle(color: textSecColor),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: accentColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: () {
              setState(() => _descontoVenda = double.tryParse(ctrl.text) ?? 0.0);
              Navigator.pop(context);
              _focoCodigo.requestFocus();
            },
            child: const Text('Aplicar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  void _addAoCarrinhoBotoes(dynamic item, double novaQtd) {
    setState(() { item['quantidade'] = novaQtd; });
  }

  void _mensagemPopup(String msg, Color col) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)), backgroundColor: col, behavior: SnackBarBehavior.floating));
  }

  double get _subtotal {
    return _carrinho.fold(0.0, (total, item) => total + (item['preco'] * item['quantidade']));
  }

  double get _totalGeral {
    double res = _subtotal - _descontoVenda;
    return res < 0 ? 0 : res;
  }

  void _limparCaixa() {
    setState(() {
      _carrinho.clear();
      _produtoUltimoLancado = null;
      _descontoVenda = 0;
      _nomeClienteController.clear();
      _telefoneClienteController.clear();
      _emailClienteController.clear();
    });
    _focoCodigo.requestFocus();
  }

  void _finalizarVenda() async {
    if (!_isCaixaAberto) {
      _mensagemPopup('ATENÇÃO: Abra o caixa na aba "Gestão de Caixa" para finalizar!', Colors.redAccent);
      return;
    }

    if (_carrinho.isEmpty) return;

    bool erroFormaPagamento = false;
    bool vendaConfirmada = false;
    bool salvandoVenda = false;
    String idVendaCriada = 'NF';
    String nClienteSalvo = '';
    String tClienteSalvo = '';

    bool isMobileModal = MediaQuery.of(context).size.width < 800;
    String? formaSelecionada;
    final valorRecebidoController = TextEditingController(text: _totalGeral.toStringAsFixed(2));

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            double valorRecebido = double.tryParse(valorRecebidoController.text.replaceAll(',', '.')) ?? _totalGeral;
            double troco = valorRecebido - _totalGeral;
            if (troco < 0) troco = 0;

            return AlertDialog(
              backgroundColor: cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                vendaConfirmada ? 'PAGAMENTO CONFIRMADO!' : 'SELECIONE O PAGAMENTO',
                style: TextStyle(fontWeight: FontWeight.w900, color: vendaConfirmada ? Colors.green : accentColor),
              ),
              content: SizedBox(
                width: isMobileModal ? double.infinity : 450,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total da Venda: R\$ ${_totalGeral.toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: textColor)),
                    const SizedBox(height: 24),
                    Text('Forma de Pagamento:', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: formaSelecionada,
                      hint: Text('Selecione a forma de pagamento...', style: TextStyle(color: textSecColor)),
                      dropdownColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        errorText: erroFormaPagamento ? 'Obrigatório selecionar!' : null,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Dinheiro', child: Text('💵 DINHEIRO')),
                        DropdownMenuItem(value: 'Credito', child: Text('💳 CARTÃO DE CRÉDITO')),
                        DropdownMenuItem(value: 'Debito', child: Text('💳 CARTÃO DE DÉBITO')),
                        DropdownMenuItem(value: 'Pix', child: Text('📱 PIX')),
                      ],
                      onChanged: vendaConfirmada
                          ? null
                          : (val) {
                              setDialogState(() {
                                formaSelecionada = val;
                                erroFormaPagamento = false;
                              });
                            },
                    ),
                    if (formaSelecionada == 'Dinheiro') ...[
                      const SizedBox(height: 24),
                      Text('Valor Entregue pelo Cliente:', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: valorRecebidoController,
                        enabled: !vendaConfirmada,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          prefixText: 'R\$ ',
                          prefixStyle: TextStyle(color: textSecColor, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        onChanged: (text) {
                          setDialogState(() {});
                        },
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E2C) : Colors.amber[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.withOpacity(0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('TROCO:', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: textColor)),
                            Text('R\$ ${troco.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: Colors.red)),
                          ],
                        ),
                      )
                    ]
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: salvandoVenda
                      ? null
                      : () {
                          Navigator.pop(context);
                          if (vendaConfirmada) {
                            _limparCaixa();
                          } else {
                            _focoCodigo.requestFocus();
                          }
                        },
                  child: Text(
                    vendaConfirmada ? 'FECHAR' : 'VOLTAR',
                    style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    disabledBackgroundColor: Colors.grey.withOpacity(0.25),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: vendaConfirmada
                      ? () async {
                          await _gerarCupomBalcaoPdf(idVendaCriada, nClienteSalvo, tClienteSalvo, formaSelecionada!);
                          if (context.mounted) Navigator.pop(context);
                          _limparCaixa();
                        }
                      : null,
                  icon: const Icon(Icons.print, color: Colors.white, size: 18),
                  label: const Text('IMPRIMIR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    disabledBackgroundColor: Colors.green.withOpacity(0.3),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: (vendaConfirmada || salvandoVenda)
                      ? null
                      : () async {
                          if (formaSelecionada == null) {
                            setDialogState(() => erroFormaPagamento = true);
                            return;
                          }

                          setDialogState(() => salvandoVenda = true);

                          final nCliente = _nomeClienteController.text.trim().isEmpty
                              ? 'Consumidor Final'
                              : _nomeClienteController.text.trim();
                          final tCliente = _telefoneClienteController.text.trim();
                          final eCliente = _emailClienteController.text.trim();

                          final listaItensMapeados = _carrinho.map((item) => {
                            'produto_id': item['id'],
                            'quantidade': item['quantidade'],
                            'subtotal': item['preco'],
                            'nome_avulso': item['nome'],
                          }).toList();

                          final dadosVenda = {
                            'cliente_nome': nCliente,
                            'cliente_telefone': tCliente,
                            'cliente_email': eCliente,
                            'tipo_entrega': 'Balcao',
                            'status': 'Finalizado',
                            'forma_pagamento': formaSelecionada!,
                            'desconto': _descontoVenda,
                            'valor_total': _totalGeral,
                            'itens': listaItensMapeados,
                          };

                          final resposta = await _vendasService.finalizarVendaBalcao(dadosVenda);

                          if (resposta['success'] == true || resposta['id'] != null) {
                            setDialogState(() {
                              salvandoVenda = false;
                              vendaConfirmada = true;
                              idVendaCriada = (resposta['id'] ?? 'NF').toString();
                              nClienteSalvo = nCliente;
                              tClienteSalvo = tCliente;
                            });
                            _mensagemPopup('Pagamento confirmado! Você já pode imprimir o cupom ou fechar.', Colors.green);
                          } else {
                            setDialogState(() => salvandoVenda = false);
                            _mensagemPopup(resposta['message'] ?? 'Erro ao salvar venda.', Colors.red);
                          }
                        },
                  child: Text(
                    salvandoVenda ? 'SALVANDO...' : 'CONFIRMAR PAGAMENTO',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTextFieldCustomizado(TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: textSecColor, fontSize: 13),
          prefixIcon: Icon(icon, color: accentColor, size: 20),
          filled: true,
          fillColor: isDark ? const Color(0xFF1E1E2C) : const Color(0xFFF1F3F4),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _itemMenuCustom(String rotulo, VoidCallback click, Color colorBg, Color colorText) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorBg,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: click,
          child: Text(rotulo, style: TextStyle(color: colorText, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
        ),
      ),
    );
  }

  Widget _buildBusca(bool isMobile, BuildContext showcaseContext) {
    Widget codeField = Showcase.withWidget(
      key: _keyBusca,
      container: _buildTooltipMascote(showcaseContext, _textosMascote[0], false),
      child: TextField(
        controller: _codigoInputController,
        focusNode: _focoCodigo,
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: isMobile ? 16 : 20, fontWeight: FontWeight.bold, color: textColor),
        decoration: InputDecoration(
          labelText: 'CÓDIGO OU NOME (BASE)',
          labelStyle: TextStyle(fontSize: 13, color: textSecColor),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: accentColor, width: 2)),
          filled: true, fillColor: cardColor,
          contentPadding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
          suffixIcon: IconButton(
            icon: Icon(Icons.search, color: accentColor),
            onPressed: _tentarLancarProduto,
          )
        ),
        onSubmitted: (_) => _tentarLancarProduto(),
      ),
    );

    Widget weightField = TextField(
      controller: _quantidadeController,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: isMobile ? 16 : 20, fontWeight: FontWeight.bold, color: textColor),
      decoration: InputDecoration(
        labelText: 'PESO (KG)',
        labelStyle: TextStyle(fontSize: 13, color: textSecColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[300]!)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: accentColor, width: 2)),
        filled: true, fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 22),
      ),
      onSubmitted: (_) => _tentarLancarProduto(),
    );

    Widget btn = ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: accentColor,
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
      ),
      onPressed: _tentarLancarProduto,
      child: const Text('LANÇAR', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1)),
    );

    return isMobile
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            codeField,
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: weightField),
                const SizedBox(width: 12),
                btn,
              ],
            )
          ],
        )
      : Row(
          children: [
            Expanded(flex: 4, child: codeField),
            const SizedBox(width: 16),
            Expanded(flex: 1, child: weightField),
            const SizedBox(width: 16),
            btn,
          ],
        );
  }

  Widget _buildCarrinho(bool isMobile, BuildContext showcaseContext) {
    Widget emptyCart = Showcase.withWidget(
      key: _keyCarrinho,
      container: _buildTooltipMascote(showcaseContext, _textosMascote[1], false),
      child: Text(
        'CAIXA AGUARDANDO LANÇAMENTO...',
        style: TextStyle(color: isDark ? Colors.white30 : Colors.grey[400], fontWeight: FontWeight.w900, letterSpacing: isMobile ? 1 : 2, fontSize: isMobile ? 12 : 16),
        textAlign: TextAlign.center,
      ),
    );

    Widget cartHeader = Showcase.withWidget(
      key: _carrinho.isNotEmpty ? _keyCarrinho : GlobalKey(),
      container: _buildTooltipMascote(showcaseContext, _textosMascote[1], false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.grey[200]!, width: 2)),
        ),
        child: Row(
          children: [
            Text('ITEM', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor, fontSize: 12)),
            const Spacer(),
            Text('QTD', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor, fontSize: 12)),
            if (!isMobile) const SizedBox(width: 80),
            if (!isMobile) Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold, color: textSecColor, fontSize: 12)),
            if (!isMobile) const SizedBox(width: 60),
          ],
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey[200]!, width: 2),
        borderRadius: BorderRadius.circular(16),
        color: cardColor,
      ),
      child: _carrinho.isEmpty
        ? Center(child: emptyCart)
        : Column(
            children: [
              cartHeader,
              Expanded(
                child: ListView.builder(
                  itemCount: _carrinho.length,
                  itemBuilder: (context, idx) {
                    final item = _carrinho[idx];

                    return Container(
                      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: isMobile ? 12 : 20),
                      decoration: BoxDecoration(
                        color: isDark
                          ? (idx % 2 == 0 ? Colors.transparent : const Color(0xFF1E1E2C))
                          : (idx % 2 == 0 ? Colors.transparent : const Color(0xFFF9F9F9)),
                        border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : const Color(0xFFEEEEEE))),
                      ),
                      child: isMobile
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 26, height: 26,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                                      child: Text('${idx + 1}', style: TextStyle(fontWeight: FontWeight.w900, color: accentColor, fontSize: 12)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(item['nome'].toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textColor))),
                                    IconButton(
                                      icon: const Icon(Icons.delete_forever, color: Colors.red, size: 20),
                                      onPressed: () => setState(() => _carrinho.removeAt(idx)),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        border: Border.all(color: isDark ? Colors.white24 : Colors.grey[300]!),
                                        borderRadius: BorderRadius.circular(8)
                                      ),
                                      child: Row(
                                        children: [
                                          InkWell(
                                            onTap: () {
                                              if (item['quantidade'] > 1) {
                                                _addAoCarrinhoBotoes(item, item['quantidade'] - 1);
                                              } else {
                                                setState(() => _carrinho.removeAt(idx));
                                              }
                                            },
                                            child: const Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Icon(Icons.remove, color: Colors.redAccent, size: 18)),
                                          ),
                                          SizedBox(width: 24, child: Text('${item['quantidade'].toStringAsFixed(0)}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: textColor))),
                                          InkWell(
                                            onTap: () => _addAoCarrinhoBotoes(item, item['quantidade'] + 1),
                                            child: const Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Icon(Icons.add, color: Colors.green, size: 18)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text('R\$ ${(item['preco'] * item['quantidade']).toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: accentColor)),
                                  ],
                                )
                              ],
                            )
                          : Row(
                              children: [
                                Container(
                                  width: 30, height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                  child: Text('${idx + 1}', style: TextStyle(fontWeight: FontWeight.w900, color: accentColor)),
                                ),
                                const SizedBox(width: 20),
                                Expanded(child: Text(item['nome'].toString().toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor))),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 24),
                                      onPressed: () {
                                        if (item['quantidade'] > 1) {
                                          _addAoCarrinhoBotoes(item, item['quantidade'] - 1);
                                        } else {
                                          setState(() => _carrinho.removeAt(idx));
                                        }
                                      },
                                    ),
                                    SizedBox(width: 30, child: Text('${item['quantidade'].toStringAsFixed(0)}', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: textColor))),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, color: Colors.green, size: 24),
                                      onPressed: () => _addAoCarrinhoBotoes(item, item['quantidade'] + 1),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 40),
                                SizedBox(
                                  width: 100,
                                  child: Text('R\$ ${(item['preco'] * item['quantidade']).toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: accentColor), textAlign: TextAlign.right),
                                ),
                                const SizedBox(width: 20),
                                IconButton(
                                  icon: const Icon(Icons.delete_forever, color: Colors.red, size: 24),
                                  onPressed: () => setState(() => _carrinho.removeAt(idx)),
                                )
                              ],
                            ),
                    );
                  },
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildFinalizar(bool isMobile, BuildContext showcaseContext) {
    Widget btnFinalizar = Showcase.withWidget(
      key: _keyFinalizar,
      container: _buildTooltipMascote(showcaseContext, _textosMascote[3], true),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 0 : 40, vertical: isMobile ? 20 : 25),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _finalizarVenda,
        icon: Icon(Icons.payment, color: Colors.white, size: isMobile ? 24 : 28),
        label: Text(
          'IR PARA PAGAMENTO',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: isMobile ? 16 : 18, letterSpacing: 1),
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 30),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 20, offset: const Offset(0, 5))]),
      child: isMobile
          ? Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Subtotal:', style: TextStyle(fontSize: 14, color: textSecColor, fontWeight: FontWeight.bold)),
                    Text('R\$ ${_subtotal.toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontSize: 14, color: textSecColor, fontWeight: FontWeight.bold)),
                  ]
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Desconto:', style: TextStyle(fontSize: 14, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    Text('- R\$ ${_descontoVenda.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 14, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ]
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('TOTAL:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textSecColor)),
                    Text('R\$ ${_totalGeral.toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: accentColor)),
                  ]
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: btnFinalizar,
                )
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Subtotal: R\$ ${_subtotal.toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontSize: 16, color: textSecColor, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Desconto: R\$ ${_descontoVenda.toStringAsFixed(2).replaceAll('.', ',')}', style: const TextStyle(fontSize: 16, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ],
                ),
                Row(
                  children: [
                    Text('TOTAL: ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: textSecColor)),
                    Text('R\$ ${_totalGeral.toStringAsFixed(2).replaceAll('.', ',')}', style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, color: accentColor)),
                  ],
                ),
                btnFinalizar
              ],
            ),
    );
  }

  Widget _buildSidebarAcoes(bool isMobile, BuildContext showcaseContext) {
    Widget campoNome = Showcase.withWidget(
      key: _keyAcoes,
      container: _buildTooltipMascote(showcaseContext, _textosMascote[2], false),
      child: _buildTextFieldCustomizado(_nomeClienteController, 'Nome do Cliente', Icons.person),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isMobile)
          Center(
            child: Container(
              width: 110, height: 110,
              margin: const EdgeInsets.only(bottom: 24, top: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: accentColor.withOpacity(0.3), blurRadius: 15, spreadRadius: 1)],
                border: Border.all(color: accentColor, width: 3),
                image: DecorationImage(image: _obterLogoProvider(), fit: BoxFit.cover),
              ),
            ),
          ),

        if (isMobile)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text('DADOS DO CLIENTE & AÇÕES', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 16)),
          ),

        campoNome,
        _buildTextFieldCustomizado(_telefoneClienteController, 'Telefone/WhatsApp', Icons.phone),
        _buildTextFieldCustomizado(_emailClienteController, 'E-mail (Recibos)', Icons.email),

        if (!isMobile) const Spacer(),
        if (isMobile) const SizedBox(height: 8),

        _itemMenuCustom('LANÇAR VALOR AVULSO', _abrirModalVendaAvulsa, isDark ? Colors.green.withOpacity(0.2) : const Color(0xFFE8F5E9), Colors.green),
        _itemMenuCustom('DESCONTO (R\$)', _abrirDialogDesconto, isDark ? Colors.orange.withOpacity(0.2) : Colors.orange[50]!, Colors.orange),
        _itemMenuCustom('CANCELAR ITEM', () { if (_carrinho.isNotEmpty) setState(() => _carrinho.removeLast()); }, isDark ? Colors.red.withOpacity(0.1) : Colors.red[50]!, Colors.redAccent),
        _itemMenuCustom('CANCELAR VENDA', () { setState(() { _carrinho.clear(); _produtoUltimoLancado = null; _descontoVenda = 0; _nomeClienteController.clear(); _telefoneClienteController.clear(); _emailClienteController.clear(); }); }, isDark ? Colors.red.withOpacity(0.2) : Colors.red[100]!, Colors.red),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 900;

    return ShowCaseWidget(
      onStart: (index, key) => _playAudioForStep(index),
      onComplete: (index, key) => _flutterTts.stop(),
      onFinish: () {
        _flutterTts.stop();
        if (_isCaixaAberto) _focoCodigo.requestFocus();
      },
      builder: (showcaseContext) {
        return ValueListenableBuilder<bool>(
          valueListenable: _isDarkModeNotifier,
          builder: (context, isDarkValue, child) {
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
                            colors: isDark
                                ? [const Color(0xFF1E1E2C), const Color(0xFF2A2D3E)]
                                : [accentColor, accentColor.withOpacity(0.8)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            )
                          ],
                          border: Border(bottom: BorderSide(color: accentColor.withOpacity(0.5), width: 2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                                    tooltip: 'Abrir Menu',
                                    onPressed: () {
                                      context.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
                                    },
                                  ),
                                  if (!isMobile) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 45, height: 45,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                        boxShadow: [
                                          BoxShadow(color: Colors.white.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)
                                        ],
                                        image: DecorationImage(image: _obterLogoProvider(), fit: BoxFit.cover),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_nomeEmpresa.toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: isMobile ? 14 : 16), overflow: TextOverflow.ellipsis),
                                        const Text('PONTO DE VENDA (PDV)', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 10)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
                                  tooltip: 'Alternar Tema',
                                  onPressed: () {
                                    _isDarkModeNotifier.value = !_isDarkModeNotifier.value;
                                  },
                                ),
                                if (!isMobile) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _isCaixaAberto ? Colors.greenAccent.withOpacity(0.15) : Colors.redAccent.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(30),
                                      border: Border.all(color: _isCaixaAberto ? Colors.greenAccent.withOpacity(0.5) : Colors.redAccent.withOpacity(0.5)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(_isCaixaAberto ? Icons.point_of_sale : Icons.lock, color: _isCaixaAberto ? Colors.greenAccent : Colors.redAccent, size: 16),
                                        const SizedBox(width: 8),
                                        Text(_isCaixaAberto ? 'CAIXA ABERTO' : 'CAIXA FECHADO', style: TextStyle(color: _isCaixaAberto ? Colors.greenAccent : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                      ],
                                    ),
                                  ),
                                ]
                              ],
                            )
                          ],
                        ),
                      ),

                      Expanded(
                        child: _carregandoCaixa
                          ? Center(child: CircularProgressIndicator(color: accentColor))
                          : isMobile
                            ? SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildBusca(true, showcaseContext),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      height: 400,
                                      child: _buildCarrinho(true, showcaseContext),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFinalizar(true, showcaseContext),
                                    const SizedBox(height: 32),
                                    _buildSidebarAcoes(true, showcaseContext),
                                  ],
                                ),
                              )
                            : Row(
                                children: [
                                  Container(
                                    width: 320,
                                    color: cardColor,
                                    padding: const EdgeInsets.all(24),
                                    child: _buildSidebarAcoes(false, showcaseContext),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(30),
                                      child: Column(
                                        children: [
                                          _buildBusca(false, showcaseContext),
                                          const SizedBox(height: 30),
                                          Expanded(
                                            child: _buildCarrinho(false, showcaseContext),
                                          ),
                                          const SizedBox(height: 30),
                                          _buildFinalizar(false, showcaseContext),
                                        ],
                                      ),
                                    ),
                                  )
                                ],
                              ),
                      )
                    ],
                  ),
                  if (!isMobile)
                    Positioned(
                      bottom: 180,
                      right: 40,
                      child: GestureDetector(
                        onTap: () => _mostrarMensagemMascote(showcaseContext),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withOpacity(0.5),
                                blurRadius: 20,
                                spreadRadius: 2,
                                offset: const Offset(0, 5),
                              )
                            ]
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(100),
                            child: _buildMascoteImage(80),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}