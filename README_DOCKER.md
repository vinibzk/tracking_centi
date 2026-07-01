# 🚀 Guia de Execução e Arquitetura: Tracking Centi

Este documento centraliza toda a arquitetura de funcionamento do projeto **Tracking Centi**, explicando como o ecossistema se comporta agora com o **Docker** e o **Ngrok**, além de fornecer o manual prático de comandos para rodar a aplicação no Android e na Web (iOS).

---

## 1. Como o Ecossistema Funciona Agora?

Antes, o fluxo de trabalho dependia de dois terminais abertos manualmente e de uma rede Wi-Fi partilhada (Hotspot) para que o telemóvel encontrasse o servidor através do IP `192.168.137.1`.

Com a introdução do **Docker** e do **Ngrok**, a arquitetura ficou mais profissional, segura e global:

- **O Servidor (Back-end):** Roda de forma 100% isolada dentro do Docker Desktop. Não ocupa um terminal no editor de código e protege o sistema operativo principal.
- **O Túnel Global (Ngrok):** Transforma os portos locais (`localhost`) em links seguros `https://` acessíveis a partir de qualquer rede móvel ou Wi-Fi do mundo, quebrando a barreira de precisar estar no mesmo Hotspot.

---

## 2. Por que o iPhone (iOS) não instala APKs?

Um ficheiro `.apk` não abre no iPhone porque este é o formato de empacotamento exclusivo do sistema **Android**. O **iOS (Apple)** utiliza uma arquitetura e controlos de segurança completamente diferentes, que exigem ficheiros `.ipa` assinados digitalmente através de um Mac e de uma conta de programador Apple.

A solução imediata e gratuita com o Flutter é compilar o projeto para **Flutter Web**. Assim, a app roda diretamente no navegador (Safari ou Chrome) do iPhone, consumindo a Inteligência Artificial do Docker sem precisar de instalar nada.

---

## 3. Guia Prático de Comandos

### 🛠️ Passo 1: Ligar o Servidor de IA (Docker + Ngrok)

1. Abre o **Docker Desktop**, acede ao menu **Containers** e clica no **Play** do contentor (`meu_servidor` ou `servidor_yolo`). Garante que está mapeado para a porta **5000**.

2. Abre um terminal **PowerShell** no computador e cria o túnel público para a IA com o comando:

   ```powershell
   C:\Users\guide\Downloads\ngrok-v3-stable-windows-amd64\ngrok.exe http 5000
   ```

3. Copia a URL gerada (ex: `https://a4d1-62-28-150-19.ngrok-free.app`).

4. Abre o código no Flutter e, no ficheiro `lib/pages/home_page.dart`, atualiza a variável de destino adicionando o sufixo `/upload`:

   ```dart
   final String _serverUrl = 'https://SUA-URL-GERADA.ngrok-free.app/upload';
   ```

### 🤖 Passo 2: Rodar ou Gerar APK para Android

Se fores testar no Android ou enviar para alguém que use este sistema:

**Para testar via cabo USB (Modo Debug):**

Navega até à pasta do projeto no PowerShell e executa:

```powershell
cd C:\Users\guide\Documents\Projects\tracking_centi
flutter run
```

**Para gerar o instalador puro (.APK):**

```powershell
flutter build apk --release
```

O ficheiro final estará pronto para envio na pasta:

```bash
C:\Users\guide\Documents\Projects\tracking_centi\build\app\outputs\flutter-apk\app-release.apk
```

### 🌐 Passo 3: Rodar na Web (para um amigo com iPhone)

Para partilhar a interface da app com o ecrã do iPhone:

1. No terminal da pasta do projeto (`tracking_centi`), inicia o Flutter em modo Web:

   ```powershell
   flutter run -d chrome
   ```

2. Repara na porta do localhost que o Flutter vai abrir no terminal (por exemplo: `55453`).

3. Abre um novo terminal PowerShell (pode ser na pasta de utilizador padrão `C:\Users\guide`) e lança o Ngrok com a máscara de cabeçalho para evitar bloqueios de segurança do Flutter Web:

   ```powershell
   C:\Users\guide\Downloads\ngrok-v3-stable-windows-amd64\ngrok.exe http 55453 --host-header="localhost:55453"
   ```

   > ⚠️ Se o Flutter Web abrir numa porta diferente de `55453`, altera esse número nas duas partes do comando acima.

4. Copia o novo link que este segundo Ngrok gerar e envia-o para o amigo.

---

## 📝 Check-list para o Teste Funcionar

Para que outra pessoa consiga submeter fotos ao modelo YOLOv8 a partir de casa dela, garante que estas 3 janelas estão ativas em simultâneo no PC:

- [ ] Docker Desktop ligado + Ngrok da Porta 5000 aberto
- [ ] Terminal do Flutter Web ativo (`flutter run -d chrome`)
- [ ] Terminal do Ngrok da Porta Web ativo (usando o comando `--host-header`)
