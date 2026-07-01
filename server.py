from flask import Flask, request, jsonify
from ultralytics import YOLO
import cv2
import os
import time
import logging
from datetime import datetime

# ─── Configuração de logs ────────────────────────────────────────────────────

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("tracking-centi")

app = Flask(__name__)

UPLOAD_FOLDER = "uploads"
os.makedirs(UPLOAD_FOLDER, exist_ok=True)

logger.info("=" * 50)
logger.info("  Tracking Centi Server - A iniciar...")
logger.info("=" * 50)
logger.info("A carregar modelo YOLO...")

model = YOLO("yolov8n.pt")

logger.info("Modelo YOLOv8n carregado com sucesso!")
logger.info("Servidor pronto para receber imagens.")
logger.info("=" * 50)


# ─── Rota raiz ───────────────────────────────────────────────────────────────

@app.route("/")
def home():
    return jsonify({
        "status": "online",
        "modelo": "YOLOv8n",
        "versao": "2.0"
    })


# ─── Rota de upload e análise ────────────────────────────────────────────────

@app.route("/upload", methods=["POST"])
def upload():
    logs = []  # logs que serão enviados para o app
    inicio = time.time()

    def log(msg, level="INFO"):
        """Regista no terminal e na lista de logs para o app."""
        ts = datetime.now().strftime("%H:%M:%S")
        linha = f"[{ts}] [{level}] {msg}"
        logs.append(linha)
        if level == "ERROR":
            logger.error(msg)
        elif level == "WARN":
            logger.warning(msg)
        else:
            logger.info(msg)

    try:
        log("Novo pedido recebido")
        log(f"IP cliente: {request.remote_addr}")

        # ── Validação da imagem ──────────────────────────────────────────────

        if "image" not in request.files:
            log("Campo 'image' não encontrado no pedido", "ERROR")
            return jsonify({
                "sucesso": False,
                "erro": "Nenhuma imagem enviada",
                "logs": logs
            }), 400

        file = request.files["image"]

        if file.filename == "":
            log("Nome de ficheiro vazio", "ERROR")
            return jsonify({
                "sucesso": False,
                "erro": "Nome de ficheiro vazio",
                "logs": logs
            }), 400

        log(f"Ficheiro recebido: {file.filename}")

        # ── Guardar ficheiro ─────────────────────────────────────────────────

        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        filename = f"{timestamp}_{file.filename}"
        path = os.path.join(UPLOAD_FOLDER, filename)
        file.save(path)

        file_size_kb = os.path.getsize(path) / 1024
        log(f"Ficheiro guardado: {filename} ({file_size_kb:.1f} KB)")

        # ── Ler imagem com OpenCV ────────────────────────────────────────────

        image = cv2.imread(path)

        if image is None:
            log("OpenCV não conseguiu abrir a imagem", "ERROR")
            return jsonify({
                "sucesso": False,
                "erro": "Falha ao abrir imagem",
                "logs": logs
            }), 500

        altura, largura = image.shape[:2]
        log(f"Resolução da imagem: {largura}x{altura} px")

        # ── Inferência YOLO ──────────────────────────────────────────────────

        log("A iniciar inferência YOLO...")
        t_yolo = time.time()

        results = model(path, conf=0.25, verbose=False)

        t_yolo_fim = round(time.time() - t_yolo, 3)
        log(f"Inferência concluída em {t_yolo_fim}s")

        # ── Processar deteções ───────────────────────────────────────────────

        detections = []

        for result in results:
            for box in result.boxes:
                cls = int(box.cls[0])
                nome = result.names[cls]
                confidence = float(box.conf[0])
                x1, y1, x2, y2 = map(int, box.xyxy[0])

                detections.append({
                    "objeto": nome,
                    "confianca": round(confidence * 100, 2),
                    "bounding_box": {
                        "x1": x1,
                        "y1": y1,
                        "x2": x2,
                        "y2": y2
                    }
                })

                log(
                    f"  → {nome} | "
                    f"confiança: {confidence * 100:.1f}% | "
                    f"box: ({x1},{y1})-({x2},{y2})"
                )

        tempo_total = round(time.time() - inicio, 3)

        if len(detections) == 0:
            log("Nenhum objeto detetado na imagem", "WARN")
        else:
            log(f"Total de objetos detetados: {len(detections)}")

        log(f"Tempo total de processamento: {tempo_total}s")
        log("Resposta enviada para o cliente")

        # ── Resposta ─────────────────────────────────────────────────────────

        return jsonify({
            "sucesso": True,
            "arquivo": filename,
            "largura": largura,
            "altura": altura,
            "deteccoes": detections,
            "total_objetos": len(detections),
            "tempo_processamento": tempo_total,
            "logs": logs
        })

    except Exception as e:
        log(f"Exceção não tratada: {str(e)}", "ERROR")
        return jsonify({
            "sucesso": False,
            "erro": str(e),
            "logs": logs
        }), 500


# ─── Entry point ─────────────────────────────────────────────────────────────

if __name__ == "__main__":
    # host="0.0.0.0" permite que dispositivos da rede (o telemóvel) acedam ao servidor
    app.run(host="0.0.0.0", port=5000, debug=True)