# R36Vidas: 99Vidas no R36S

Port não oficial de 99Vidas (QUByte Interactive, 2016) para o R36S com PortMaster. O jogo roda na
build de PC do Steam (Windows ou Linux, Unity 2017.4.8f1, Mono) dentro do player Android 64 bits
do Unity, executado nativamente pelo `ua_host` do toolkit
[portmaster-unity](https://github.com/wild1walker/portmaster-unity). Não usa emulador, Android nem
tradução de x86.

Você precisa ter o jogo no Steam. O port não traz nenhum arquivo do jogo: o próprio R36S converte a
sua cópia na primeira vez que o jogo abre.

## O que você precisa

- 99Vidas na sua conta Steam (App 557040), com a build de PC baixada: a de Windows ou a de Linux.
  A de Windows é a mais usada e a mais testada; a de Linux também funciona. É dela que saem os
  arquivos do jogo.
- R36S (ou outro handheld aarch64 com GLES 3) com PortMaster instalado.
- Uns 2 GB livres no cartão durante a instalação. Depois de montado o port ocupa cerca de 550 MB.
- Um PC para copiar as coisas para o cartão.

Não precisa de conta Unity, Unity Editor, licença Unity nem internet no aparelho.

## Unity e licenças

99Vidas foi feito em Unity 2017.4.8f1. O portmaster-unity reaproveita o player Android 64 bits
dessa mesma linha do Unity: o `ua_host` é um runtime Linux que carrega a `libunity.so` e o Mono do
player e entrega a eles os dados do jogo já convertidos. É isso que faz o jogo rodar nativo, sem
camada de emulação.

Onde o Unity entra:

- Os arquivos do player (a `libunity.so`, o Mono e as classes) não são nossos e não saem do jogo.
  Eles vêm de builds pequenas feitas com a mesma versão do Unity que o jogo usa. O toolkit chama
  esses APKs doadores de donors. Eles são gerados com o Unity Editor e o Build Support para
  Android e vão dentro do pacote do port (as pastas `donor/` e `setup/mono64/` do zip), do mesmo
  jeito que os outros ports PortMaster de jogos Unity fazem. Não é conteúdo do 99Vidas.
- Para jogar você não precisa de Unity nem de licença. A licença só entra para quem for gerar os
  donors de novo, e o Unity Personal (gratuito) basta. A licença do Unity permite distribuir os
  arquivos do player junto com builds feitas no editor, que é o que o pacote do port faz.
- Os arquivos do 99Vidas (`99VidasGame_Data/`, `99VidasGame.exe`, `UnityPlayer.dll`,
  `steam_api64.dll` na build Windows; `99VidasGame_Data/` e `99VidasGame.x86_64` na build Linux)
  são da QUByte Interactive. Nada disso está neste repositório nem no pacote do port. Eles saem da
  sua cópia da Steam e a conversão acontece no seu aparelho. Não redistribua esses arquivos.
- Deste repositório o que é nosso é o código de patch, os stubs, os scripts e a documentação, sob
  licença MIT (veja `LICENSE`). As bibliotecas de terceiros ficam com as licenças delas:
  portmaster-unity (MIT, wild1walker), Mono.Cecil (MIT), .NET (MIT), SDL2 (zlib), Mono e Unity nas
  licenças deles. A lista está em `NOTICE.md` e, no aparelho, em `ports/99vidas-pc/licenses/`.
- Este projeto é de fã. Não tem relação com a QUByte Interactive nem com a Unity Technologies.

## Instalação passo a passo

### 1. Separe a build de PC do jogo (no PC, com Steam)

1. Abra o Steam, ache o 99Vidas na Biblioteca e instale. Serve a build Windows ou a build Linux;
   a de Windows é a mais comum e a mais testada.
2. Clique com o botão direito em 99Vidas, abra Gerenciar e depois Procurar arquivos locais. Abre o
   Explorer (ou o gerenciador de arquivos) na pasta do jogo.
3. Confira o que tem na pasta:
   - build Windows: `99VidasGame.exe`, `UnityPlayer.dll`, `steam_api64.dll` e `99VidasGame_Data/`;
   - build Linux: `99VidasGame.x86_64` e `99VidasGame_Data/`.
4. Você pode copiar a pasta como está ou compactar em `.zip`, `.7z` ou `.tar.gz`. O setup aceita a
   pasta ou um desses arquivos.

Notas para quem está no Linux:

- O Steam instala a build Linux por padrão. Para jogar no próprio PC Linux, ela costuma abrir
  em tela preta: o jogo procura `StreamingAssets/Steam/Scenes/` (com maiúscula) e a pasta vem
  como `scenes/`. No cartão do R36S isso não atrapalha, porque o sistema de arquivos não
  diferencia maiúsculas de minúsculas.
- Para pegar a build Windows no Linux (a recomendada para o port), force o Proton em 99Vidas:
  Propriedades do jogo, Compatibilidade, "Forçar o uso de uma ferramenta específica..." e escolha
  um Proton. O Steam baixa a build Windows. Pelo SteamCMD dá para baixar só esse depot:
  `download_depot 557040 557044`.

### 2. Monte o cartão

#### Atalho no Windows: instalador (para quem não tem experiência)

A instalação no Windows tem dois instaladores que fazem os passos 1 e 2 sozinhos, no próprio PC:
o com janela (`Instalar-99Vidas-R36S-Gui.bat`, recomendado para quem não tem experiência) e o de
texto (`Instalar-99Vidas-R36S.bat`). Os dois vêm no zip
[`R36Vidas-Instalador-Windows.zip`](https://github.com/CloudP4bbs/R36Vidas/releases) da última
release (os arquivos também estão na pasta [`windows/`](windows/) do repositório).

1. Baixe o `99vidas-pc.zip` na última release
   ([Releases](https://github.com/CloudP4bbs/R36Vidas/releases)) e deixe na mesma pasta do `.bat`
   (ou em `Downloads`).
2. Conecte o cartão do R36S no PC e dê dois cliques no `Instalar-99Vidas-R36S-Gui.bat` (ou no
   `.bat` de texto, e responda as perguntas; a resposta recomendada já é a padrão: é só Enter).
3. A janela mostra o jogo do Steam encontrado, o cartão e o pacote, com botões para escolher à mão
   se algo não for achado. Clique em "Instalar no cartão": ele descompacta o pacote em `ports/` e
   copia os arquivos do jogo para `ports/99vidas-pc/gamedata/99Vidas - The Game/`.
4. Ejete o cartão e ponha no R36S. Siga para o passo 3.

Os instaladores funcionam com a build Windows e com a build Linux e deixam o cartão pronto mesmo
com o jogo já instalado ou o cartão vazio. O registro fica em `windows/instalador-log.txt`.

#### Manualmente (Linux/macOS ou quem preferir)

1. Descompacte o pacote do port dentro da pasta `ports/` do cartão. O zip traz `99VidasGame.sh`
   (fica em `ports/`) e a pasta `99vidas-pc/`.
2. Coloque a sua cópia do jogo (a pasta ou o arquivo compactado) dentro de
   `ports/99vidas-pc/gamedata/`. O zip já cria essa pasta com um arquivo
   `PUT_GAME_FILES_HERE.txt`; pode apagar esse arquivo.
3. Ejete o cartão com segurança e devolva para o R36S.

O pacote pronto está nas Releases deste repositório: baixe o `99vidas-pc.zip` da última release
([Releases](https://github.com/CloudP4bbs/R36Vidas/releases)). Para montar o pacote a partir do
código, veja `docs/technical.md` (seção 6).

### 3. Primeira execução no R36S

1. Ligue o R36S, abra o menu de Ports e escolha 99Vidas.
2. O PortMaster roda o setup: confere a versão do Unity da sua cópia, escolhe o player, converte
   os dados (shaders, texturas, settings, áudio) e monta o jogo no aparelho. Leva uns 5 a 10
   minutos no R36S. O progresso aparece na tela e o log fica em `ports/99vidas-pc/patchlog.txt`.
3. Se o aparelho desligar ou o setup parar no meio, abra o jogo de novo: ele retoma do passo onde
   parou.
4. No fim o jogo abre sozinho. O setup usa os arquivos de `ports/99vidas-pc/gamedata/` (eles são
   consumidos na conversão). O save fica em `ports/99vidas-pc/SaveGame.dat`.

### 4. Depois de instalado

- O idioma padrão é PT-BR. Para trocar, use o Options do jogo.
- Se algo der errado, o `ports/99vidas-pc/log.txt` é o log da última execução do jogo e o
  `patchlog.txt` é o do setup.
- Para atualizar o port mais tarde, guarde o `SaveGame.dat`, troque a pasta `99vidas-pc/` pela
  versão nova e devolva o save.

## Controles

| Botão | Menus | No jogo |
|--|--|--|
| D-pad / analógico esquerdo | Navegar | Andar |
| A | Confirmar | Soco |
| B | Voltar | Chute |
| X | | Pulo |
| Y | | Especial |
| L1 | | Super |
| Start | Iniciar / confirmar | Pausa |
| Select | Voltar | |
| Select + Start | Sair (atalho do PortMaster) | |

## O que o port ajusta

- Shaders: o conversor do toolkit tinha um erro para o formato de dados do Unity 2017.4 e
  descartava perto de 140 variantes (Sprites/Default, partículas, fumaça, Amplify Color,
  Standard). Sem elas os inimigos e a fumaça do jogo não apareciam. A correção está em
  `converter/bindings-2017-dim-sampler.patch`. A conversão aceita os shaders Direct3D 11 (build
  Windows) e os shaders OpenGL Core (build Linux).
- Steam: a build de PC fecha sozinha quando o Steam não responde. O patch de IL troca a plataforma
  de Steam pela genérica de PC (`WinSteamPlatform` → `WinGenericPlatform` na build Windows,
  `LinuxSteamPlatform` → `LinuxGenericPlatform` na build Linux), que salva o jogo em disco local.
- Caminho dos dados: o jogo procurava os bundles em `StreamingAssets/PC/`, mas a build do Steam
  guarda em `StreamingAssets/Steam/Win64/` (Windows) ou `StreamingAssets/Steam/` (Linux). Outro
  patch de IL.
- Controles: o pad entra como o teclado do jogador 1 (`UA_KEYMAP`). O Enter do teclado Android no
  Unity 2017.4 chega como `(KeyCode)10`, não como `KeyCode.Return`, e o Escape vem da tecla Back.
  Os getters de menu e os padrões do jogador foram ajustados para essas teclas. Os stubs ARM64 de
  `XInputInterface` e `DS4InputBridge` evitam a `DllNotFoundException` quando o jogo procura
  controles Xbox ou DS4.
- Idioma: o padrão saiu em PT-BR (o `BestLocalizationLanguage` aponta para `Portuguese`).

Os detalhes técnicos e o passo a passo do build estão em
[`docs/technical.md`](docs/technical.md).

## Estrutura do repositório

```
codepatch/      patcher de IL (Mono.Cecil) usado na Assembly-CSharp.dll do jogo, com build.sh
stubs/          fontes C dos stubs ARM64 (XInputInterface, DS4InputBridge)
converter/      patch do conversor (setup-rs/crates/shaderx/src/bindings.rs)
windows/        instaladores para Windows (texto e janela) que preparam o cartão
pm/             arquivos do port (99VidasGame.sh, port.toml, port.env, README do port)
docs/           notas técnicas e o histórico da rota Android antiga
```

## Histórico

- v0.3: primeira release pública. O setup aplica o patch de IL sozinho (`files.assembly_patches`
  com `setup/files/codepatch`, build self-contained linux-arm64); aceita a build Windows e a build
  Linux do Steam (`d3d11` + `glcore`); instalador para Windows com janela e de texto; README e
  notas técnicas revisadas.
- v0.2: rota build de PC (Unity 2017.4.8f1, Mono, `mono-arm64`), shaders completos, controles
  nativos sem cursor e PT-BR padrão.
- v0.0.1: rota Android (APK arm64 IL2CPP 2021.3.11f1), abandonada. Os controles dependiam de
  cursor e toque, e a conversão não ficou fiel ao jogo de PC. As notas estão em
  `docs/historico-rota-android/`.
