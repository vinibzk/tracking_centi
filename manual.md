Aqui tens o documento unificado, totalmente estruturado e otimizado em Markdown para garantir uma leitura fluida e profissional.

---

# Tracking Centi – Detecção de Objetos com YOLO + Flutter

O **Tracking Centi** é uma aplicação mobile (Flutter) que comunica com um servidor Python (Flask) para detetar objetos em imagens utilizando o modelo **YOLOv8n**. O utilizador tira uma foto ou seleciona uma imagem no telemóvel, envia para o servidor, e recebe de volta a lista de objetos detetados, com coordenadas e níveis de confiança.

---

## 🚀 Funcionalidades

* 📸 **Captura de imagem:** via câmara ou seleção da galeria (no app Flutter);
* 📤 **Envio eficiente:** imagem submetida para o servidor via HTTP POST;
* 🧠 **Deteção inteligente:** reconhecimento de objetos com **YOLOv8n** (80 classes do COCO);
* 📊 **Resposta JSON estruturada:**
* Nome do objeto;
* Percentagem de confiança;
* Bounding box ($x_1$, $y_1$, $x_2$, $y_2$);
* Logs detalhados do processamento;


* 🖥️ **Monitorização do Servidor:** logs em tempo real e armazenamento automático das imagens enviadas.

---

## 🧰 Tecnologias Utilizadas

| Componente | Tecnologia |
| --- | --- |
| **App Mobile** | Flutter (Dart) |
| **Servidor** | Python 3 + Flask |
| **Modelo de Visão** | YOLOv8n (Ultralytics) |
| **Processamento de Imagens** | OpenCV, NumPy, Pillow |
| **Comunicação** | HTTP/REST (JSON) |

---

## 📋 Pré‑requisitos

Antes de começar, certifique‑se de ter instalado:

* **Python 3.8+** (com `pip`)
* **Flutter SDK** (com Dart)
* Um **editor de código** (VS Code, Android Studio, etc.)
* **Git** (opcional, para clonar o repositório)
* **Dispositivo Android/iOS** ou **emulador** para executar o app

---

## ⚙️ Instalação e Configuração

### 1. Clonar o repositório (ou transferir os ficheiros)

```bash
git clone https://github.com/seu-usuario/tracking-centi.git
cd tracking-centi

```

> 💡 **Nota:** Se não usar Git, crie uma pasta local e coloque os ficheiros `main.dart`, `server.py` e `requirements.txt` dentro dela.

### 2. Configurar o Servidor Python

**a) Criar e ativar um ambiente virtual (Recomendado):**

```bash
python -m venv venv

```

* **Windows:** `venv\Scripts\activate`
* **macOS/Linux:** `source venv/bin/activate`

**b) Instalar as dependências:**

```bash
pip install -r requirements.txt

```

> 📦 **Nota:** Na primeira execução, o YOLO irá descarregar automaticamente o ficheiro do modelo (`yolov8n.pt`) para a pasta do projeto.

**c) Executar o servidor:**

```bash
python server.py

```

O servidor será iniciado em `http://0.0.0.0:5000` (pronto para aceitar ligações de qualquer dispositivo na rede).

> ⚠️ **Importante:** Para que o telemóvel consiga aceder ao servidor, ambos os dispositivos devem estar na **mesma rede Wi‑Fi**. Anote o endereço IP local do computador (ex: `192.168.1.100`) – irá precisar dele na app.

### 3. Configurar a App Flutter

**a) Instalar as dependências do Flutter:**
Na pasta raiz do projeto (onde está o `pubspec.yaml`), execute:

```bash
flutter pub get

```

**b) Configurar o endereço do servidor:**
No código da app (onde é feito o upload), defina a URL base com o IP do seu servidor:

```dart
const String serverUrl = 'http://192.168.1.100:5000';

```

**c) Executar a app:**
Ligue o dispositivo físico ou inicie um emulador e corra:

```bash
flutter run

```

---

## 📱 Como Utilizar

1. Abra a aplicação no telemóvel.
2. Toque no botão para tirar uma foto ou selecionar a partir da galeria.
3. A imagem será enviada automaticamente para o servidor.
4. Aguarde a resposta (o processamento demora cerca de 1‑2 segundos).
5. A lista de objetos detetados aparecerá no ecrã, detalhando as coordenadas e a confiança de cada um.

---

## 🗂️ Estrutura do Projeto

```text
tracking-centi/
├── main.dart                 # Código principal do Flutter
├── server.py                 # Servidor Flask com YOLO
├── requirements.txt          # Dependências Python
├── uploads/                  # Pasta de armazenamento das imagens (criada automaticamente)
└── README.md                 # Documentação do projeto

```

---

## 🔍 Explicação da Comunicação

1. A app Flutter captura a imagem e envia‑a para o endpoint `/upload` do servidor através de um campo `image` (`multipart/form-data`).
2. O servidor processa a requisição seguindo os passos:
* Valida o ficheiro recebido;
* Guarda a imagem na pasta `uploads/` com um *timestamp*;
* Lê a imagem utilizando OpenCV;
* Executa a inferência com o modelo YOLO;
* Extrai as deteções (classe, confiança, bounding box);
* Devolve um JSON estruturado com os resultados e logs.


3. A app interpreta o JSON e renderiza as informações no ecrã do utilizador.

### Exemplo de Resposta JSON:

```json
{
  "sucesso": true,
  "arquivo": "20250601_123456_foto.jpg",
  "largura": 640,
  "altura": 480,
  "deteccoes": [
    {
      "objeto": "pessoa",
      "confianca": 89.5,
      "bounding_box": {
        "x1": 120,
        "y1": 200,
        "x2": 350,
        "y2": 450
      }
    }
  ],
  "total_objetos": 1,
  "tempo_processamento": 0.876,
  "logs": ["..."]
}

```

---

## 🐞 Resolução de Problemas Comuns

| Problema | Possível Solução |
| --- | --- |
| **O servidor não arranca / erro de porta** | Verifique se a porta 5000 já está a ser usada. Altere a porta no `server.py` ou termine o processo concorrente. |
| **O telemóvel não acede ao servidor** | Certifique‑se de que ambos estão na mesma rede Wi‑Fi. Desative a firewall do sistema temporariamente. Utilize o IP local real em vez de `localhost`. |
| **Erro: YOLO não encontrado** | Execute `pip install ultralytics` novamente dentro do ambiente virtual ativo. |
| **A imagem não é processada** | Verifique se o formato do ficheiro é válido (JPEG, PNG). Confirme os detalhes nos logs do terminal do servidor. |
| **A app não compila** | Certifique‑se de que o Flutter SDK está atualizado e execute `flutter pub get` para atualizar os pacotes. |

---

## 📦 Dependências Python (`requirements.txt`)

```text
flask
opencv-python-headless
numpy
ultralytics
pillow

```

---

## 🔮 Melhorias Futuras (Sugestões)

* [ ] Adicionar a renderização visual das *bounding boxes* diretamente sobre a imagem na app;
* [ ] Implementar suporte para análise de vídeo ou *stream* em tempo real;
* [ ] Permitir a escolha dinâmica entre diferentes escalas do modelo (ex: YOLOv8s, YOLOv8m);
* [ ] Implementar autenticação básica ou via Token no servidor Flask;
* [ ] Otimizar o tratamento de erros e feedbacks visuais na interface mobile.

---

## 📄 Licença

Este projeto foi desenvolvido exclusivamente para fins educacionais e de demonstração. Sinta‑se à vontade para modificar, ramificar e adaptar o código conforme as suas necessidades.
