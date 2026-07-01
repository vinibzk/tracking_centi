import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

// ─── Modelo de dados para uma deteção ───────────────────────────────────────

class Detecao {
  final String objeto;
  final double confianca;
  final Map<String, int> boundingBox;

  Detecao({
    required this.objeto,
    required this.confianca,
    required this.boundingBox,
  });

  factory Detecao.fromJson(Map<String, dynamic> json) {
    return Detecao(
      objeto: json['objeto'] ?? 'Desconhecido',
      confianca: (json['confianca'] ?? 0).toDouble(),
      boundingBox: {
        'x1': json['bounding_box']['x1'],
        'y1': json['bounding_box']['y1'],
        'x2': json['bounding_box']['x2'],
        'y2': json['bounding_box']['y2'],
      },
    );
  }
}

// ─── Modelo de resposta do servidor ─────────────────────────────────────────

class RespostaServidor {
  final bool sucesso;
  final String? erro;
  final String? arquivo;
  final int? largura;
  final int? altura;
  final List<Detecao> deteccoes;
  final int totalObjetos;
  final double tempoProcessamento;
  final List<String> logs;

  RespostaServidor({
    required this.sucesso,
    this.erro,
    this.arquivo,
    this.largura,
    this.altura,
    this.deteccoes = const [],
    this.totalObjetos = 0,
    this.tempoProcessamento = 0,
    this.logs = const [],
  });

  factory RespostaServidor.fromJson(Map<String, dynamic> json) {
    final detList = (json['deteccoes'] as List<dynamic>? ?? [])
        .map((d) => Detecao.fromJson(d as Map<String, dynamic>))
        .toList();

    return RespostaServidor(
      sucesso: json['sucesso'] ?? false,
      erro: json['erro'],
      arquivo: json['arquivo'],
      largura: json['largura'],
      altura: json['altura'],
      deteccoes: detList,
      totalObjetos: json['total_objetos'] ?? 0,
      tempoProcessamento: (json['tempo_processamento'] ?? 0).toDouble(),
      logs: List<String>.from(json['logs'] ?? []),
    );
  }

  factory RespostaServidor.erro(String mensagem) {
    return RespostaServidor(sucesso: false, erro: mensagem);
  }
}


