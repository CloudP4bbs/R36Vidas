# Como obter os arquivos do jogo legalmente

Este repositório **não contém e não distribui nenhum arquivo do jogo** — nem APK, nem OBB, nem dados.
O port é só o casco (runtime PortMaster-Unity + scripts + metadados). Quem usa precisa fornecer os
próprios arquivos, obtidos de forma legítima.

## Regra da casa

1. O port nunca embute `.apk`/`.obb`/dados do jogo no zip. O pacote traz `PUT_GAME_FILES_HERE.txt`.
2. Nada de espelho de APK ou pacote de origem não oficial.
3. Não redistribuir os arquivos que você extrair — nem em grupo, nem em nuvem pública.

## Se você tem a versão Android (comprou/baixou quando estava na loja)

A cópia de segurança dos seus próprios arquivos é legítima. O que é preciso:

- **OBB** (é o jogo inteiro, 176 MB): não exige root.
  - Por USB: copie a pasta `Android/obb/com.qubyte.mobile.novenovevidas/` (arquivo
    `main.37.com.qubyte.mobile.novenovevidas.obb`) via MTP.
  - Ou no próprio aparelho, com um gerenciador de arquivos.
- **APK** (base + splits, ~50 MB): o Android 11+ bloqueia leitura de `/data/app` sem privilégio.
  - Sem root: **Shizuku + SAI (Split APKs Installer)** — exporta os splits instalados para um `.apks`/zip.
  - Com root: `adb shell pm path com.qubyte.mobile.novenovevidas` e `adb pull` de cada caminho.
  - Em Android ≤ 11: `adb backup -f 99vidas.ab com.qubyte.mobile.novenovevidas` também serve.

Confira antes de usar: pacote `com.qubyte.mobile.novenovevidas`, versão **1.0.6** (versionCode 37),
Unity **2021.3.11f1**, IL2CPP, arm64-v8a. É essa combinação que o port espera.

## Se você não tem a versão Android

A versão Android foi **removida da Google Play** (a página do app responde "não encontrado", com
snapshot do Internet Archive de 29/07/2025). O jogo era **gratuito** nas duas lojas, e no iOS a
QUByte ainda distribui de graça (`com.qubyte.mobile.novenovevidas`, mesma identificação) — mas é
outra build, para outro sistema, e não serve de origem para este port. Ser gratuito não é licença
de redistribuição: os direitos continuam da QUByte. O que sobra legalmente é a versão de PC na **Steam**
(R$ 29,99, Windows/Mac/Linux) — mas é outro build e **não alimenta esta rota**. Este port é feito
para o build Android.

Resumo prático: o port serve hoje a quem já possui o app Android de quando ele estava na loja.

## Por que não dá para "só incluir o jogo"

O jogo é da QUByte Interactive. Distribuir o APK/OBB junto com o port é redistribuição de obra de
terceiro, sem autorização — o port perderia o direito de existir no PortMaster e exporia quem
publicasse. O casco separado é o que mantém o projeto limpo.