// ─── Página principal ────────────────────────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  File? _imagem;
  bool _loading = false;
  RespostaServidor? _resposta;
  final List<String> _logsLocais = [];
  bool _mostrarLogs = false;

  final picker = ImagePicker();

  // 🔴 Altera o IP aqui conforme o teu ambiente:
  // Android Emulator → 10.0.2.2
  // Telemóvel real   → IP do PC na rede local (ex: 192.168.1.10)
  //static const String _serverUrl = "http://192.168.137.1:5000/upload";
  final String _serverUrl = 'https://a4d1-62-28-150-19.ngrok-free.app/upload';

  void _log(String msg) {
    final ts = DateTime.now().toString().substring(11, 19);
    setState(() => _logsLocais.add("[$ts] $msg"));
    debugPrint("[LOG] $msg");
  }
 
  Future<void> _tirarFoto() async {
    _log("A abrir câmara...");
    final foto = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (foto != null) {
      setState(() {
        _imagem = File(foto.path);
        _resposta = null;
      });
      _log("Foto tirada: ${foto.path.split('/').last}");
    } else {
      _log("Câmara cancelada pelo utilizador.");
    }
  }

  Future<void> _escolherGaleria() async {
    _log("A abrir galeria...");
    final foto = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (foto != null) {
      setState(() {
        _imagem = File(foto.path);
        _resposta = null;
      });
      _log("Imagem selecionada: ${foto.path.split('/').last}");
    } else {
      _log("Galeria cancelada pelo utilizador.");
    }
  }

  Future<void> _enviarImagem() async {
    if (_imagem == null) {
      _log("AVISO: Nenhuma imagem selecionada.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Seleciona uma imagem primeiro!")),
      );
      return;
    }

    setState(() {
      _loading = true;
      _resposta = null;
    });

    _log("A enviar imagem para o servidor...");
    _log("URL: $_serverUrl");

    try {
      final uri = Uri.parse(_serverUrl);
      final request = http.MultipartRequest("POST", uri);

      final fileSize = await _imagem!.length();
      _log("Tamanho do ficheiro: ${(fileSize / 1024).toStringAsFixed(1)} KB");

      request.files.add(
        await http.MultipartFile.fromPath(
          "image",
          _imagem!.path,
          contentType: MediaType("image", "jpeg"),
        ),
      );

      _log("Pedido enviado, a aguardar resposta...");
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw Exception("Timeout: servidor não respondeu em 30s"),
      );

      final responseData = await http.Response.fromStream(streamedResponse);

      _log("Resposta recebida! HTTP ${responseData.statusCode}");

      if (responseData.statusCode == 200) {
        final json = jsonDecode(responseData.body) as Map<String, dynamic>;
        final resposta = RespostaServidor.fromJson(json);

        // Mostrar logs do servidor
        for (final logLine in resposta.logs) {
          _log("[SERVIDOR] $logLine");
        }

        _log(
          "Processamento concluído: ${resposta.totalObjetos} objeto(s) em ${resposta.tempoProcessamento}s",
        );

        setState(() => _resposta = resposta);
      } else {
        _log("ERRO HTTP ${responseData.statusCode}: ${responseData.body}");
        setState(() => _resposta = RespostaServidor.erro(
          "Erro do servidor: HTTP ${responseData.statusCode}",
        ));
      }
    } catch (e) {
      _log("ERRO: ${e.toString()}");
      setState(() => _resposta = RespostaServidor.erro(
        "Falha na ligação: ${e.toString()}",
      ));
    } finally {
      setState(() => _loading = false);
    }
  }

  // ─── Widgets de UI ──────────────────────────────────────────────────────

  Widget _buildImageArea() {
    return Container(
      height: 280,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: _imagem != null
          ? Stack(
              fit: StackFit.expand,
              children: [
                Image.file(_imagem!, fit: BoxFit.cover),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _imagem!.path.split('/').last,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_outlined, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 8),
                Text(
                  "Nenhuma imagem selecionada",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                ),
              ],
            ),
    );
  }

  Widget _buildBotoes() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _loading ? null : _tirarFoto,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text("Câmara"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _loading ? null : _escolherGaleria,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text("Galeria"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _loading ? null : _escolherGaleria,
              icon: const Icon(Icons.filter_center_focus_outlined),
              label: const Text("Tempo Real"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnviarBtn() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _loading ? null : _enviarImagem,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.send_rounded),
          label: Text(_loading ? "A analisar..." : "Analisar Imagem"),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildResultados() {
    final r = _resposta;
    if (r == null) return const SizedBox.shrink();

    if (!r.sucesso) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                r.erro ?? "Erro desconhecido",
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Cabeçalho de resumo ──
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(
            children: [
              Expanded(
                child: _statItem(
                  Icons.search,
                  "${r.totalObjetos}",
                  "Objetos",
                ),
              ),
              _divider(),
              Expanded(
                child: _statItem(
                  Icons.image_outlined,
                  "${r.largura}×${r.altura}",
                  "Resolução",
                ),
              ),
              _divider(),
              Expanded(
                child: _statItem(
                  Icons.timer_outlined,
                  "${r.tempoProcessamento}s",
                  "Tempo",
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Lista de deteções ──
        if (r.deteccoes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange.shade700),
                  const SizedBox(width: 10),
                  Text(
                    "Nenhum objeto detetado na imagem.",
                    style: TextStyle(color: Colors.orange.shade800),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              "Objetos Detetados",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.grey.shade800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...r.deteccoes.asMap().entries.map(
            (entry) => _buildDetecaoCard(entry.key + 1, entry.value),
          ),
        ],
      ],
    );
  }

  Widget _statItem(IconData icon, String valor, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue.shade700, size: 20),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade900,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.blue.shade600),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.blue.shade200,
    );
  }

  Widget _buildDetecaoCard(int index, Detecao d) {
    final cor = _corConfianca(d.confianca);
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Número / badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                "$index",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.objeto.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                // Barra de confiança
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: d.confianca / 100,
                          backgroundColor: Colors.grey.shade200,
                          color: cor,
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${d.confianca.toStringAsFixed(1)}%",
                      style: TextStyle(
                        color: cor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Bounding box
                Text(
                  "Box: (${d.boundingBox['x1']}, ${d.boundingBox['y1']}) → "
                  "(${d.boundingBox['x2']}, ${d.boundingBox['y2']})",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _corConfianca(double conf) {
    if (conf >= 75) return Colors.green.shade600;
    if (conf >= 50) return Colors.orange.shade600;
    return Colors.red.shade600;
  }

  Widget _buildPainelLogs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _mostrarLogs = !_mostrarLogs),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade900,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.terminal, color: Colors.greenAccent, size: 18),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "Logs do Sistema",
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  "${_logsLocais.length} entradas",
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  _mostrarLogs ? Icons.expand_less : Icons.expand_more,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (_mostrarLogs)
          Container(
            margin: const EdgeInsets.only(left: 16, right: 16, top: 2),
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
            ),
            constraints: const BoxConstraints(maxHeight: 200),
            child: _logsLocais.isEmpty
                ? Text(
                    "Sem logs ainda.",
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    reverse: true,
                    itemCount: _logsLocais.length,
                    itemBuilder: (ctx, i) {
                      final log = _logsLocais[_logsLocais.length - 1 - i];
                      final isErro = log.contains("ERRO") || log.contains("AVISO");
                      final isServidor = log.contains("[SERVIDOR]");
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          log,
                          style: TextStyle(
                            color: isErro
                                ? Colors.red.shade300
                                : isServidor
                                    ? Colors.cyan.shade300
                                    : Colors.greenAccent.shade100,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                        ),
                      );
                    },
                  ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          "Tracking Centi",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: Colors.grey.shade200),
        ),
        actions: [
          if (_imagem != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: "Apagar imagem e resultados",
              onPressed: () => setState(() {
                _imagem = null;
                _resposta = null;
                _logsLocais.clear();
              }),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageArea(),
            const SizedBox(height: 14),
            _buildBotoes(),
            const SizedBox(height: 10),
            _buildEnviarBtn(),
            const SizedBox(height: 20),
            _buildResultados(),
            const SizedBox(height: 20),
            _buildPainelLogs(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}